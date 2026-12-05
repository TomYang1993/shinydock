> **Style Pack ID**: `01-kinetic-rsvp-launch`  
> **Category**: SaaS & AI Tools  
> **Aesthetic Benchmark (Inspired by)**: Apple "Don't Blink" 150 BPM Kinetic  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Apple Commercial Launch Film (`1080p 60fps · 150 BPM`)

Produce commercial-grade Apple / Leica / Silicon Valley launch films by pairing **exact integer-frame 150 BPM audio-visual choreography** with **zero-drift photorealistic studio footage** (via Renoise) or **hardware-accelerated WebGL2 GLSL optical shaders**, rendered deterministically at `1920×1080 @ 60fps` via 4-worker parallel headless Chrome CDP.

## Core Principles (Non-Negotiable Anti-AI-Slop Constitution)

1. **Zero AI-Template Clichés**: NEVER use dark-navy radial glow backgrounds, dot-grid tech meshes, glowing neon pill badges (`GITHUB · 2K`), glowing neon strikethrough lasers, glassmorphism dashboard cards, or HUD corner brackets.
2. **Authentic Cupertino Color Grammar**: Stark Pure White (`#FFFFFF`), Pitch OLED Black (`#000000`), Seamless Apple Studio White (`#F5F5F7` — always edge-sampled to match stills seamlessly), International Vermilion/Coral (`#FF4524` / `#FF3B30`), Klein Blue (`#007AFF`), Apple Acid Green (`#30D158`).
3. **Audio-First Exact Integer-Frame Math (`150 BPM @ 60fps`)**:
   - `1 bar (4 beats) = 1.600 s = 96 frames`
   - `1 beat (1/4)    = 0.400 s = 24 frames`
   - `1/2 beat (1/8)  = 0.200 s = 12 frames` (exact 200ms RSVP human reading sweet spot!)
   - `1/4 beat (1/16) = 0.100 s =  6 frames` (rapid colorway/snare-roll strobe)
   - `20 bars         = 32.000 s = 1,920 frames` — **0.0 ms audio-visual drift**.
4. **Product Fused Into Typography (Never Just Words Alone)**: Intercut 12-frame RSVP cards directly with 0.4s–1.5s real studio macro sweeps, colorway flashes, track-matte letter punch-throughs (e.g. flying through the center `O` of the product name into the lens/core), and a mid-film **deadpan silence comedy brake** rooted in the product's signature trait.

## Prerequisites

- `ffmpeg` & `ffprobe`, `python3` (`numpy`, `Pillow`), `node` v22+ (built-in `fetch` & `WebSocket`), local Google Chrome (Apple Metal WebGL2 supported automatically).
- Optional (for Mode A photorealistic hardware footage): Renoise MCP (`renoise_renoise`). Always read the `model-routing` skill and follow Renoise credit-estimation rules before generating.

## End-to-End 6-Stage Production Pipeline

### Stage 1 — Concept Brief & Asset Mode Selection

Clarify (or propose cleanly if open-ended):
- **Subject**: Real product/repo, or fictional flagship hardware (name, key physical hero detail, 3 finishes, 1 deadpan "Wait — where is X?" trait, headline price/launch line).
- **Asset Mode**:
  - **Mode A — Hybrid Renoise Photorealistic Hardware (Recommended for Physical Products)**: Zero-drift studio product stills + 3 short macro/turntable clips cut directly into the 150 BPM 60fps HTML engine.
  - **Mode B — Pure-Code WebGL2 GLSL Shaders (0 Credits)**: Real-time raymarched brushed titanium, WWDC Liquid Glass Snell refraction + RGB chromatic dispersion, OLED optics, and `24fps vs 60fps` split demo.
  - **Mode C — Real Software / Open-Source Assets (0 Credits)**: Authentic light-mode macOS UI zoom + real repo GIF/PNG sprite strips on studio off-white `#F6F8FA`.

Create a clean working folder inside the active workspace: `<workspace>/<product_slug>_launch/`.

### Stage 2 — Asset Production (Mode A: Two-Stage Zero-Drift Renoise Lock)

Skip to Stage 3 if using Mode B or Mode C.

