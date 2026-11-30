#!/usr/bin/env bash
# Starts creekX Lite in a container: the database, the web server and the creekX server.
# The first start sets everything up in /var/lib/creekx (keep it on a volume); later starts
# only upgrade the database if the image is newer. Stops all three cleanly on `docker stop`.
#
# Settings (all optional):
#   CREEKX_URL              the address people open, default http://localhost:8080
#   CREEKX_HOST             the host name or address encoders send to, default: from CREEKX_URL
#   CREEKX_WEBRTC_HOSTS     addresses browsers reach this machine at for WebRTC media,
#                           default 127.0.0.1 (this computer); a server: its own IP address
#   CREEKX_OWNER_EMAIL      the owner's sign-in, default owner@creekx.local
#   CREEKX_OWNER_PASSWORD   the owner's password (12+ characters); if empty, one is made up,
#                           printed once in the log, and must be changed at first sign-in
set -euo pipefail

DATA=/var/lib/creekx
PGDATA="$DATA/postgres"
ENV_FILE="$DATA/creekx.env"
RELEASE=/opt/creekx/current
PGBIN="$(ls -d /usr/lib/postgresql/*/bin | sort -V | tail -1)"
say() { printf '[creekx] %s\n' "$*"; }
fail() { say "ERROR: $*" >&2; exit 1; }
random() { head -c "$1" /dev/urandom | base64 | tr -d '\n=/+'; }

# The release names its own programs and database role; read them from it rather than hard-code.
SERVICE_FILE="$(grep -l '^ExecStart=/opt/creekx/launch ' /opt/creekx/installer/*.service | head -1)"
MAIN="$(sed -n 's#^ExecStart=/opt/creekx/launch ##p' "$SERVICE_FILE" | head -1)"
ADMIN="$(ls "$RELEASE"/app/*-admin.mjs | head -1)"
APP_ROLE="$(grep -ohE 'CREATE ROLE [a-z_]+ NOLOGIN' "$RELEASE"/migrations/0001_*.sql | awk '{print $3}' | head -1)"
[ -n "$MAIN" ] && [ -f "$MAIN" ] && [ -f "$ADMIN" ] && [ -n "$APP_ROLE" ] ||
  fail "This image is incomplete. Pull it again."

URL="${CREEKX_URL:-http://localhost:8080}"
URL="${URL%/}"
HOST="${CREEKX_HOST:-$(printf '%s' "$URL" | sed -E 's#^[a-z]+://##; s#[:/].*$##')}"

mkdir -p "$DATA"/{library,live,previews,video,playout} /run/postgresql
chown postgres:postgres /run/postgresql
chown creekx:creekx "$DATA" "$DATA"/{library,live,previews,video,playout}
chmod 711 "$DATA"   # the database user passes through to its own folder; nobody lists it

# --- the database -----------------------------------------------------------------------------
FIRST=0
if [ ! -s "$PGDATA/PG_VERSION" ]; then
  FIRST=1
  say "First start: setting up the database."
  mkdir -p "$PGDATA"
  chown postgres:postgres "$PGDATA"
  chmod 700 "$PGDATA"
  runuser -u postgres -- "$PGBIN/initdb" -D "$PGDATA" -U postgres -E UTF8 \
    --auth-local=peer --auth-host=scram-sha-256 >/dev/null
fi
runuser -u postgres -- "$PGBIN/pg_ctl" -D "$PGDATA" -l "$PGDATA/server.log" -w -t 60 \
  -o "-c listen_addresses=127.0.0.1 -c unix_socket_directories=/run/postgresql" start >/dev/null ||
  fail "The database did not start. See $PGDATA/server.log"

if [ ! -f "$ENV_FILE" ]; then
  DB_PASSWORD="$(random 24)"
  runuser -u postgres -- psql -q -v ON_ERROR_STOP=1 -v pw="$DB_PASSWORD" -v app="$APP_ROLE" <<'SQL'
