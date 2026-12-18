FROM alpine:3.21

ARG BUILD_ARCH
ARG BUILD_VERSION
LABEL \
    io.hass.version="${BUILD_VERSION}" \
    io.hass.type="addon" \
    io.hass.arch="${BUILD_ARCH}"

RUN apk add --no-cache bash jq nginx inotify-tools openssl tini

COPY run.sh indexer.sh /
RUN chmod a+x /run.sh /indexer.sh

EXPOSE 8090

ENTRYPOINT ["/sbin/tini", "--", "/run.sh"]
