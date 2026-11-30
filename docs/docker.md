# creekX Lite in Docker

Try creekX on your own computer in one command: Windows, macOS or Linux with Docker.
The container holds everything: creekX Lite, its database, the web server, the live server and
FFmpeg. It is the same creekX Lite release that the one-line installer puts on a server.

```bash
docker run -d --name creekx --restart unless-stopped \
  -p 8080:80 -p 1935:1935 -p 8189:8189/udp -p 8189:8189/tcp \
  -v creekx:/var/lib/creekx \
  ghcr.io/creekx-io/creekx-lite
```

Then read the first sign-in password from the log:

```bash
docker logs creekx
```

```text
[creekx] creekX Lite 2026.11.27-c4005692 is running. Free forever.
[creekx] Open http://localhost:8080 and sign in as owner@creekx.local.
[creekx] First sign-in password (shown once; you will choose your own): ...
```

Open <http://localhost:8080>, sign in, and choose your own password. Then **New stream**: the
console shows the server address and key for OBS, or press **Go live** to stream from the browser.

## What the ports are

| Port | For |
|---|---|
| 8080 (inside: 80) | The console, watch pages, HLS and browser go-live (http) |
| 1935 | RTMP from OBS and encoders |
| 8189 UDP and TCP | WebRTC media: going live from a browser, and real-time viewers |

## Settings

Set any of these with `-e NAME=value` on the first `docker run`.

| Setting | Default | What it is |
|---|---|---|
| `CREEKX_URL` | `http://localhost:8080` | The address people open. Change it if you publish another port, or use the machine's address |
| `CREEKX_HOST` | from `CREEKX_URL` | The name or address encoders send to (shown in the console's OBS settings) |
| `CREEKX_WEBRTC_HOSTS` | `127.0.0.1` | Addresses browsers reach this machine at for WebRTC media. On another machine of your network: its IP address |
| `CREEKX_OWNER_EMAIL` | `owner@creekx.local` | The owner's sign-in |
| `CREEKX_OWNER_PASSWORD` | made up and shown once | The owner's password (12 characters or more, no common words) |

For other people on your network, start it with your machine's address, for example:

```bash
docker run -d --name creekx --restart unless-stopped \
  -p 8080:80 -p 1935:1935 -p 8189:8189/udp -p 8189:8189/tcp \
  -e CREEKX_URL=http://192.168.1.20:8080 -e CREEKX_WEBRTC_HOSTS=192.168.1.20 \
  -v creekx:/var/lib/creekx \
  ghcr.io/creekx-io/creekx-lite
```

## Your data

Everything creekX keeps (the database, recordings, settings and secrets) is in the `creekx`
volume. `docker stop`, `docker start` and a newer image keep it. `docker volume rm creekx`
deletes it for good.

## When to use the installer instead

The container is for trying creekX and for small, private setups. For a server people reach over
the internet, use the [one-line installer](install.md): it adds https with a real certificate,
a relay (TURN) for viewers behind strict networks, backups, and `sudo creekx` commands for
upgrades and settings. A browser lets you go live with your camera only over https, or on
`localhost`.

## Upgrade to Pro

Add a Pro licence file in the console (**Add licence file**) and every Pro feature turns on;
nothing is reinstalled, and the volume keeps it. See [editions](editions.md).
