#!/bin/bash
# Keep the index files RetroArch's Content Downloader reads in step with
# the ROM library:
#
#   <out>/cores/.index-dirs        one system (top-level folder) per line
#   <out>/cores/<system>/.index    one file per line, relative to <system>/
#   <out>/system/.index            one BIOS file per line (when BIOS_DIR is set)
#
# The library itself is mounted read-only, so the index files live in their
# own tree, which nginx serves alongside the library.
#
# RetroArch splits each index on '\n' and drops a last line that has no
# newline after it, so every line written here ends with one.
#
# With SYSTEM_FOLDERS=true each game is listed as <system>/<file> rather than
# <file>. RetroArch 1.22 and older save a download at downloads/<index line>,
# so this puts each game in a folder named after its system there. (Their
# download URL then repeats the folder: cores/<system>/<system>/<file>, which
# nginx maps back to the library.)
#
# Environment: CONTENT_DIR, BIOS_DIR (optional), INDEX_DIR, SYSTEM_FOLDERS, EXCLUDE (one
# glob per line, matched case-insensitively against file names),
# RESCAN_INTERVAL (seconds).
set -uo pipefail

: "${CONTENT_DIR:?}" "${INDEX_DIR:?}" "${RESCAN_INTERVAL:=3600}"
BIOS_DIR="${BIOS_DIR:-}"
EXCLUDE="${EXCLUDE:-}"
SYSTEM_FOLDERS="${SYSTEM_FOLDERS:-false}"

log() { echo "[indexer] $*"; }

# find(1) arguments that drop excluded names.
exclude_args=()
while IFS= read -r pattern; do
    [ -n "$pattern" ] && exclude_args+=(! -iname "$pattern")
done <<< "$EXCLUDE"

# Print the files under $1, one relative path per line, sorted. Hidden files
# and folders (.DS_Store, ._ resource forks, .Trashes...) are skipped, as are
# names RetroArch cannot handle: a line break would split the entry.
list_files() {
    (cd "$1" && find -L . -mindepth 1 \
        \( -name '.*' -prune \) -o \
        \( -type f "${exclude_args[@]}" -print \)) 2>/dev/null \
        | sed 's|^\./||' \
        | grep -v $'\r' \
        | LC_ALL=C sort
}

# Build the whole index tree in a scratch folder, then move each file into
# place (a rename, so nginx never serves a half-written index) and remove
# the indexes of systems that are gone.
generate() {
    local staging systems=0 files=0 dir name list count
    staging="$(mktemp -d "${INDEX_DIR%/}.staging.XXXXXX")" || return 1
    mkdir -p "$staging/cores"
    : > "$staging/cores/.index-dirs"

    if [ -d "$CONTENT_DIR" ]; then
        for dir in "$CONTENT_DIR"/*/; do
            [ -d "$dir" ] || continue
            name="$(basename "$dir")"
            # RetroArch cuts the category path at ';' when it builds the
            # download path, so such a folder could never be downloaded from.
            case "$name" in
                .*) continue ;;
                *';'*) log "skipping folder '$name': ';' is not supported in system folder names"; continue ;;
            esac
            list="$(list_files "$dir")"
            [ -n "$list" ] || continue
            mkdir -p "$staging/cores/$name"
            if [ "$SYSTEM_FOLDERS" = "true" ]; then
                while IFS= read -r line; do
                    printf '%s/%s\n' "$name" "$line"
                done <<< "$list" > "$staging/cores/$name/.index"
            else
                printf '%s\n' "$list" > "$staging/cores/$name/.index"
            fi
            printf '%s\n' "$name" >> "$staging/cores/.index-dirs"
            count="$(printf '%s\n' "$list" | wc -l)"
            systems=$((systems + 1))
            files=$((files + count))
        done
    fi

    if [ -n "$BIOS_DIR" ]; then
        mkdir -p "$staging/system"
        list="$(list_files "$BIOS_DIR")"
        if [ -n "$list" ]; then
            printf '%s\n' "$list" > "$staging/system/.index"
        else
            : > "$staging/system/.index"
        fi
    fi

    # Move the new files into place, then drop indexes that no longer exist.
    local wanted
    wanted="$(cd "$staging" && find . -type f)"
    while IFS= read -r f; do
        [ -n "$f" ] || continue
        mkdir -p "$INDEX_DIR/$(dirname "$f")"
        mv -f "$staging/$f" "$INDEX_DIR/$f"
    done <<< "$wanted"
    (cd "$INDEX_DIR" && find . -type f) | while IFS= read -r f; do
        grep -qxF -- "$f" <<< "$wanted" || rm -f "$INDEX_DIR/$f"
    done
    find "$INDEX_DIR" -mindepth 1 -type d -empty -delete
    rm -rf "$staging"

    local summary="$systems systems, $files files"
    if [ "$summary" != "${LAST_SUMMARY:-}" ]; then
        log "indexed $summary"
        LAST_SUMMARY="$summary"
    fi
}

mkdir -p "$INDEX_DIR"
warned_missing=""
warned_inotify=""

while true; do
    if [ ! -d "$CONTENT_DIR" ]; then
        if [ -z "$warned_missing" ]; then
            log "WARNING: content_dir '$CONTENT_DIR' does not exist yet; serving an empty library until it does"
            warned_missing=1
        fi
    else
        warned_missing=""
    fi

    generate || log "WARNING: index generation failed"

    if [ ! -d "$CONTENT_DIR" ]; then
        sleep 60
        continue
    fi

    # Wake on any change to the library, or after RESCAN_INTERVAL as a
    # fallback for filesystems that do not report changes (network shares).
    watch=("$CONTENT_DIR")
    [ -n "$BIOS_DIR" ] && [ -d "$BIOS_DIR" ] && watch+=("$BIOS_DIR")
    inotifywait -qq -r -t "$RESCAN_INTERVAL" \
        -e close_write -e create -e delete -e moved_to -e moved_from \
        "${watch[@]}" 2>/dev/null
    case $? in
        0) sleep 5 ;;  # a change: let a copy in progress settle first
        2) ;;          # timeout: periodic rescan
        *)
            if [ -z "$warned_inotify" ]; then
                log "WARNING: cannot watch the library for changes; rescanning every ${RESCAN_INTERVAL}s instead"
                warned_inotify=1
            fi
            sleep "$RESCAN_INTERVAL"
            ;;
    esac
done
