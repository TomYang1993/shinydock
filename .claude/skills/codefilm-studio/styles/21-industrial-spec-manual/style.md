> **Style Pack ID**: `21-industrial-spec-manual`  
> **Category**: Hardware & Optics  
> **Aesthetic Benchmark (Inspired by)**: Teenage Engineering / Dieter Rams Manual  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Teenage Engineering × Dieter Rams Industrial Hardware & ISO Manual Film (`1080p 60fps · Pure WebGL2 3D PBR`)

Produce flagship **Teenage Engineering (`OP–1 field` + `OP–XY`) × Dieter Rams / Braun** industrial hardware & ISO technical manual commercials in **100% pure local code (zero Blender, zero AI video credits)**, combining a fast AABB-accelerated **WebGL2 3D SDF Raymarched PBR Hardware Engine** with **real-time Hardware↔ISO Blueprint scanning**, **3-tier 3D Exploded Mechanical Teardown**, and **Stockholm 95%-whitespace micro-typography**.

## 1. Benchmark Aesthetic Laws (Calibrated Against Official `OP–1 field` & `OP–XY` Films)

NEVER build a flat 2D wireframe diagram pretending to be an industrial manual! Real Teenage Engineering films fuse **photorealistic tactile hardware** with **architectural Stockholm restraint**:

1. **Dual Studio Lighting Grammar**:
   - **Act 1 (`OP–XY` Stealth Obsidian Darkroom)**: Pitch-black matte anodized studio (`#050506`), all 4 encoders overridden to stealth obsidian (`mix(baseCol, vec3(0.09,0.092,0.10), dark)`), tiny pinpoint white keycap LEDs igniting sequentially on every beat, plus a low grazing side-rail shot showing recessed USB-C, 3.5mm audio jacks, and a circular pinpoint green status LED (`length(vec2(pt.x+0.58, pt.y)) < 0.0065`).
   - **Acts 2–5 (`OP–1 field` Stockholm Gallery White)**: Pure warm-bone gallery cyclorama (`#F4F3EF`) with bead-blasted 6061 anodized warm-silver aluminum (`vec3(0.835, 0.825, 0.795)` + subtle micro-grain), soft physical studio table contact shadow, and **95% pure-white whisper micro-typography interstitials** (`Helvetica Neue 300, 34px`, e.g., `the beauty of precision.`, `milled from one block.`, `6061 anodized aluminum.`, `designed in stockholm.`).
2. **Signature 4-Color Braun / OP-1 Encoder Palette (Strictly Disciplined)**:
   - Encoder 1: Sky Blue (`#52A6D8`)
   - Encoder 2: Warm Stone (`#C2BDB0`)
   - Encoder 3: Matte Graphite (`#2E2F33`)
   - Encoder 4: Braun / TE Safety Orange (`#FF4D00` — the ONLY bright accent, echoed in the REC keycap dot, blueprint scanner line, callout anchor pins, and final lockup dot!)
3. **Critical 3D SDF Raymarching Craft Lessons (QA-Verified!)**:
   - **AABB Empty-Space Skipping**: Always intersect camera rays against the exact device AABB (`hitAABB`) before stepping (`72` steps × `0.74` relaxation) — delivers 1080p60 full PBR + soft shadows + 4-tap AO in **~32ms/frame** on Apple M4 Metal!
   - **Lipschitz-Safe Machined Encoder Flutes**: Deep high-frequency knurling (`0.0022 * sin(28a)`) causes shoulder pinch artifacts under raymarching. Keep micro-flutes subtle and smoothly terminated right below the top bevel (`0.00065 * sin(a * 32.0) * smoothstep(0.062, 0.048, ep.y)`).
   - **Sculpted Concave Keycap Albedo**: Pure `#F5F5F5` white keycaps clip under studio key-light, hiding the circular finger dish. Use warm off-white polycarbonate (`vec3(0.855, 0.848, 0.822)`) with a slightly deeper spherical dish carve (`length(kp - vec3(0.0, 0.050, 0.0)) - 0.049`) so EVERY white keycap reveals crisp sculpted circular dish shading!
   - **True 3D Normal-Curvature ISO Blueprint Shader (`shadeBlueprint`)**: Left of the sweeping safety-orange scanner line (`uv.x <= u_bpWipe`), compute surface contour edges directly from finite-difference 3D normals (`length(n - nx) + length(n - nz)`), render crisp `#1C1C1E` architectural ink contours (with `#FF4D00` orange encoder highlight and diagonal OLED hatching) on `#F4F3EF` millimeter drafting paper, and project exact 3D-to-2D world coordinates (`makeCameraProj`) onto the 2D overlay canvas for `288.0 mm [±0.02]` dimension lines and `01–04` pin callouts!
   - **Safe Callout Margin Discipline**: Pull top-down ISO Blueprint (`y = 4.42`) and 3D Isometric Exploded Assembly (`rad = 4.48`) cameras back far enough that all pin callouts (`01–04`, `A/B/C`) and dimension labels (`288.0 mm`, `102.0 mm`, `3-TIER EXPLODED`) sit inside generous outer gallery margins with ZERO edge clipping!

## 2. Standard 5-Act Architecture (`24.00s · 1,440 Frames @ 60fps`)

Lock every cut, LED step, keycap depression, blueprint scan, and magnetic snap directly to the exact `audio-analysis` downbeats (matching a full 4-section `A → B → C → D` ~24s track with natural outro resolution):

