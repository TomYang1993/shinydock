# SmartDock design

Live, useful information on macOS Dock icons: Claude/Codex usage windows on their icons, DeepSeek credit left, "update available" on Godot, the current Xcode project, alongside the native badges apps like Notion already show.

The goal is usefulness with almost no cost: a tiny background app that people forget is running. iconswapper.app is visual inspiration only, and animation is used to signal a change (a value ticking, a threshold crossed), never as decoration.

## 1. Product shape

**A tiny, very efficient background app that adds small info chips to the real macOS Dock.** Nobody has to learn a new Dock. The Dock stays Apple's; SmartDock only adds a little information on top of icons you already have.

| Part | Role | Status |
|---|---|---|
| **Dock overlay chips** | The product. One or two values on the bottom edge of an icon, shown only when the Dock is at rest | Core |
| **Menu-bar icon** | A plain native menu: one status line per source, show/hide chips, Settings…, quit. Can be hidden entirely | Core, minimal |
| **Settings window** | Apps, in three levels: **Connect apps** (search, category pills, app rows with Connect) → **Connected** (the "N connected" pill) → one app's config (a picture of the app on the Dock at rest, pointed at and almost out; show on Dock, which info, look, source, Unofficial flag and review status). No separate sources tab: connection details live in each app. The catalog opens with a picture of each look (AI tools fill, cloud drive fill, CPU and memory rings) on apps from the user's own Dock. General: Accessibility, open at login | Core |
| Detail panel, helper "tile apps" for things with no app (DeepSeek), WidgetKit widgets, full Dock replacement | Not in the core. Revisit only if needed | Optional, later |

### Why chips instead of replacing the Dock

- Chips are a few small click-through labels. Launching, quitting, drag-and-drop, right-click menus, Trash, minimized windows, Apple's red badges and window sizing all stay Apple's, so there is nothing to rebuild.
- A replacement must rebuild all of that, and third-party apps can't reserve screen space, so maximized windows would overlap it.
- If a macOS update breaks the overlay, chips disappear and the Dock keeps working.
- The pasted analysis assumed the overlay must follow the Dock at 60 Hz through magnification. It doesn't: chips show only on a resting Dock (section 4).

### Alternatives considered

| Option | Verdict |
|---|---|
| Change app icons on disk (`NSWorkspace.setIcon`, what icon-swapper apps do) | Static only. Live updates need `killall Dock`, can break code signatures, and app updates overwrite it |
| `NSDockTile` on other apps | Not possible: an app can only draw its own Dock tile |
| Full Dock replacement | Out of scope |
| Menu-bar-only app (Stats, iStat Menus style) | Loses "on the icon", which is the point |

## 2. Data connectors

### Design core: one trait per kind of app

Apps fall into a few categories, and within a category people want the same one thing at a glance. SmartDock is built around that: each **category defines a standard trait**, every connector in it fills that trait, and the chip shows it the same way on every icon in the category. A new app in a known category is then just "where do I read this trait for this app", and the user already knows how to read its chip.

| Category | The trait users care about | Chip shows | Examples |
|---|---|---|---|
| **AI tools** | How much usage is left before a limit | The shortest window as one bold percent (`42%`), the longest (weekly) as a small ring beside it. Only the windows the tool reports: a plan with no 5-hour limit shows just its weekly percent. Hover shows each window and its reset (`5h 42% 2h`) | Claude Code, Codex, Grok Bot, Cursor |
| **AI API credit** | Money left on a prepaid account | Amount left, warning when low (`$4.20`) | DeepSeek, xAI API, OpenAI API |
| **Cloud drives** | Storage used / free (and transfer quota where there is one) | Percent full or space free (`812 GB free`) | PikPak, Dropbox, Google Drive, iCloud |
| **Developer tools** | What you're working on, and whether an update is waiting | Short text or a dot (`MyGame`, `Update`) | Xcode, Godot |
| **Productivity, Design & media, Communication, Browsers, Games, Utilities** | No curated trait yet: CPU & memory | Activity rings on hover: outer CPU, inner memory, CPU number in the middle | Notion, CapCut, Telegram, Safari… (every Dock app, opt-in) |
| **Other / custom** | Anything a script can print | The script's value | `shell.json` |

