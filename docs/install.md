# Install creekX

## What you need

- A server with **Ubuntu 24.04 LTS**, 4 GB memory or more (8 GB recommended).
- Optional but recommended: a domain name pointed at the server (an "A" record). It gives you
  https, going live from a browser and the WebRTC relay for viewers on strict networks.

## Install

```bash
curl -fsSL https://creekx.io/get.sh | sudo bash
```

The installer asks for the owner's password, then prints the address to open. Your 14-day trial
with every Pro feature starts when it finishes.

Add or change your domain at any time:

```bash
sudo creekx domain live.example.com
```

## Open these ports

Open them in your cloud provider's firewall too, if it has one.

| Port | Protocol | For |
|---|---|---|
| 80, 443 | tcp | The app and the watch pages |
| 1935 | tcp | OBS and streaming apps (RTMP) |
| 8890 | udp | SRT apps and encoders |
| 8189 | udp and tcp | Going live from a browser, watching in real time |
| 1936, 8322 | tcp | With a domain: OBS encrypted (RTMPS), cameras encrypted (RTSPS) |
| 3478, 5349 | udp/tcp | With a domain: the WebRTC relay for office and mobile networks |
| 49160-49359 | udp | The WebRTC relay's media ports |

## Look after it

| Command | What it does |
|---|---|
| `sudo creekx status` | Is it running, which version, the licence and the trial |
| `sudo creekx logs` | What it has been saying |
| `sudo creekx backup` | Database, settings and licence, to copy off the server |
| `sudo creekx backup-offsite` | Nightly encrypted backups to your own S3-compatible bucket |
| `sudo creekx licence FILE` | Add the licence file you were sent |
| `sudo creekx upgrade FILE` | Install a newer release; it goes back by itself if it fails |

Full guide: [creekx.io/docs](https://creekx.io/docs/).
