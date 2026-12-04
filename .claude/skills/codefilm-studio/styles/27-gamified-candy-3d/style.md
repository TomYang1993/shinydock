> **Style Pack ID**: `27-gamified-candy-3d`  
> **Category**: Consumer & Sci-Fi  
> **Aesthetic Benchmark (Inspired by)**: Duolingo × Rive 3D Candy Buttons & Streaks  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Duolingo × Rive — Gamified 3D Candy-Button & Streak Commercial Film Skill

Produce joyful, hyper-responsive gamified consumer-app launch films calibrated directly to **Duolingo's official `Math & Music` launch films and Rive State Machine design system** (`1920×1080 @ 60fps · ~42.33s · 2,540 frames · 13 shots · 22.5 bars @ 127.5 BPM`) in 100% deterministic local code.

## 1. Visual & Motion Grammar (Authentic Rive × Duolingo DNA)

- **Official Subject-Coded Color System**:
  - Languages / Brand Hero: Feather Green `#58CC02` (3D lip `#46A302`), Lime Spark `#89E219`, Mint Feedback `#D7FFB8`
  - Math World: Macaw Blue `#1CB0F6` (lip `#1899D6`), Sky Tint `#DDF4FF`
  - Music World: Beetle Purple `#CE82FF` (lip `#A568CC`), Lavender Tint `#F3E5FF`
  - Gamification Rewards: Bee Gold `#FFC800` (lip `#E5A900`), Fox Orange `#FF9600` (lip `#CC7700`), Cardinal Red `#FF4B4B`, Clean Surfaces `#FFFFFF` / `#F7F7F7`, Charcoal Ink `#4B4B4B`.
- **The Zero-Blur 3D Candy Button Rule (`drawCandyBtn`)**:
  - **NEVER use fuzzy gray CSS/Canvas drop shadows on buttons.**
  - Build tactile 3D depth with a solid darker lower extrusion layer (`depth = 6–12px`) directly beneath a crisp rounded top face (`+ subtle 22% white inner gloss bar`). On tap/press, the top face drops flush onto the base lip (`dy = press * depth`) with zero lag.
- **Pure Flat-Geometric Vector Icon Mandate (ZERO System Emojis!)**:
  - **NEVER render macOS/Apple Color Emojis** (`💎`, `👑`, `🎁`, `🏆`, `⚡`, `🎯`, `⏱`, `💬`) on top of flat Duolingo vector UI — they break visual unity with glossy photorealism.
  - Draw every icon cleanly in pure geometric Canvas paths (`drawHeart`, `drawGem`, `drawCrown`, `drawBolt`, `drawTarget`, `drawClock`, `drawSpeechIcon`, `drawChestIcon`, `drawTrophyIcon`).
- **Duolingo-Native Transitions (ZERO Generic 4-Beat Strobe Templates)**:
  - **Button-Expansion Wipe**: A pressed `CONTINUE` 3D button expands outward to flood the entire 1920×1080 canvas in the next subject's color world (`Green → Macaw Blue`).
  - **Palette-Theme-Ripple Graphic Match-Cut**: A centered circular math token (`3/4`) morphs mid-air into a beamed musical eighth note while a Beetle Purple ripple sweeps cleanly across the stage.
  - **Stark Clean White End Card**: Official Duolingo commercials close on pure `#FFFFFF` with the winking mascot above the rounded Feather Green wordmark + chunky 3D `GET STARTED` CTA button.

## 2. 13-Shot Beat-Locked Gamified Arc (`22.5 Bars @ 127.5 BPM`)

