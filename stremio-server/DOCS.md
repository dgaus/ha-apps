# Stremio Server Home Assistant App

Runs [Stremio's streaming server](https://github.com/Stremio/server-docker) on your
Home Assistant machine. Stremio apps on other devices (TV, phone, laptop) can offload
streaming and transcoding to it, so torrents are fetched and cached centrally instead
of on each device.

## Setup

1. Start the app. Verify it's running by opening `http://<home-assistant-ip>:11470`
   in a browser.
2. In the Stremio app on each device, open **Settings → Streaming** and set the
   **Streaming server URL** to `http://<home-assistant-ip>:11470`.

## HTTPS (Stremio web app)

The web app at [app.strem.io](https://app.strem.io) is served over HTTPS and cannot
connect to a plain-HTTP server. If you use it, map host port **12470** in the app's
Network section — the server serves HTTPS there with an automatically generated
certificate.

## Storage

| Path | Purpose |
|------|---------|
| `/data/stremio` | Server settings, certificates and stream cache. Survives updates and rebuilds. |

The stream cache can grow to several gigabytes. Its size limit (default 2 GB) is
configured per-server from the Stremio app's streaming settings.
