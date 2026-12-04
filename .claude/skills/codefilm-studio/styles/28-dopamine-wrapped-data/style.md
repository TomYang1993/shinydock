> **Style Pack ID**: `28-dopamine-wrapped-data`  
> **Category**: Consumer & Sci-Fi  
> **Aesthetic Benchmark (Inspired by)**: Spotify Wrapped Dopamine Editorial Data  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Spotify Wrapped High-Saturation Dopamine Data Film (`38.80s · 15 Shots · 1080p60`)

Direct and render Spotify Wrapped–grade annual data storytelling, music/app year-in-review, and dopamine pop collage films in pure local code (HTML5 Neo-Brutalist Data Canvas + WebGL2 3D Acid-Green Ribbon & Audio Aura Shader + Python Nu-Disco Foley Mixer). Zero Blender, zero AI video credits.

## 1. Visual DNA & Official Benchmark Calibrations

Calibrated directly against *Spotify - 10 Years of Wrapped* (`UR9KUwrdoIs`), *Spotify In-House Wrapped On-Platform Experience* (`U0KA-rBWAU4`), and *How It's Made: Wrapped* (`hpwv5tiQGKk`):

- **High-Saturation Neo-Brutalist Dopamine Palette**:
  - Acid Green `#1ED760`, Electric Lime `#D4FF00`, Hyper Tangerine `#FF5B00`, Electric Hot Magenta `#FF3EB5`, Deep Ultraviolet `#6B00E8`, Electric Cobalt `#1A38FF`, Laser Cyan `#00E5FF`, Brutalist Pitch Ink `#0B0B0D`.
  - Signature graphic framing: thick `4–7px` pitch-black ink borders, hard solid-black offset drop shadows (`+10px / +16px`, zero blurry soft shadows), polka-dot halftone corner grids, and nested counter-rotating spiky **Starburst** polygons (`drawStarburst`).
- **3 Real-Time WebGL2 GLSL ES 3.00 Modes (`u_mode`)**:
  - `1` **Sculpted 3D Metallic Acid-Green Twisted Ribbon** (`renderGreenRibbon`): 3 layered sinusoidal satin-metallic ribbons with cylindrical anisotropic specular ridges (`#1ED760` body + `#D4FF00` rim highlight) on pitch emerald-black `#060807` (used in Shot 1 opener & Shot 15 finale).
  - `2` **Luminous Swirling Audio Aura Plasma Orb** (`renderAudioAura`): domain-warped organic multi-color heat-aura gradient (`#FF3EB5`, `#FF5B00`, `#00E5FF`, `#D4FF00`, `#6B00E8`) breathing behind the dark-glass personality card (Shot 5).
  - `0` **Beat-Locked Micro-Zoom Punch Compositor**: crisp chromatic micro-kick (`u_punch`) firing strictly on major musical beats + ultra-fine `0.015` studio micro-grain.
- **Anti-Collision Layout Guardrails (Verified via 1080p QA)**:
  - **Minutes Counter Ring (Shot 3)**: Keep the pulsing neon-lime center circle radius `<= 355px` centered at `H * 0.47` so the bottom pink conversion pill (`"THAT'S 34.0 FULL DAYS"`) sits cleanly below the ring (`y = 956`) with zero border collision.
  - **Audio Aura Card (Shot 5)**: Keep dark-glass card width `>= 1080px` with `<= 27px` body font so descriptive text has generous horizontal padding (`>= 64px` per side).
  - **12-Month Evolution Wave (Shot 10)**: Center the wave around `gy = 620` (amplitude `<= 115px`) and alternate milestone cards cleanly (`Q1 below`, `Q2 above`, `Q3 above`, `Q4 below`) so the top-left Q1 card NEVER collides with the shot headline.
  - **5-Column Share Card Wall Banner (Shot 13)**: Keep the floating center brutalist banner width `>= 1180px` so monumental white headlines (`156M+ STORIES SHARED.`) breathe cleanly inside the lime stroke.

## 2. 15-Shot Beat-Locked Director's Cut Structure (`38.80s · 129.4 BPM · 2,328 frames`)

Lock explosions, strobe flips, and data reveals strictly to the dance-track BPM (`BEAT = 60 / bpm`) and major energy drops (`7.00s`, `15.80s`, `20.50s`, `30.50s`, `35.50s`):