For Mode A, **NEVER generate video clips before locking the product's visual identity in ONE master hero still**:
1. **Check account & models**: Call `get_account` and `list_models` (and read `model-routing` skill).
   - **Pro-tip for user**: Check if the user has active **Unlimited** promotions (e.g. Seedream 5.5, Seedance 2.5, MiniMax H3, Seedance 2.0 Mini). Remind the user that MCP tool calls charge base credits while Unlimited 0-credit mode is only available via the Renoise web UI toggle.
2. **Stage 2.1 — Master Hero Still (1 task first)**:
   - Run `estimate_cost` and confirm credit spend before calling `create_tasks`.
   - Use `gpt-image-2.6-sunburst` (`16:9`) for peak industrial design & crisp micro-engraved product typography (e.g. lens ring engraving) on seamless Apple white studio cyclorama (`#F5F5F7`).
   - Download via `download_results` to `<work_dir>/renoise_assets/hero_main.png` and inspect with `read_file`. Proceed ONLY once the hero still looks genuinely Apple/Leica-grade.
3. **Stage 2.2 — Locked Derivatives + 3 Studio Motion Clips (ALL referencing `@task:<hero_id>`)**:
   - Run `estimate_cost` and get user confirmation before calling `create_tasks`.
   - **3 Locked Stills** (`seedream-5-5` or `seedream-5-0-pro`, `16:9`, ref `@task:<hero_id>`):
     1. Finish 2 (e.g., Space Black — *"Change ONLY the metal body finish; keep identical angle, lens engraving, and background"*)
     2. Finish 3 (e.g., Raw Silver — same angle lock)
     3. Signature Back/Detail View (e.g., pure uninterrupted bead-blasted titanium zero-screen backplate)
   - **3 × 5s Studio Video Clips** (`hailuo-h3` 768p / `seedance-2.0-mini-byteplus` 720p / `seedance-2.5-byteplus`, `16:9`, ref `@task:<hero_id>`):
     1. **Darkroom Macro Sweep + Tactile Mechanism**: Overhead rectangular softbox sweeping brushed bevels → macro glide to physical dial/button depressing.
     2. **Hero Optical / Core Macro**: Dead-center push-in revealing internal moving mechanics (e.g., 9-blade iris opening `f/8 → f/1.4`).
     3. **Apple White Studio 180° Turntable Spin**: Smooth front → razor-thin side profile → clean backplate reveal (serves side profile, deadpan rear joke, and daylight hero!).
4. **Extract Deterministic Frames & Sample Studio Background Hex**:
   ```bash
   python3 ~/.gemini/config/skills/apple-commercial-launch-film/scripts/prep_footage_and_qa.py \
     --assets <work_dir>/renoise_assets \
     --clips clip1.mp4,clip2.mp4,clip3.mp4 \
     --stills hero_main.png,hero_finish2.png,hero_finish3.png,hero_rear.png
   ```
   - Open `stills_qa.png` and `videos_qa.png` via `read_file` to note exact best timestamp frame numbers (`f001..f124`) for every cut, AND record the printed top/bottom background hex codes (`#f2f2f5`, `#e3e2e7`, etc.) so off-centered studio shots composite with **ZERO visible borders**.

### Stage 3 — Synthesize Exact 150 BPM Percussion & Foley Master WAV

Run the bundled 32.00s (`20 bars @ 150 BPM`) audio synthesizer (or customize its foley cue timestamps inside `<work_dir>/synth_audio.py`):
```bash
python3 ~/.gemini/config/skills/apple-commercial-launch-film/scripts/synth_dont_blink_150bpm.py \
  --out <work_dir>/audio_32s.wav
```
Read [references/beat_sheet_150bpm_20bar.md](./references/beat_sheet_150bpm_20bar.md) for the exact bar-by-bar frame map (`f0000..f1919`) locked to every kick, snare, multi-tap clap, dial detent, Leica shutter snap, Bar 11–13 deadpan silence brake, and `31.30s` (`f1878`) closing wink click.

### Stage 4 — Build Deterministic `1920×1080 @ 60fps` Master HTML Engine

Author `<work_dir>/commercial_1080p60.html` following these strict engineering contracts:
1. **Exact `1920×1080` Stage**: Lock `scale(1)` when `?capture=1` is present and hide playback controls.
2. **Async-Safe Deterministic `window.setFrame(f)`**:
   - Returns a `Promise` that awaits `img.decode()` for any still/clip frame before painting onto `<canvas width="1920" height="1080">` (`imageSmoothingQuality = "high"`).
   - For WebGL2 GLSL modes, initialize with `preserveDrawingBuffer: true` and declare all GLSL helper functions top-down before calling them.