- **Act 1 (`Section A`, Bars 1–2): `OP–XY` Stealth Darkroom Ignition** — Macro matte-black concave keycaps with white pinpoint LEDs stepping on every beat → low grazing side-rail shot (`USB-C` + 3.5mm jacks + circular green status LED).
- **Act 2 (`Section B` Kick Drop, Bars 3–4): Stockholm Gallery White & Macro Deck** — Whisper pure-white interstitial (`the beauty of precision.`) → angled 3D PBR dolly past drilled speaker grille, sculpted keycaps depressing on beats, and rotating 4-color encoders → whisper cards (`milled from one block.` / `6061 anodized aluminum.`).
- **Act 3 (`Section B` Groove, Bars 5–6): Flush OLED Macro → Live ISO Blueprint Wipe** — Close-up of flush black-glass OLED (`u_oledTex` running live TE dual-reel tape & waveform UI) + colored encoders → top-down orthographic plan view where a Braun safety-orange scanner line sweeps `0→1`, peeling 3D hardware into an ISO 1:1 CAD manual (`01–04` pins, `288.0 × 102.0 mm` dimensions, `ISO 2768-f` spec block).
- **Act 4 (`Section C` Peak, Bars 7–10): Orthographic Full Hero + 3-Tier Exploded Teardown** — Iconic centered full-unit plan shot floating over soft studio table shadow → smooth camera tilt into 3D isometric **3-Layer Exploded Assembly** (`A TOP CNC UNIBODY`, `B 32-BIT DSP PCB` with procedural ENIG gold traces & IC packages, `C ACOUSTIC BASE`) → **Magnetic Snap Re-Assembly** right on Bar 10 Beat 1 with CNC aluminum clack → whisper spec cards (`32-bit audio chain.` / `designed in stockholm.`).
- **Act 5 (`Section D` Natural Outro, Bars 11–12+): `TE–01 [FIELD]` Lockup** — 95% Stockholm pure gallery white, ultra-light `Helvetica Neue 200` wordmark + hairline `[FIELD]` badge + tiny Braun safety-orange dot `●` + micro technical colophon, fading smoothly to gallery white.

## 3. Suno Pro MCP Audio & Tactile Mechanical Foley Protocol

1. **Generate Swedish Minimalist Hardware Electronica via Suno Pro MCP**:
   - `model: "v6"`, `instrumental: true`, `duration: 26`, `duration_strict: false`
   - `controls: { weirdness: 0.16, style_influence: 0.85, variety: 0 }`
   - `style: "strictly steady 122 BPM 4/4 time, Teenage Engineering OP-1 field commercial music, Swedish minimalist hardware electronica, ultra-dry crisp tactile micro-percussion with woody ticks and tight snappy rimshots, playful warm FM synth plucks and clean modular arpeggio, subtle warm analog sub-bass pulse, Scandinavian industrial design studio sound, razor-clean metronomic pocket from second 0"`
   - `negative_style: "vocals, singing, EDM drop, heavy reverb, dubstep, rock guitar, cinematic orchestra, irregular tempo, tempo changes, muddy mix, chaotic"`
2. **Exact Beat Synchronization**:
   - Run free `suno.audio-analysis` to extract `beats[]`, `bpm`, `key`, and `sections`.
   - Present clickable preview links to the user (NEVER spend a download credit without explicit approval; if the user uploads their own recording, measure exact onset transients to align `T_REC_START` within `±2ms` of `audio-analysis`).
3. **Ultra-Dry Mechanical Foley (`scripts/make_audio_te_v2.py`)**:
   - Normalize BGM to `-15.5 dBFS` RMS and subtly layer ultra-dry OP-1 scissor-switch keycap micro-clicks (Act 1 darkroom beats), machined aluminum encoder detents (Act 2), optical scanner click (Bar 6.1), and a key-tuned CNC magnetic re-assembly clack (Bar 10.1).
   - Deliver BOTH the **BGM + Tactile Foley Master MP4** and the **Pure BGM MP4** (`-c:v copy`).

## 4. Technical Guardrails & Mandatory QA

- **ANGLE / Metal WebGL2 Safety**: Fullscreen 6-vertex VBO (`in vec2 aPos;`), ZERO GLSL ES 3.00 reserved keywords (`active`, `sample`, `input`, `output`, `filter`, `smooth`), deterministic `window.setFrame(frameIdx)`.
- **Mandatory 16-Frame Visual QA**: Capture 16 key frames covering darkroom ignition, side rail LED, macro encoders/OLED, mid-wipe blueprint split, full ISO blueprint, orthographic hero, 3-tier exploded assembly, and final lockup (`--workers 2 --format png`), inspect both `qa_sheet.png` and full-res detail frames via `read_file`, fix any silhouette/margin issues before full render.
- **16 GB Mac Render Discipline**: Render serially with `--workers 2 --format jpeg`, mux with `libx264 -preset slow -crf 15 -pix_fmt yuv420p -movflags +faststart` + `aac 256k 48kHz stereo`, verify `ffprobe` & `volumedetect`, and immediately delete `frames/` and `qa_frames/`.

## Reference Implementation & Scripts

- Reference 1080p60 WebGL2 3D PBR Hardware & ISO Manual Film: [style2_te_v2_1080p60.html](references/style2_te_v2_1080p60.html)
- Audio Mastering & Tactile Mechanical Foley Script: [make_audio_te_v2.py](scripts/make_audio_te_v2.py)
