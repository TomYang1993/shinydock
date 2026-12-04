> **Style Pack ID**: `12-monochrome-ink-blocks`  
> **Category**: Brand & Editorial  
> **Aesthetic Benchmark (Inspired by)**: Notion Archival Ink & Modular Blocks  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Notion Monochrome Ink-Line Illustration & Modular Building-Blocks Film (`40.65s · 14 Shots · 1080p60`)

Direct and render Notion–grade archival monochrome ink-line illustration and modular workspace launch films in pure local code (HTML5 Editorial Ink & Modular UI Engine + WebGL2 12fps Paper-Tooth & Ink-Boil Compositor + Python C-Major Tactile Wood-Block & Key-Tap Foley Mixer). Zero Blender, zero AI video credits.

## 1. Visual DNA & Design Discipline

- **Archival Cotton Paper + Crisp Carbon Ink Palette**:
  - Primary Canvas: `#FFFFFF` crisp archival sheet with subtle WebGL2 warm paper-tooth micro-grain.
  - Warm Notion Sidebar & Callout Surface: `#F7F6F3`, hairline dividers `#E6E4DF`, muted metadata `#787774`.
  - Primary Carbon Ink: `#191919` (never washed-out gray for headlines or ink outlines).
  - **5 Disciplined Editorial Spot Accents** (used sparingly for status pills, active drags, highlighter strokes, and spot washes — never noisy gradients):
    - Notion Crimson `#E03E3E` (editorial highlighter underline, Timeline Today needle, `Launch Day`, `01 · WIKI`)
    - Notion Blue `#2383E2` (2-column vertical drop guide, active lifted card border, checked checkboxes, `02 · PROJECTS`)
    - Notion Emerald `#0F7B6C` (`Shipped ✓`, `iOS Widget`, `03 · DOCS`)
    - Notion Violet `#6940A5` (`✦ Ask AI` prompt bar, Notion AI sparkle wash, `04 · NOTION AI`)
    - Warm Mustard `#DFAB01` (lightbulb wash, top Lego hero brick)
- **WebGL2 12fps Ink-Boil & Archival Paper Shader**:
  - Sample `floor(u_time * 12.0)` to introduce a subtle, authentic `0.6–0.9px` hand-drawn ink micro-boil (organic stop-motion illustration feel) layered with ultra-fine warm cotton-paper grain and gentle edge vignette, keeping UI typography razor-readable at 1080p.
- **Bespoke Monochrome Ink Illustration & Causal Interaction Guardrails (QA-Verified)**:
  - **Proportional Stroke & Stud Scaling**: Inside `drawInkBlocks(cx, cy, s, ink, spot)`, scale `lineWidth`, corner radius, and top Lego studs proportionally to `s` (`studW = s * 0.16`, `studH = s * 0.08`, `lw = max(2.2, s * 0.032)`) so the icon stays crisp both as a tiny `s = 34` page icon and a `s = 130` hero interstitial.
  - **Unique Illustration Per Interstitial**: Never repeat the same illustration across title cards — use `drawInkLightbulb` for Shot 1 (`One workspace. Every team.`), `drawInkBlocks` for Shot 4 (`Build like Lego.`), and `drawInkSparkle` (4-point Notion AI star + orbiting micro-stars) for Shot 8 (`Meet your AI co-writer.`).
  - **Distinct Team-Member Ink Avatars**: `drawInkFace(cx, cy, r, variant)` renders 4 distinct Notion-style monochrome editorial hairstyles (Maya: sleek bob fringe; Leo: tousled hair + round editorial glasses; Sora: curly ink puff bangs; Kai: side-swept fringe) consistently across Table, Kanban Board, and Connected Workspace Panorama.
  - **100% Causal Cursors & Unobstructed Text**:
    - External `⋮⋮` 6-dot drag handles sit uniformly `-24px` outside each block's left edge so internal card padding (`+34px`) is identical and the cursor never collides with block titles.
    - During Kanban card drags, lock the cursor cleanly onto the right header area (`cardX + cardW - 48, cardY + 40`) so card title, date tag, and owner avatar stay 100% readable throughout the drag.
    - Dynamically update Kanban column badge counts (`IN PROGRESS · 2 → 1`, `SHIPPED ✓ · 1 → 2`) the exact frame the card lands.