3. **Seamless Cyclorama Framing**: When placing an Apple studio title (`top: 64px`) above a centered product still or side-profile frame, set the canvas fill to the exact sampled studio white hex (`#f2f2f5` / `#e3e2e7`) and shift the image down (`offsetY: +84..+108`, `scale: 0.84..0.90`) so title and product never collide and no seam ever appears.
4. **Layer Z-Order Guard**: Keep closing background cards (`z-index: 3`) *below* `#gfxLayer` (`z-index: 4`) so closing vector marks (e.g., the final winking eye) remain cleanly visible above the pricing card.
5. **Follow the 20-Bar Master Architecture** in [references/beat_sheet_150bpm_20bar.md](./references/beat_sheet_150bpm_20bar.md) (Bar 1 Eye/Hook → Bars 2–3 Macro Intercuts → Bar 4 Letter `O` Punch-Through → Bars 5–6 Hero Optical Macro → Bar 7 3-Finish Colorway Flash → Bar 8 Thin Profile → Bars 9–10 Shoot-to-Output Cuts → Bars 11–13 Deadpan Silence Brake → Bars 14–16 Double-Time Spec Blitz + 4-Quad + `3-2-1` → Bars 17–18 Daylight Studio Hero → Bars 19–20 Pricing + `31.30s` Final Wink).

### Stage 5 — Mandatory 16-Frame Visual QA & Surgical Polish

Never render all 1,920 frames blind. First capture 16 representative frames across all 20 bars (~3–4s on 4 workers):
```bash
node ~/.gemini/config/skills/apple-commercial-launch-film/scripts/render_parallel_cdp.mjs \
  --html <work_dir>/commercial_1080p60.html \
  --out <work_dir>/qa_frames \
  --width 1920 --height 1080 \
  --workers 4 \
  --frames "132,180,236,274,356,476,588,612,636,716,800,1115,1170,1390,1640,1840"
```
Assemble a 4×4 contact sheet with `prep_footage_and_qa.py --sheet <work_dir>/qa_frames --out <work_dir>/qa_16_sheet.png` and inspect it via `read_file`. Check:
- Zero text/product overlap (especially on colorway flashes, side profile, deadpan rear reveal, and final hero).
- Zero visible white-box seams on studio backdrops.
- Letter punch-through scales the entire word uniformly around the hole center (zero letter collision).
- Closing icon/eye sits above the white closing card.

Fix any issues in one batch and re-verify affected frames before full render.

### Stage 6 — 4-Worker Parallel 1080p 60fps Render, Mux & Cleanup

1. Render all **1,920 Full HD frames** in ~30 seconds across 4 parallel Metal-enabled Chrome workers (`--format jpeg` at quality 96 for speed + crispness):
   ```bash
   node ~/.gemini/config/skills/apple-commercial-launch-film/scripts/render_parallel_cdp.mjs \
     --html <work_dir>/commercial_1080p60.html \
     --out <work_dir>/frames_1080p60 \
     --width 1920 --height 1080 \
     --workers 4 --format jpeg --frames all --total 1920
   ```
2. Mux with `audio_32s.wav` into commercial H.264 High Profile `1080p 60fps` + AAC `256kbps 48kHz stereo` with `+faststart`:
   ```bash
   ffmpeg -y -loglevel error \
     -framerate 60 -i <work_dir>/frames_1080p60/frame_%04d.jpg \
     -i <work_dir>/audio_32s.wav \
     -c:v libx264 -profile:v high -level 4.2 -pix_fmt yuv420p -crf 15 -preset medium \
     -c:a aac -b:a 256k -ar 48000 -ac 2 \
     -shortest -movflags +faststart \
     <work_dir>/<product_slug>_dont_blink_1080p60.mp4
   ```
3. Verify exact streams and duration (`32.000000s`, `1920x1080`, `60/1`) via `ffprobe`, remove temporary `frames_1080p60/`, `qa_frames/`, and raw `audio_32s.wav`, and deliver clickable `file://` links to the final MP4, QA sheets, and HTML source.
