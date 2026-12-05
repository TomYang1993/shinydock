> **Style Pack ID**: `31-phosphor-crt-arcade`  
> **Category**: Consumer & Sci-Fi  
> **Aesthetic Benchmark (Inspired by)**: 1989 Retro Phosphor CRT Terminal Arcade  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# 1989 Curved CRT Phosphor Terminal Film (`1080p 60fps · Pure Local WebGL2`)

Produce museum-grade **1989 Tokyo Sony PVM-89A × NEC PC-98 × Alien Nostromo MU/TH/UR 6000** curved CRT launch films in **100% pure local code (zero Blender, zero AI video credits)**, pairing a 2-texture Hybrid Canvas-to-WebGL2 physical cathode-ray optical engine with **Suno Pro MCP analog synth BGM + key-matched 1989 hardware foley**.

## 1. Visual & Optical Laws (Anti-Cliché CRT Realism)

1. **NEVER Stretch a Flat CRT Across Full 16:9**:
   - Real 1989 Sony PVM / NEC workstation monitors are `~4:3` / `1.43:1` curved glass tubes recessed deep inside a physical dark charcoal molded ABS/steel monitor chassis (`#292724 → #141312`, side cooling louvers, tactile rotary `BRIGHT`/`CONTRAST` knobs, `DEGAUSS` button, embossed `TOKYO SYSTEMS · PVM-89A` nameplate, and a live dynamic glowing orange-red `POWER` LED).
   - **Bezel Phosphor Bounce Light (Signature Photorealism Trick)**: In GLSL, compute `bounceMask` on the inner recessed plastic bevel surrounding `glassDist` and illuminate it with `u_bounceCol` (warm honey-amber in Acts 1/2/5, cool emerald in Act 3, fading to zero during power-off). This single optical bounce makes the monitor look photographed on 35mm film in a dim Tokyo studio.
2. **Authentic P3 Honey-Amber & P31 Nostromo Emerald Chromaticity (Bloom Calibration Lesson!)**:
   - **CRITICAL LESSON**: If you fill solid header bars or inverted strobe cards with bright `#FFB000` and apply 13-tap additive bloom, Red clips at `1.0` while Green climbs to `1.0` — turning solid amber bars into harsh neon lemon-yellow!
   - **Fix**: Calibrate `AMBER` to deep honey-tangerine so bloom stays warm amber gold:
     - `bg: "#100700"`, `dim: "#5A3000"`, `mid: "#B85E00"`, `bar: "#D67400"` (for all solid filled bars & inverted cards!), `main: "#FF9A00"`, `hi: "#FFCA62"`, `core: "#FFF0C4"`.
   - `EMERALD` (P31 Nostromo):
     - `bg: "#01100A"`, `dim: "#0F5E41"`, `mid: "#1EB87A"`, `bar: "#26CF82"`, `main: "#3DFF9A"`, `hi: "#9DFFD0"`, `core: "#E4FFF2"`.
3. **Tight PVM Overscan Barrel Curvature**:
   - Pre-scale centered UV by `0.905` BEFORE barrel distortion (`k = 0.088`):
     ```glsl
     vec2 barrelDistort(vec2 uv, float k) {
       vec2 c = (uv * 2.0 - 1.0) * 0.905;
       float r2 = dot(c, c);
       vec2 d = c * (1.0 + k * r2 + k * 0.30 * r2 * r2);
       return d * 0.5 + 0.5;
     }
     ```
   - This keeps the glowing curved raster tightly nested inside the recessed dark bezel with a realistic ~14px smoked-glass overscan lip (never leaving an oversized dead black frame).
   - Keep `74–88px` safe inner padding on the `1440×1008` 2D framebuffer so barrel corners never clip UI boxes or text.