Supported apps are **curated**: Settings lists them in a "Connect apps" catalog, and each app offers only the info we have checked we can read (`AppCatalog`). Each app records the version and date it was last reviewed; when an app updates and its source stops working, its tile says **Needs review**. The process is in [AUDIT.md](AUDIT.md).

Connect apps lists **only the apps in the user's Dock** (simplest possible first version), each by **what it is** (curated bundle-id map, then name hints, then the app's App Store category), never by a metric. Users can drag an app onto another category to move it; one app, one category (saved as `categories` in config.json). An app whose category has no curated trait yet, or an AI tool we can't read limits for (Antigravity), shows CPU & memory.

Rules that follow from it:
- **One trait, one look.** Same metric type, label style and warning thresholds within a category (AI tools turn red at 20% left, like Apple's battery).
- **Category first in Settings.** Connections are grouped by category, so the list reads "AI tools: Claude, Codex, Grok Bot" rather than a flat list.
- **Source can vary, trait can't.** How we read the trait differs per app (saved login, local cache, official API), and each source is labeled with its reliability. The chip doesn't change when the source does.


Each data source is a **Provider**. The hard part of this product is here, so each provider is labeled with how much to trust it.

| Want | Source | Reliability | Permission |
|---|---|---|---|
| **DeepSeek credit** | `GET https://api.deepseek.com/user/balance` with API key | **Official** | Network; key in Keychain |
| **Godot update** | Installed `CFBundleShortVersionString` vs GitHub `releases/latest` of `godotengine/godot` | **Official** | Network |
| Updates for other apps (generic) | Sparkle `SUFeedURL` in the app's Info.plist → appcast XML; `brew outdated --cask --json`; Mac App Store: no public API | Official / local | Network, shell |
| **Xcode current project** | Xcode's AppleScript dictionary: `name of active workspace document`; fallback: front window `AXTitle` | **Local, stable** | Automation (Xcode) or Accessibility |
| **Native badges** (Notion, Slack, Mail) | Dock AX tree: `AXDockItem` → `AXStatusLabel` | Local, undocumented attribute but stable for years | Accessibility |
| **Codex 5h / weekly** | 1) `codex app-server` JSON-RPC `account/rateLimits/read` (first-party). 2) `~/.codex/auth.json` + `chatgpt.com/backend-api/wham/usage`. 3) Session logs `~/.codex/sessions/**/*.jsonl` `rate_limits` | 1) Local, first-party; 2–3) **Unofficial** | network (2) |
| **Claude 5h / weekly** (default) | Claude Code's saved login (`~/.claude/.credentials.json`, else Keychain via `/usr/bin/security`), read-only, + `GET api.anthropic.com/api/oauth/usage` (`anthropic-beta: oauth-2025-04-20`). Never refreshes the token; 401 → "sign in to Claude Code again" | **Unofficial** | Keychain prompt for `security` once, network |
| Claude 5h / weekly (optional live mode) | Claude Code's documented status-line data via `scripts/claude-statusline-bridge.sh`; used first when it wrote data in the last 15 min | **Documented** | edits `statusLine` in `~/.claude/settings.json`, with consent |
| **Grok Bot weekly** | Grok Bot app's own cache: `~/Library/Application Support/Grok Bot/sand-client-persistence/<base32 name>.blob`, `value.reading.usage.percentUsed` / `nextResetMs` (plain JSON). xAI's official billing API covers API credits only, not Grok Bot | **Unofficial**, local; only as fresh as the app's last read | none |
| Claude token usage (fallback) | Parse `~/.claude/projects/**/*.jsonl` and estimate (ccusage-style) | Local, but it's an estimate, not the real limit | none |
| **PikPak storage** | PikPak's official CLI: `pikpak auth status -F json`, run directly by path. Not bundled: PikPak's page walks through install (Homebrew or PikPak's installer) → sign in (browser) → storage check, each step ticking itself off. Replaced rclone (unofficial API, needed a PikPak password) on 2026-12-02 | **Official** | Shell, network |
| Anything else | `shell.json` provider: any script that prints a small JSON schema | Whatever the script does | Shell |

Notes:

- **Sources with no app in the Dock** (DeepSeek API) can be bound to any icon you choose, e.g. DeepSeek credit on your terminal or editor icon, or appear only in the menu.
- **Secrets** (DeepSeek key, other API keys) live in the login Keychain under service `app.smartdock.secrets`, never in `config.json`.
- **Reading another app's Keychain item** (Claude Code's token) shows a macOS consent prompt naming `security`. That's correct behavior; explain it in Settings. A declined prompt is not repeated until SmartDock restarts.
- **Polling** is activity-based: each usage source runs every 5 minutes while the user has touched the Mac in the last 15 minutes, hourly otherwise, with exponential backoff on errors.
- **Unofficial providers** are disabled by default, marked "(stale)" in the menu when they fail, keep showing the last good value on failure, and back off exponentially (30 s → 1 h).
- **Generic first:** the `shell.json` provider means most new sources need no Swift at all. That's what makes this "generalized" rather than a list of hard-coded integrations.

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

