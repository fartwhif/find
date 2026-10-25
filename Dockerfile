# SearXNG with a WireGuard tunnel to the VPS reverse proxy (single-container
# pattern, cf. the listen project).
#
# The official searxng image is Void Linux with the package manager stripped,
# so wireguard-tools + iproute2 are pulled from the sibling builder image
# (same Void base) and the resulting binaries + non-glibc shared libs are
# copied over.


# bash: Void's wg-quick is a self-contained bash script and the runtime image
# ships no shell other than sh.
FROM docker.io/searxng/base:searxng-builder AS wireguard

RUN set -eux; \
    xbps-install -Syu wireguard-tools iproute2 bash; \
    mkdir -p /wg/usr/bin /wg/usr/lib; \
    install -m0755 /usr/bin/wg /usr/bin/wg-quick /usr/bin/ip /usr/bin/bash /wg/usr/bin/; \
    for lib in $(readelf -d /usr/bin/wg /usr/bin/ip /usr/bin/bash \
        | awk '/NEEDED/ {print $NF}' | tr -d '[]' | sort -u \
        | grep -v -e '^libc\.so' -e '^libm\.so' -e '^libdl\.so' -e '^librt\.so' -e '^libpthread\.so'); do \
        install -m0644 "/usr/lib/$lib" /wg/usr/lib/; \
    done

FROM docker.io/searxng/searxng:latest
COPY --from=wireguard /wg/usr/bin/ /usr/bin/
COPY --from=wireguard /wg/usr/lib/ /usr/lib/

RUN mkdir -p /etc/wireguard
COPY wireguard/wg0.conf.template /etc/wireguard/wg0.conf.template

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Runs as root (official image default): wg-quick up needs root, then the
# official entrypoint drops into granian and chowns the mounted volumes.
ENTRYPOINT ["/entrypoint.sh"]
