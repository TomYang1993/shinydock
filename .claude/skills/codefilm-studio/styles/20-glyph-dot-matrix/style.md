> **Style Pack ID**: `20-glyph-dot-matrix`  
> **Category**: Hardware & Optics  
> **Aesthetic Benchmark (Inspired by)**: Nothing Recessed LED Glyph Dot-Matrix  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Nothing Glyph Matrix & Industrial Dot-Matrix Film (`1080p 60fps · 128 BPM`)

Produce authentic **Nothing London Industrial Design** launch films in **100% pure local code (zero Blender, zero AI video credits)**, optionally paired with **Suno Pro MCP (`v6` + `audio-analysis`)** for studio-grade London minimal UK 2-step BGM mixed with frame-accurate local 1-bit hardware clicks.

## 1. Visual Discipline (Calibrated to Official Nothing Films)

1. **Strict 4-Tone Industrial Palette (ZERO Blue/Purple/Neon)**:
   - Pitch OLED Black (`#050506`) with faintly visible unlit LED diffuser micro-cells (`#111215` / `#15161A`)
   - CNC Machined Brushed Aluminum (`#E8EAEE` → `#B5BAC3`) & Dark Textured Carbon Sub-Plate (`#272A31`)
   - Warm London Gallery Studio White (`#F3F3F1`)
   - **ONE Single Chromatic Accent**: Nothing Crimson (`#D71921`) — used ONLY for the recording indicator square, active toggle circle, compass needle, single peak bar, or dot-matrix period `.`!
2. **Physical LED Diffuser Realism (Never Flat Digital Circles)**:
   - Always render unlit cells underneath/around lit pixels so the viewer feels a physical micro-LED matrix panel.
   - Apply a **WebGL2 12-tap dual-ring optical glass halation bloom** (`u_bloomAmt`: `0.65–0.72` on dark OLED acts, `0.22` on hardware macro, `0.04–0.08` on bright studio alabaster acts) + subtle matte surface grain (`0.015`).
3. **Typography Pairing**:
   - **5×7 `NDot` Bitmap LED Font** for hero words, digital clocks (`10:20 → 10:21`), compass headings, and circular matrix glyphs.
   - **Refined Editorial Serif (`Times New Roman / Georgia`)** + tiny **Monospace (`SF Mono`)** margin captions sitting in generous studio white negative space (matching *Meet Phone (4a) Pro*).

## 2. Product-Fit Gate

- **PERFECT FIT**: Consumer hardware, audio gear (earbuds/speakers), smartwatches, minimalist mobile OS/apps, developer gadgets, playful AI hardware, creative tools with strong tactile personality.
- **POOR FIT**: Luxury cinematic drama (use A24/Leica) or lush optical photography apps (use `wwdc-liquid-glass-film`).

## 3. Verified 5-Act Architecture (`20.00s · 1,200 frames @ 60fps · 128 BPM`)

1. **Act 1 (`0.0–4.0s`) — Full-Screen Physical LED Matrix Ignition**: Dark LED diffuser grid (`64×36` faint unlit dots), expanding circular sonar ripple lighting up `NDot` brand wordmark (`NOTHING.`) → hero feature (`GLYPH MATRIX.`) with pulsing crimson square period & corner REC badge.
2. **Act 2 (`4.0–8.5s`) — Macro CNC Aluminum Chassis + Circular 17×17 Glyph Matrix**: Studio-lit brushed aluminum backplate with carbon micro-grid recess, dual multi-coated lenses, Torx screw, crimson REC square, and a heroic circular `17×17` sapphire-covered Glyph Matrix switching cleanly across 3 beat-synced micro-modes (`Audio Equalizer` → `Spin & Play Pointer` → `Charge Ring + Lightning Bolt`).
3. **Act 3 (`8.5–13.0s`) — Modular Monochrome Widget Board on Studio Alabaster**: Crisp cut to `#F3F3F1` gallery white with 4 tactile rounded-square/pill widgets springing in (`NDot Clock`, `8-Button Quick Controls` snapping the solitary red toggle, `Ear/Audio Dot Equalizer`, `Analog Dot Compass` with ticking red needle & live numeric heading).
4. **Act 4 (`13.0–16.8s`) — 128 BPM High-Velocity Dot-Matrix Manifesto**: Pitch OLED black returns for punchy beat-locked single-word hits (`PURE.` → `TACTILE.` → `PLAYFUL.`) with crimson dot punctuation, closing via a converging LED ring wipe.
5. **Act 5 (`16.8–20.0s`) — London Gallery Industrial Finale**: Centered machined circular Glyph Emblem (`(3)` / brand glyph + pulsing red pixel) above `NDot` wordmark + single crimson square period + refined serif tagline (`Come to play.`).

