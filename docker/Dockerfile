# creekX Lite in one container: the server, its database (PostgreSQL), the web server (Caddy),
# the live server and FFmpeg. For trying creekX on a laptop or a single machine.
#
#   docker run -d --name creekx -p 8080:80 -p 1935:1935 -p 8189:8189/udp -p 8189:8189/tcp \
#     -v creekx:/var/lib/creekx ghcr.io/creekx-io/creekx-lite
#
# Everything downloaded here is checked against a SHA-256 pinned in the release itself.
# For a production server, the one-line installer is still the recommended way (docs/install.md).

FROM ubuntu:24.04

# The creekX Lite release, pinned: the same file https://creekx.io/get-lite.sh installs.
ARG CREEKX_LITE_VERSION=2026.11.27-c4005692
ARG CREEKX_LITE_URL=https://creekx.io/download/lite/creekx-lite-linux-x64.tar.gz
ARG CREEKX_LITE_SHA256=82e137414c6bb9506b313777ce4cb01d07962c52492c31626eb24371aa3de914

# Another official Ubuntu mirror, when the default one is slow or unreachable from where you
# build, e.g. --build-arg UBUNTU_MIRROR=http://azure.archive.ubuntu.com/ubuntu
ARG UBUNTU_MIRROR=

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8

RUN if [ -n "$UBUNTU_MIRROR" ]; then \
      sed -i "s#http://archive.ubuntu.com/ubuntu#$UBUNTU_MIRROR#; s#http://security.ubuntu.com/ubuntu#$UBUNTU_MIRROR#" \
        /etc/apt/sources.list.d/ubuntu.sources; \
    fi \
 && apt-get -o Acquire::Retries=3 update -qq \
 && apt-get -o Acquire::Retries=3 install -y -qq --no-install-recommends \
      postgresql caddy socat curl ca-certificates xz-utils tar fonts-dejavu-core \
 && rm -rf /var/lib/apt/lists/* \
 && rm -rf /etc/postgresql/*/main /var/lib/postgresql/*/main

SHELL ["/bin/bash", "-euo", "pipefail", "-c"]

RUN mkdir -p /opt/creekx /tmp/creekx \
 && cd /tmp/creekx \
 && curl -fsSL --retry 3 -o lite.tar.gz "$CREEKX_LITE_URL" \
 && echo "$CREEKX_LITE_SHA256  lite.tar.gz" | sha256sum -c --status \
 && tar -xzf lite.tar.gz \
 && release="$(find . -mindepth 1 -maxdepth 1 -type d | head -1)" \
 && cp -r "$release" /opt/creekx/installer \
 && . /opt/creekx/installer/versions.env \
 # Node.js
 && curl -fsSL --retry 3 -o node.tar.xz "https://nodejs.org/dist/v$NODE_VERSION/node-v$NODE_VERSION-linux-x64.tar.xz" \
 && echo "$NODE_SHA256  node.tar.xz" | sha256sum -c --status \
 && mkdir -p /opt/creekx/node && tar -xJf node.tar.xz -C /opt/creekx/node --strip-components=1 \
 # The live server
 && curl -fsSL --retry 3 -o live.tar.gz "https://github.com/bluenviron/mediamtx/releases/download/v$MEDIAMTX_VERSION/mediamtx_v${MEDIAMTX_VERSION}_linux_amd64.tar.gz" \
 && echo "$MEDIAMTX_SHA256  live.tar.gz" | sha256sum -c --status \
 && mkdir -p /opt/creekx/mediamtx && tar -xzf live.tar.gz -C /opt/creekx/mediamtx mediamtx LICENSE \
 # FFmpeg 8.1 (a static build)
 && curl -fsSL --retry 3 -o ffmpeg.tar.xz "$FFMPEG_URL" \
 && echo "$FFMPEG_SHA256  ffmpeg.tar.xz" | sha256sum -c --status \
 && mkdir -p /opt/creekx/ffmpeg \
 && tar -xJf ffmpeg.tar.xz -C /opt/creekx/ffmpeg --strip-components=1 --wildcards '*/bin/ffmpeg' '*/bin/ffprobe' '*/LICENSE.txt' \
 # This version's files
 && version="$(cat /opt/creekx/installer/VERSION)" \
 && mkdir -p "/opt/creekx/releases/$version" \
 && cd /opt/creekx/installer \
 && cp -r app migrations web api-docs VERSION README.txt THIRD_PARTY.md "/opt/creekx/releases/$version/" \
 && ln -sfn "releases/$version" /opt/creekx/current \
 && useradd --system --home-dir /var/lib/creekx --no-create-home --shell /usr/sbin/nologin creekx \
 && rm -rf /tmp/creekx \
 && /opt/creekx/node/bin/node --version \
 && /opt/creekx/ffmpeg/bin/ffmpeg -nostdin -hide_banner -version | head -1

COPY entrypoint.sh /usr/local/bin/creekx-container
RUN chmod 0755 /usr/local/bin/creekx-container

ENV PATH=/opt/creekx/ffmpeg/bin:/opt/creekx/node/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# The console and watch pages (http), RTMP from OBS, WebRTC media (browser go-live and viewers).
EXPOSE 80 1935 8189/udp 8189/tcp
VOLUME /var/lib/creekx
STOPSIGNAL SIGTERM
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD curl -fsS http://127.0.0.1:8080/healthz >/dev/null || exit 1

ENTRYPOINT ["/usr/local/bin/creekx-container"]
