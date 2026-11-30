# ShinyDock

Live, useful info on macOS Dock icons: AI usage limits, API credit, update available, storage left, current project. Native Swift, menu-bar app plus a click-through Dock overlay.

See **[docs/DESIGN.md](docs/DESIGN.md)** for the design, data sources and the overlay-vs-replacement decision.

## Layout

```
Package.swift
Sources/
  ShinyDockCore/        Provider protocol, Snapshot/Metric models, scheduler, store, config, Keychain
  ShinyDockProviders/   DeepSeek, GitHub releases (Godot), Xcode, Codex, Claude, rclone (PikPak), shell.json, Dock AX reader
  ShinyDockApp/         MenuBarExtra panel + DockOverlayController
Tests/ShinyDockCoreTests/
Config/config.sample.json
docs/DESIGN.md
```

## Build and run (macOS 14+, Xcode 15+)

```sh
swift build
swift test
swift run ShinyDock     # appears in the menu bar
```

Or `open Package.swift` in Xcode. For a real `.app` bundle (needed for a stable Accessibility grant, `LSUIElement`, and `NSAppleEventsUsageDescription` for the Xcode provider) create an Xcode app target that depends on the two libraries; that's the next step.

On first launch a config is written to `~/Library/Application Support/ShinyDock/config.json`.

## Adding an API key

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

and bind it to an app (`{"app": {"bundleID": "..."}}`) or a virtual tile (`{"virtual": {"id": "..."}}`).

> Status: skeleton. Written without a Mac build in the loop, so expect a few compiler nits on first `swift build`.
