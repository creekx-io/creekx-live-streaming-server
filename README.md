<p align="center">
  <a href="https://creekx.io">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/creekx-logo-dark.svg">
      <img alt="creekX" src="assets/creekx-logo-light.svg" width="260">
    </picture>
  </a>
</p>

<h3 align="center">Live video on your own server.</h3>

<p align="center">
  OBS, browsers, encoders and IP cameras in. Real-time WebRTC, LL-HLS and HLS out.<br>
  Recording, restreaming and 24/7 channels. No per-viewer fees, and your video never leaves your server.
</p>

<p align="center">
  <a href="https://creekx.io">Website</a> ·
  <a href="https://creekx.io/docs/">Docs</a> ·
  <a href="https://creekx.io/docs/api/">API</a> ·
  <a href="https://creekx.io/pricing/">Pricing</a> ·
  <a href="https://github.com/creekx-io/creekx-live-streaming-server/discussions">Community</a>
</p>

<p align="center">
  <img alt="The creekX home screen: live streams, 24/7 channels and server health" src="assets/creekx-home.webp" width="900">
</p>

## Install in one line

On a fresh **Ubuntu 24.04** server (4 GB memory or more; 8 GB recommended).

**creekX Lite**, free forever:

```bash
curl -fsSL https://creekx.io/get-lite.sh | sudo bash
```

**creekX Pro**, with a 14-day trial of every feature:

```bash
curl -fsSL https://creekx.io/get.sh | sudo bash
```

It installs creekX with https, the database and everything it needs, then prints the address of
your admin console. Add your domain later with `sudo creekx domain`.
More options: [install guide](docs/install.md).

**Try it on your laptop** with Docker (Windows, macOS or Linux), creekX Lite in one container:

```bash
docker run -d --name creekx -p 8080:80 -p 1935:1935 -p 8189:8189/udp -p 8189:8189/tcp \
  -v creekx:/var/lib/creekx ghcr.io/creekx-io/creekx-lite
docker logs creekx     # the address and your first sign-in password
```

Open <http://localhost:8080>. Details and settings: [creekX in Docker](docs/docker.md).

## How it works

<p align="center">
  <img alt="Encoders, browsers and IP cameras send to one creekX server: a web server, the live server, creekX itself, FFmpeg and PostgreSQL. Viewers watch over WebRTC, LL-HLS or HLS; creekX restreams to platforms and serves your apps through its API, webhooks and SDKs." src="assets/architecture.svg" width="900">
</p>

## Your first stream in five minutes

1. Open the console and choose **New stream**.
2. Copy the stream's server address and key into OBS (**Settings, Stream, Custom**), or press
   **Go live** to stream from your browser instead.
3. Start streaming in OBS, then share the watch link or embed the player on your site.

Step by step with pictures: [first stream from OBS](docs/first-stream-obs.md).

## What it does

| | |
|---|---|
| **Send in** | RTMP (OBS, apps, encoders), SRT with encryption, WebRTC/WHIP from the browser, RTSP, and IP cameras found on your network by ONVIF |
| **Watch** | WebRTC in real time, LL-HLS at about a second, HLS on every device, several qualities for slow connections |
| **Record** | Every live into a video library, with replay and highlights |
| **Restream** | To YouTube, Facebook, Twitch and other platforms at once |
| **24/7 channels** | TV-style channels from your library on a schedule that refills itself |
| **Protect** | Expiring watch links, one-time publish tokens, approval by your own system, roles and an audit log |
| **Build** | REST API (OpenAPI 3.1), signed webhooks, SDKs for the web, TypeScript and Python |
| **Run** | One-line install and upgrade, backups, honest server health, works fully offline |

## Measured

From our own tests, published with their conditions on [creekx.io](https://creekx.io):

- **WebRTC delay 0.49 s median, 0.68 s worst** (FFmpeg sending like a tuned OBS, local network).
  LL-HLS measured 1.23 to 1.28 s median.
- **500 WebRTC viewers** of one 1080p stream all received video while creekX used 37% of a
  4 vCPU server. The viewers ran on the same machine, so this is not a public-internet guarantee.
- **49 incoming 1080p streams recorded at once** at 13% of the same server's CPU.

Your numbers depend on your server, network and settings.

## Why creekX

- **No per-viewer or per-minute fees.** Your bill does not grow with your audience.
- **Your server, your country, your data.** Nothing is sent to us. No telemetry.
- **Works offline.** Install, licence and upgrade without internet, for sites that must stay closed.
- **Plain screens.** Built for people who run events, not only for video engineers.

## Editions

| | creekX Lite | creekX Pro |
|---|---|---|
| Price | Free forever | USD 99 per server per month |
| Real-time WebRTC, LL-HLS, HLS, RTMP, SRT, browser go-live | Yes | Yes |
| Recording and replay, API, webhooks, web SDK, console | Yes | Yes |
| Watch pages | "Powered by creekX" | Your own branding |
| Several qualities, protected viewing, team and sign-on | | Yes |
| 24/7 channels, video library, captions, rooms | | Yes |
| IP cameras and camera AI | | Add-on |
| Support | Community (Discussions) | Email |

Upgrade a Lite server to Pro at any time by adding a licence; nothing is reinstalled.
See the full comparison on the [editions page](docs/editions.md) and [pricing](https://creekx.io/pricing/).

## For developers

```bash
npm install @creekx/sdk      # TypeScript and Node, on your server
npm install @creekx/web      # play and go live on a web page
pip install creekx           # Python 3.10 or newer
```

Put a real-time player on any page:

```html
<script type="module" src="creekx-web.js"></script>
<creekx-player server="https://live.example.com" stream="STREAM_ID" code="WATCH_CODE"></creekx-player>
```

Starter projects, each with its own repository:

- [React WebRTC player](https://github.com/creekx-io/example-react-webrtc-player): a component that plays a stream in real time
- [Create a stream from Python](https://github.com/creekx-io/example-python-create-stream): makes a stream and prints the OBS settings and watch link

Runnable examples are in [`examples/`](examples/): create a stream, issue a private viewing link
and receive signed webhooks. Full reference: [API docs](https://creekx.io/docs/api/).

## Get help

- Questions and ideas: [Discussions](https://github.com/creekx-io/creekx-live-streaming-server/discussions)
- Bugs: [open an issue](https://github.com/creekx-io/creekx-live-streaming-server/issues/new/choose)
- Security reports: see [SECURITY.md](SECURITY.md)
- Pro support: hello@creekx.io

## Licence

The docs and examples in this repository are under the [Apache License 2.0](LICENSE).
The creekX server itself is source-available under the Business Source License 1.1; its source is
not published in this repository. The SDKs are Apache 2.0.

Screenshots show footage from *Sintel* and *Tears of Steel* by the Blender Foundation, CC BY 3.0.