| Shot | Musical Span | Choreographic & Game-Feedback Beat |
|---|---|---|
| **01** | Bars 0.0–1.5 | **Duo Eye-Zoom Hook**: Pull back explosively from mascot's blinking giant eyes (`3.8× → 1.38×`) into Feather Green welcome bounce (`LEARN ANYTHING.`) |
| **02** | Bars 1.5–3.5 | **Language Lesson (`SPANISH`)**: Glossy XP bar + seamless Bezier hearts (`5`) + 5 chunky 3D Word-Bank tiles physically squishing flat and arcing into slots + green `CHECK` press |
| **03** | Bars 3.5–4.5 | **Correct Banner & Button-Expansion Wipe**: `Amazing! +15 XP` mint drawer + confetti → `CONTINUE` expands full-bleed into Macaw Blue |
| **04** | Bars 4.5–6.5 | **Subject World #2 (`NOW WITH MATH.`)**: Animated `3/4 = 75%` fraction wheel + popping 3D equation blocks (`12 × 8 = 96`) + mascot wearing round math glasses |
| **05** | Bars 6.5–7.5 | **Graphic Match-Cut Ripple**: Centered `3/4` coin morphs into beamed purple eighth note as a Beetle Purple theme ripple floods the frame |
| **06** | Bars 7.5–10.0 | **Subject World #3 (`PLAY REAL MUSIC.`)**: 8 chunky 3D piano keys physically depressing `12px` in sync with falling melody pills |
| **07** | Bars 10.0–12.0 | **Winding 3D Stepping-Stone Path**: S-curve circular 3D stepping-stone nodes (gold stars, pulsing active `START` lesson ring, gift chest, trophy) |
| **08** | Bars 12.0–14.0 | **Rive State Machine `5 IN A ROW!` Combo**: Mascot squash-and-stretch expression escalation (`happy → celebrate`) as 5 answer pills snap green and top XP bar hits gold `100%` |
| **09** | Bars 14.0–16.0 | **Legendary `365 DAY STREAK!` Flame**: Layered breathing geometric Fox-Orange/Gold flame + counter rolling `364 → 365` + 7-day calendar checkmarks popping left-to-right |
| **10** | Bars 16.0–18.0 | **Diamond League `#1` Climb**: Elevated golden `YOU (NEW RECORD!)` card physically lifting and overtaking `#4 → #1` with vector crown & gem |
| **11** | Bars 18.0–19.5 | **`LESSON COMPLETE!` Confetti Burst**: Leaping mascot + spinning confetti + 3 chunky stat cards (`TOTAL XP 50` · `AMAZING 100%` · `COMMITTED 1:42`) |
| **12** | Bars 19.5–21.0 | **All-In-One Subject Orbit (`ONE APP. EVERY SKILL.`)**: Floating chunky cards for `LANGUAGES`, `MATH`, and `MUSIC` |
| **13** | Bars 21.0–22.5 | **Stark White Official End Card**: Pure `#FFFFFF` backdrop, winking mascot, rounded Feather Green wordmark, and pressed `GET STARTED` 3D CTA |

## 3. Suno V6 Soundtrack & F-Major Bubbly Game Foley

- **Suno Pro V6 Prompting (`duration: 42, duration_strict: false`, ZERO brand/artist names)**:
  - `full-length joyful bouncy playful modern gamified app commercial soundtrack, 126 BPM, F major, bright sparkling wooden marimba and xylophone melodies, upbeat crisp acoustic ukulele strums, bouncy warm rubbery synth bass, tight cheerful finger snaps and light modern pop percussion, uplifting playful rising reward chimes in the middle section, joyful celebratory energetic climax resolving cleanly on a bright happy F major chord, pristine polished studio mix, instrumental only, no vocals`
  - Auto-screen via `suno.audio-analysis` (verify bright xylophone/percussion, F major, ~`127 BPM`, clean active span).
- **F-Major Game-Reward Foley (`scripts/make_audio_duolingo.py`)**:
  - Upward-sweeping bubble pops (`synth_candy_pop`) on every 3D tile & button squish, bright wooden marimba hits strictly in F major (`F5/G5/A5/Bb5/C6/F6`), iconic 2-note ascending `A5 → C6` correct lesson *ding-DING!*, elastic theme-ripple whooshes, and shimmering F-major confetti arpeggio cascades.
  - Export loudness-matched dual masters (`*_master.wav` + `*_bgm_only.wav`, `RMS ~-17.3 dB`, `Peak ~-1.6 dBFS`).

## 4. Mandatory QA & 16 GB Mac Render Pipeline

1. **Hook Contract**: Expose `window.setFrame = window.renderFrame = window.__RENDER_FRAME` and guard live RAF playback with `if (!new URLSearchParams(location.search).get('capture'))`.
2. **16-Frame Visual QA**: Capture 16 PNGs spanning all 13 shots (`90,335,435,482,650,805,990,1240,1515,1720,1965,2135,2300,2445,2475,2515`), stitch 4×4 `qa_sheet.png`, and inspect full-res hero frames (`Shot 2 Seamless Heart & Word Tiles`, `Shot 4 Math Glasses & Fraction Pill`, `Shot 10 Vector Gem & Crown`, `Shot 11 Vector Stat Icons`, `Shot 12 Subject Cards`) via `read_file`.
3. **Serial Render & Dual-Master Mux (`--workers 2` Safety Cap)**:
   ```bash
   node ../../scripts/render_parallel_cdp.mjs \
     --html <project>/style29_duolingo_1080p60.html \
     --out <project>/frames \
     --width 1920 --height 1080 --workers 2 --format jpeg \
     --total 2540 --frames all
   ```
   Encode `*_1080p60.mp4` (`libx264 -preset slow -crf 15 -pix_fmt yuv420p -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart -shortest`), stream-copy (`-c:v copy`) for `*_bgm_only_1080p60.mp4`, delete `frames/` and `qa_frames/` immediately, and verify via `ffprobe` + `ffmpeg -af volumedetect`.

## 5. Reference Implementation Included

- Reference Duolingo 3D Candy-Button & Rive Mascot Engine: [style29_duolingo_1080p60.html](references/style29_duolingo_1080p60.html)
- Verified 16-Frame QA Contact Sheet: [qa_sheet.png](references/qa_sheet.png)
- F-Major Marimba & Game-Reward Foley Mixer: [make_audio_duolingo.py](scripts/make_audio_duolingo.py)
