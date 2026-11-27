# Your first stream from OBS

1. **Open the console** at the address the installer printed and sign in.
2. **Check it works without OBS:** the console has a test picture. Start it and open the watch
   link: you should see moving video within a few seconds.
3. **Create a stream:** go to **Streams**, choose **New stream** and give it a name.
4. **Connect OBS:** in OBS open **Settings, Stream**, choose **Custom**, and paste the server
   address and stream key from the stream's page. Keep the key private: anyone with it can
   send video as you.
5. **Recommended OBS output:** H.264, keyframe interval 1 or 2 seconds, and a bitrate your upload
   can carry comfortably (for 1080p, about 4 to 6 Mbit/s).
6. **Start streaming** in OBS. The stream shows **Live** in the console within a few seconds.
7. **Share it:** turn on the watch link and send it, or embed the player on your own site
   ([embed the player](embed-player.md)).

Prefer no software at all? Press **Go live** in the console to stream from your browser's camera
or screen (needs a domain with https).

More: [go live from OBS](https://creekx.io/docs/go-live-obs),
[encoders](https://creekx.io/docs/go-live-encoders),
[browser](https://creekx.io/docs/go-live-browser).
