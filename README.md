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
3. If Xcode is open, its chip shows the open project's name. The first time, macOS asks to let ShinyDock control Xcode (**Automation**); allow it.

The grant survives rebuilds when the script can sign with your "Apple Development" certificate (Xcode > Settings > Accounts creates one). Without it, builds are signed ad-hoc and you may need to switch ShinyDock off and on in the Accessibility list after a rebuild.

Things to try:

- Hover a decorated icon (e.g. Xcode) with Dock magnification off: the chip expands. With magnification on, chips hide while you hover.
- Drag an icon to a new place, or add/remove one: chips hide and come back about half a second after the Dock stops moving.
- Activity Monitor: ShinyDock should sit near 0% CPU with the Dock untouched.

Everything is set up in **Settings…** (menu bar icon): **Apps** lists the apps in your Dock: switch one on, or click it for its own settings. **General** has Accessibility status, open at login, the menu bar icon and a collapsed **Advanced** section. Settings are stored in `~/Library/Application Support/ShinyDock/config.json`.

## Layout

```
Sources/
  ShinyDockCore/        Provider protocol, Snapshot/Metric models, scheduler, store, config, Keychain
  ShinyDockProviders/   Xcode, Codex, Claude, DeepSeek, GitHub releases (Godot), rclone (PikPak),
                        shell.json, Dock Accessibility reader, DockSettleTracker
  ShinyDockApp/         Menu-bar status menu + DockOverlayController
Tests/ShinyDockCoreTests/
Config/config.sample.json
Resources/              App icon and menu-bar template icon (SVG sources + PNGs)
docs/DESIGN.md, docs/mockup/
```

## Claude Code and Codex usage

Both are read-only and neither needs an API key. A new install starts with every app switched off; turn them on in Settings > Connect apps.

- **Claude Code**: reads the login Claude Code already saved (`~/.claude/.credentials.json`, or the Keychain item `Claude Code-credentials` via `/usr/bin/security`) and asks Anthropic's usage endpoint, the same one Claude Code's `/usage` view uses. macOS may ask once whether `security` can read the item; choose **Always Allow**. ShinyDock never renews or rewrites the token: if it has expired, the chip asks you to open Claude Code. The endpoint is undocumented, so Settings marks it **Unofficial**.
- **Live mode (optional)**: Settings > Connections > Claude Code usage > **Turn On…** adds ShinyDock in front of Claude Code's status line (it asks first, keeps a backup, and **Turn Off** restores your old status line). Usage then updates after every Claude Code reply from the documented status-line data, with no network call.
- **Codex**: asks `codex app-server` (Codex's own interface) for the account's rate limits; if that isn't available it uses `~/.codex/auth.json` with ChatGPT's usage endpoint, then the newest session log.

- **Grok Bot**: reads the weekly-usage reading the Grok Bot app saves for its own meter (`~/Library/Application Support/Grok Bot/sand-client-persistence`). No login, Keychain or network; it's as fresh as Grok Bot's last check, and the chip drops to 0% once the reset time passes. Undocumented format, so it's marked **Unofficial**.

Usage refreshes every 5 minutes while you're using the Mac and hourly when you're away, with backoff on errors.

## Chip look per app

Chips put text straight on the icon, never a box over it. Text color is picked automatically from the icon's own colors (black on light icons, white on dark or colorful ones), with a thin halo and a faint fade behind the text. Override any app in config.json:

```json
"styles": {
  "com.anysphere.sand": {"text": "black"},
  "com.anthropic.claudefordesktop": {"text": "white", "scrim": "#5A2A12", "scrimOpacity": 0.25},
  "com.apple.dt.Xcode": {"scrim": "none", "halo": true}
}
```

`text`: auto, black, white or a hex color. `scrim`: auto, none or a hex color. `scrimOpacity`: 0 to 1. `halo`: true or false.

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
