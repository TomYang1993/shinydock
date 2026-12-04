> **Style Pack ID**: `03-monochrome-3d-dof`  
> **Category**: SaaS & AI Tools  
> **Aesthetic Benchmark (Inspired by)**: Linear Monochrome 3D Shallow-DOF  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Linear-Style Monochrome 3D Shallow-DOF Launch Film (`1080p 60fps · Pure Local WebGL2`)

Produce authentic **Linear-grade monochrome architectural product launch films** in **100% pure local code (zero Blender, zero AI video credits)** using a **True 3D Ray-Plane Projection + 16-Tap Physical Vogel-Disk Optical Bokeh DOF Engine** calibrated directly against Linear's official *Introducing Linear Releases* and *Introducing Linear Diffs* films.

## 1. Anti-Cliché Laws (CRITICAL — Why v1 Failed & v2 Succeeded)

Never slide into generic "AI dark-blue tech PPT" clichés:
- **ZERO navy-blue gradients, ZERO neon purple/cyan cyber-grids, ZERO spinning wireframe globes, ZERO 3-KPI stat boxes.**
- **Strict Achromatic Monochrome Palette**: Pure pitch obsidian `#030304`, matte charcoal slate `#0C0C0E`–`#131316`, `1px` platinum bevel rims `rgba(255,255,255,0.12–0.34)`, chalk-silver typography `#F2F3F5`, muted ash `#6B6E76`.
- **Microscopic Color Restraint Only**: The ONLY chromatic accents permitted are tiny authentic macOS traffic lights (`#FF5F56 / #FFBD2E / #27C93F`) in window chrome and `4px–6px` semantic status dots (green `Approved` / red `Changes requested`).
- **NEVER Flat 2D Front-On UI**: Every product screen, release graph, or code diff MUST live on a `2560×1440` ultra-sharp offscreen canvas projected through a **real 3D pinhole camera (`rotX`, `rotY`, `rotZ`, `camPos`)** with **real distance-driven optical bokeh blur** so foreground and distant edges melt into creamy cinema shallow DOF.

## 2. Product-Fit Gate

- **PERFECT FIT**: Precision developer tools, engineering platforms, issue trackers, Git/code review workflows, CLI/IDE tools, API/infrastructure/database products, AI coding agents (Linear, Cursor, Vercel, Supabase, Raycast Pro, GitHub, Ray, Stripe).
- **POOR FIT**: Playful consumer/kids apps or bright lifestyle brands (use `wwdc-liquid-glass-film` or editorial daylight styles instead).

## 3. Verified 5-Act Architecture (`22.00s · 1,320 frames @ 60fps`)

1. **Act 1 (`0.0–5.2s`) — Macro Shallow-DOF Converging Silver Streams**: Low-angle 3D camera skimming across a tilted matte-obsidian board where 16–20 razor-fine silver Bezier tributary curves (tagged with real monospaced IDs like `MOB-9124`, `ENG-9833`, `API-3587`) carry traveling silver light packets and converge into a blazing release node (`LAUNCH · v2.4`), pulling back from tight macro bokeh to reveal the full slab. Start stream growth at `~0.32` so opening frames are immediately rich.
2. **Act 2 (`5.2–7.2s`) — Stark Pitch-Black Intertitle Breath**: Clean cut to pure `#030304`, tracked monochrome uppercase statement (e.g. `PLAN AND TRACK RELEASES`) with subtle `0.985 → 1.015` push-in and one solitary resonant felt-piano harmonic.
3. **Act 3 (`7.2–12.4s`) — Three Staggered Monolithic Obsidian Slabs**: Three overlapping dark matte slabs tilted diagonally in 3D space (e.g. `MOBILE APP`, `CORE SDK`, `PRODUCTION`), casting deep soft occlusion shadows onto each other, with a cold overhead gallery strip light grazing their `1px` platinum bevels and creamy bokeh softening near/far corners.
4. **Act 4 (`12.4–17.8s`) — Extreme 3D Tilted Macro Dark-Mode macOS Window**: True 3D camera swooping low over a hyper-detailed `2560×1440` dark-mode app workspace (macOS traffic lights, workspace sidebar selection pill, cascading PR/review/issue rows with live `+148 −32` diffs and tiny semantic status dots). Calibrate `camPos[0]` (`~-0.88 → +0.14`) so the traffic lights & sidebar are cleanly framed at entry before the focal plane glides across the feed.
5. **Act 5 (`17.8–22.0s`) — Monochrome Orbital Platinum Ring & Brand Lockup**: Pitch obsidian void, whisper-thin `1px` silver orbital arc tracing cleanly around the official pure-white product SVG mark + clean horizontal wordmark + tracked subtitle (`PLAN · BUILD · SHIP`).

## 4. Technical & Low-RAM Render Contract (16 GB Mac Safe)

- **WebGL2 Shader (`references/linear_v2_reference.html`)**:
  - Standard 6-vertex fullscreen quad VBO (`in vec2 aPos;`), strict top-down GLSL ES 3.00, zero reserved keywords (`active`, `sample`, `filter`, etc.).
  - Exact ray-plane intersection in local rotated coordinates yielding true hit distance `tHit` -> physical Circle of Confusion `cocPx = clamp(abs(tHit - focusZ) * aperture, 0.0, 26.0)` -> 16-tap Golden-Angle Vogel spiral disk bokeh + depth darkness falloff (`exp(-max(tHit - focusZ - 0.18, 0.0) * 1.15)`) + 35mm monochrome micro-grain (prevents dark gradient banding!).
- **Audio Synthesis (`scripts/synth_linear_monochrome_22s.py`)**: Restrained Nordic felt-piano harmonics (Nils Frahm / Olafur Arnalds restraint — NEVER cheesy EDM/synth-wave!), warm analog sub-pulse, and Swiss-watch mechanical relay micro-clicks synced to slab locks & UI row cascades (`48 kHz` stereo, strictly 1D/2D NumPy, `RMS ~ -13.5 to -15 dBFS`, `Peak < -1.0 dBFS`, `0` clipping).
- **Mandatory 16-Frame Visual QA**: Capture 16 frames across all 5 Acts via `~/.gemini/config/skills/apple-commercial-launch-film/scripts/render_parallel_cdp.mjs` (`--workers 2 --format png`), tile via `prep_footage_and_qa.py --sheet`, and visually inspect EVERY frame with `read_file` before committing to full render.
- **Serial Low-RAM Full Render**: `--workers 2 --format jpeg --frames all --total 1320`, mux via `ffmpeg` (`libx264 -crf 15 -preset medium -pix_fmt yuv420p -movflags +faststart`, `aac 256k 48kHz stereo`), verify with `ffprobe`, and delete `frames/`, `qa_frames/`, and `.wav` immediately.

## 5. Bundled Reference Template & Audio Script

- [references/linear_v2_reference.html](./references/linear_v2_reference.html) — Verified 5-Act Linear Releases & Reviews film with 2560×1440 board canvas + WebGL2 3D Ray-Plane & 16-Tap Vogel Bokeh DOF engine.
- [scripts/synth_linear_monochrome_22s.py](./scripts/synth_linear_monochrome_22s.py) — 22.00s Nordic minimalist felt-piano, warm analog sub-pulse & precision mechanical relay foley synth.
