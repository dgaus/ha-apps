#!/bin/bash
# If the user configured an HTTPS domain, build the httpsCert.json that
# stremio's server.js serves on port 12470 from their certificate in
# Home Assistant's /ssl folder, then hand off to the upstream entrypoint.
set -euo pipefail

OPTIONS=/data/options.json

opt() {
    node -p "require('$OPTIONS')['$1'] || ''"
}

mkdir -p "$APP_PATH"

DOMAIN="$(opt domain)"
if [ -n "$DOMAIN" ]; then
    CERT="/ssl/$(opt certfile)"
    KEY="/ssl/$(opt keyfile)"
    if [ -f "$CERT" ] && [ -f "$KEY" ]; then
        # server.js validates only the dates before serving the key/cert pair.
        NOT_BEFORE="$(openssl x509 -in "$CERT" -noout -startdate | cut -d= -f2-)"
        NOT_AFTER="$(openssl x509 -in "$CERT" -noout -enddate | cut -d= -f2-)"
        export DOMAIN CERT KEY NOT_BEFORE NOT_AFTER
        node -e '
            const fs = require("fs");
            fs.writeFileSync(process.env.APP_PATH + "/httpsCert.json", JSON.stringify({
                domain: process.env.DOMAIN,
                key: fs.readFileSync(process.env.KEY, "utf8"),
                cert: fs.readFileSync(process.env.CERT, "utf8"),
                notBefore: new Date(process.env.NOT_BEFORE).toISOString(),
                notAfter: new Date(process.env.NOT_AFTER).toISOString(),
            }));
        '
        echo "HTTPS: serving certificate for ${DOMAIN} (expires ${NOT_AFTER})"
    else
        echo "HTTPS: certfile/keyfile not found under /ssl — skipping certificate setup" >&2
    fi
else
    # Don't serve a stale certificate from a previous configuration.
    rm -f "$APP_PATH/httpsCert.json"
fi

cd /stremio
exec node server.js