## 4. Dual-Track Audio Workflow (Suno Pro MCP + Local Key-Matched Foley)

When the user has the **Suno MCP (`suno`)** connected:
1. Generate 2 instrumental tracks via `suno.audio-create` (`model: "v6"`, `instrumental: true`, `duration: 24`, `duration_strict: false`, style: `"128 BPM, London minimal UK garage two-step, crisp modern tech product launch commercial, dry punchy tight kick, syncopated playful sub-bass bounce, sleek micro-electronic clicks and tactile rimshots, clean dry studio mix"`, `negative_style: "vocals, voice, singing, heavy reverb, orchestra, slow intro, rock guitar, dubstep"`).
2. Wait with `suno.audio-wait` (`until: "complete"`), trigger free `suno.audio-analysis` to read exact `bpm`, `key`, `beats[]`, and `sections[]`, and share BOTH `song_url` preview links with the user.
3. **Download Credit Gate**: Always ask the user which version (A or B) to download before calling `suno.audio-download` with `format: "wav", confirm: true` (1 download credit per file).
4. **Key-Matched Dual-Track Mix**: Trim the downloaded `48 kHz` WAV at its exact first downbeat (`beats[0].time_s`), tune our local Python hardware foley (mode switches, toggle clicks, Act 5 Glyph chime) to the exact `key` reported by `audio-analysis` (e.g. `C minor`), mix both cleanly via `ffmpeg` (`volume`, `afade` out over final `1.45s`, `alimiter=limit=0.89`), and export both a **Dual-Track Master (Suno BGM + Foley)** and a **Pure Suno BGM** version (`-c:v copy`).
- *Fallback (offline / zero credits)*: Run [scripts/synth_nothing_20s.py](./scripts/synth_nothing_20s.py) directly for a 100% self-contained 128 BPM UK 2-step + 1-bit Glyph soundtrack.

## 5. Low-RAM 16 GB Mac Render Contract

- Standard 6-vertex VBO `in vec2 aPos;` in WebGL2, zero GLSL reserved keywords (`active`, `sample`, etc.).
- Mandatory 16-frame Visual QA (`--workers 2 --format png` via `~/.gemini/config/skills/apple-commercial-launch-film/scripts/render_parallel_cdp.mjs` + `prep_footage_and_qa.py --sheet`) inspected via `read_file` before full render.
- Serial `--workers 2 --format jpeg --frames all --total 1200` render, `ffmpeg` H.264 (`-crf 15 -pix_fmt yuv420p -movflags +faststart`) + AAC `256k 48kHz stereo` mux, `ffprobe` verify, and immediate cleanup of `frames/` and `qa_frames/`.

## 6. Bundled Reference Template & Audio Script

- [references/nothing_matrix_reference.html](./references/nothing_matrix_reference.html) — Verified 5-Act Nothing Glyph Matrix & Nothing OS 1080p60 film (full 5×7 NDot bitmap font, 17×17 circular LED hardware module, WebGL2 dual-ring LED halation).
- [scripts/synth_nothing_20s.py](./scripts/synth_nothing_20s.py) — Standalone 20.00s 128 BPM London 2-step electro + 1-bit Glyph hardware foley synthesizer.
