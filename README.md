# Diego's Home Assistant Apps

A collection of Home Assistant apps (formerly known as add-ons), mostly centered on
music: a self-hosted [Soulseek](https://www.slsknet.org/) download stack —
[slskd](https://github.com/slskd/slskd) plus companions that connect it to Lidarr,
Spotify, Plex, Jellyfin, and Navidrome — a nightly build of Lidarr with plugin
support, and a small pool-occupancy tracker.

## Installation

[![Add repository to my Home Assistant](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fdgaus%2Fha-apps)

Or manually: **Settings → Apps → App Store → ⋮ → Repositories** (on older Home
Assistant versions: **Settings → Add-ons → Add-on Store**) and add

```
https://github.com/dgaus/ha-apps
```

Then install the apps you want from the store. See each app's Documentation tab
for details (configuration, port forwarding, storage layout, authentication).

## Apps

| App | Description |
|-----|-------------|
| [slskd](./slskd) | Client-server application for the Soulseek file sharing network |
| [Soularr](./soularr) | Connects Lidarr with Soulseek — downloads wanted albums via slskd |
| [SoulSync](./soulsync) | Spotify/Plex/Jellyfin music discovery — downloads via slskd and other sources |
| [Soulbeet](./soulbeet) | Soulseek → beets → Navidrome downloader, library manager and discovery engine |
| [Lidarr (nightly)](./lidarr-nightly) | Lidarr on the nightly branch with plugin support |
| [Swim Times](./swim-times) | Track pool occupancy and find the best times to swim |
| [Stremio Server](./stremio-server) | Stremio streaming server for media content |
| [RetroArch Content Server](./retroarch-content-server) | Serve your ROM library to RetroArch's Content Downloader on every device |

## Credits

slskd itself is developed by the [slskd project](https://github.com/slskd/slskd)
(AGPL-3.0), Soularr by [mrusse](https://github.com/mrusse/soularr) (GPL-3.0),
SoulSync by [Nezreka](https://github.com/Nezreka/SoulSync), Soulbeet by
[terry90](https://github.com/terry90/soulbeet), and Lidarr by the
[Lidarr team](https://lidarr.audio/) (packaged here via the
[linuxserver.io](https://docs.linuxserver.io/images/docker-lidarr/) nightly image);
this repository only packages the official Docker images as Home Assistant apps.
Swim Times and RetroArch Content Server are developed in this repository. The
icons are the respective projects' logos.
