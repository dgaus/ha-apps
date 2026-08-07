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

## HTTPS

Some clients need the server over HTTPS — notably the web app at
[app.strem.io](https://app.strem.io), which is itself served over HTTPS and cannot
talk to a plain-HTTP server. Stremio's built-in mechanism (fetching a certificate
from Stremio's API) tends to fail inside the container with
`HTTPS: Request error Could not get a valid HTTPS certificate`, so this app
supports supplying your own certificate instead:

1. Put a certificate and key in Home Assistant's `/ssl` folder — the
   [Let's Encrypt](https://github.com/home-assistant/addons/tree/master/letsencrypt)
   or [Duck DNS](https://github.com/home-assistant/addons/tree/master/duckdns) apps
   do this for you (default file names `fullchain.pem` / `privkey.pem`).
2. Set the **HTTPS domain** option to the domain the certificate covers; adjust the
   certificate/key file options if your file names differ.
3. Map host port **12470** in the app's Network section and restart the app.
4. Make sure the domain resolves to your Home Assistant machine (a public DNS
   record or a local DNS override), then point your Stremio apps at
   `https://your.domain:12470`.

The certificate is loaded when the app starts, so restart the app after each
certificate renewal (Let's Encrypt renews roughly every two months).

## Storage

| Path | Purpose |
|------|---------|
| `/data/stremio` | Server settings, certificates and stream cache. Survives updates and rebuilds. |

The stream cache can grow to several gigabytes. Its size limit (default 2 GB) is
configured per-server from the Stremio app's streaming settings.