### Connecting to other tools' settings (Claude Code)

The Keychain-free Claude Code connector works by editing one key, `statusLine`, in `~/.claude/settings.json`. macOS needs no extra permission for this (it is a plain file in the user's home folder and SmartDock is not sandboxed), but users and organizations can guard that file, so Connect is defensive:

- **Ask first, show the exact change.** The confirm dialog shows the current and new status line command. A timestamped backup is saved before every write. Disconnect restores the exact previous value.
- **Write through symlinks.** If settings.json is a symlink into a dotfiles repo, SmartDock writes the target file instead of replacing the link.
- **Detect what it can't fix, and say so** in Settings > Connections:
  - *Overridden by managed settings*: an organization's `/Library/Application Support/ClaudeCode/managed-settings.json` sets its own status line, which always wins.
  - *settings.json is read-only*: locked or not writable.
  - *Changed by something else*: we connected earlier but the command no longer runs the bridge (another tool, a sync, a manual edit). Offers Reconnect or Forget.
  - Verified after writing: if a guard or sync tool reverts the change immediately, Connect reports it.
- **Manual fallback.** When SmartDock can't or shouldn't write the file, it copies the exact JSON snippet and opens the file for the user to paste.
- **Known limit:** a project's own `.claude/settings.json` status line overrides the user's while working in that project, so usage updates pause there. Settings shows when the last update arrived.
- **Self-healing.** On launch, SmartDock refreshes the bridge script and re-points the status line if the app moved or was reinstalled.
- **Alternative.** The Keychain/OAuth method stays available as an opt-in connection for users who can't change the status line.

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
             Dock overlay chips          Menu-bar status menu       (optional later)
             (click-through NSPanels,    (native NSMenu via         panel, widgets
              event-driven, the core)     MenuBarExtra .menu)
```

- **`Provider`** (`Sources/ShinyDockCore/Provider.swift`): `id`, `target`, `refreshInterval`, `requiredPermissions`, `fetch() async throws -> Snapshot`.
- **`TileTarget`**: `.app(bundleID:)` binds data to a real Dock icon; `.virtual(id:)` is a tile with no app (DeepSeek).
- **`Metric`**: a small vocabulary renderers understand: `gauge` (fraction + reset time), `quantity`, `text`, `badge`, `status`. Providers never draw; renderers never fetch.
- **`Snapshot.reliability`**: `official` / `local` / `unofficial`, shown in the UI.
- **`RefreshScheduler`** (actor): one task per provider, its own interval, exponential backoff, manual refresh.
- **`SnapshotStore`**: latest snapshot and last error per provider; keeps stale data on failure.
- **Renderers** are swappable, but the core ships only two: the overlay and the status menu.

### Overlay behavior: chips only on a resting Dock

Decided 2026-11-30: the overlay is for the static Dock only. We never try to follow the Dock while it moves.

| Dock state | Chips |
|---|---|
| **Resting** (geometry unchanged for 2 polls, about 0.5 s) | Fade in (0.2 s) on the bottom edge of each decorated icon |
| Icon added, removed, or dragged to a new slot | Hide instantly, return once settled |
| Dock resizing, moving screens, auto-hidden, full-screen app | Hide instantly, return once settled |
| Magnification while hovering (if turned on in System Settings) | Hide instantly, same as any movement |
| Click on an icon, or any app launching (icon bouncing) | Hide instantly; return only after every launching app has finished (bounce over) and the Dock is still again |
| **Hover with magnification off** | The hovered icon's chip grows to the bottom half of the icon (0.15 s) and shows up to four values, e.g. 5h %, weekly %, reset time. Back to the strip when the cursor leaves |
| Badge count changes (Notion, Slack) | Not a geometry change, chips stay |

Implementation (`DockSettleTracker`, `DockOverlayController`):

- **No fast timers.** Dock geometry is read only when something may have changed it: an `AXObserver` event from the Dock's icon list (created, destroyed, moved, resized), an app launching or quitting, a Space or display change, waking from sleep, or the mouse leaving the Dock. A 5 s safety check (one AX read, timer tolerance 1 s, skipped while the mouse is on the Dock) catches anything no event reports. Which AX notifications the Dock really posts is unverified; the safety check makes that safe either way.
- After any trigger, chips hide at once, then geometry is read every 0.3 s until two reads match (`DockSettleTracker`, unit-tested), and chips fade back in. Settling gives up after about 6 s and waits for the next event.
- **Launch bounce** is drawn by the Dock alone: the icon's Accessibility frame never moves, so geometry can't see it. A click in the Dock holds chips for 0.6 s (the app process may not exist yet), and while any regular app is not `isFinishedLaunching` the settle waits without AX reads (up to 30 s). Then two fresh equal reads bring chips back.
- Follow-up reads after a launch or click never slide chips to new frames: if the Dock moved, chips hide and settle again. Sliding a chip after an icon always trails it (2026-12-02, tom saw this on PikPak and Claude).
- **Hover** uses a global mouse-move monitor that only tests the cursor against cached icon frames: no AX calls, no drawing unless the hovered icon changes. Dragging inside the Dock hides chips (an icon may be moving).
- One borderless, transparent, `ignoresMouseEvents` `NSPanel` per decorated icon, at Dock level + 1, on all Spaces. Every click, drag and right-click still reaches the real Dock.
- A panel's content is replaced only when its data or hover state changed, and its frame only when the icon moved.
- Still to do: left/right Dock orientation, multiple displays, Stage Manager.

### Efficiency budget

The app should be invisible in Activity Monitor.

| Budget | Target | How |
|---|---|---|
| CPU at rest (Dock untouched, no refresh due) | ~0%, under 0.1% averaged | No animation loops, no timers under 5 s, timer tolerance so macOS can batch wakeups |
| Wakeups at rest | Under 1 per second | 5 s safety check + provider timers measured in minutes |
| GPU | Nothing drawn at rest | Static layer-backed panels; redraw only on value, hover or position change. Animations are one-shot (0.15–0.2 s) |
| Memory | Under ~40 MB | One small panel per decorated icon, no web views |
| Data refresh | 5 min fastest default; update checks daily | Plus event-driven refresh when you switch to an app, if its data is over 5 s old |
| Sleep / battery | Paused while screens sleep; intervals ×3 in Low Power Mode | `RefreshScheduler.setPaused`, `isLowPowerModeEnabled` |
| Network | A few small JSON requests per hour | Long intervals, exponential backoff on errors (30 s to 1 h) |

To verify on a Mac: Activity Monitor (CPU, Energy Impact, Idle Wake Ups) with the Dock untouched for a minute, and Instruments' Time Profiler while hovering and rearranging icons.

### Rendering principles (usefulness over animation)

- At most two values on a resting icon (e.g. `5h 42% · W 10%`), up to four on hover. The menu shows one line per source.
- **AI usage reads like a battery, one look only.** Hovering an AI tool fills its icon with tinted glass up to what's LEFT in the shortest window (green, red at 20% left or less, like Apple's battery), with a bright straight top edge. The fill is masked by the app's real icon, so it matches the artwork's exact shape. One bold centered number and nothing else (the weekly ring was removed for now). Not configurable, except how "almost out" shows: red on a red or orange icon (Claude) disappears, so the person picks a **red pill** behind the number (default) or a **gentle pulse** of the icon, in General.
- **Cloud storage reads like a disk filling up.** Same glass, one neutral grey at every level, filled to how FULL the drive is, with the % used as the number. A full drive isn't an emergency, so no red.
- **Hover-only by default.** At rest the Dock looks untouched; pointing at a connected icon shows that icon's info. Nothing shows on other icons. Options in General: "Always", and an opt-in dot on icons whose limit is almost reached.
- **Inside the icon, never past it.** The chip sits within the icon's artwork (the top-aligned square of the Dock tile, inset ~10% for Apple's icon grid), in its lower third: never over the running-app dot under the icon, and clear of the top-right badge corner. Hover grows it upward to just over half the artwork.
- **The icon is never covered.** Text sits directly on the icon's lower edge. Its color is picked per icon from the icon's own pixels (black on light icons like Grok, white on dark or colorful ones like Claude), with a thin halo and soft drop shadow so it lifts off the artwork, and a faint fade behind the text only. Per-app overrides live in `config.json` `styles`.
- State is a small dot (orange ≥ 75 % used or low balance, red ≥ 90 %), not colored text, which would vanish on matching icons.
- Animate only changes: fade-in after the Dock settles, hover expand, value tick, threshold-crossing pulse. No idle animation, and nothing animates while the Dock is moving.

## 5. Roadmap

1. **First skeleton (now):** overlay with a demo chip on Finder and the Xcode project chip, minimal status menu, event-driven geometry, efficiency budget. Test on a Mac.
2. **Real data:** turn on Codex/Claude usage, DeepSeek, Godot updates; settings stay in `config.json` with keys in the Keychain.
3. **Polish:** left/right Dock orientation, multiple displays, Stage Manager, a small settings window, proper `.app` bundle (Developer ID, notarized, Sparkle updates).
4. **Optional later:** detail panel, helper tile apps, widgets.

## 6. Risks

| Risk | Mitigation |
|---|---|
| Claude/Codex sources change | Isolated providers, tolerant parsing, stale-data display, "unofficial" label, off by default where invasive |
| macOS update changes Dock AX tree | Chips disappear; the Dock itself is untouched and the menu still shows values |
| Overlay glitches (Spaces, full screen, multiple displays) | Hide-when-unsure policy; overlay never intercepts input |
| Users wary of Accessibility | Request it only when turning on the overlay, explain why |
| Keychain prompts for third-party tokens | Opt-in with explanation; never copy the token elsewhere |

## 7. Open questions

- Which Claude surface matters: Claude desktop app icon, Claude Code in a terminal, or both? (Target is configurable per provider.)
- Bundle IDs of the Codex app on your machine, to bind chips to the right icons (`osascript -e 'id of app "Codex"'`).
- Is a personal-only build fine (simplifies signing), or is public distribution a goal?

## Dock geometry (measured 2026-12-01, macOS 27, 2x display)

SmartDock reads each Dock item's frame (the "tile") through Accessibility. Tiles touch (pitch = width). The drawn icon is not the tile; it was measured from full-screen captures (Finder's artwork edge, sub-pixel), then converted from artwork to icon square with the system squircle fraction (every app icon is the same squircle at 80.5% of its square on macOS 26+).

| State | Items | Tile w × h (pt) | Artwork (pt) | Icon (pt) | 1.5w − 0.5h + 4 |
|---|---|---|---|---|---|
| tilesize 49, shrunk to fit | 36 | 47.24 × 63.24 | 35.07 | 43.1 | 43.2 |
| same, +1 app | 37 | 46.11 × 58.11 | 35.69 | 43.9 | 44.1 |
| +2 apps | 38 | 45.04 × 57.04 | 35.07 | 43.1 | 43.0 |
| +3 apps | 39 | 44.01 × 56.01 | 34.14 | 42.0 | 42.0 |
| tilesize 30, room to spare | 39 | 32.00 × 44.00 | 24.42 | 30.3 | 30.0 |

- The icon is centered in its tile both ways (within 0.4 pt). The extra height is padding split evenly above and below, not a dot area.
- Usually tile = icon + 2 pt across, + 14 pt down. The 36-item state is taller than that and its icon smaller; `1.5w − 0.5h + 4` fits all rows.
- Windows sit on whole points, so the chip is drawn at the exact fractional offset inside a whole-point panel.
- The Dock resizes icons a beat after a launch or quit; SmartDock re-reads at 0.35–4 s afterwards and on every hover change.
- **The Dock snaps icons to whole points.** Size = the formula above rounded (43.24 → 43 pt), origin = the exact centered origin rounded to the nearest point. Verified on all 36 icons of a full-screen capture (11:09, 2x): every predicted icon center matched the measured one to the pixel. Without the snapping, icons were up to 1 px either side of the tile's exact center (Claude −0.9 px, ChatGPT +0.6 px).
