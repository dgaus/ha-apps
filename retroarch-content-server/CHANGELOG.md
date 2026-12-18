## 1.2.0

- WebDAV server for RetroArch's Cloud Sync at `/webdav/` on the same port, so
  saves and states sync across Apple TV, iPhone, iPad, Android and PC. Off until
  the new **Cloud sync username** and **Cloud sync password** options are set.
- Synced files are stored in the app's config folder
  (`addon_configs/<...>_retroarch-content-server/cloud-sync`) and included in its
  backups.
- Stop cleanly when Home Assistant stops the app (Supervisor warned that it
  "did not handle SIGTERM").

## 1.1.0

- New **Download into system folders** option, on by default: RetroArch 1.22
  saves every download into one folder, so games are now listed as
  `<system>/<file>` to make it save them under `downloads/<system>/`. Turn it off
  once your devices run a RetroArch release that creates these folders itself.

## 1.0.0

- Initial release: serves a ROM library (one folder per system, any system
  RetroArch supports) to RetroArch's Content Downloader on port 8090
- Index files are regenerated automatically when the library changes, with a
  periodic rescan as fallback for network shares
- Optional BIOS folder for the System Files Downloader; without one, libretro's
  own system files are offered
- libretro's frontend assets are proxied, so the Online Updater keeps working