## 2. 14-Shot Beat-Locked Director's Cut Structure (`40.65s · 122.0 BPM · 2,439 frames`)

Lock emotional pacing directly to the jazz-piano track's groove lift (`7.20s`), breath dip (`22.00s`), bright build (`23.30s`), dramatic pause (`31.80s`), celebratory peak (`33.00–39.20s`), and warm cadence fade (`39.20–40.65s`):

1. **Shot 1 (`0.00–3.20s`)**: Archival paper open — `drawInkLightbulb` springs in with mustard spot wash, live monospace/sans typing `One workspace. Every team.|`, and a hand-drawn crimson underline sweeping beneath `Every team.`.
2. **Shot 2 (`3.20–7.20s`)**: Live **`/` Slash Command Menu** inside the `Product Launch Q4` page — types `/table`, opens floating popover, cursor glides straight onto `Table view`, clicks (`5.40s`), and spring-inserts a live Milestone Table block.
3. **Shot 3 (`7.20–10.80s` — Groove Lift #1)**: **6-Dot `⋮⋮` Drag → 2-Column Split** — cursor grabs `02 · Launch Checklist` by its external `⋮⋮` handle, lifts it with blue outline + shadow, illuminates the glowing Notion Blue vertical `2-COLUMN DROP` rail beside `01 · Product Brief`, and drops to snap both blocks side-by-side (`9.55s`).
4. **Shot 4 (`10.80–12.40s`)**: Editorial Ink Interstitial — proportionally scaled 3-brick `drawInkBlocks` + **`Build like Lego.`** + pill `BLOCKS · COLUMNS · TEMPLATES`.
5. **Shot 5 (`12.40–14.40s`)**: **Database View 1 — Table** (`Design System v3`, `iOS 18 Widget`, `Launch Film`, `API v2 Docs` with status pills & 4 distinct ink faces) → cursor clicks **`Board`** tab (`14.35s`).
6. **Shot 6 (`14.40–18.20s`)**: **Database View 2 — Kanban Board** — cursor grabs `Launch Film` from `IN PROGRESS`, hovers over dashed blue drop target in `SHIPPED ✓`, and drops (`16.80s`) flipping badge counts (`2→1` / `1→2`) and tag (`FINAL QA → SHIPPED ✓`).
7. **Shot 7 (`18.20–22.00s`)**: **Database Views 3 & 4 — Timeline Gantt → Calendar** — horizontal sprint bars grow across `OCT / NOV / DEC 2026` with crisp crimson Today needle → cursor clicks **`Calendar`** tab (`20.30s`) revealing the 4-week milestone grid with `Launch Day 🚀` on day `13`.
8. **Shot 8 (`22.00–23.30s` — Breath Dip)**: Editorial Ink Interstitial — bespoke `drawInkSparkle` + **`Meet your AI co-writer.`** + pill `NOTION AI · CONNECTED BRAIN`.
9. **Shot 9 (`23.30–27.20s` — Bright Build)**: **Notion AI Prompt & Live Checkboxes** — violet `✦ Ask AI` bar types query, streams `Launch Readiness Summary` card from 14 workspace docs, and cursor steps down clicking Checkbox #1 (`25.60s`) & Checkbox #2 (`26.30s`) with live strikethroughs.
10. **Shot 10 (`27.20–31.80s`)**: **Connected Workspace Panorama** — camera zooms smoothly out over subtle dot-grid paper revealing 4 ink-bordered pillar cards (`01 · WIKI`, `02 · PROJECTS`, `03 · DOCS`, `04 · NOTION AI`) with hard black ink drop-shadows, 4 unique ink portraits, and dashed black ink connectors converging on the central 3D isometric **`N` Cube**.
11. **Shot 11 (`31.80–33.00s` — Big Dramatic Breath `-23.2 dB`)**: Pitch-black `#141414` high-contrast polarity flip — crisp white-ink inverted 3D isometric **`N` Cube** pulses calmly above `READY TO BUILD?`.
12. **Shot 12 (`33.00–35.00s` — Celebratory Peak)**: 4-Beat Monochrome Word Strobe (`0.49s` each: `WRITE.` red bar, `PLAN.` blue bar, `ORGANIZE.` emerald bar, `PLAY.` violet bar).
13. **Shot 13 (`35.00–37.60s`)**: Fast Ink Building-Blocks Montage — modular paper cards & 3D `N` cube assemble energetically in sync with the piano peak.
14. **Shot 14 (`37.60–40.65s` — Warm Cadence Resolution)**: Archival white lockup — iconic 3D isometric **`N` Cube** + **`Notion`** (`Write, plan, organize, play.`) + 4 crisp pill tags (`DOCS · WIKI · PROJECTS · NOTION AI`) settling into warm silence.

## 3. 40s 122 BPM C-Major Audio & Tactile Foley Protocol

- **Suno Pro V6 Prompting (`duration: 40, duration_strict: true`, ZERO artist/brand names)**:
  - `upbeat minimalist acoustic jazz piano and upright bass trio, 122 BPM, C major, crisp playful wooden percussion, gentle brushed snare, warm felt piano staccato chords, witty charming editorial studio commercial groove, bright rhythmic lift at 7s, airy sparse piano breath at 22s and 32s, joyful uplifting finale from 33s to 39s resolving warmly on a clean C major ninth chord fading gently to silence by 40.5s, pristine dry acoustic recording, instrumental only, no vocals`
  - Auto-screen takes with `suno.audio-analysis` (target `>95% instrumental`, `piano + jazz` dominant) and present ONLY the single cleanest winner to the user; ask before spending a Suno download credit (`confirm: true`) or let the user record locally.
- **C-Major Tactile Paper & Wooden-Block Foley (`scripts/make_audio_notion.py`)**:
  - Soft mechanical typewriter key taps during Shot 1 & Shot 9 typing, crisp wood-block Lego snaps on Slash Menu insert / 2-column drop / Kanban drop, gentle paper-swish whooshes on Database view switches, clean C-major marimba/bell ticks (`C5 / E5 / G5 / B5 / C6`) on AI checkboxes and finale lockup.
  - Export BOTH `*_master.wav` (`~-16.5 to -17.0 dB` RMS, peak `<-2.5 dB`) and `*_bgm_only.wav`.

## 4. Mandatory QA & 16 GB Mac Render Pipeline

1. **Hook Contract**: Always expose `window.setFrame = window.renderFrame = window.__RENDER_FRAME` and guard live RAF playback with `if (!new URLSearchParams(location.search).get('capture'))`.
2. **16-Frame Interactive QA**: Capture PNGs spanning all 14 shots (`120,285,360,520,600,695,820,1010,1180,1275,1350,1560,1780,1945,2040,2340`), stitch 4×4 `qa_sheet.png`, and visually inspect `qa_sheet.png` + full-res hero frames (`Slash Menu`, `2-Column Drag`, `Kanban Drag`, `Notion AI`, `Connected Workspace Panorama`, `Finale`) via `read_file`.
3. **Serial Render & Dual-Master Mux (`--workers 2` Safety Cap)**:
   ```bash
   node ../../scripts/render_parallel_cdp.mjs \
     --html <project>/style22_notion_1080p60.html \
     --out <project>/frames \
     --width 1920 --height 1080 --workers 2 --format jpeg \
     --total 2439 --frames all
   ```
   Encode `*_1080p60.mp4` (`libx264 -preset slow -crf 15 -pix_fmt yuv420p -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart -shortest`), stream-copy (`-c:v copy`) for `*_bgm_only_1080p60.mp4`, delete `frames/` and `qa_frames/` immediately, and verify via `ffprobe` + `ffmpeg -af volumedetect`.

## 5. Reference Implementation Included

- Reference WebGL2 12fps Ink-Boil + 14-Shot Notion Modular Workspace Engine: [style22_notion_1080p60.html](references/style22_notion_1080p60.html)
- Verified 16-Frame QA Contact Sheet: [qa_sheet.png](references/qa_sheet.png)
- C-Major Paper & Wood-Block Tactile Foley Mixer: [make_audio_notion.py](scripts/make_audio_notion.py)
