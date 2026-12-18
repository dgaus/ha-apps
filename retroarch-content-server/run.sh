#!/bin/bash
# Serve a ROM library in the layout RetroArch's Content Downloader expects
# under its "assets URL" (core_updater_buildbot_assets_url):
#
#   /assets/cores/...     the ROM library: one folder per system
#   /assets/system/...    BIOS files (or libretro's own, when no bios_dir)
#   /assets/frontend/...  proxied to libretro's buildbot, so the Online
#                         Updater's asset, overlay, shader... updates keep
#                         working with the URL pointed here
#
# RetroArch's HTTP client does not follow redirects, so libretro's files are
# proxied rather than redirected to.
set -euo pipefail

OPTIONS=/data/options.json
PORT=8090
BUILDBOT=buildbot.libretro.com

opt() {
    jq -r "$1 // empty" "$OPTIONS"
}

CONTENT_DIR="$(opt '.content_dir')"
CONTENT_DIR="${CONTENT_DIR%/}"
BIOS_DIR="$(opt '.bios_dir')"
BIOS_DIR="${BIOS_DIR%/}"
RESCAN_INTERVAL="$(opt '.rescan_interval')"
EXCLUDE="$(jq -r '.exclude[]?' "$OPTIONS")"
# On unless explicitly turned off (jq's // treats false as missing).
SYSTEM_FOLDERS="$(jq -r 'if .system_folders == false then "false" else "true" end' "$OPTIONS")"
INDEX_ROOT=/data/www

# nginx's alias takes the path literally into its config; refuse characters
# that would break out of the quoted string.
for dir in "$CONTENT_DIR" "$BIOS_DIR"; do
    case "$dir" in
        *'"'* | *'\'* | *'$'* | *';'*)
            echo "ERROR: unsupported character in folder path: $dir" >&2
            exit 1 ;;
    esac
done
if [ -z "$CONTENT_DIR" ]; then
    echo "ERROR: content_dir is not set" >&2
    exit 1
fi

# Resolve the buildbot at request time (not just once at startup), so the
# app still starts when DNS is not up yet, and follows address changes.
RESOLVER="$(awk '/^nameserver/ { print $2; exit }' /etc/resolv.conf)"
RESOLVER="${RESOLVER:-1.1.1.1}"
case "$RESOLVER" in *:*) RESOLVER="[$RESOLVER]" ;; esac

if [ "$(opt '.log_requests')" = "true" ]; then
    ACCESS_LOG='access_log /dev/stdout main;'
else
    ACCESS_LOG='access_log off;'
fi

proxy_location() {
    # $1: path under /assets/ to forward to libretro's buildbot
    cat <<EOF
        # ^~ wins over the regex locations below (the dotfile rule would
        # otherwise swallow libretro's own .index files).
        location ^~ /assets/$1/ {
            set \$buildbot $BUILDBOT;
            proxy_pass http://\$buildbot\$request_uri;
            proxy_set_header Host $BUILDBOT;
            proxy_http_version 1.1;
            proxy_buffering off;
        }
EOF
}

if [ -n "$BIOS_DIR" ]; then
    SYSTEM_LOCATION="        location /assets/system/ { alias \"$BIOS_DIR/\"; }"
    echo "BIOS files: $BIOS_DIR"
else
    SYSTEM_LOCATION="$(proxy_location system)"
    echo "BIOS files: none configured; System Files come from libretro's buildbot"
fi

# With system_folders, RetroArch asks for cores/<system>/<system>/<file>
# (see indexer.sh): drop the repeated folder. Only then: without the option,
# such a URL is a real subfolder named like its system.
SYSTEM_FOLDERS_LOCATION=""
if [ "$SYSTEM_FOLDERS" = "true" ]; then
    SYSTEM_FOLDERS_LOCATION='        location ~ "^/assets/cores/([^/]+)/\1/(.+)$" { alias "'"$CONTENT_DIR"'/$1/$2"; }'
fi

webdav_location() {
    cat <<EOF
        # ^~ keeps the dotfile and folder rules above away from synced files.
        location ^~ /webdav/ {
            alias $SYNC_DIR/;
            auth_basic "RetroArch cloud sync";
            auth_basic_user_file /run/nginx-htpasswd;
            dav_methods PUT DELETE MKCOL COPY MOVE;
            create_full_put_path on;
            client_max_body_size 0;
            client_body_temp_path /config/.cloud-sync-tmp;
            # Reads of files that don't exist yet are normal (the first sync).
            log_not_found off;
            # RetroArch creates each folder on the path before every upload.
            # Answer "exists" (405, which it expects) without nginx logging a
            # mkdir error each time.
            set \$mkcol_existing "";
            if (\$request_method = MKCOL) { set \$mkcol_existing M; }
            if (-d \$request_filename) { set \$mkcol_existing "\${mkcol_existing}D"; }
            if (\$mkcol_existing = MD) { return 405; }
            # RetroArch checks the server with OPTIONS before each sync and
            # needs a 2xx; nginx's WebDAV module answers 405. Answer it here,
            # after authentication, so a wrong password still fails the check.
            error_page 405 = @webdav_405;
        }
        location @webdav_405 {
            if (\$request_method = OPTIONS) {
                add_header DAV 1;
                add_header Allow "OPTIONS, GET, HEAD, PUT, DELETE, MKCOL, COPY, MOVE";
                return 200;
            }
            return 405;
        }
EOF
}