SELECT 'CREATE ROLE creekx LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE'
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'creekx') \gexec
ALTER ROLE creekx PASSWORD :'pw';
SELECT format('CREATE ROLE %I NOLOGIN', :'app')
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'app') \gexec
SELECT format('GRANT %I TO creekx', :'app') \gexec
SELECT 'CREATE DATABASE creekx OWNER creekx'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'creekx') \gexec
SQL

  # --- the configuration, kept on the volume ---------------------------------------------------
  umask 027
  cat >"$ENV_FILE.new" <<EOF
# creekX Lite's configuration, written at the container's first start on $(date -u +%Y-%m-%d).
# It holds secrets. Kept on the volume, so a new image keeps them.
NODE_ENV=production
CREEKX_EDITION=lite
CREEKX_ROLES=all
CREEKX_INSTALLATION_ID=$(cat /proc/sys/kernel/random/uuid)
CREEKX_NODE_ID=container
CREEKX_STORE=postgres
DATABASE_URL=postgres://creekx:$DB_PASSWORD@127.0.0.1:5432/creekx
SECRETS_MASTER_KEY=$(head -c 32 /dev/urandom | base64)
API_HOST=127.0.0.1
API_PORT=8080
CREEKX_SIGNUP=off
CREEKX_INSECURE_COOKIES=true
CREEKX_LIBRARY_DIR=$DATA/library
CREEKX_PREVIEW_DIR=$DATA/previews
CREEKX_VIDEO_DIR=$DATA/video
CREEKX_PLAYOUT_DIR=$DATA/playout
CREEKX_LICENCE_FILE=$DATA/licence.txt
CREEKX_LIVE=on
CREEKX_LIVE_DIR=$DATA/live
CREEKX_LIVE_RTMP_PORT=1935
CREEKX_LIVE_SRT_PORT=8890
CREEKX_LIVE_WEBRTC_PORT=8889
CREEKX_LIVE_WEBRTC_UDP_PORT=8189
CREEKX_LIVE_WEBRTC_TCP_PORT=8189
CREEKX_LIVE_RTSP_PORT=8554
CREEKX_LIVE_UDP_PORTS=9100-9199
CREEKX_LIVE_API_PORT=9997
CREEKX_LIVE_HLS_PORT=8888
CREEKX_LIVE_HTTP_HOST=127.0.0.1
CREEKX_METRICS_TOKEN=$(random 24)
EOF
  chown root:creekx "$ENV_FILE.new"
  chmod 640 "$ENV_FILE.new"
  mv "$ENV_FILE.new" "$ENV_FILE"
  umask 022
fi

# The addresses can change between runs (docker run -e ...): set them on every start.
RUNTIME_ENV="$DATA/address.env"
cat >"$RUNTIME_ENV" <<EOF
CREEKX_APP_URL=$URL
CREEKX_LIVE_HOST=$HOST
CREEKX_LIVE_WEBRTC_URL=$URL
CREEKX_LIVE_HLS_URL=$URL/hls
CREEKX_LIVE_ORIGINS=$URL
CREEKX_LIVE_WEBRTC_HOSTS=${CREEKX_WEBRTC_HOSTS:-127.0.0.1}
CREEKX_API_DOCS_DIR=$RELEASE/api-docs
CREEKX_LIVE_BINARY=/opt/creekx/mediamtx/mediamtx
EOF
chown root:creekx "$RUNTIME_ENV"
chmod 640 "$RUNTIME_ENV"

as_creekx() {
  # Runs a release program as the creekx user, with the settings.
  runuser -u creekx -- env -i PATH="$PATH" HOME="$DATA" bash -c '
    set -a; . "$0"; . "$1"; set +a
    shift; exec /opt/creekx/node/bin/node "$@"' "$ENV_FILE" "$RUNTIME_ENV" "$@"
}

say "Upgrading the database if needed."
as_creekx "$ADMIN" migrate >/dev/null

OWNER_MADE="$DATA/.owner-created"
if [ ! -f "$OWNER_MADE" ]; then
  EMAIL="${CREEKX_OWNER_EMAIL:-owner@creekx.local}"
  FLAGS=(--edition lite)
  PASSWORD="${CREEKX_OWNER_PASSWORD:-}"
  if [ -z "$PASSWORD" ]; then
    PASSWORD="$(random 18)"
    FLAGS+=(--must-change --name Owner)
    SHOW_PASSWORD=1
  fi
  if ! printf '%s' "$PASSWORD" | as_creekx "$ADMIN" owner --email "$EMAIL" --password-stdin "${FLAGS[@]}" >/dev/null; then
    runuser -u postgres -- "$PGBIN/pg_ctl" -D "$PGDATA" -m fast -w stop >/dev/null 2>&1 || true
    fail "The owner could not be created (the reason is above). Set CREEKX_OWNER_PASSWORD to another one and start again."
  fi
  touch "$OWNER_MADE"
