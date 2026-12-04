> **Style Pack ID**: `14-swiss-bauhaus-poster`  
> **Category**: Brand & Editorial  
> **Aesthetic Benchmark (Inspired by)**: Swiss / Bauhaus / DIA Risograph Poster  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Swiss International & Bauhaus Kinetic Poster Film (`1080p 60fps · 120 BPM Beat-Lock`)

Produce museum-grade **Josef Müller-Brockmann × Pentagram × DIA Studio** kinetic poster films in **100% pure local code (zero Blender, zero AI video credits)**, locked frame-for-frame (`30 frames = 0.500s = 1 beat`) to a **Suno Pro MCP locked 120 BPM 4/4 acoustic drum & upright-bass pocket**.

## 1. Visual & Material Laws (MoMA Lithograph Realism)

1. **Strict 5-Ink Lithograph Palette (ZERO Gradients, ZERO Neon, ZERO Drop Shadows)**:
   - Archival Warm Cotton Paper: `#F4EFE6`
   - Printmaker Carbon Black: `#111111`
   - International Vermilion Red: `#E03121`
   - Bauhaus Cobalt Blue: `#1446A0`
   - Primary Ochre Yellow: `#F2B705`
2. **WebGL2 Risograph / Silkscreen Tactile Post-Pass**: Never ship sterile flat digital vector RGB! Run every frame through a WebGL2 post-pass adding:
   - `12fps` quantized cotton paper fiber boil (`floor(u_frame / 5.0)`) + fine lithograph ink tooth (`0.032` + `0.018`),
   - Subtle `0.45px` silkscreen plate registration micro-offset (`R +regOff`, `G 0`, `B -regOff`),
   - Gentle gallery edge falloff (`0.10`).
3. **Typography Discipline**: Bold/Black grotesk sans-serif (`Helvetica Neue 800/900`), razor-strict 6-column vertical hairlines (`72px` outer margin), asymmetric MoMA museum header/footer metadata (`KUNSTHALLE ZÜRICH`, live beat counter `BEAT 01 / 40`).

## 2. Suno Pro MCP 120 BPM Beat-Lock Protocol (CRITICAL)

**Lesson Learned (Avoid Chaotic Free-Jazz!)**:
- NEVER prompt `"solo jazz drum solo improvisation"` or `"rapid brush rolls"` — Suno drifts into irregular tempo and chaotic fills that cannot lock to a graphic grid.
- **ALWAYS lock Suno V6** with strict controls:
  - `model: "v6"`, `instrumental: true`, `duration: 24`, `duration_strict: false`
  - `controls: { weirdness: 0.15, style_influence: 0.85, variety: 0 }`
  - `style: "strictly steady 120 BPM 4/4 time, razor-tight acoustic jazz-funk drum groove with crisp dry snare on beats 2 and 4, punchy tight kick on 1 and 3, locked metronomic pocket, snappy rimshots, cool minimal acoustic upright bass walk, Apple Don't Blink commercial percussion feel, ultra-clean dry studio recording, predictable crisp beat grid from second 0"`
  - `negative_style: "free jazz, chaotic fills, rambling drum solo, irregular tempo, tempo changes, vocals, singing, synthesizer, EDM, heavy reverb, rock guitar, messy, experimental"`
- Run **free `suno.audio-analysis`** immediately after `audio-wait` to verify steady `~120 BPM` (`0.500s` spacing) and find the exact first downbeat (`bar_position: 1`, e.g. `t0 = 0.92865s`).
- Share both `song_url` previews with the user and ONLY call `suno.audio-download` (`format: "wav", confirm: true`, 1 download credit) AFTER user confirms A or B.
- Trim via `ffmpeg -ss <t0> -t 20.0` so Beat 1 lands on exact `frame 0` and every beat hits on exact integer multiples of `30 frames`!

## 3. Verified 10-Bar (40-Beat) Choreography (`20.00s · 1,200 frames @ 60fps`)

- **Bar 1 (`Beats 0–3` · `0.0–2.0s`) — 6-Column Grid Slams**: Monumental `SWISS` anchor + Vermilion Circle (`FORM`), Cobalt Square (`GRID`), Ochre Triangle (`PLAY`) slamming onto beats 1, 2, 3 with spring overshoot.
- **Bar 2 (`Beats 4–7` · `2.0–4.0s`) — Carbon-Black Inversion Punch**: Instant invert to `#111111` slamming **`LESS`** (white) / **`BUT`** (vermilion full-width stripe) / **`BETTER.`** (ochre) + cobalt corner circle badge on beat 7.
- **Bars 3–4 (`Beats 8–15` · `4.0–8.0s`) — DIA Studio Elastic Kinetic Typography**: 4 stacked rows (`ORDER/CHAOS`, `SWISS/PULSE`, `GRID/FORM`, `PRINT/MOTION`) physically swapping `28% ↔ 72%` column widths via `scaleX` on every single beat while a vermilion dot hops along the shifting spine.
- **Bars 5–6 (`Beats 16–23` · `8.0–12.0s`) — Josef Müller-Brockmann "Musica Viva" Arcs**: 6 thick concentric quarter-arcs expanding from bottom-left fulcrum one ring per beat beside asymmetric right-margin typography (`RHYTHM IS STRUCTURE.`), closed by a 4-quadrant geometric iris shutter wipe (`lb >= 6.5`, remembering `lb = b - 16.0` in beat units!).
- **Bar 7 (`Beats 24–27` · `12.0–14.0s`) — Section B 1-Beat Poster Flips**: 4 wildly distinct full-bleed modernist compositions (`01 / CIRCLE`, `02 / ANGLE`, `03 / SCALE`, counter-scrolling 3-line ticker).
- **Bar 8 (`Beats 28–31` · `14.0–16.0s`) — 4×3 Bauhaus Modular Museum Wall**: 12 geometric tiles (`◒`, `▲`, `■●`, `✚`) rotating 90° synchronously on every beat.
- **Bars 9–10 (`Beats 32–39` · `16.0–20.0s`) — MoMA Exhibition Finale**: Iconic Bauhaus primary triad (`● ▲ ■`) pulsing gently on beat above thick black rule, **`FORM FOLLOWS BEAT.`**, and archival edition stamp box (`ARCHIVE NO. 09 / 60 FPS`).

## 4. Low-RAM 16 GB Mac Render Contract

- Standard 6-vertex VBO `in vec2 aPos;` in WebGL2, zero GLSL reserved keywords.
- Mandatory 16-frame Visual QA (`--workers 2 --format png` via `~/.gemini/config/skills/apple-commercial-launch-film/scripts/render_parallel_cdp.mjs` + `prep_footage_and_qa.py --sheet`) inspected via `read_file` before full render (check right-margin breathing room and beat-index offsets!).
- Serial `--workers 2 --format jpeg --frames all --total 1200` render, `ffmpeg` H.264 (`-crf 15 -pix_fmt yuv420p -movflags +faststart`) + AAC `256k 48kHz stereo` mux synced from `-ss <t0>`, `ffprobe` + `volumedetect` verify, and immediate cleanup of `frames/` and `qa_frames/`.

## 5. Bundled Reference Template

- [references/swiss_bauhaus_reference.html](./references/swiss_bauhaus_reference.html) — Verified 10-Bar / 40-Beat 120 BPM Swiss International & Bauhaus kinetic poster film with WebGL2 risograph paper-tooth & ink-registration post-pass.