# WebDAV for RetroArch's Cloud Sync (saves, states...), at /webdav/, when a
# username and password are set. Files live in the app's config folder
# (/addon_configs/<slug>/cloud-sync on the host), which the app's backups
# include.
SYNC_DIR=/config/cloud-sync
SYNC_USER="$(opt '.cloud_sync_username')"
SYNC_PASSWORD="$(opt '.cloud_sync_password')"
if [ -n "$SYNC_USER" ] && [ -n "$SYNC_PASSWORD" ]; then
    case "$SYNC_USER" in
        *:*) echo "ERROR: cloud_sync_username must not contain ':'" >&2; exit 1 ;;
    esac
    mkdir -p "$SYNC_DIR" /config/.cloud-sync-tmp
    printf '%s:%s\n' "$SYNC_USER" \
        "$(printf '%s\n' "$SYNC_PASSWORD" | openssl passwd -apr1 -stdin)" \
        > /run/nginx-htpasswd
    chmod 600 /run/nginx-htpasswd
    echo "Cloud sync (WebDAV): enabled at /webdav/ for user '$SYNC_USER', storing in /addon_configs/.../cloud-sync"
    WEBDAV_LOCATION="$(webdav_location)"
else
    WEBDAV_LOCATION='        location ^~ /webdav/ { return 404; }'
    echo "Cloud sync (WebDAV): off (set cloud_sync_username and cloud_sync_password to enable)"
fi

mkdir -p /run/nginx
cat > /etc/nginx/retroarch.conf <<EOF
worker_processes 1;
# Files in Home Assistant's /media and /share are often readable by their
# owner only (e.g. copied in over Samba), so the worker that reads them runs
# as root rather than nginx's unprivileged user. The library is mounted
# read-only.
user root;
daemon off;
pid /run/nginx/nginx.pid;
error_log /dev/stderr warn;

events { worker_connections 256; }

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;
    log_format main '\$remote_addr "\$request" \$status \$body_bytes_sent';
    $ACCESS_LOG
    sendfile on;
    tcp_nopush on;
    server_tokens off;
    resolver $RESOLVER valid=300s ipv6=off;

    server {
        listen $PORT default_server;

        location = / {
            default_type text/plain;
            return 200 "RetroArch content server.\nIn RetroArch, set core_updater_buildbot_assets_url = \"http://<this-host>:$PORT/assets/\"\n";
        }

        # Generated index files: .index-dirs and each system's .index.
        location ~ "^/assets/(cores|system)/(.+/)?\.index(-dirs)?$" {
            root $INDEX_ROOT;
            default_type text/plain;
            add_header Cache-Control no-cache;
            log_not_found off;
        }

        # Nothing else hidden is served (.DS_Store, ._ resource forks...).
        location ~ "/\." { return 404; }

        # RetroArch probes each system's folder URL before reading its
        # .index. There are no folder listings: answer 404 quietly instead of
        # logging a "directory index is forbidden" error every time.
        location ~ "^/assets/(cores|system)/(.*/)?$" { return 404; }

$SYSTEM_FOLDERS_LOCATION
        location /assets/cores/ { alias "$CONTENT_DIR/"; }

$WEBDAV_LOCATION
$SYSTEM_LOCATION
$(proxy_location frontend)
    }
}
EOF

echo "ROM library: $CONTENT_DIR"
if [ "$SYSTEM_FOLDERS" = "true" ]; then
    echo "Games download into a folder per system (RetroArch 1.22 and older)"
fi

export CONTENT_DIR BIOS_DIR EXCLUDE RESCAN_INTERVAL SYSTEM_FOLDERS
export INDEX_DIR="$INDEX_ROOT/assets"

# Build the first index before serving, so RetroArch never sees an empty
# library just because the app has only just started.
/indexer.sh &
INDEXER=$!
for _ in $(seq 1 30); do
    [ -f "$INDEX_DIR/cores/.index-dirs" ] && break
    sleep 1
done

nginx -c /etc/nginx/retroarch.conf &
NGINX=$!
echo "Serving on port $PORT"

# Stopping the app sends SIGTERM: shut both down and exit cleanly.
shutdown() {
    kill -TERM "$NGINX" "$INDEXER" 2>/dev/null
    wait
    exit 0
}
trap shutdown TERM INT

# Stop the app (so the Supervisor can restart it) if either process dies.
set +e
wait -n "$INDEXER" "$NGINX"
status=$?
kill "$INDEXER" "$NGINX" 2>/dev/null
exit "$status"
