# ShinyDock design

Live, useful information on macOS Dock icons: Claude/Codex usage windows on their icons, DeepSeek credit left, "update available" on Godot, cloud storage left for PikPak, the current Xcode project, alongside the native badges apps like Notion already show.

The goal is usefulness, not animation. iconswapper.app is visual inspiration only: animation is used to signal a change (a value ticking, a threshold crossed), never as decoration.

## 1. Recommendation

**Build a native Swift menu-bar app with a data engine, a Dock overlay for real apps, and a menu-bar panel for everything else. Do not replace the Dock (at least not in v1).**

| Surface | What it shows | Why |
|---|---|---|
| **Menu-bar panel** (always on) | Every provider: full numbers, reset times, errors, "unofficial" labels, native badge roll-up | Always reliable, needs no permissions, the place for detail and for tiles with no app (DeepSeek API) |
| **Dock overlay chips** (opt-in, needs Accessibility) | 1–2 compact values on the bottom edge of real app icons | The "glanceable on the icon" goal, while the real Dock keeps working |
| **Tile apps** (phase 3, optional) | A pinned helper app per virtual tile, drawing its own live icon via `NSDockTile.contentView` | First-class Dock tiles for things without an app (DeepSeek), using a public API, no overlay needed |

### Where I agree and disagree with the pasted analysis

- **Agree:** a full replacement carries a large hidden tax (launching, window lists, drag-and-drop, Trash, context menus, Stacks, minimized windows) and loses `visibleFrame` reservation. That alone rules it out for anything other than a personal power-user build.
- **Disagree that the overlay "must sync AXPosition/AXSize at 60 Hz and fight magnification".** It doesn't have to. Poll (or observe) the Dock's AX tree a few times a second, and **show chips only while the Dock is at rest**: hide them while it is magnifying, animating, rearranging or auto-hidden, then show them again once it settles (see "Overlay behavior"). With magnification on, you lose the chip while the cursor is over the Dock; with it off, hovering expands the chip instead. That's the right trade: the information matters when you glance at a resting Dock. This removes the hardest part of the overlay approach.
- **Badge collision is trivial:** Apple's badge lives top-right. Put chips on the bottom edge (or bottom-left). No need to re-render native badges in overlay mode, just read them (`AXStatusLabel`) for the panel roll-up.
- **Non-app tiles don't need a dummy stub to be hacked onto another icon.** There's a clean, public option: a tiny helper `.app` the user pins in the Dock, which sets `NSApp.dockTile.contentView` to a live view. That's how apps like activity monitors draw live icons. Cost: one small extra process per virtual tile while it runs (an `NSDockTilePlugIn` can keep a badge updated while it's not running; whether it can draw full custom content is to be verified).
- **Missing from the analysis:** the hard part is not rendering, it's *data*. Several of the sources you want have no official API (below). The architecture must assume sources break, and show stale/unofficial data honestly.

### Alternatives considered

| Option | Verdict |
|---|---|
| Change app icons on disk (`NSWorkspace.setIcon`, what icon-swapper apps do) | Static only. Live updates would need `killall Dock`, it can break code signatures, and app updates overwrite it. Fine for theming, wrong for live data. |
| `NSDockTile` on *other* apps | Not possible: an app can only draw its own Dock tile. |
| Full Dock replacement | Maybe later as an experimental "power mode" reusing the same engine. Not v1. |
| Menu-bar only (like Stats / iStat Menus) | The safe fallback and part of the plan, but loses "on the icon". |
| Desktop / Notification Center widgets (WidgetKit) | Worth adding later as another renderer: the engine already produces snapshots. Sandboxed, so data must come from the main app via an App Group. |

## 2. Data connectors

Each data source is a **Provider**. The hard part of this product is here, so each provider is labeled with how much to trust it.

