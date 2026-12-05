> **Style Pack ID**: `19-crank-1bit-handheld`  
> **Category**: Hardware & Optics  
> **Aesthetic Benchmark (Inspired by)**: Playdate × Teenage Engineering 1-Bit Crank  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Playdate × Teenage Engineering — Physical Crank & 1-Bit Sharp LCD Commercial Film Skill

Produce boutique-studio hardware & pocket-synthesizer commercial launch films calibrated directly to **Panic × Teenage Engineering's Playdate** (`1920×1080 @ 60fps · ~41.17s · 2,470 frames · 14 shots locked to 128.26 BPM / 22.00 bars`) in 100% deterministic local code.

## 1. Visual & Optical Grammar (Strict Hardware Authenticity)

- **Signature Industrial Palette**:
  - Tabletop Studio Paper: `#F4F2EC` (warm Swedish/Portland studio linen backdrop with soft top-left directional key light)
  - Safety Yellow Matte ABS: `#FFC500` (Pantone 1235 C; highlight `#FFD438`, milled bevel `#C99300`)
  - Reflective Sharp Memory LCD: `#C4C2B7` metallic warm silver background + `#191917` **strictly binary 1-bit pixel ink** (ZERO soft grayscale gradients or antialiased text inside the LCD!)
  - Accents: Carbon Ink `#171715`, Teenage Engineering Signal Orange `#FF4F00` (anchor dots, live clock pulses, rewind telemetry), brushed stainless steel `#E5E8EC → #6E747C`.
- **Authentic `76 × 74 × 9 mm` Hardware Anatomy**:
  - 4 countersunk stainless steel corner hex screws, upper-left 12-hole circular speaker grille, top-right metallic `LOCK` pill, `MENU` circle button, raised matte yellow `+` D-pad with center concave dimple, staggered concave `B` & `A` buttons with debossed lettering, and subtle bottom serial engraving.
  - **Fold-Out 360° Hall-Effect Crank**: Recessed right-side dock when folded (`crankDeploy = 0`), physically swings out 90° (`crankDeploy: 0 → 1`) revealing brushed CNC stainless arm + cylindrical yellow rotating grip knob + end-cap screw, whose angle **causally drives** on-screen mechanics (LPF cutoff, time-scrub surfer forward/rewind, 3D Bayer torus yaw).
- **Pixel-Exact `400 × 240` 1-Bit Framebuffer + WebGL2 Post-Pass**:
  - Render all LCD apps into an offscreen `Uint8Array(400 * 240)` binary buffer with a built-in `4×4` ordered Bayer dithering matrix (`BAYER4`) and crisp `5×7` bitmap pixel font (`A-Z`, `0-9`, `.,:+-/!%°<>·`).
  - Blit onto the chassis bezel with `ctx.imageSmoothingEnabled = false`, overlay a diagonal non-backlit daylight glass specular sheen, and run a subtle WebGL2 12fps matte studio paper micro-grain + optical vignette pass.
- **Anti-Overlap & Canvas Safety Rules**:
  - Always reset `ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = 1.0;` and clamp `roundRect` radii with `Math.max(0, ...)` at the top of `renderFrame`.
  - Maintain generous clearance between the deployed right-side crank sweep radius and adjacent UI dials or neighboring units in multi-device fan shots (`Trio Fan: x = 345 / 920 / 1575`, `scale = 0.74 / 0.88 / 0.74`).
  - Pin industrial blueprint callout anchors dynamically onto the moving crank coordinates, and terminate braided 3.5mm TRS sync cables with metallic knurled plugs seated flush into both chassis edges.

## 2. 14-Shot Beat-Locked Director's Cut Blueprint (`22.00 Bars @ 128.26 BPM`)

