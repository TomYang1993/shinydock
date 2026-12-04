> **Style Pack ID**: `07-elastic-zoom-demo`  
> **Category**: SaaS & AI Tools  
> **Aesthetic Benchmark (Inspired by)**: Screen Studio Elastic Auto-Zoom Demo  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Screen Studio 3D Elastic Auto-Zoom & macOS Demo Film (`38.80s · 13 Shots · 1080p60`)

Direct and render Screen Studio–grade glossy macOS product-demo launch films in pure local code (WebGL2 Curated Mesh Wallpaper + Directional Whip-Pan Motion Blur + Spring 3D Auto-Zoom Camera + Screen Studio Editor/Timeline Engine + Python G-Major Elastic Zoom & Trackpad Foley Mixer). Zero Blender, zero AI video credits.

## 1. Visual DNA & Engineering Guardrails (QA-Verified)

- **Curated macOS Mesh Wallpaper Suite (`u_wallMode` in GLSL ES 3.00)**:
  - `0`: Signature Screen Studio Violet-Indigo-Rose-Apricot Mesh (`#3D218F → #8C3DDC → #ED5C9E → #FC9452`)
  - `1`: Midnight Ocean macOS Aurora (`#0D173D → #1C57C7 → #0FADD6`)
  - `2`: Warm Sunset Peach-Berry Mesh (`#521A70 → #E84570 → #FCA347`)
  - `3`: Studio Emerald-Sky Mesh (`#0A3D42 → #129E80 → #38C2F2`)
  - Always overlay subtle 35mm fine micro-grain (`0.012`) so 8-bit H.264 mesh gradients never band.
- **Smooth-Cursor Before/After Discipline (User Feedback Lesson)**:
  - **NEVER** use raw high-frequency sinusoidal jitter (`sin(t * 44)`) on a floating cursor to depict "raw screen recording" — in motion it reads as an unintentional rendering glitch.
  - Instead, move the cursor purposefully toward a real UI button (`Deploy Production`) while rendering a clean **dashed slate polygonal raw path** that visually morphs into a **glowing violet cubic Bezier spline** (`Smooth Cursor`) the exact moment the desktop frame elastically insets onto the mesh wallpaper.
- **Zero-Poisoning Canvas Transform & Radius Guardrails (Caught & Fixed in QA)**:
  - Always clamp `roundRect(x, y, w, h, r)` with `ww = Math.max(0, w)`, `hh = Math.max(0, h)`, `rr = Math.max(0, Math.min(r, ww * 0.5, hh * 0.5))` and guard icon draws with `if (size < 6) return;` so `t = 0` (`scale = 0`) never throws `IndexSizeError` inside `arcTo` and poisons the Canvas transform matrix!
  - Always call `ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = 1.0; resetShadow();` at the very start of `renderFrame(frameIdx)`.
- **Responsive Narrow Viewport for `9:16` & `1:1` Reframes**:
  - Inside `drawDemoMacApp(..., { narrow })`, when `narrow = true` (`w <= 440px`), hide the left sidebar, switch header copy to compact `'Overview'`, compact CTA to `'✓ Live 0.8s'`, and render 2 roomy metric cards instead of 3 so ZERO characters touch or clip across `9:16 Reels` and `1:1 Social` frames.

## 2. 13-Shot Beat-Locked Director's Cut Structure (`38.80s · 123.1 BPM · 2,328 frames`)