| Want | Source | Reliability | Permission |
|---|---|---|---|
| **DeepSeek credit** | `GET https://api.deepseek.com/user/balance` with API key | **Official** | Network; key in Keychain |
| **Godot update** | Installed `CFBundleShortVersionString` vs GitHub `releases/latest` of `godotengine/godot` | **Official** | Network |
| Updates for other apps (generic) | Sparkle `SUFeedURL` in the app's Info.plist → appcast XML; `brew outdated --cask --json`; Mac App Store: no public API | Official / local | Network, shell |
| **Xcode current project** | Xcode's AppleScript dictionary: `name of active workspace document`; fallback: front window `AXTitle` | **Local, stable** | Automation (Xcode) or Accessibility |
| **Native badges** (Notion, Slack, Mail) | Dock AX tree: `AXDockItem` → `AXStatusLabel` | Local, undocumented attribute but stable for years | Accessibility |
| **Codex 5h / weekly** | Codex CLI session logs `~/.codex/sessions/**/*.jsonl`, `rate_limits` in `token_count` events (primary = 5h, secondary = weekly) | **Unofficial**, format has changed between versions; only updates while Codex is used | none (reads home dir) |
| **Claude 5h / weekly** | The undocumented OAuth usage endpoint behind Claude Code's `/usage`, using Claude Code's own token from the Keychain (`Claude Code-credentials`) | **Unofficial**, can break anytime; prompts for Keychain access. Off by default | Keychain, network |
| Claude token usage (fallback) | Parse `~/.claude/projects/**/*.jsonl` and estimate (ccusage-style) | Local, but it's an estimate, not the real limit | none |
| **PikPak storage** | `rclone about pikpak: --json` (rclone has a PikPak backend) | **Unofficial** (rclone uses PikPak's private API) | Shell, network |
| Anything else | `shell.json` provider: any script that prints a small JSON schema | Whatever the script does | Shell |

Notes:

- **Secrets** (DeepSeek key, other API keys) live in the login Keychain under service `app.shinydock.secrets`, never in `config.json`.
- **Reading another app's Keychain item** (Claude Code's token) shows a macOS consent prompt. That's correct behavior. Make it opt-in and explain it.
- **Unofficial providers** are disabled by default, labeled "unofficial" in the panel, keep showing the last good value as stale on failure, and back off exponentially (30 s → 1 h).
- **Generic first:** the `shell.json` and `rclone.about` providers mean most new sources need no Swift at all. That's what makes this "generalized" rather than a list of hard-coded integrations.

## 3. Permissions and distribution

| Permission | Needed for | When asked |
|---|---|---|
| Accessibility | Dock geometry (overlay) and native badges | When the user turns on the overlay |
| Automation (per app) | Xcode project name via Apple Events | First fetch of the Xcode provider |
| Keychain | Our API keys; optionally Claude Code's token | On save / on opt-in |
| Network | API providers | Implicit (no sandbox) |

- **Not sandboxed, not on the Mac App Store.** Accessibility access to the Dock, Apple Events to arbitrary apps, and running user scripts are incompatible with the App Store sandbox. Ship as a **Developer ID–signed, notarized** app (direct download / Homebrew cask), updated with Sparkle.
- No Full Disk Access needed: `~/.codex` and `~/.claude` are plain home-directory files.
- Onboarding shows each provider's required permissions before enabling it (`Provider.requiredPermissions`).

## 4. Architecture

```
            ┌──────────────── config.json (+ Keychain secrets)
            ▼
   ProviderFactory ──▶ [Provider] ──fetch()──▶ Snapshot
                              ▲                   │
                    RefreshScheduler              ▼
              (per-provider loop, backoff)   SnapshotStore (@MainActor, observable)
                                                  │
                    ┌─────────────────────────────┼───────────────────────┐
                    ▼                             ▼                       ▼
             Menu-bar panel              Dock overlay chips         (later) Tile apps,
             (SwiftUI MenuBarExtra)      (click-through NSPanels    WidgetKit, Dock
                                          positioned from AX)       replacement
```

- **`Provider`** (`Sources/ShinyDockCore/Provider.swift`): `id`, `target`, `refreshInterval`, `requiredPermissions`, `fetch() async throws -> Snapshot`.
- **`TileTarget`**: `.app(bundleID:)` binds data to a real Dock icon; `.virtual(id:)` is a tile with no app (DeepSeek).
- **`Metric`**: a small vocabulary renderers understand: `gauge` (fraction + reset time), `quantity`, `text`, `badge`, `status`. Providers never draw; renderers never fetch.
- **`Snapshot.reliability`**: `official` / `local` / `unofficial`, shown in the UI.
- **`RefreshScheduler`** (actor): one task per provider, its own interval, exponential backoff, manual refresh.
- **`SnapshotStore`**: latest snapshot and last error per provider; keeps stale data on failure.
- **Renderers** are swappable. The engine is identical whether output goes to the overlay, the panel, a widget, or a future custom Dock.