1. **Shot 1 (`0.00–2.35s`)**: WebGL2 3D Acid-Green Twisted Ribbon + `2026 EDITION` pill + bold brutalist `WRAPPED`.
2. **Shot 2 (`2.35–4.00s`)**: Hyper Tangerine personal opener (`One year. Zero skips.`) with spinning corner starbursts & polka grids.
3. **Shot 3 (`4.00–7.00s`)**: High-speed odometer slot counter climbing cleanly to **`48,920 MINUTES NON-STOP`** + bottom pink conversion pill (`34.0 FULL DAYS`).
4. **Shot 4 (`7.00–8.80s` — Lift Hit)**: Concentric counter-rotating nested Starbursts (`#1ED760 / #FF5B00 / #FF3EB5 / #0B0B0D`) + **`TOP 0.5%`**.
5. **Shot 5 (`8.80–11.60s`)**: WebGL2 Swirling Audio Aura Plasma Orb + dark-glass **`The Midnight Explorer`** personality card with 3 mood percentage pills.
6. **Shot 6 (`11.60–15.80s`)**: Top 5 Genres elastic brutalist pill tower (`01 SYNTH-POP 34%` → `05 HYPER-JAZZ 9%`) springing up sequentially on the beat.
7. **Shot 7 (`15.80–17.20s` — Main Dance Drop)**: 6-layer zooming Starburst Kaleidoscope Blast (`YOUR #1 SONG`).
8. **Shot 8 (`17.20–20.50s`)**: Diagonal black/magenta split — giant spinning grooved vinyl disc with acid-green label + white brutalist card (`Midnight Velocity`, `312 PLAYS ON REPEAT`) + live 28-band beat-reactive neon equalizer.
9. **Shot 9 (`20.50–23.60s` — Peak Drop)**: Acid-Lime backdrop + 5 bouncing pop-art Top Artist cards with spinning geometric star-disc portraits.
10. **Shot 10 (`23.60–27.00s`)**: 12-Month Sound Evolution — glowing 4-color neon gradient sine wave (`JAN → DEC`) with 4 alternating seasonal era cards (`Velvet Chill`, `Neon Cardio`, `Solar Disco`, `Midnight Synth`).
11. **Shot 11 (`27.00–28.60s` — Filter Breakdown)**: Minimalist pitch-black tension breath (`You didn't just press play. You lived in it.`).
12. **Shot 12 (`28.60–30.50s`)**: 4-Beat Hyper-Pop Strobe (`0.475s` each: Green `2026.`, Magenta `LOUDER.`, Tangerine `WEIRDER.`, Lime `YOURS.`).
13. **Shot 13 (`30.50–33.60s` — Super-Climax)**: 1:1 5-Column Opposing-Parallax Wrapped Shareable Card Wall + floating brutalist banner (`156M+ STORIES SHARED.`).
14. **Shot 14 (`33.60–35.60s` — Biggest Peak)**: Hero Acid-Lime Shareable 2026 Wrapped Summary Card (Top 5 Artists, Top 5 Songs, `48,920`, `Synth-Pop`, `SPOTIFY.COM/WRAPPED`) over rotating starbursts.
15. **Shot 15 (`35.60–38.80s` — Finale & Clean Fade)**: WebGL2 3D Acid-Green Twisted Ribbon + official Spotify 3-arc waveform circle + **`2026 Wrapped`** fading cleanly to stillness.

## 3. 40s 126–130 BPM Nu-Disco Audio & Pop Foley Protocol

- **Suno Pro V6 Prompting (`duration: 40, duration_strict: true`, ZERO artist/brand names)**:
  - `euphoric high-energy nu-disco and french house commercial dance pop, 126 BPM, G major, punchy four-on-the-floor kick and crisp claps, groovy funky electric slap bassline, bright glossy synth brass stabs and joyful filter-house chord sweeps, explosive celebratory dance drops at 9s, 19s, and 28s, triumphant bright major synth chord cadence fading cleanly to silence from 35s to 39.5s, vivid radio-ready master, instrumental only, no vocals`
  - Auto-analyze generated takes with `suno.audio-analysis` and present ONLY the single cleanest, punchiest instrumental track to the user for local recording (respecting the Suno download credit gate).
- **Key-Matched Nu-Disco Foley (`scripts/make_audio_spotify.py`)**:
  - Rapid mechanical slot-counter ticks during minutes count-up, pitch-dropped vinyl needle cue on Shot 8, airy filter-house riser into the `15.80s` main drop, tight root-note sub hits (`C2 = 65.41 Hz` for C minor) on major scene drops, and sparkling chord arpeggios on `TOP 0.5%`, Top 5 Artists, and the final share card snap.
  - Export BOTH `*_master.wav` (`~-16.5 dB` RMS) and `*_bgm_only.wav`.

## 4. Mandatory QA & 16 GB Mac Render Pipeline

1. **16-Frame QA Across All 15 Shots**: Capture PNGs spanning every shot, stitch 4×4 `qa_sheet.png`, and inspect both the sheet AND full-res hero frames (`3D Ribbon`, `Minutes Ring`, `Audio Aura`, `Vinyl EQ`, `12-Month Wave`, `Card Wall`, `Hero Share Card`) via `read_file`.
2. **Serial Render & Dual-Master Mux (`--workers 2` Safety Cap)**:
   ```bash
   node ../../scripts/render_parallel_cdp.mjs \
     --html <project>/style20_spotify_1080p60.html \
     --out <project>/frames \
     --width 1920 --height 1080 --workers 2 --format jpeg \
     --total 2328 --frames all
   ```
   Encode `*_1080p60.mp4` (`libx264 -preset slow -crf 15 -pix_fmt yuv420p -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart -shortest`), stream-copy (`-c:v copy`) for `*_bgm_only_1080p60.mp4`, delete `frames/` and `qa_frames/`, and verify via `ffprobe` + `ffmpeg -af volumedetect`.

## 5. Reference Implementation Included

- Reference WebGL2 3D Ribbon + Audio Aura + 15-Shot Data Engine: [style20_spotify_1080p60.html](references/style20_spotify_1080p60.html)
- Verified 16-Frame QA Contact Sheet: [qa_sheet.png](references/qa_sheet.png)
- C-Minor Nu-Disco Foley Mixer: [make_audio_spotify.py](scripts/make_audio_spotify.py)
