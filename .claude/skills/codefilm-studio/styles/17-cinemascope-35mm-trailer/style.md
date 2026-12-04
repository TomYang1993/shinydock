> **Style Pack ID**: `17-cinemascope-35mm-trailer`  
> **Category**: Brand & Editorial  
> **Aesthetic Benchmark (Inspired by)**: A24 2.39:1 35mm Cinemascope Trailer  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# A24 CinemaScope 35mm Theatrical Teaser Film (`2.39:1 · 1080p 60fps · Pure WebGL2`)

Produce authentic **A24 Prestige 35mm / VistaVision** theatrical teasers calibrated directly against ***The Brutalist***, ***The Zone of Interest***, and ***Ex Machina*** in **100% pure local code (zero Blender, zero AI video credits)**, fusing **WebGL2 3D Volumetric Brutalist Architecture**, **Kodak Vision3 2383 35mm Optical Emulation**, and **Peak-Synced Prestige Cinema Typography**.

## 1. Visual & 35mm Optical Laws (Festival Cinema Realism)

NEVER ship generic wavy noise or flat digital sans-serif text! Real A24 prestige trailers combine **monumental real-world architectural light & shadow** with **razor-disciplined theatrical typography processed INSIDE the 35mm optical gate**:

1. **True `2.39:1` CinemaScope Aperture + Organic 24fps Gate Mechanics**:
   - Active film aperture: `1920 × 804` (`y ∈ [138..942]`, `scopeHalf = vec2(0.5, 402.0/1080.0)`) framed by pure `#000000` matte bars with subtle `5px` rounded vintage 35mm projector gate corners (`sdfRoundBox`).
   - Quantize projector **mechanical gate weave** (`±0.65px`) and **multi-scale Kodak 500T silver-halide film grain** (heavier in midtones, silky in shadows/highlights) strictly to **`24fps` (`floor(u_time * 24.0)`)** — even though camera motion renders silky smooth at `60fps`!
2. **Composite ALL Titles & Interstitial Cards BEFORE the 35mm Optical Pass**:
   - Render `u_overlayTex` (Studio Mark, *Brutalist* credit ribbon, Crimson Laurel card, Pull-Quotes, Main Title, Billing Block) **before** applying Kodak 2383 red-orange optical halation (`vec3(1.0, 0.24, 0.05)` 8-tap halo on bright luma), ACES/Kodak S-curve tone mapping, anamorphic vignette, and 24fps silver-halide grain! That ensures text feels optically printed onto 35mm celluloid rather than pasted in Premiere.
3. **Three Pure-WebGL2 3D Volumetric Brutalist Architecture Worlds** (with procedural board-formed concrete panel seams & recessed Tadao Ando tie-rod dimples via `concreteTex(p)`):
   - **World 1 — Dark Concrete Corridor & Blinding Arched Sky Portal**: Periodic structural ceiling ribs, wet dark concrete floor specular streak, blinding overcast ivory doorway, 12-step volumetric god-rays & floating dust.
   - **World 2 — Church of the Light Concrete Cathedral**: Cavernous raw concrete sanctuary with a recessed 3D **cruciform skylight aperture** casting diagonal 14-step volumetric golden shafts through dusty air. Re-used in Act 4C as a haunting **eclipsing vertical slit** (`u_slitScale: 0.95 → 0.08`) narrowing into a razor line of burning amber fire!
   - **World 3 — Golden-Hour Monolith Over Mirror-Still Dark Water**: Symmetrical towering concrete monolith with a glowing central vertical slit anchored solidly into a wide submerged concrete plinth (`y = -0.35`, NEVER floating!), mirror-still twilight lake (`FBM` breeze ripples reflecting the golden vertical slit down the dark monolith shadow), Nordic slate-blue-to-molten-amber sky, and an authentic **horizontal amber/cyan anamorphic lens flare streak**.
4. **Signature A24 Prestige Typography Grammar**:
   - **Opening Studio Slide (*The Brutalist*)**: Bold geometric studio monogram (`M24 PRESENTS`) sliding cleanly left as `A FILM BY ...` slides in right along a `2.5px` horizontal architectural bar.
   - **Horizontal Credit Ribbon + Vertical Drop-Line (*The Brutalist*)**: Uppercase cast line gliding cleanly above a razor-thin horizontal white rule connected to a right-aligned vertical drop-line framing supporting cast credits down to the `2.39:1` lower gate.
   - **Full-Screen Cinema Crimson Shock Cut (*The Zone of Interest*)**: Zero-fade hard cut on the loudest orchestral timpani/brass transient (`-4.2 dB`) to pure deep theatrical crimson **`#9C090C`** with a delicate hand-crafted white vector **Festival Laurel Wreath** (`OFFICIAL SELECTION · FESTIVAL DE CANNES · GRAND PRIX`).
   - **Stark Pitch-Black 5-Star Pull-Quote Cards (*The Zone of Interest*)**: Pure `#020202`, single-line tight-tracked condensed quote (`Helvetica Neue 600, 40px`) + tiny right-tucked `★★★★★` and italic Georgia publication credit (`The New Yorker`, `Sight & Sound`).
   - **2-Frame Kodak Film-Burn Splice Flash**: Warm crimson-amber procedural edge light-leak (`u_filmBurn`, `0.22s` exponential burst) slamming into the golden-hour monolith on a major brass crescendo!
   - **Monumental Main Title & Theatrical Billing Block**: Wide-tracked tall serif main title (`scale(0.92, 1.18)`), delicate `#B81216` crimson hairline accent rule, and steel-tall condensed (`scale(0.68, 1.15)`) theatrical billing block + `ONLY IN THEATERS · 35MM & 70MM`.

