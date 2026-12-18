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

## Library layout

Put one folder per system under the content folder (default `/media/roms`), with
the games inside:

```
/media/roms/
  genesis/
    Sonic The Hedgehog (USA, Europe).md
  snes/
    Super Metroid (Japan, USA) (En,Ja).sfc
  mame/
    dino.zip
  psx/
    Final Fantasy VII/          ← subfolders are fine (multi-disc games)
      FF7 (Disc 1).chd
      FF7 (Disc 2).chd
      FF7.m3u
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

### BIOS files

Set **BIOS folder** (e.g. `/media/roms-bios`) to serve your own BIOS files through
**Online Updater → System Files Downloader**. They download into RetroArch's
system directory. Leave it empty to get libretro's own list there instead.

## Pointing RetroArch at the server

In every case the setting is `core_updater_buildbot_assets_url`, and its value is
`http://<home-assistant-ip>:8090/assets/`, with plain `http` and the trailing
slash. RetroArch's downloader does not follow redirects, so use the address
exactly.

A hostname works in place of the IP address, and keeps working if the IP
changes. Prefer a name that resolves to Home Assistant's IPv4 address only, such
as a local DNS record. `homeassistant.local` also resolves to IPv6 addresses, so
when Home Assistant doesn't answer on IPv6, downloads can stall or fail.

Opening `http://<home-assistant-ip>:8090/` in a browser confirms that the server
is up.

### Apple TV (tvOS)

The tvOS build doesn't show this setting in its menus, so edit `retroarch.cfg`
through RetroArch's built-in web server. Its address is shown on screen while
RetroArch runs.

1. In RetroArch: **Settings → Configuration → Save Configuration on Quit → Off**.
   Otherwise RetroArch overwrites your edit on exit.
2. In a browser, open the web server address and download `config/retroarch.cfg`.
3. Edit these lines:
   ```
   core_updater_buildbot_assets_url = "http://<home-assistant-ip>:8090/assets/"
   rgui_browser_directory = "~/Library/Caches/RetroArch/downloads"
   ```
   The second line makes **Load Content** open in the downloads folder, where the
   Content Downloader puts games.
4. In the web page, rename the old `config/retroarch.cfg` (e.g. to
   `retroarch.cfg.bak`): the uploader doesn't replace existing files. Upload
   your edited file to `config/`. Then force-quit RetroArch (double-click the TV
   button and swipe it away) and start it again.
5. Keep a copy of your edited `retroarch.cfg`. A storage purge can reset it.

### iPhone, iPad, Android, PC

Edit the same line in `retroarch.cfg`. On Android and PC, **Settings → Network →
Updater → Buildbot Assets URL** may show the setting directly, depending on the
build.

## Downloading games

**Main Menu → Online Updater → Content Downloader** lists your systems. Pick one,
then a game. Downloaded games are marked `[#]` in the list and land in RetroArch's
downloads directory, in a folder named after the system. Load them with **Load Content**, or scan that folder into
playlists with **Import Content → Manual Scan**. A playlist also records which
core runs each game.

Saves and save states are kept per core and named after the ROM file. To find
your existing saves, load each game with the same core and the same ROM file
name as before.

### System folders

RetroArch 1.22 (the current release, including the App Store build) saves every
download straight into the downloads folder, with no folder per system. To keep
systems apart, **Download into system folders** (on by default) lists each game
with its system folder in front (`snes/Super Metroid (USA).sfc`), so RetroArch
saves it to `downloads/snes/`. The prefix also shows in the Content Downloader's
list.

RetroArch releases after 1.22.2 are expected to create the system folder on their
own. Once all your devices run one, turn the option off, or games end up in
`downloads/snes/snes/`.

### Zip files and arcade games

By default RetroArch extracts every downloaded `.zip` beside the archive
(**Settings → Network → Updater → Automatically Extract Downloaded Archive**). The
zip itself is kept, so arcade games (MAME, FinalBurn Neo), which must stay zipped,
still load fine. The extraction only leaves loose ROM chips next to them. If your
library has no zipped console games that need unpacking, turn that setting off
(`network_buildbot_auto_extract_archive = "false"` in `retroarch.cfg`) to keep
the downloads folder tidy.

## Cloud sync

RetroArch's **Cloud Sync** keeps saves, save states and per-game settings in step
between devices through a WebDAV server. Its iCloud backend only reaches Apple
devices; WebDAV works on all of them (tvOS, iOS, Android, PC).

### Turning it on

Set **Cloud sync username** and **Cloud sync password** in this app's options and
restart it. The WebDAV URL is `http://<home-assistant-ip>:8090/webdav/`, with the
trailing slash. Synced files are stored in this app's config folder, reachable as
`addon_configs/<...>_retroarch-content-server/cloud-sync` in the Samba app, and
included in this app's backups.

### On each device

**Settings → Saving → Cloud Sync**:

1. Turn on **Cloud Sync**, and leave **Destructive Cloud Sync** off. Then a file
   another device replaced or deleted is kept locally as a backup instead of lost.
2. **Cloud Sync Backend**: WebDAV.
3. **Cloud Sync URL**, **Username** and **Password**: as above.

Start with the device that has the most up-to-date saves. Its first sync uploads
them, and every other device then pulls them down. Switching a device from the
iCloud backend is safe: files the server doesn't have yet are uploaded, never
deleted. A file that differs between a device and the server, with neither copy
known to be newer, is reported as a conflict and left alone on both sides.

Sync happens when RetroArch starts and when content is closed: use **Close
Content** before quitting RetroArch, or the last session's saves may not be
uploaded.

### What gets synced

Saves and states are named after the ROM file and sorted by core (with the
default sorting settings), so keep ROM file names and sorting settings the same
on every device, and load each game with the same core. RetroArch never syncs
`retroarch.cfg` or its history playlists.

## Security

The content server has no login, and anyone who can reach the port can download
your library. Cloud sync has a password, but it travels unencrypted, like
everything on this port. Keep port 8090 on your home network: don't forward it on your router.
For access away from home, use a VPN such as the
[Tailscale app](https://github.com/hassio-addons/addon-tailscale). Tailscale also
has a tvOS app.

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
