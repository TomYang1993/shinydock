> **Style Pack ID**: `09-repo-showcase-grid`  
> **Category**: SaaS & AI Tools  
> **Aesthetic Benchmark (Inspired by)**: Studio-White Open-Source Film + 6-Panel Grid  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# GitHub Repo Boutique Showcase Film (`30s 16:9 HD + 6s 2×3 Grid`)

Transform any GitHub repository (`https://github.com/<owner>/<repo>`) into an Apple / Ordinary Folk / Allo-grade paired launch film set in **100% pure local code (zero AI video credits)** — showcasing the repository's **real live assets** inside a single deterministic HTML/CSS/SVG master timeline that outputs both a 30-second HD film and a 6-second 2×3 staggered showcase grid.

## Non-Negotiable Anti-AI-Slop Aesthetic Constitution

1. **82% Calm Studio Off-White (`#F6F8FA`)**: Keep ~70% generous negative space, calm medium-weight (`500`) single-color dark ink (`#0B0C0E`), and clean soft shadows.
2. **Zero AI Tech Clichés**: NEVER use dark-navy radial glow backgrounds, dot-grid cyber textures, glowing pill badges (`GITHUB · 2.1K`), neon strikethrough lasers, colored highlight words inside sentences, glassmorphism stat dashboards, or HUD viewfinder brackets.
3. **One Disciplined Darkroom Cut**: Reserve warm matte espresso darkroom (`#100E0C` with subtle warm ambient edge vignette) strictly for the final 5.4s (`m738–m899`) brand lockup & open-source sign-off.
4. **100% Real Repo Media — Live In-Frame**: Never draw fake abstract UI placeholders when the repo has real previews, GIFs, screenshots, or demo clips. Convert animated GIFs into **deterministic horizontal PNG sprite strips** so every GIF plays live and smoothly inside cards, pills, and chat results with zero frame-rate jitter.

## Prerequisites

- `ffmpeg` & `ffprobe`, `python3` (`Pillow`, `numpy`), `node` v22+ (native `fetch` & `WebSocket`), local Google Chrome / Chromium.

## End-to-End 6-Stage Production Pipeline

### Stage 1 — Repository Intake & Real Asset Harvesting

1. Inspect the repository via GitHub API / `README.md` (`curl` / `gh`): extract exact repo name, tagline, star count, license, primary capabilities, install/usage command, and all visual assets (`docs/previews/*.gif`, `assets/*.png`, demo `.mp4`s, screenshots).
2. Create a clean project folder in the active workspace: `<workspace>/<repo_slug>_film/assets/`.
3. Download 4–10 of the repo's strongest real visual previews into `assets/`.
4. Run the bundled asset preparation script to convert all animated `.gif` files into deterministic horizontal PNG sprite strips (`*_strip.png`) + thumbnails (`*_thumb.png`), extract representative stills from any `.mp4` demos, and generate `_assets_sheet.png`:
   ```bash
   python3 ~/.gemini/config/skills/github-repo-showcase-film/scripts/prep_repo_assets.py \
     --dir <work_dir>/assets --max-frames 18 --tile-size 240
   ```
5. Inspect `_assets_sheet.png` via `read_file` and record each strip's **exact frame count and aspect ratio (`W×H`)** printed by the script so `setSprite()` matches every asset 1:1 with zero stretching or double-tile artifacts.

### Stage 2 — Storyboard Mapping (8-Beat `30.00s` Master + `6.00s` 2×3 Grid)

Read [references/storyboard_8beat_30s.md](./references/storyboard_8beat_30s.md) for the complete `900-frame @ 30fps` choreography map:
- **Beats 1–3 (`m000–m245`, `0.0–8.2s`)**: Physical mascot bounce + brand stamp drop → `Headline [Mascot] Headline` → `One-line [3 live mini-assets · Tag] Pill` springing open and pushing words apart.
- **Beat 4 (`m246–m413`, `8.2–13.8s`)**: 4-card Live Showcase Shelf with sequential spotlight focus (`stc0 → stc1 → stc2 → stc3`) and dynamic caption updates.
- **Beat 5 (`m414–m587`, `13.8–19.6s`)**: 5A Vertical/Hero Feature Trio (`pc0..pc2`) → 5B Flagship Interactive/Gallery Feature Frame.
- **Beat 6 (`m588–m737`, `19.6–24.6s`)**: Authentic light-mode macOS App / Chat / CLI window (`发句话直接出图` / real install command `owner/repo` on a single crisp line without orphan wraps) → continuous camera zoom-in (`scale 1.0 → 1.46`, sidebar smoothly fading out) → live-animating output result card!
- **Beats 7–8 (`m738–m899`, `24.6–30.0s`)**: Hard cut to warm matte espresso darkroom (`#100E0C`) → brand icon slides left revealing optically dead-centered wordmark → `开源免费 [White Mascot] Product Name` + subtle footer (`github.com/owner/repo · stars · license · author`) + playful blink.