### Overlay behavior: chips only on a resting Dock

Decided 2026-11-30: the overlay is for the static Dock only. We never try to follow the Dock while it moves.

| Dock state | Chips |
|---|---|
| **Resting** (geometry unchanged for 2 polls, about 0.5 s) | Fade in (0.2 s) on the bottom edge of each decorated icon |
| Icon added, removed, or dragged to a new slot | Hide instantly, return once settled |
| Dock resizing, moving screens, auto-hidden, full-screen app | Hide instantly, return once settled |
| Magnification while hovering (if turned on in System Settings) | Hide instantly, same as any movement |
| **Hover with magnification off** | The hovered icon's chip grows to the bottom half of the icon (0.15 s) and shows up to four values, e.g. 5h %, weekly %, reset time. Back to the strip when the cursor leaves |
| Badge count changes (Notion, Slack) | Not a geometry change, chips stay |

Implementation (`DockSettleTracker`, `DockOverlayController`):

- Poll the Dock's AX tree every 0.25 s (later: `AXObserver` notifications). Read `AXDockItem` frames from the `AXList`, match items to bundle IDs via `AXURL`.
- `DockSettleTracker` compares each poll's geometry (item identity + frame) with the previous one. Any difference, or icons of unequal width (magnification), resets it to `changing`. Two unchanged polls make it `settled`. Unit-tested.
- One borderless, transparent, `ignoresMouseEvents` `NSPanel` per decorated icon, at Dock level + 1, on all Spaces. Every click, drag and right-click still hits the real Dock.
- Hover is detected from `NSEvent.mouseLocation` against icon frames, so panels never need to take mouse events. The expanded chip stays inside the icon's lower half, clear of Apple's app-name tooltip above the icon and the red badge top-right.
- Still to do: left/right Dock orientation, multiple displays, Stage Manager.

### Rendering principles (usefulness over animation)

- At most two values on a resting icon (e.g. `5h 42% · W 10%`), up to four on hover. Full detail lives in the panel.
- Color means state: neutral normally, orange ≥ 75 % used or low balance, red ≥ 90 %.
- Animate only changes: fade-in after the Dock settles, hover expand, value tick, threshold-crossing pulse. No idle animation, and nothing animates while the Dock is moving.

## 5. Roadmap

1. **Phase 1, engine + panel** (this skeleton): providers for DeepSeek, Godot/GitHub releases, Xcode, Codex, Claude (opt-in), rclone/PikPak, shell.json. Menu-bar panel with native badge roll-up.
2. **Phase 2, overlay chips:** harden geometry (orientation, multiple displays, auto-hide, Stage Manager), AXObserver, per-app chip settings, settings UI with Keychain key entry, Sparkle appcast provider, Homebrew provider.
3. **Phase 3, tile apps:** a template helper app that renders a virtual tile's snapshot as its live Dock icon, fed by the main app over XPC or a shared App Group file.
4. **Phase 4, optional:** WidgetKit widgets; experimental full-Dock "power mode" built on the same engine.

## 6. Risks

| Risk | Mitigation |
|---|---|
| Claude/Codex/PikPak sources change | Isolated providers, tolerant parsing, stale-data display, "unofficial" label, off by default where invasive |
| macOS update changes Dock AX tree | Overlay is optional; panel keeps working without it |
| Overlay glitches (Spaces, full screen, multiple displays) | Hide-when-unsure policy; overlay never intercepts input |
| Users wary of Accessibility | Request it only when turning on the overlay, explain why |
| Keychain prompts for third-party tokens | Opt-in with explanation; never copy the token elsewhere |

## 7. Open questions

- Which Claude surface matters: Claude desktop app icon, Claude Code in a terminal, or both? (Target is configurable per provider.)
- Bundle IDs of the Codex and PikPak apps on your machine, to bind chips to the right icons (`osascript -e 'id of app "Codex"'`).
- Is a personal-only build fine (simplifies signing), or is public distribution a goal?