4. **Physical CRT Beam Lifecycle & Electromagnetic Degauss (All in GLSL)**:
   - **Power-On Ignition (`0.00 → Bar 1 Beat 1`)**: Dark reflective glass → intense white-amber horizontal cathode beam flashes across `y = 0.5` → vertical deflection expands smoothly to full raster with high-voltage brightness surge settling right on Beat 1.
   - **Sony Trinitron Degauss Wave (`Bar 5 Beat 1`, Section B entry)**: Expanding radial sine distortion + rotating RGB shadow-mask convergence split (`dgShiftR`, `dgShiftB`) decaying exponentially over `0.85s` as phosphor shifts cleanly from **P3 Amber** to **P31 Emerald**.
   - **Power-Off Collapse (`19.25s → 20.00s`)**: Vertical scan crushes to a blinding horizontal white razor beam (`19.25–19.47s`) → horizontal scan collapses into a single intense central cathode star dot (`19.47–19.68s`) → lingers with slow P3 amber phosphor afterglow fading into dark curved glass with soft overhead studio reflection (`19.68–20.00s`).
5. **Non-Moiré Scanlines, Aperture Grille & Glass Optics**:
   - `280` smooth sinusoidal scanlines across tube height (`0.87 + 0.13 * sin(...)`) + 45%-blended 3px RGB vertical aperture-grille triad + subtle corner chromatic convergence (`0.0022 * cornerDist`) + 16-sample dual-radius (`3.2px` & `9.5px`) leaded-glass halation bloom + diagonal top-left studio softbox glass reflection + 24fps fine film grain.

## 2. Standard 5-Act Cassette-Futurism Structure (`20.00s · 1,200 Frames`)

Sync every Act transition and beat pulse directly to the exact `suno.audio-analysis` `beats[]` array (offset by `T_OFFSET` so the 1-beat pickup covers the `0.00–0.51s` CRT warm-up and **Bar 1 Beat 1** lands precisely on BIOS ignition!):

- **Act 1 (`0.00s – Bar 3.1`, P3 Amber)**: Physical CRT power-on horizontal beam → BIOS diagnostic sequence (`CPU / ROM / 640K RAM / NEURAL CO-PROC`) + hero spinning dual-reel vector **Cassette Tape** + live beat-synced dual-channel analog VU bars.
- **Act 2 (`Bar 3.1 – Bar 5.1`, P3 Amber)**: Retro CLI Agent workspace (`> agent --build ...`), chunky ASCII block progress bar, DOS/PC-98 file directory table with beat-stepping inverted selection bar, and real-time glowing **CRT Oscilloscope + 16-Band FFT Analyzer**.
- **Act 3 (`Bar 5.1 – Bar 7.1`, Section B → Degauss → P31 Nostromo Emerald)**: Electromagnetic degauss ripple shifts the tube into *Alien* MU/TH/UR 6000 cyan-green — 3D projected wireframe orbital sphere + rotating radar sweep + tracked target reticle, paired with scrolling hex telemetry (Bar 5) switching on Bar 6 Beat 1 to a live **Vector Silicon Die / Circuit Schematic** with beat-synced electron pulses.
- **Act 4 (`Bar 7.1 – Bar 9.1`, High-Velocity 1989 Tokyo Computer Commercial Manifesto)**: Exact beat-locked full-tube typography cards with brief horizontal VHS sync jitter (`0.12s`) and phosphor-invert flash borders:
  - Card 1 (Amber): `ANALOG SOUL.`
  - Card 2 (Emerald + wireframe speed rays): `DIGITAL SPEED.`
  - Card 3 (Dual-split Amber/Emerald): `ZERO CLOUD.` / `100% LOCAL.`
  - Card 4 (Half-beat escalating year strobe): `1989 → 1999 → 2019 → 2026`
- **Act 5 (`Bar 9.1 – 20.00s`, Section C Peak → P3 Amber Lockup & Power-Off)**: Centered spinning cassette emblem + bold `TERMINAL 89` (or custom brand/product name) + blinking `> SYSTEM READY █` cursor → physical CRT power-off beam collapse (`19.25s`) synchronized with a 110ms capacitor tape-stop pitch-drop!

## 3. Suno Pro MCP + Key-Matched CRT Hardware Foley Protocol