| Shot | Musical Span | Visual & Mechanical Choreography |
|---|---|---|
| **01** | Bars 0.0–1.5 | Safety-yellow Swiss shutter reveal (`A TINY YELLOW SYNTH.`) + Playdate physical tabletop drop & 1-bit pixel `HELLO, PLAYDATE.` eye blink |
| **02** | Bars 1.5–3.0 | Macro right-flank hardware close-up + **brushed-steel Analog Crank unfolds 90°** with live `HALL-360` protractor calibration |
| **03** | Bars 3.0–5.0 | Centered hero **16-Step 1-Bit Pocket Sequencer (`SYNTH-01`)** running on 16th-note grid while spinning crank sweeps live Bayer LPF waveform (`320Hz–4.8kHz`) |
| **04** | Bars 5.0–6.5 | Extreme `3.0×` macro punch-in onto `400×240` Sharp Memory LCD pixel grid showing 1-bit FM oscilloscope + 16-band spectrum + sweeping daylight reflection |
| **05** | Bars 6.5–8.5 | **Causal Crank Surfer** 1-bit pixel game: crank winds forward, snaps into orange **`<< REWIND`** time reversal, then boosts forward again with side telemetry ring |
| **06** | Bars 8.5–10.0 | Tactile `+` D-pad & concave `B`/`A` dome-switch rhythm close-up driving a jumping 1-bit `PIXEL-RUN` synth-bot with live button-state monitor |
| **07** | Bars 10.0–12.0 | High-contrast carbon ink studio stage: real-time **1-bit 3D Bayer-dithered Torus** painter-sorted inside the LCD, yaw locked directly to physical crank angle |
| **08** | Bars 12.0–13.5 | Teenage Engineering drafting-grid **Industrial Blueprint**: `76.0 MM` ruler + 4 Swiss leader callouts (4th dynamically pinned to moving crank) |
| **09** | Bars 13.5–15.0 | Anodized silver **16-Pad Field Clock** linked to Playdate via curved braided **3.5mm TRS patch cable** with traveling orange clock pulse |
| **10** | Bars 15.0–16.0 | Full-screen 1-bit reflective paper breath reset: giant winding crank dial (`WIND IT UP.`) building 1-bar climax tension |
| **11** | Bars 16.0–17.0 | **4-Beat Hardware Verb Strobe**: `PRESS.` (Yellow) → `CRANK.` (Ink) → `PLAY.` (LCD Silver) → `CREATE.` (Paper) with bold geometric hardware glyphs |
| **12** | Bars 17.0–19.0 | **Trio Multi-Cartridge Showcase Fan**: `BEAT-8 SEQUENCER` + center hero `CRANK-FM` (spinning crank) + `PIXEL-RUN ARCADE` running live simultaneously |
| **13** | Bars 19.0–20.5 | Hero yellow-mat tabletop lockup as the **Analog Crank smoothly folds flush back into its right dock** (`CRANK DOCKED · READY FOR YOUR POCKET`) |
| **14** | Bars 20.5–22.0 | Signature Safety-Yellow **`Playdate`** finale lockup with winking miniature silhouette, `PANIC × TEENAGE ENGINEERING · TURN THE CRANK`, and `PLAY.DATE` pill |

## 3. Suno V6 Soundtrack & C-Major 1-Bit Mechanical Foley

- **Suno Pro V6 Prompting (`duration: 42, duration_strict: false`, ZERO brand/artist names)**:
  - `full-length upbeat playful pocket synthesizer and chiptune-pop commercial soundtrack, 128 BPM, C major, crisp warm square-wave and triangle synth plucks, bouncy analog mini-synth bassline, tight snappy toy drum machine groove, evolving intro groove main melody bridge and joyful synth climax finale, ultra-clean modern studio production, instrumental only, no vocals, no singing`
  - Auto-screen via `suno.audio-analysis` (reject any take with vocals; confirm `instrumental / no voice`, ~`128 BPM`, `C major`, `>= 41s` clean active span) and present ONLY the single best winner to the user.
- **C-Major 1-Bit & Mechanical Foley (`scripts/make_audio_playdate.py`)**:
  - Band-limited 1-bit pulse/triangle blips strictly in C major (`C4/D4/E4/G4/A4/B4/C5/D5/E5/G5/C6`), brushed-steel crank unfold glide + detent latch, micro optical ratchet ticks locked to crank turns, matte-ABS dome-switch button clicks, `C2 (65.41 Hz)` drop/strobe sub accents, and a clean hardware lock-button click sign-off.
  - Guard fractional-power envelopes with `np.maximum(0.0, np.sin(...)) ** p` to prevent float-precision `NaN`.
  - Output dual masters (`*_master.wav` + `*_bgm_only.wav`) loudness-matched at `-17.4 dB` RMS / `-2.2 dBFS` peak.

## 4. Mandatory QA & 16 GB Mac Render Pipeline

1. **Hook Contract**: Expose `window.setFrame = window.renderFrame = window.__RENDER_FRAME` and guard live RAF playback with `if (!new URLSearchParams(location.search).get('capture'))`.
2. **16-Frame Interactive QA**: Capture 16 PNGs spanning all 14 shots (`95,265,440,645,810,885,1035,1235,1445,1600,1745,1815,1845,2020,2255,2390`), stitch 4×4 `qa_sheet.png`, and inspect full-res hero frames (`Shot 2 Crank Unfold`, `Shot 3 16-Step Sequencer`, `Shot 5 Rewind Surfer`, `Shot 8 Blueprint`, `Shot 9 3.5mm TRS Cable`, `Shot 12 Trio Fan`, `Shot 14 Finale`) via `read_file`.
3. **Serial Render & Dual-Master Mux (`--workers 2` Safety Cap)**:
   ```bash
   node ../../scripts/render_parallel_cdp.mjs \
     --html <project>/style27_playdate_1080p60.html \
     --out <project>/frames \
     --width 1920 --height 1080 --workers 2 --format jpeg \
     --total 2470 --frames all
   ```
   Encode `*_1080p60.mp4` (`libx264 -preset slow -crf 15 -pix_fmt yuv420p -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart -shortest`), stream-copy (`-c:v copy`) for `*_bgm_only_1080p60.mp4`, delete `frames/` and `qa_frames/` immediately, and verify via `ffprobe` + `ffmpeg -af volumedetect`.

## 5. Reference Implementation Included

- Reference 1-Bit Framebuffer + Physical Crank + WebGL2 Engine: [style27_playdate_1080p60.html](references/style27_playdate_1080p60.html)
- Verified 16-Frame QA Contact Sheet: [qa_sheet.png](references/qa_sheet.png)
- C-Major 1-Bit Synth & Mechanical Crank Foley Mixer: [make_audio_playdate.py](scripts/make_audio_playdate.py)