1. **Shot 1 (`0.00–2.45s`)**: Obsidian `#0D0C12` open — glossy violet-pink **`Screen Studio`** macOS camera-lens squircle springs in above `Screen Studio` / `Beautiful screen recordings in minutes.`.
2. **Shot 2 (`2.45–5.35s`)**: **Raw Capture → Smooth Bezier Inset** — flat edge-to-edge desktop with dashed raw trajectory morphs cleanly at `4.10s` into a padded Violet-Rose wallpaper frame with glowing violet Smooth Cursor Bezier spline gliding smoothly to `Deploy Production`.
3. **Shot 3 (`5.35–8.30s`)**: **Hero Auto-Zoom Macro Punch-In #1 (`1.0x → 2.30x` 3D Tilt)** — cursor clicks `Deploy Production` (`6.75s`) flipping it to emerald `✓ Live in 0.8s` with white click ripple + floating dark-glass keycap pill **`⌘ ⇧ P`**.
4. **Shot 4 (`8.30–11.75s` — Groove Lift #1)**: **Follow-Cursor 3D Whip-Pan (`2.25x → 2.35x → 1.0x`)** — camera tracks smoothly from `$128,400 · +42%` chart peak down to toggling `Auto-Scale Edge Nodes` ON (`10.20s`), with subtle WebGL2 directional motion blur before pulling cleanly back to full frame.
5. **Shot 5 (`11.75–15.00s`)**: **Live Screen Studio Wallpaper & Style Inspector** — full dark-mode macOS editor UI where the causal cursor clicks 3 curated wallpaper swatches (`12.45s / 13.25s / 14.05s`) mutating the live preview gradient instantaneously while Padding adjusts smoothly.
6. **Shot 6 (`15.00–16.50s` — Crisp Breath Dip)**: Editorial interstitial on `#0D0C12`: **`Every click.`** / violet-pink gradient **`Automatically framed.`**.
7. **Shot 7 (`16.50–20.00s` — Peak Groove)**: **Purple Zoom-Block Timeline** — white playhead scrubs smoothly across 3 purple `🔍 2.2x` Zoom Blocks & waveform, driving 1:1 live auto-zoom on the preview canvas directly above.
8. **Shot 8 (`20.00–23.00s`)**: **1-Click `16:9 → 9:16` Vertical Aspect Reframe** — causal cursor clicks `9:16 Reels / X` (`21.15s`) morphing the floating Midnight-Ocean frame elastically into a portrait layout with responsive narrow app chrome.
9. **Shot 9 (`23.00–27.20s` — Dreamy Breakdown)**: **Auto-Shrinking Circular Founder Webcam PiP + Word-by-Word Auto-Captions** — bottom-left webcam bubble smoothly shrinks (`84px → 58px`) during zoom-in while captions highlight live (`"Every zoom feels like After Effects — automatically."`).
10. **Shot 10 (`27.20–31.80s`)**: **1-Click 60fps Export & Shareable Link Modal** — cursor clicks `Export & Copy Shareable Link` (`28.45s`), progress sweeps to `100%`, locking `✓ screen.studio/share/launch-v2 (Copied!)`.
11. **Shot 11 (`31.80–33.75s` — Explosive Finale Drop, `0.487s` per beat)**: 4-beat elastic strobe alternating mesh wallpaper & obsidian: **`RECORD.`** → **`ZOOM.`** → **`POLISH.`** → **`SHARE.`**.
12. **Shot 12 (`33.75–36.20s` — Peak)**: **3D Multi-Format Fan** — `9:16 Shorts` (left), hero `16:9` with webcam bubble (center), and `1:1 Social` (right) fanning over Violet-Rose Mesh.
13. **Shot 13 (`36.20–38.80s` — Warm Resolution)**: Glossy **`Screen Studio`** macOS icon + wordmark + 4 glass pills (`AUTO-ZOOM · SMOOTH CURSOR · 60FPS EXPORT · MACOS`) fading cleanly to obsidian stillness.

## 3. 38–40s 122 BPM G-Major Audio & Elastic Foley Protocol

- **Suno Pro V6 Prompting (`duration: 40, duration_strict: true`, ZERO artist/brand names)**:
  - `bright bouncy modern indie electronic product demo soundtrack, 122 BPM, G major, glossy warm Rhodes electric piano chords, crisp playful kalimba and marimba plucks, tight snappy modern studio percussion and subtle finger snaps, warm bouncy synth bassline, joyful energetic rhythmic lift at 8 seconds and 16 seconds, airy spacious chime breath at 29 seconds, sparkling uplifting finale climax from 30 to 37 seconds resolving cleanly on a bright warm major ninth chord fading gently to silence by 40 seconds, pristine polished commercial mix, instrumental only, no vocals`
  - Auto-screen takes with `suno.audio-analysis` (target `>94% instrumental`, `xylophone / percussion`) and present ONLY the single cleanest winner to the user.
- **G-Major Elastic Zoom & Trackpad Foley (`scripts/make_audio_screenstudio.py`)**:
  - Upward/downward glossy camera air glides (`synth_elastic_zoom`) on every auto-zoom punch-in & pull-out, crisp macOS trackpad clicks (`2150 Hz` + `230 Hz` thock) on every causal UI click, bright G-major kalimba/bell pops (`G4 / B4 / D5 / G5 / D6`) on Deploy / Toggle / Swatch / Export, and warm `G2 (98.00 Hz)` sub pulses on the 4-beat strobe.
  - Export BOTH `*_master.wav` and `*_bgm_only.wav` calibrated around `-17.3 to -17.4 dB` RMS with zero clipping.

## 4. Mandatory QA & 16 GB Mac Render Pipeline

1. **Hook Contract**: Expose `window.setFrame = window.renderFrame = window.__RENDER_FRAME` and guard live RAF playback with `if (!new URLSearchParams(location.search).get('capture'))`.
2. **16-Frame Interactive QA**: Capture PNGs spanning all 13 shots (`75,220,295,415,595,815,945,1095,1315,1510,1695,1845,1935,2095,2215,2250`), stitch 4×4 `qa_sheet.png`, and inspect full-res hero frames (`Shot 2 Smooth Bezier Before/After`, `Auto-Zoom Macro`, `Wallpaper Inspector`, `Purple Zoom Timeline`, `9:16 Narrow Reframe`, `Webcam + Captions`, `3D Multi-Format Fan`, `Finale`) via `read_file`.
3. **Serial Render & Dual-Master Mux (`--workers 2` Safety Cap)**:
   ```bash
   node ../../scripts/render_parallel_cdp.mjs \
     --html <project>/style26_screenstudio_1080p60.html \
     --out <project>/frames \
     --width 1920 --height 1080 --workers 2 --format jpeg \
     --total 2328 --frames all
   ```
   Encode `*_1080p60.mp4` (`libx264 -preset slow -crf 15 -pix_fmt yuv420p -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart -shortest`), stream-copy (`-c:v copy`) for `*_bgm_only_1080p60.mp4`, delete `frames/` and `qa_frames/` immediately, and verify via `ffprobe` + `ffmpeg -af volumedetect`.

## 5. Reference Implementation Included

- Reference WebGL2 Mesh Wallpaper + 3D Elastic Auto-Zoom Engine: [style26_screenstudio_1080p60.html](references/style26_screenstudio_1080p60.html)
- Verified 16-Frame QA Contact Sheet: [qa_sheet.png](references/qa_sheet.png)
- G-Major Elastic Zoom & Trackpad Foley Mixer: [make_audio_screenstudio.py](scripts/make_audio_screenstudio.py)
