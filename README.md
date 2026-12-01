# ShinyDock

Small info chips on your real macOS Dock icons: AI usage limits, API credit, update available, storage left, current project. A tiny, event-driven background app with a minimal menu-bar menu.

See **[docs/DESIGN.md](docs/DESIGN.md)** for the design and the efficiency budget, and [docs/mockup/chips.html](docs/mockup/chips.html) for the chip look.

## Try it on your Mac (macOS 14+, Xcode 15+)

```sh
git clone https://github.com/TomYang1993/shinydock.git
cd shinydock
swift test
./scripts/run-app.sh        # builds ~/Applications/ShinyDock.app, signs it, opens it
```

After every code change, run `./scripts/run-app.sh` again: it quits the running copy, rebuilds, and reopens.

What to expect on first run:

1. A Dock-looking icon appears in the menu bar. ShinyDock has no Dock icon of its own.
2. macOS asks to allow **Accessibility** for **ShinyDock**. Turn it on in System Settings > Privacy & Security > Accessibility, then run `./scripts/run-app.sh` again.
3. A **demo chip** appears on the bottom edge of the **Finder** icon, showing a fake 5h usage that rises every 20 s and turns orange at 75% and red at 90%.
4. If Xcode is open, its chip shows the open project's name. The first time, macOS asks to let ShinyDock control Xcode (**Automation**); allow it.

The grant survives rebuilds when the script can sign with your "Apple Development" certificate (Xcode > Settings > Accounts creates one). Without it, builds are signed ad-hoc and you may need to switch ShinyDock off and on in the Accessibility list after a rebuild.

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
Resources/              App icon and menu-bar template icon (SVG sources + PNGs)
docs/DESIGN.md, docs/mockup/
```

## Claude Code usage (no Keychain, no network)

Claude Code passes your 5-hour and weekly usage to its status line. Point the status line at the bridge script in `~/.claude/settings.json`:

```json
"statusLine": {"type": "command", "command": "~/projects/shinydock/scripts/claude-statusline-bridge.sh"}
```

If you already have a status line, keep it by passing its command as the argument, e.g. `"command": "~/projects/shinydock/scripts/claude-statusline-bridge.sh 'your-old-command'"`. Then enable the `claude-code` provider in config.json. The numbers update each time Claude Code finishes a response.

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
