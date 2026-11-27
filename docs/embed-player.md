# Put the player on your own site

1. **Allow your site on the server.** In `/etc/creekx/creekx.env`, set `CREEKX_LIVE_ORIGINS` to
   your site's exact address, for example `https://auctions.example.com` (several separated by
   commas; `*` is refused). Then run `sudo creekx restart`.
2. **Add the player** with the `@creekx/web` package (`npm install @creekx/web`):

```html
<script type="module" src="creekx-web.js"></script>
<creekx-player
  server="https://live.example.com"
  stream="STREAM_ID"
  code="CODE_FROM_THE_WATCH_LINK"
></creekx-player>
```

It plays in real time over WebRTC and moves to HLS by itself if a network will not carry WebRTC,
so a viewer always gets a picture. It starts muted, because browsers block sound until the
viewer acts.

3. **Follow what it is doing:**

```js
player.addEventListener('creekx-state', (event) => {
  const { state, mode, why } = event.detail; // state: waiting, connecting, playing, reconnecting, stopped
});
```

## Private viewing

For a paid event or one viewer, issue a short-lived play token **on your server** and give it to
the page as `code`. See [`examples/sdk-private-playback.mjs`](../examples/sdk-private-playback.mjs).
Never put an API key or a stream key in a web page.