1. **Generate Steady 1989 Tokyo Analog Synth BGM via Suno Pro MCP**:
   - `model: "v6"`, `instrumental: true`, `duration: 28`, `duration_strict: false`
   - `controls: { weirdness: 0.18, style_influence: 0.85, variety: 0 }`
   - `style: "steady 116 BPM 4/4 time, 1989 Tokyo retro-futuristic analog synth commercial, warm Roland Juno-60 chords, nostalgic Yamaha DX7 crystal keys, crisp tight 1980s LinnDrum punchy snare and kick groove, warm analog cassette tape saturation, subtle Japanese City Pop bassline, locked rhythmic pulse"`
   - `negative_style: "vocals, singing, irregular tempo, tempo changes, heavy metal, harsh dubstep, muddy mix"`
2. **Free `suno.audio-analysis` Gate & Credit Confirmation**:
   - ALWAYS run free `suno.audio-analysis` on both generated takes to inspect exact `bpm`, `key`, `sections`, and `beats[]` (`bar_position: 1`).
   - Present clickable `https://suno.com/song/<id>` preview links to the user and NEVER call `suno.audio-download(..., confirm: true)` without explicit user approval! Always download lossless **`wav`**.
3. **Key-Matched Local Hardware Foley Layer (`scripts/make_audio_crt1989.py`)**:
   - Normalize Suno WAV to `-15.5 dBFS` RMS; align start to exact 1-beat pickup before Bar 1 Beat 1 (`T_SRC_START`).
   - Tune every pitched foley cue to the song's exact measured key (e.g., for `Bb major`: BIOS beep `Bb5 = 932.33 Hz`, Degauss coil fundamental `Bb1 = 58.27 Hz`, lockup DX7 chime `Bb4 + F5 + Bb5`).
   - Layer tasteful mechanical foley: rocker switch clunk + HV static ignition (`0.015s`), BIOS beep (`Bar 1.1`), floppy stepper seek + Model M keystrokes (`Act 2`), Sony Trinitron degauss coil thump (`Bar 5.1`), relay snaps (`Act 4`), lockup chime (`Bar 9.1`), and **110ms capacitor tape-stop pitch-drop + rocker clunk + HV collapse zap** at `19.25s`.
   - Always deliver BOTH the mastered **Suno + Hardware Foley MP4** and a **Pure Suno BGM MP4** (`-c:v copy`).

## 4. Technical Guardrails & Mandatory QA Workflow

- **ANGLE / Metal WebGL2 Safety**:
  - Always bind a 6-vertex fullscreen quad VBO (`in vec2 aPos;`), NEVER VBO-less `gl_VertexID`.
  - Zero GLSL ES 3.00 reserved keywords (`active`, `sample`, `input`, `output`, `filter`, `smooth`).
  - Expose deterministic `window.setFrame(frameIdx)` compatible with `~/.gemini/config/skills/apple-commercial-launch-film/scripts/render_parallel_cdp.mjs`.
- **Mandatory 16-Frame Visual QA Before Full Render**:
  - Capture 16 strategic frames spanning ignition (`8, 18`), Acts 1–5, exact degauss frame, inverted manifesto cards, and power-off horizontal line + star dot (`1168, 1182`) using `--workers 2 --format png`, tile into `qa_sheet.png`, and visually inspect with `read_file` (plus full-res inspection of dense BIOS/HUD/inverted frames).
- **16 GB Mac Render & Cleanup Discipline**:
  - Render all `1,200` frames serially with `--workers 2 --format jpeg`.
  - Mux with `ffmpeg` (`libx264 -preset slow -crf 15 -pix_fmt yuv420p -movflags +faststart`, `aac 256k 48kHz stereo`), verify with `ffprobe` and `volumedetect` (`mean ~ -16 dB`, `max < -1.0 dB`), and immediately delete `frames/` and `qa_frames/`.

## Reference Implementation & Scripts

- Reference 1080p60 Hybrid Canvas + WebGL2 CRT Film: [retro_crt_1989_1080p60.html](references/retro_crt_1989_1080p60.html)
- Suno Pro + Key-Matched CRT Hardware Foley Mastering Script: [make_audio_crt1989.py](scripts/make_audio_crt1989.py)
