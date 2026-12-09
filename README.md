<p align="center">
  <img src="design/app-icon/exports/AppIcon.iconset/icon_128x128@2x.png" width="128" alt="SmartDock icon">
</p>

<h1 align="center">SmartDock</h1>

SmartDock puts live, useful info right on your Mac's Dock icons: how much of your AI usage is left, how much space your cloud drive has, and how hard an app is working your CPU and memory. It's a tiny menu-bar app, and it only reads data. It never logs in for you or changes other apps.

<p align="center">
  <a href="docs/media/smartdock-demo.mp4"><img src="docs/media/smartdock-demo.gif" width="880" alt="SmartDock demo: hovering Dock icons shows AI usage left, a red low-quota warning, CPU and memory rings, and cloud drive storage"></a>
</p>

Real screen recordings:

| AI usage left | Low quota |
| --- | --- |
| <img src="docs/media/fill.gif" width="400" alt="Hovering Claude's Dock icon shows a glass fill with 72% left"> | <img src="docs/media/lowquota.gif" width="400" alt="ChatGPT's icon turns red at 15% left"> |
| **CPU & memory** | **Cloud drive storage** |
| <img src="docs/media/rings.gif" width="400" alt="Blue CPU and purple memory rings on CapCut's icon"> | <img src="docs/media/storage.gif" width="400" alt="A grey fill shows 36% storage on PikPak's icon"> |

Some apps need a free helper tool first (PikPak's official CLI for PikPak storage, Google's agy for Antigravity). The app's page in Settings walks you through it, step by step.

SmartDock is now a fun project. You're welcome to fork it, take it apart, or build extensions for your own favorite apps. Point your coding agent at the repo and it will find its way around. `docs/DESIGN.md` explains the ideas behind it.

Have fun, and share what you make! SmartDock is MIT licensed (see `LICENSE`).
