# ShinyDock

Small info chips on your real macOS Dock icons: AI usage limits, API credit, update available, storage left, current project. A tiny, event-driven background app with a minimal menu-bar menu.

See **[docs/DESIGN.md](docs/DESIGN.md)** for the design and the efficiency budget, and [docs/mockup/chips.html](docs/mockup/chips.html) for the chip look.

## Try it on your Mac (macOS 14+, Xcode 15+ or Swift 5.9+ toolchain)

```sh
git clone https://github.com/TomYang1993/shinydock.git
cd shinydock
swift build
swift test
swift run ShinyDock
```

What to expect on first run:

1. A Dock-looking icon appears in the menu bar. There is no Dock icon of ShinyDock's own.
2. macOS asks to allow **Accessibility**. Because `swift run` starts from a terminal, macOS lists your **terminal app** (Terminal, iTerm, Ghostty…) in System Settings > Privacy & Security > Accessibility. Turn it on, then quit and rerun `swift run ShinyDock`.
3. A **demo chip** appears on the bottom edge of the **Finder** icon showing a fake 5h usage that rises every 20 s, turning orange at 75% and red at 90%.
4. If Xcode is open, its chip shows the open project's name. The first time, macOS asks to let your terminal control Xcode (**Automation**); allow it.

Things to try:

- Hover the Finder icon with Dock magnification off: the chip expands. With magnification on, chips hide while you hover.
- Drag an icon to a new place, or add/remove one: chips hide and come back about half a second after the Dock stops moving.
- Activity Monitor: ShinyDock should sit near 0% CPU with the Dock untouched.

Config is written to `~/Library/Application Support/ShinyDock/config.json` on first launch (menu > Open Settings File…). Set `"enabled": true` on other providers there and relaunch.

## Layout

```
Sources/
  ShinyDockCore/        Provider protocol, Snapshot/Metric models, scheduler, store, config, Keychain
  ShinyDockProviders/   Demo, Xcode, Codex, Claude, DeepSeek, GitHub releases (Godot), rclone (PikPak),
                        shell.json, Dock Accessibility reader, DockSettleTracker
  ShinyDockApp/         Menu-bar status menu + DockOverlayController
Tests/ShinyDockCoreTests/
Config/config.sample.json
docs/DESIGN.md, docs/mockup/
```

## API keys

Keys are read from the login Keychain, service `app.shinydock.secrets`:

```sh
security add-generic-password -s app.shinydock.secrets -a deepseek -w 'sk-...'
```

## Adding a data source without Swift

Use a `shell.json` provider: any command that prints

```json
{"metrics": [{"type": "gauge", "label": "5h", "fraction": 0.42},
             {"type": "text", "label": "Branch", "value": "main"}]}
```

and bind it to an app icon with `"target": {"app": {"bundleID": "..."}}`.

> Status: first skeleton, written without a Mac in the loop. Expect a few compiler fixes on the first `swift build`.
