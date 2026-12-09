# README video

The animated demo at the top of the main README, made with [Remotion](https://www.remotion.dev).
App icons here are simple stand-ins, not the real logos.

```sh
npm install
npm run preview   # edit live in the browser
npm run render    # writes out/smartdock-demo.mp4
```

Make the README GIF from the MP4:

```sh
ffmpeg -i out/smartdock-demo.mp4 -vf "fps=15,scale=880:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=160[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" ../../docs/media/smartdock-demo.gif
```
