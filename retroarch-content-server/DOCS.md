# RetroArch Content Server Home Assistant App

Serves your ROM library to [RetroArch](https://www.retroarch.com/) on every device
in your home (Apple TV, iPhone, iPad, Android, PC). RetroArch downloads games on
demand from **Main Menu → Online Updater → Content Downloader**, so nothing has to
be copied onto each device by hand. This matters most on Apple TV, where tvOS can
purge RetroArch's storage at any time: a game that was wiped is a couple of clicks
away from being back.

RetroArch's Content Downloader normally lists the free games libretro hosts. This
app stands in for libretro's server. It lists your library instead, and forwards
everything else RetroArch's Online Updater fetches (assets, overlays, shaders,
databases...) to libretro, so those updates keep working.

It can also keep your saves and save states in step across those devices, as a
WebDAV server for RetroArch's **Cloud Sync** (see [Cloud sync](#cloud-sync)).

[Setting up each device](#setting-up-each-device) covers how to change
RetroArch's settings on each platform, from the menus or by editing the file.

## Library layout

Put one folder per system under the content folder (default `/media/roms`), with
the games inside:

```
/media/roms/
  genesis/
    Sonic the Hedge Fund (USA, Europe).md
  snes/
    Super Metro Delay (Japan, USA) (En,Ja).sfc
  mame/
    pacmortgage.zip
  psx/
    Final Reminder VII/         ← subfolders are fine (multi-disc games)
      Final Reminder VII (Disc 1).chd
      Final Reminder VII (Disc 2).chd
      Final Reminder VII.m3u
```

- **Any system RetroArch supports works.** Folder names are free-form: they are what
  the Content Downloader shows, and the folder each game is downloaded into (see
  [System folders](#system-folders)).
- **Keep file names stable.** RetroArch names saves and save states after the ROM
  file, so renaming a ROM orphans its saves.
- The library is indexed automatically: add, remove or rename games (for example
  over the Samba app) and they show up in RetroArch within seconds. Libraries on a
  network share, where changes are not reported, are rescanned every
  **Rescan interval** seconds.
- Hidden files (`.DS_Store`, `._*`) are never listed. Files matching **Exclude**
  (by default `*.dat`, `*.nfo`, `*.txt`) are left out of the lists.

Copy your library into `/media/roms` with the Samba or SSH apps, or point
**Content folder** anywhere under `/media` or `/share` (a USB drive mounted as
media storage works too).

Don't keep ROMs inside RetroArch's `config` folder on your devices: Cloud Sync
uploads everything in that folder (see [What gets synced](#what-gets-synced)).

### BIOS files

Set **BIOS folder** (e.g. `/media/roms-bios`) to serve your own BIOS files through
**Online Updater → System Files Downloader**. They download into RetroArch's
system directory. Leave it empty to get libretro's own list there instead.

## Server address

The content server is at `http://<home-assistant-ip>:8090/assets/`, with plain
`http` and the trailing slash. RetroArch's downloader does not follow redirects,
so use the address exactly. Opening `http://<home-assistant-ip>:8090/` in a
browser confirms that the server is up.

A hostname works in place of the IP address, and keeps working if the IP
changes. Prefer a name that resolves to Home Assistant's IPv4 address only, such
as a local DNS record. `homeassistant.local` also resolves to IPv6 addresses, so
when Home Assistant doesn't answer on IPv6, downloads and sync can stall or fail.

## Setting up each device

### The settings

Every device needs the same few settings. They are lines in `retroarch.cfg`, and
on some platforms they are also in the menus:

| `retroarch.cfg` line | Value | Menu |
|---|---|---|
| `core_updater_buildbot_assets_url` | `"http://<home-assistant-ip>:8090/assets/"` | **Main Menu → Online Updater → Updater Settings → Buildbot Assets URL** (also under **Settings → Core → Updater**) |
| `network_buildbot_auto_extract_archive` | `"false"` (see [Zip files](#zip-files-and-arcade-games)) | Same page: **Automatically Extract Downloaded Archive** |
| `rgui_browser_directory` | RetroArch's downloads folder (paths below) | **Settings → Directory → File Browser** |
| `cloud_sync_enable` | `"true"` | **Settings → Saving → Cloud Sync → Cloud Sync** |
| `cloud_sync_destructive` | `"false"` | Same page: **Destructive Cloud Sync** |
| `cloud_sync_driver` | `"webdav"` | Same page: **Cloud Sync Backend** |
| `webdav_url` | `"http://<home-assistant-ip>:8090/webdav/"` | Same page: **Cloud Sync URL** (only shown once the backend is WebDAV) |
| `webdav_username`, `webdav_password` | This app's **Cloud sync username** and **password** | Same page: **Username**, **Password** |

Set them once on each device. `retroarch.cfg` is never synced, and copying it
between devices isn't a good idea either: it is full of paths, drivers and
controller settings that only fit the device it came from.

### Editing retroarch.cfg safely

RetroArch rewrites `retroarch.cfg` from its in-memory settings when it quits,
while **Save Configuration on Quit** (`config_save_on_exit`) is on, which is the
default. That undoes any edit made to the file while RetroArch is running. So
either edit it while RetroArch isn't running, or:

1. In RetroArch: **Settings → Configuration → Save Configuration on Quit → Off**.
   The menu change is in memory only, which is what matters here.
2. Edit the file. You can set `config_save_on_exit = "true"` in the edit itself:
   the running RetroArch still has it off and won't overwrite the file, and from
   the next launch it is on again.
3. Force-quit RetroArch and start it again to load the file.

Keep a copy of the original file in case something goes wrong. Don't keep it in
RetroArch's `config` folder: that folder is synced, and the file holds your
WebDAV password in plain text.

### Apple TV (tvOS)

- **Menus:** every setting above is in the menus (the Updater settings are under
  **Online Updater**, not **Network**), but typing URLs and a password with the
  remote is tedious. Editing `retroarch.cfg` from a computer is quicker.
- **Files:** RetroArch runs a web server on port 80 while it's open; its address
  is shown on screen at launch. In a browser you can download, upload, rename and
  delete RetroArch's files. The uploader never replaces an existing file:
  rename or delete the old `config/retroarch.cfg` before uploading the new one.
- **Restart:** double-click the TV button and swipe RetroArch away, then open it
  again.
- **Paths:** RetroArch's files live under `~/Library/Caches/RetroArch`, so the
  downloads folder is `~/Library/Caches/RetroArch/downloads`. tvOS may purge
  that storage, including `retroarch.cfg`: keep a copy of your edited file, and
  let Cloud Sync hold your saves.

### iPhone and iPad (iOS, iPadOS)

- **Menus:** every setting above is in the menus, and easy to fill in with the
  on-screen keyboard.
- **Files:** the same web server as on tvOS, on port 80, while RetroArch is on
  screen and the device is unlocked. RetroArch's folder is also visible in the
  Files app under **On My iPhone/iPad → RetroArch**.
- **Restart:** swipe RetroArch away in the app switcher, then open it again.
- **Paths:** `~/Documents/RetroArch`, so the downloads folder is
  `~/Documents/RetroArch/downloads`.

On iOS the web server can't be turned off and has no password. It also runs an
unprotected WebDAV server on port 8080. Anyone on the same Wi-Fi can read and
change RetroArch's files while it is on screen, including `retroarch.cfg` with
your WebDAV password. iOS keeps them out of the rest of the device. On public
Wi-Fi, don't open RetroArch, or switch Wi-Fi off and play offline: sync catches
up at home.

### Android

- **Menus:** every setting above is in the menus. This is the easiest way.
- **Files:** there's no web server. Use a file manager on the device, or `adb`
  from a computer (USB debugging in Developer options):
  - `retroarch.cfg` is in the app's own storage, e.g.
    `/sdcard/Android/data/com.retroarch.aarch64/files/retroarch.cfg`. The
    package name varies between builds: `adb shell pm list packages | grep
    retroarch` shows yours.
  - Saves, states and downloads are in `/sdcard/RetroArch`, so the downloads
    folder is `/storage/emulated/0/RetroArch/downloads`.
  - Stop RetroArch before editing: `adb shell am force-stop com.retroarch.aarch64`.
- **Restart:** close RetroArch from the recent apps, or force-stop it as above.
- **Core settings:** turn off **Sync Configuration Files** on Android devices
  (`cloud_sync_sync_configs = "false"`). Each core keeps its options in a synced
  file, and some must differ between platforms. The N64 core, for example, can
  use its fast `dynamic_recompiler` on Android, but Apple's App Store builds can
  only run `cached_interpreter`. With config sync off, Android keeps its own core
  settings and the Apple devices keep theirs.

### Mac and PC

- **Menus:** every setting above is in the menus.
- **Files:** on macOS (the build from retroarch.com), `retroarch.cfg` is in
  `~/Library/Application Support/RetroArch/config`, and the downloads folder is
  `~/Library/Application Support/RetroArch/downloads`. Saves and states default
  to `~/Documents/RetroArch`. Quit RetroArch before editing the file.

## Downloading games

**Main Menu → Online Updater → Content Downloader** lists your systems. Pick one,
then a game. It lands in RetroArch's downloads directory, in a folder named after
the system. The list doesn't mark games you've already downloaded. Load games
with **Load Content**, or scan that folder into playlists with **Import Content →
Manual Scan**. A playlist also records which core runs each game.

### Cores and saves

Saves and save states are kept per core (in `saves/<core>/` and `states/<core>/`)
and named after the ROM file. To find your existing saves, load each game with
the same core and the same ROM file name as before. Once a game has been played,
**History** remembers its core.

- **In-game saves** (`.srm`) are a copy of the cartridge's battery memory, so
  cores for the same console can usually read each other's (bsnes and Snes9x;
  the Mupen64Plus-based N64 cores). Arcade saves aren't shared between FinalBurn
  Neo and MAME. A core only looks in its own folder, though, so another core's
  save is found only if you move it.
- **Save states** only load in the core that made them, and can break between
  versions of the same core. Devices running different core versions may not
  share states.

### System folders

RetroArch 1.22 (the current release, including the App Store build) saves every
download straight into the downloads folder, with no folder per system. To keep
systems apart, **Download into system folders** (on by default) lists each game
with its system folder in front (`snes/Super Metro Delay (USA).sfc`), so RetroArch
saves it to `downloads/snes/`. The prefix also shows in the Content Downloader's
list.

RetroArch releases after 1.22.2 are expected to create the system folder on their
own. Once all your devices run one, turn the option off, or games end up in
`downloads/snes/snes/`.

### Zip files and arcade games

By default RetroArch extracts every downloaded `.zip` beside the archive
(**Online Updater → Updater Settings → Automatically Extract Downloaded
Archive**). The zip itself is kept, so arcade games (MAME, FinalBurn Neo), which
must stay zipped, still load fine. The extraction only leaves loose ROM chips
next to them. If your library has no zipped console games that need unpacking,
turn that setting off (`network_buildbot_auto_extract_archive = "false"`) to keep
the downloads folder tidy.

## Cloud sync

RetroArch's **Cloud Sync** keeps saves, save states and core settings in step
between devices through a WebDAV server. Its iCloud backend only reaches Apple
devices; WebDAV works on all of them (tvOS, iOS, Android, PC).

### Turning it on

Set **Cloud sync username** and **Cloud sync password** in this app's options and
restart it. The WebDAV URL is `http://<home-assistant-ip>:8090/webdav/`, with the
trailing slash. Synced files are stored in this app's config folder, reachable as
`addon_configs/<...>_retroarch-content-server/cloud-sync` in the Samba app, and
included in this app's backups.

Then set the Cloud Sync lines from [The settings](#the-settings) on each device.
Start with the device that has the most up-to-date saves: its first sync uploads
them, and every other device then pulls them down.

Sync happens when RetroArch starts and when content is closed: use **Close
Content** before quitting RetroArch, or the last session's saves may not be
uploaded.

### What gets synced

Cloud Sync copies RetroArch's `saves`, `states` and `config` folders (`config`
holds per-core settings, remaps and overrides). It never syncs `retroarch.cfg`
or the history playlists. Everything else in `config` goes, junk included: only
files named exactly `.DS_Store` are skipped, so macOS's `._*` files are synced.

Saves and states are sorted by core (with the default sorting settings), so keep
ROM file names and sorting settings the same on every device.

### How a sync decides

Each device keeps a record of its last sync (`manifest.local` and
`manifest.server` in its downloads folder). For each file, RetroArch compares
the device, the server and that record:

- **Changed on one side only:** copied to the other side.
- **Deleted on one side:** with **Destructive Cloud Sync** off, the other side
  doesn't lose it outright: a device moves its copy into
  `downloads/cloud_backups/`, and the server keeps one under `deleted/`.
- **Different on both sides, and the record can't tell which is newer:** a
  conflict. Both copies are left alone, the sync ends "with conflicts", and the
  file stops syncing on that device in either direction. RetroArch doesn't
  remember conflicts, so every later sync reports it again until it's resolved.

To resolve a conflict, decide which copy wins:

- **The server's:** move the device's copy out of `saves`, `states` and `config`
  (keep it as a backup if you like) and sync again. The device downloads the
  server's copy.
- **The device's:** copy the device's file onto another device that syncs that
  file cleanly, replacing its copy there, and sync that device: it uploads the
  file as an ordinary change. Then resolve the conflicted device as above: it
  downloads the same file back. Don't replace the file in the server's
  `cloud-sync` folder directly: RetroArch goes by the server's `manifest.server`,
  not the files, so devices wouldn't notice the change.

The file names come from comparing the device's folders with the server's
`cloud-sync` folder; RetroArch itself doesn't name them on screen.

### Switching from iCloud

1. **Get ROMs out of `config`.** If the device kept ROMs in `config/roms` (to
   sync them over iCloud), delete them there, or Cloud Sync uploads them all.
   Delete `._*` files from `config` too.
2. **Let iCloud catch up.** Open RetroArch once, or close some content, so its
   iCloud sync passes the deletions on. Other devices on iCloud then move their
   copies of the ROMs into `downloads/cloud_backups/`, which can hold several
   gigabytes. Delete that folder once you've checked nothing in it is unique.
3. **Switch the backend.** Changing **Cloud Sync Backend** in the menu resets
   the sync record. When editing `retroarch.cfg` instead, delete or rename
   `downloads/manifest.local` and `downloads/manifest.server` as well.
4. **First device:** its first sync uploads what it has. Nothing is deleted.
5. **Each further device:** its first sync downloads what it lacks and uploads
   what only it has. If it last synced long ago, its older copies of the same
   saves become conflicts. Before switching, compare its `saves`, `states` and
   `config` with the server's `cloud-sync` folder, and move any older copies
   aside. A device whose files match the server syncs with nothing to transfer.

### Troubleshooting

- **"Cloud sync failed":** this app's log shows the request. `password
  mismatch` means a wrong password. On-screen keyboards often capitalize the
  first letter or add a trailing space.
- **Nothing reaches the server:** check the URL ends in `/webdav/`, and that the
  device resolves the hostname to Home Assistant's IPv4 address (see
  [Server address](#server-address)).
- **"Finished with conflicts":** see [How a sync decides](#how-a-sync-decides).

## Security

The content server has no login, and anyone who can reach the port can download
your library. Cloud sync has a password, but it travels unencrypted, like
everything on this port. Keep port 8090 on your home network: don't forward it
on your router. For access away from home, use a VPN such as the
[Tailscale app](https://github.com/hassio-addons/addon-tailscale). Tailscale also
has a tvOS app.

RetroArch itself stores the WebDAV password in plain text in `retroarch.cfg`, and
its Apple builds expose that file through an open web server (see
[iPhone and iPad](#iphone-and-ipad-ios-ipados)). Use a password you don't use
anywhere else.

## Options

| Option | Description |
|--------|-------------|
| Content folder | Folder holding one subfolder per system. Default `/media/roms`. |
| BIOS folder | Optional folder of BIOS files for the System Files Downloader. |
| Exclude | File name patterns (`*` and `?` wildcards, case-insensitive) left out of the lists. |
| Rescan interval | Seconds between full rescans. Changes are normally picked up within seconds anyway. |
| Download into system folders | Save each game in a folder named after its system. On by default; see [System folders](#system-folders). |
| Cloud sync username / password | Turn on WebDAV for RetroArch's Cloud Sync at `/webdav/`. See [Cloud sync](#cloud-sync). |
| Log requests | Log every request RetroArch makes, for troubleshooting. |

## Storage

| Path | Purpose |
|------|---------|
| `/data/www` | Generated index files, rebuilt on every start. |
| `/config/cloud-sync` | Cloud sync files (saves, states...). In the Samba app: `addon_configs/<...>_retroarch-content-server/cloud-sync`. Included in this app's backups. |

The library itself is mounted read-only. This app never changes your ROMs.
