> **Style Pack ID**: `16-editorial-data-explainer`  
> **Category**: Brand & Editorial  
> **Aesthetic Benchmark (Inspired by)**: Vox Journalism Paper-Cutout Explainer  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Vox / NYT Editorial Paper-Collage & Data Explainer Film (`1080p 60fps · Pure WebGL2`)

Produce broadcast-grade **Vox Explained × NYT Visual Journalism** paper-collage & animated data-storytelling explainers in **100% pure local code (zero AI video credits)**, pairing a tactile **WebGL2 Archival Paper-Fiber & 3D Tabletop Tilt Engine** with **12fps Stop-Motion Hand-Drawn Annotations**, **Vox Rounded Dark-Desk Editorial Chart Boards**, and **Suno Pro MCP Marimba/Pizzicato Documentary Groove + Paper-Desk Foley**.

## 1. Visual & Editorial Laws (Calibrated Against Official Vox Explainers)

NEVER build flat corporate PowerPoint slides! Real Vox visual journalism pairs **two alternating physical tactile worlds**:

1. **World A — Archival Broadsheet Newsprint Drafting Desk (`#EFECE4`)**:
   - Multi-column Georgia serif newspaper clippings (`THE DAILY CHRONICLE`), faint millimeter drafting grid, halftone dot-pattern archival mini-diagrams, inverted charcoal-black masthead strips (`#1B1B1D`) accented with a vertical **Vox Highlighter Yellow (`#F6D83B`)** left stripe, and live sweeping **felt-tip highlighter strokes** drawn UNDER ink text (authentic multiply look).
   - **Tactile Cardstock Paper Cutouts**: Proportional scale comparison blocks (`1×`, `100×`, `10,000×`) slapping onto the drafting desk with angled drop shadows (`shadowBlur 24, offsetY 14`), slight handmade rotation jitter (`12fps` boil), and translucent coral masking-tape corner detail.
   - **Dynamic Banner Width Rule (QA Lesson!)**: Always size inverted black editorial headline strips via `Math.ceil(ctx.measureText(hdrText).width) + 74` so bold italic serif text NEVER overflows its black banner box!
2. **World B — Official Vox Dark Data-Journalism Desk (`#172425`) + Rounded Colored Chart Boards**:
   - Directly modeled on *How coronavirus charts can mislead us*: float generous `30–34px`-radius colored editorial boards over the deep charcoal-teal studio desk with a subtle top-right italic serif desk watermark (`DataDesk`):
     - **Slate Teal (`#2A677B`)**: Single hero chart board with translucent peer trajectories + bold **Vox Yellow (`#F6D83B`)** hero curve.
     - **Side-by-Side Split Comparison**: Left **Editorial Plum (`#4C3F5C`, `LINEAR` pill)** vs Right **Editorial Forest Green (`#285B46`, `LOGARITHMIC ×10` pill)** plotting the exact same dataset so the visual contrast tells the story with zero voiceover needed!
   - **Camera Punch-In Safety (QA Lesson!)**: Keep split-board editorial punch-in zoom restrained (`1.0 → 1.055`, NOT `1.15`) so outer right-aligned axis labels (`Each step = ×10`) never clip at the 1080p edge.
3. **12fps Stop-Motion Boiling Hand-Drawn Annotations**:
   - Quantize procedural jitter to **`12fps` (`boil = Math.floor(frameIdx / 5)`)** on hand-drawn coral-pink (`#F26C86`) marker ovals (`drawBoilCircle`), curved arrows (`drawBoilArrow`), highlighter edges, and paper-cutout tilts — giving every frame unmistakable handmade After Effects craft!
4. **WebGL2 Archival Paper-Tooth & Tabletop Perspective Post-Pass**:
   - Applies subtle **3D homography tabletop tilt** (`u_tilt = 0.65`) during the Act 1 newspaper glide, `0.35px` offset print registration, `12fps` boiling rag-paper fiber texture (`0.042` on newsprint, `0.024` on dark desk), and warm overhead studio desk-lamp vignette.

## 2. Standard 5-Act Visual Journalism Structure (`25.00s · 1,500 Frames · 112.5 BPM`)

Lock every highlighter swipe, board split, paper cutout slap, and punch-in directly to the exact `suno.audio-analysis` downbeats:

- **Act 1 (`Bars 1–2`, Newsprint Desk)**: Slow 3D tilted glide over broadsheet newspaper clipping → two live **Vox Yellow highlighter swipes** (`Bar 1.2`, `Bar 2.1`) → bold italic inverted black headline strip slaps in (`Bar 2.3`, e.g., `THE EXPONENTIAL TRAP`).
- **Act 2 (`Bars 3–4`, Dark Studio Desk)**: Slate-Teal rounded editorial chart board animates the main curve + translucent peers → `Bar 4.1` 12fps hand-drawn coral oval & arrow callout highlighting the misleading flat zone (`"Looks flat for 6 years..."`).
- **Act 3 (`Bars 5–7`, Section C Peak — Side-by-Side Split)**: Single chart splits into **Plum `LINEAR` vs Forest Green `LOGARITHMIC ×10`** side-by-side boards → hand-drawn annotations on both boards → `Bar 7.1` gentle `1.055×` punch-in + yellow editorial ribbon (`"SAME DATA. DIFFERENT STORY."`).
- **Act 4 (`Bars 8–10`, Archival Newsprint Desk)**: Tactile cardstock cutouts slap onto the gridded desk on beats (`1×` tiny square with red leader arrow → `100×` teal block → `10,000×` towering Vox Yellow monolith with coral tape) → `Bar 10.1` bold italic takeaway sentence with boiling coral underline.
- **Act 5 (`Bars 11–12+`, Natural Outro)**: Tilted Vox Yellow square behind bold italic Georgia masthead (`The Data Desk`) + black stamp (`EXPLAINED`) + clean data source colophon over living 12fps paper fiber.

## 3. Suno Pro MCP Documentary Groove & Paper-Desk Foley Protocol

1. **Generate Intelligent Journalistic Groove via Suno Pro MCP**:
   - `model: "v6"`, `instrumental: true`, `duration: 24`, `duration_strict: false`
   - `controls: { weirdness: 0.16, style_influence: 0.85, variety: 0 }`
   - `style: "Vox Explained documentary explainer music, steady 112 BPM 4/4 time, curious intelligent journalistic groove, crisp wooden marimba and plucked pizzicato strings pattern, dry tight brushed snare and subtle finger-snap percussion, warm acoustic upright bassline, clean modern podcast and NYT visual journalism production, rhythmic crisp momentum from second 0"`
   - `negative_style: "vocals, singing, EDM, dubstep, heavy bass drop, rock guitar, sad piano, dark horror, irregular tempo, tempo changes, heavy reverb"`
2. **Tactile Paper-Desk Foley (`scripts/make_audio_vox_v2.py`)**:
   - Align recording/WAV to exact `audio-analysis` Bar 1 downbeat (`±4ms`), normalize BGM to `-15.5 dBFS` RMS.
   - Layer crisp dry editorial foley: felt-tip highlighter swipes (`1.1–4.2 kHz` bandpassed paper friction), cardstock desk slides (`420–2900 Hz`), and tactile paper-cutout slaps synced to every cutout block landing.
   - Always deliver BOTH **Master MP4 (Groove + Paper/Marker Foley)** and **BGM-Only MP4 (`-c:v copy`)**.

## 4. Technical Guardrails & Mandatory QA

- **ANGLE / Metal WebGL2 Safety**: Fullscreen 6-vertex VBO (`in vec2 aPos;`), ZERO GLSL ES 3.00 reserved keywords (`active`, `sample`, `input`, `output`, `filter`, `smooth`), deterministic `window.setFrame(frameIdx)`.
- **Mandatory 16-Frame Visual QA**: Capture 16 frames covering newspaper highlighter swipes, black banner slap, single teal chart + coral circle, side-by-side Linear vs Log split + punch-in, all 3 paper cutout slaps + takeaway underline, and final sign-off (`--workers 2 --format png`), inspect both `qa_sheet.png` and full-res hero frames via `read_file` to catch any banner overflow or zoom clipping!
- **16 GB Mac Render Discipline**: Render serially with `--workers 2 --format jpeg`, mux with `libx264 -preset slow -crf 15 -pix_fmt yuv420p -movflags +faststart` + `aac 256k 48kHz stereo`, verify `ffprobe` & `volumedetect`, and immediately delete `frames/` and `qa_frames/`.

## Reference Implementation & Scripts

- Reference 1080p60 Vox Editorial Data Explainer: [style5_vox_v2_1080p60.html](references/style5_vox_v2_1080p60.html)
- Documentary Groove & Tactile Paper/Marker Foley Script: [make_audio_vox_v2.py](scripts/make_audio_vox_v2.py)