## 2. Dynamic Peak-Synced 5-Act Theatrical Structure (`26.00s · 1,560 Frames`)

Unlike dance-grid films, A24 teasers lock to **measured orchestral decibel transients & dramatic silence drops** (run a 200ms-window RMS/Peak energy profile on the score before setting timestamps!):

- **Act 1 (`0.00s → Strike #1`)**: Quiet brooding cello/piano opening → Studio Mark opening (`0.00–2.18s`) → Dark Concrete Corridor & *Brutalist* horizontal credit ribbon (`2.18–4.35s`).
- **Act 2 (`Strike #1 → Strike #2`)**: **Thunderous Timpani Strike (`4.35s`)** → Hard shock cut to **Pure Crimson `#9C090C` Festival Laurel (`4.35–6.60s`)** → Upward tilt inside **Concrete Cathedral Volumetric Cross (`6.60–9.60s`)**.
- **Act 3 (`Brass Crescendo Peak`)**: **Strike #3 (`9.60s`)** → Pitch-black 5-Star Pull-Quote #1 (`9.60–10.60s`) → **Strike #4 (`10.60s`)** → 35mm Kodak Film-Burn Splice Flash into **Golden-Hour Water Monolith (`10.60–14.80s`)**.
- **Act 4 (`Sudden Silent Piano Suspense`)**: Hypnotic slow push across the dark water monolith → Pitch-black 5-Star Pull-Quote #2 (`14.80–16.80s`) → **Eclipsing Cruciform Light Aperture (`16.80–19.83s`)** narrowing to a burning amber slit.
- **Act 5 (`Section C Resonant Epilogue`, `19.83–26.00s`)**: Hard cut to cinema black → Monumental **`THE MONOLITH`** main title + crimson rule → steel-tall theatrical billing block fading gracefully to `#000000`.

## 3. Suno Pro MCP Score & Cinema Booth Mastering Protocol

1. **Generate A24 Prestige Orchestral Minimalism via Suno Pro MCP**:
   - `model: "v6"`, `instrumental: true`, `duration: 26`, `duration_strict: false`
   - `controls: { weirdness: 0.2, style_influence: 0.85, variety: 0 }`
   - `style: "A24 prestige cinema teaser score, The Brutalist Daniel Blumberg inspired, 35mm film orchestral minimalism, slow monumental 76 BPM 4/4 pulse, deep resonant solo cello and warm dark brass horn swells, haunting minimalist grand piano single notes, building inexorably with profound low timpani strikes into a breathtaking brass and strings architectural crescendo, sudden dramatic silence release at end, warm analog tape cinema hall recording"`
   - `negative_style: "vocals, singing, choir lyrics, pop beat, EDM, techno, trap hi-hats, upbeat, happy, guitar rock, generic superhero trailer dubstep bwaaah"`
2. **Dynamic Peak Profiling & Cinema Mastering (`scripts/make_audio_a24_v2.py`)**:
   - Profile 200ms RMS/Peak windows on the chosen score to pinpoint exact timpani strikes, brass crescendos, and sudden silent piano drops.
   - Preserve huge theatrical dynamic range (`+5.2 dB` gentle analog tape knee `tanh`, `mean ~ -15.4 dB / peak ~ -3.2 dB`).
   - Add ultra-subtle authentic 35mm cues: faint 24fps cinema booth sprocket flutter (`0.00–2.50s`), key-tuned cinema sub-bass reinforcement (`A1 = 55 Hz` on Crimson Shock Cut & Brass Swell), and a brief 35mm optical splice thump on the film-burn cut.
   - Always deliver BOTH **Master MP4 (Score + Cinema Booth/Sub Cues)** and **Score-Only MP4 (`-c:v copy`)**.

## 4. Technical Guardrails & Mandatory QA

- **GLSL ES 3.00 Strictness**: Always use `mix()` (NEVER `lerp()`), fullscreen 6-vertex VBO (`in vec2 aPos;`), ZERO reserved keywords (`active`, `sample`, `input`, `output`, `filter`, `smooth`), deterministic `window.setFrame(frameIdx)`.
- **Mandatory 16-Frame Visual QA**: Capture 16 key frames across studio opening, corridor credits, crimson laurel, cathedral cross, both pull-quotes, film-burn flash, water monolith, eclipse slit, and main title + billing block (`--workers 2 --format png`), inspect both `qa_sheet.png` and full-res hero frames via `read_file`.
- **High-Bitrate 35mm Grain Preservation**: Render serially with `--workers 2 --format jpeg`, mux with `libx264 -preset slow -crf 15 -pix_fmt yuv420p -movflags +faststart` + `aac 256k 48kHz stereo` (expect larger file size `~120–160 MB` due to authentic 24fps silver-halide grain — do NOT over-compress or the film grain turns mushy!), verify `ffprobe` & `volumedetect`, and immediately delete `frames/` and `qa_frames/`.

## Reference Implementation & Scripts

- Reference 1080p60 WebGL2 35mm CinemaScope Teaser: [style4_a24_v2_1080p60.html](references/style4_a24_v2_1080p60.html)
- Theatrical Score Mastering & 35mm Sub/Booth Foley Script: [make_audio_a24_v2.py](scripts/make_audio_a24_v2.py)