### Stage 3 — Synthesize Paired 30s & 6s Audio Masters

Run the bundled Rhodes + Kalimba + tactile foley generator (creates both the 30.00s full frame-synced master and the 6.00s upbeat grid soundtrack):
```bash
python3 ~/.gemini/config/skills/github-repo-showcase-film/scripts/synth_repo_film_audio.py \
  --out30 <work_dir>/audio_30s.wav \
  --out6  <work_dir>/audio_6s.wav \
  --key G --bpm 112
```

### Stage 4 — Build Single-Source Dual-Mode HTML Film

Create `<work_dir>/<repo_slug>_30s.html` driving **BOTH** `mode=single` (`1280×720`, `2.0x` scale of `640×360` logical stage) and `mode=grid` (`1078×928`, 2×3 staggered panels at `PANEL_OFFSETS = [0, 144, 288, 432, 576, 720]`):
- **CRITICAL SCALING INVARIANT**: Every `.panel-slot` MUST wrap its scenes inside `<div class="panel-inner">` (logical `640×360` with `transform-origin: 0 0`), scaled `2.0` in single mode and `0.789` in 2×3 grid mode. Omitting `.panel-inner` breaks HD and grid scaling!
- **Deterministic `window.setFrame(k)`**: Updates all 6 panels (or active single panel) synchronously with `setSprite(el, frame, frameCount, boxW, boxH, fps)` — zero `Date.now()` or unsynced CSS `@keyframes`.
- **Single-Line Chat Bubbles**: Keep install/prompt text inside Beat 6 concise (`owner/repo` rather than long wrapping URLs) so no single orphan word wraps awkwardly.

### Stage 5 — Mandatory Dual-Mode Visual QA & Polish

Capture 12 single-mode keyframes (`1280×720`) + 4 grid-mode keyframes (`1078×928`) in ~1.5 seconds:
```bash
node ~/.gemini/config/skills/github-repo-showcase-film/scripts/render_repo_film.mjs \
  --html <work_dir>/<repo_slug>_30s.html --out <work_dir>/qa_30s_frames \
  --width 1280 --height 720 --query "capture=1&mode=single" \
  --frames "65,110,205,285,365,450,545,610,675,718,796,860"

node ~/.gemini/config/skills/github-repo-showcase-film/scripts/render_repo_film.mjs \
  --html <work_dir>/<repo_slug>_30s.html --out <work_dir>/qa_grid_frames \
  --width 1078 --height 928 --query "capture=1&mode=grid" \
  --frames "0,50,110,160"
```
Build `qa_30s_sheet.png` (4×3) and `qa_grid_sheet.png` (2×2) with `prep_repo_assets.py --sheet`, inspect BOTH via `read_file`, and polish any spacing, aspect-ratio, bubble-wrap, or Beat 7 optical centering issues before full render.

### Stage 6 — Parallel Full-Frame Render, FFmpeg Mux & Cleanup

1. Render all **900 single-mode frames** (`1280×720`) and **180 grid-mode frames** (`1078×928`) via 4 parallel workers (~15–20s total!):
   ```bash
   node ~/.gemini/config/skills/github-repo-showcase-film/scripts/render_repo_film.mjs \
     --html <work_dir>/<repo_slug>_30s.html --out <work_dir>/frames_30s \
     --width 1280 --height 720 --workers 4 --format jpeg \
     --query "capture=1&mode=single" --frames all --total 900

   node ~/.gemini/config/skills/github-repo-showcase-film/scripts/render_repo_film.mjs \
     --html <work_dir>/<repo_slug>_30s.html --out <work_dir>/frames_grid \
     --width 1078 --height 928 --workers 4 --format jpeg \
     --query "capture=1&mode=grid" --frames all --total 180
   ```
2. Mux both MP4s (`-c:v libx264 -pix_fmt yuv420p -crf 16 -c:a aac -b:a 192k -ar 48000 -ac 2 -shortest -movflags +faststart`):
   - `<work_dir>/<repo_slug>_directors_cut_30s_16x9.mp4`
   - `<work_dir>/<repo_slug>_directors_cut_6s_grid.mp4`
3. Verify exact duration (`30.000s` & `6.000s`) and streams via `ffprobe`, remove temporary `frames_*`, `qa_*_frames`, and `.wav` files, and deliver clickable `file://` links to both MP4s, QA contact sheets, and editable HTML/audio sources.