fi

# --- the web server -------------------------------------------------------------------------------
cat >/etc/caddy/Caddyfile <<EOF
{
	admin off
	auto_https off
}
:80 {
	encode zstd gzip
	header -Server
	handle /v1/* {
		reverse_proxy 127.0.0.1:8080
	}
	handle /openapi.json {
		reverse_proxy 127.0.0.1:8080
	}
	@whip path_regexp ^/live/[^/]+/browser/whip(/.*)?$
	handle @whip {
		reverse_proxy 127.0.0.1:8889
	}
	@whep path_regexp ^/(live|channel)/[^/]+/(browser|webrtc)/whep(/.*)?$
	handle @whep {
		reverse_proxy 127.0.0.1:8889
	}
	handle_path /hls/* {
		reverse_proxy 127.0.0.1:8888 {
			header_down Location "^/" "/hls/"
			header_down Cache-Control "private, no-store"
			header_down Set-Cookie "; Secure; SameSite=None; Partitioned" "; SameSite=Lax"
		}
	}
	handle /watch/* {
		root * $RELEASE/web
		rewrite * /index.html
		file_server
		header {
			X-Content-Type-Options nosniff
			Referrer-Policy no-referrer
			Content-Security-Policy "frame-ancestors *"
		}
	}
	handle {
		root * $RELEASE/web
		try_files {path} /index.html
		file_server
		header {
			X-Content-Type-Options nosniff
			X-Frame-Options DENY
			Referrer-Policy no-referrer
			Permissions-Policy "camera=(self), microphone=(self), display-capture=(self), geolocation=(), payment=(), usb=()"
		}
	}
}
EOF

# --- run, and stop everything together -------------------------------------------------------------
PIDS=()
stop() {
  trap - TERM INT
  say "Stopping."
  for pid in "${PIDS[@]}"; do kill -TERM "$pid" 2>/dev/null || true; done
  for pid in "${PIDS[@]}"; do wait "$pid" 2>/dev/null || true; done
  runuser -u postgres -- "$PGBIN/pg_ctl" -D "$PGDATA" -m fast -w stop >/dev/null 2>&1 || true
}
trap 'stop; exit 0' TERM INT

caddy run --config /etc/caddy/Caddyfile --adapter caddyfile >"$DATA/caddy.log" 2>&1 &
PIDS+=($!)
as_creekx "$MAIN" &
PIDS+=($!)
# Told "localhost", the live server listens on this container's loopback only, where Docker's
# published ports cannot reach. Carry RTMP from the container's own address to it.
if [ "$HOST" = localhost ] || [ "$HOST" = 127.0.0.1 ]; then
  for ip in $(hostname -i); do
    case "$ip" in 127.*|::1|*:*) continue ;; esac
    socat "TCP-LISTEN:1935,bind=$ip,fork,reuseaddr" TCP:127.0.0.1:1935 &
    PIDS+=($!)
  done
fi

for _ in $(seq 1 90); do
  curl -fsS http://127.0.0.1:8080/healthz >/dev/null 2>&1 && break
  sleep 1
done
say "creekX Lite $(cat "$RELEASE/VERSION") is running. Free forever."
say "Open $URL and sign in as ${EMAIL:-the owner}."
if [ "${SHOW_PASSWORD:-0}" = 1 ]; then
  say "First sign-in password (shown once; you will choose your own): $PASSWORD"
fi
say "Then New stream: the console shows the OBS server address and key, or press Go live in the browser."
unset PASSWORD

# If any part stops, stop the rest: Docker's restart policy then starts it all again.
set +e
wait -n "${PIDS[@]}"
code=$?
say "A part of creekX stopped (exit $code)."
stop
exit "$code"
