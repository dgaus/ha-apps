## 4.21.0.1

- Serve HTTPS (port 12470) with a user-supplied certificate from Home Assistant's
  `/ssl` folder — new `domain`, `certfile` and `keyfile` options. Fixes
  `Could not get a valid HTTPS certificate` from Stremio's built-in mechanism.

## 4.21.0

- Initial release, wrapping `stremio/server:v4.21.0` (the add-on version tracks upstream)
- Server settings and certificates persist across updates (`APP_PATH=/data/stremio`)
- HTTP API on port 11470; HTTPS (12470) available as an optional mapping
