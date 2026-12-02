# Source audit

SmartDock only offers info it has verified it can read. Every supported app lives in
`Sources/ShinyDockProviders/AppCatalog.swift` with the info options it can show and the
result of its last review. This file is the checklist behind those entries.

## 1. Adding an app or an option

An app or a piece of info goes into `AppCatalog` only after all of these hold:

- [ ] **Readable**: a working source exists, tried on a real Mac with the app signed in.
- [ ] **Least intrusive source chosen**, in this order: official documented API → the app's own
      local files → the app's own CLI/IPC → saved login with an undocumented endpoint (read-only,
      never refresh or write a token) → nothing. Decrypting another app's storage is never allowed.
- [ ] **Read-only**: no writes to the other app's files, settings or tokens (live modes that edit
      settings are opt-in, ask first and keep a backup).
- [ ] **Labeled**: reliability set on the snapshot (official / local / unofficial).
- [ ] **Tolerant parsing** with a unit test built from a real (redacted) sample.
- [ ] **Failure is quiet**: on any error the chip keeps the last good value and Settings says why.
- [ ] `audit` filled in: app version checked, date, one-line source.

## 2. Periodic checks

- **Every refresh (in the app)**: each source runs on its normal schedule (5 min while you're
  active, hourly when idle). Settings > Apps shows the result per app: Working, Needs a step,
  Not working.
- **When an app updates (in the app)**: if the installed version is newer than the reviewed one
  *and* the source fails, the tile turns to **Needs review** and the chip keeps its last good
  value. A newer version that still works needs nothing.
- **By hand, when something says Needs review or a major app version ships**: rerun the checklist
  above for that app, fix the provider if needed, and update `audit` in `AppCatalog`.

## 3. Current reviews

| App | Info | Source | Reliability | Reviewed |
|---|---|---|---|---|
| Claude | 5-hour, weekly limit | Claude Code's saved login (read-only) + `api.anthropic.com/api/oauth/usage`; optional live mode from the documented status line | Unofficial (live mode: documented) | 2026-12-01 |
| Codex | 5-hour, weekly limit | `codex app-server` `account/rateLimits/read` → `~/.codex/auth.json` + `chatgpt.com/backend-api/wham/usage` → session logs | Local first-party → unofficial | 2026-12-01 |
| Grok Bot | Weekly allowance | `~/Library/Application Support/Grok Bot/sand-client-persistence/*.blob` (`…weekly-usage.cache`, plain JSON) | Unofficial, local | 2026-12-01, app 1.4.0 |
| PikPak | Storage left | The person's own rclone (Homebrew): `rclone listremotes --long` to find the PikPak remote, `rclone about <remote> --json` for storage. The person signs in through rclone in Terminal; SmartDock never sees the password and never reads rclone's config file. rclone's PikPak backend uses PikPak's unofficial API | Unofficial, third-party open source | 2026-12-02, app 2.7.1 |
| Xcode | Open project | Xcode scripting (Apple Events) | Local | 2026-12-01 |
| Any app (CPU & memory) | CPU, memory | `proc_pid_rusage` (CPU time over 0.5 s, physical footprint) for every process inside the app bundle; sampled on hover | Local, public macOS API | 2026-12-01 |
