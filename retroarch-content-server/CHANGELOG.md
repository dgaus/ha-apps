## 1.0.0

- Initial release: serves a ROM library (one folder per system, any system
  RetroArch supports) to RetroArch's Content Downloader on port 8090
- Index files are regenerated automatically when the library changes, with a
  periodic rescan as fallback for network shares
- Optional BIOS folder for the System Files Downloader; without one, libretro's
  own system files are offered
- libretro's frontend assets are proxied, so the Online Updater keeps working
