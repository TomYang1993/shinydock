> **Style Pack ID**: `26-tactical-contour-sandtable`  
> **Category**: Fintech & Markets  
> **Aesthetic Benchmark (Inspired by)**: Anduril / NASA 3D Topographic Sandtable  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Cinematic 3D Luminous Topographic Terrain Briefing (`1080p 60fps · 120.0 BPM`)

Direct, raymarch, project, score, visually QA, and render **Anduril Lattice × NASA JPL × *Sicario* / *Top Gun* cinema-grade 3D topographic contour briefing films** in pure local code (WebGL2 3D raymarched terrain + hardware-crisp 2D tactical projection canvas + headless Chrome CDP + FFmpeg).

---

## 1. Ironclad Creative Law: Conflict, Stakes & Hard Cuts — NEVER a Boring GPS Demo

> [!IMPORTANT]
> **Critical Lesson Learned from v1 → v2 Iteration**:
> A single smooth cyan line gliding uninterrupted from Point A to Point B over a pretty 3D mountain with one continuous drifting camera feels like a **lifeless GPS tech demo**, NOT a gripping story.
> **Every 3D topographic briefing film MUST have Human Stakes, a Ticking Clock, a Failed Plan A (Twist), Hard Cinematic Camera Cuts on Exact Musical Bars, and a Daring Plan B Payoff.**

### Mandatory 5-Shot Dramatic Structure (`23.00s · 1,380 frames · 120.0 BPM`)
Every bar = `2.000s` (`120 frames`), every beat = `0.500s` (`30 frames`):

| Shot | Time (Frames) | Camera Cut | Narrative Beat & Visual Payoff |
| :--- | :--- | :--- | :--- |
| **Shot 1: Crisis & Stakes** | `0.00–4.00s` (`0–240`) | Tight high-ridge close-up | **`2 CLIMBERS STRANDED AT 4,540M`** (`-18°C`). Radial lidar sweep illuminates dark obsidian contours; red SOS beacon pulses on the ridge; top-right **`O₂ REMAINING`** countdown starts ticking (`12:00 → 09:42`). |
| **Shot 2: Plan A Fails (Twist!)** | `4.00–8.00s` (`240–480`) | **HARD CUT** (Bar 3.1) to high wide battle-board | White dashed **`PLAN A · DIRECT (4 MIN)`** shoots straight from `BASE CAMP` toward `SOS`. At `5.05s`, a turbulent amber-red **`BLIZZARD FRONT (90 KM/H)`** swells directly across Plan A. At **`6.50s`**, crimson vignette flashes and a bold red **`✕ PLAN A BLOCKED · BLIZZARD 90 KM/H`** slams onto the collision point! |
| **Shot 3: Plan B Detour** | `8.00–14.00s` (`480–840`) | **HARD CUT** (Bar 5.1 — exact Section B orchestral surge!) to dramatic low-altitude canyon dive | **`ONLY ONE WAY IN — FLY BELOW THE STORM`**. Crossed-out red Plan A stays visible on the left as dramatic contrast while luminous glacier-cyan **`PLAN B · EAST CANYON`** curves around the storm. `RESCUE-01` launches; bottom live cross-section plots **red Storm Ceiling overhead** vs. Plan B hugging the terrain below! |
| **Shot 4: Summit Hoist & Climax** | `14.00–19.50s` (`840–1170`) | **HARD CUT** (Bar 8.1) to tight orbital hover over summit | **`HOVERING AT 4,540M — HOIST DEPLOYED`**. Rotating landing ring locks on peak; vertical hoist tether + animated rescue basket drops while O₂ ticks tensely down. At **`17.50s`**, countdown **FREEZES in emerald (`00:12 TO SPARE`)**, a radiant **emerald relief shockwave** ripples down the 3D mountain ridges, and summit pin flips to **`2 / 2 RESCUED · SAFE ON BOARD`**! |
| **Shot 5: Dual-Route Epilogue** | `19.50–23.00s` (`1170–1380`) | Smooth pull-back (Section C resolution) | Museum-grade dark cartographic overview framing **BOTH** crossed-out red `✕ PLAN A · BLOCKED` (left) and heroic glowing `PLAN B` (right) in one unforgettable frame. Bottom lockup: **`THE LONG WAY HOME.`** · **`2 CLIMBERS SAVED · 4,540M · 00:12 OF O₂ TO SPARE`**. |

*(This exact 5-shot dramatic spine adapts cleanly to Mars Perseverance landing hazard-avoidance, super-typhoon sudden recurvature, submarine cable outage rerouting, or alpine expedition documentaries.)*

---

## 2. Calibrated Obsidian & Signal Palette (Zero Neon Matrix Green!)

| Role | Hex / RGB | Usage |
| :--- | :--- | :--- |
| Deep Obsidian Void | `#06090E` | Backdrop sky, atmospheric horizon depth fog |
| Matte Architectural Basalt | `#080C11` → `#2E3842` | Sculpted matte hill-shaded mountain terrain (NW grazing sun + cool sky rim) |
| Minor Contour (100m) | `#5C8AAD` | Razor-thin `fwidth()` anti-aliased silver-slate elevation lines |
| Index Contour (500m) | `#DCE6F0` → `#FFEBC7` | Crisper warm ivory major elevation bands every 5th contour |
| Friendly / Plan B Corridor | `#6CE5FF` | Luminous multi-pass cyan flight spline, lidar sweep, waypoints |
| Crisis / Blocked / Blizzard | `#FF4224` | SOS beacon, swirling hatched storm hazard, Plan A `✕` failure |
| Rescue / Cleared Resolution | `#4CE8A8` | Frozen `00:12 TO SPARE` clock, emerald shockwave, `2 / 2 RESCUED` |

---

## 3. Core 3D Graphics & Projection Architecture

### A. Bit-Exact Shared Heightfield (`terrainH_JS(x, z) === terrainH_GLSL(vec2(x, z))`)
- Define the alpine massif using a deterministic analytic sum of sculpted Gaussian/elliptical peaks, a carved glacial valley trough, and 4 rotated trigonometric ridged-erosion octaves (`(1.0 - abs(sin(...)))^2`).
- Run the **EXACT same mathematical formula** in both GLSL (for 3D raymarching) and JS (for `project3D(cam, wx, wy, wz)` of vertical elevation pins, ground traces, altitude curtains, and cross-section profile). Result: **millimeter-accurate 3D pin anchoring with zero drift!**

### B. WebGL2 Raymarcher + Screen-Space Anti-Aliased Contours
- **Dual-Canvas Stack**: `<canvas id="gl">` (WebGL2 3D terrain) underneath `<canvas id="hud">` (transparent native 2D Canvas positioned `fixed; inset: 0`) for ultra-sharp crisp typography, 3D pins, and spline bloom without extra texture upload cost.
- **Explicit 6-Vertex VBO**: Always bind a fullscreen quad VBO (`in vec2 aPos;`) for ANGLE/Metal headless Chrome reliability.
- **120-Step Adaptive Raymarch + 5-Step Binary Refinement**: Step by `max(0.014, diff * 0.40)` and bisect 5× on hit for razor-sharp alpine silhouettes (~50–80s for 1,380 1080p frames on Apple M4).
- **Zero-Moiré Contours**: Compute `abs(fract(hCoord - 0.5) - 0.5) / max(fwidth(hCoord), eps)` attenuated by distance (`1.0 - smoothstep(3.6, 9.2, tHit)`).

### C. Critical Pitfall Prevention (Verified in QA)
1. **Bounding Ceiling Flat-Cap Bug**: NEVER set the raymarch top bounding plane too tight (e.g. `1.45` when main peaks + ridge octaves reach `1.48`), or summits get sliced into flat plateaus! Always keep bounding ceiling safely above max possible elevation (`y <= 1.85`).
2. **Aerospace 3-Pass Gaussian Flight Spline Smoothing**: Raw `y = terrainH(x, z) + clearance` produces ugly jagged kinks whenever a flight line crosses sharp ridges. Always smooth the sampled `y` array with a 3-pass Gaussian kernel (`k = -5..5`) clamped above `gh + 0.085` so the 3D flight trajectory glides like a real aircraft!
3. **Zero Label Collision & Top-Edge Headroom**:
   - Aim `ta[1]` high enough (`0.54–0.68`) and keep `pinH ≈ 0.17` so summit callout boxes NEVER clip the top edge or collide with the top-left chapter headline.
   - Replace overlapping status tags dynamically: fade out the separate `BLIZZARD FRONT` pin when `✕ PLAN A BLOCKED · BLIZZARD 90 KM/H` activates at `6.50s`, hide the separate `RESCUE-01` pill once the summit pin flips to `2 / 2 RESCUED · SAFE ON BOARD` at `17.50s`, and fade out edge-drifting `BASE CAMP` during tight canyon pans.
4. **Dynamic Elevation Consistency**: Compute all meter readouts from `heightToMeters(terrainH_JS(x, z))` so headlines, 3D pins, and the bottom cross-section profile display 100% identical numbers.

---

## 4. Audio & Beat-Sync Pipeline (Suno Pro MCP + Drama Foley)

1. **Music Style Prompt (Suno Pro V6, Instrumental)**:
   - `cinematic tactical briefing score, 120 bpm, D minor, minimalist analog sub-bass pulse, crisp clockwork telemetry tick percussion, tight muted cello ostinato, sleek modern sci-fi espionage film soundtrack, hans zimmer sicario arrival inspired, wide clean studio mix, dramatic build and resolute ending`
   - `negative_style`: `vocals, singing, dubstep, cheesy edm, heavy metal, acoustic guitar, rock drums, trap hi-hats`
2. **Download Credit Gate**:
   - Generate 2 candidates via `suno.audio-create`, run free `suno.audio-analysis` to lock exact `T_START` (Bar 1 Beat 1 → exact Section B surge at `8.000s`!), and **ONLY** call `suno.audio-download(..., confirm: true)` after user approval.
3. **Drama-Synced Foley Layer** ([make_audio_terrain.py](file://./scripts/make_audio_terrain.py)):
   - Export BOTH `*_master.wav` (BGM + restrained D-minor telemetry: `587 Hz` lidar ping, `880 Hz` SOS pulses, blizzard wind swell, crisp double-thud alert at `6.50s` Plan A Blocked, canyon cut sweep at `8.00s`, tense hoist ticks, warm D5–A5–D6 fifth relief chord at `17.50s`) and `*_bgm_only.wav` (pure Suno lossless).

---

## 5. Mandatory Visual QA & Deterministic 1080p60 Render Workflow

1. **16-Frame QA Contact Sheet FIRST**:
   - Capture 16 dramatic turning-point frames (`--workers 2 --format png`), stitch `qa_sheet.png`, and visually inspect BOTH `qa_sheet.png` AND 3–4 full-res key PNGs via `read_file` to catch any summit clipping, label overlap, or spline jitter before rendering.
2. **Full Serial Render (16 GB Mac Safe)**:
   - Run `render_parallel_cdp.mjs` with `--workers 2 --format jpeg --total 1380 --frames all` (~55–85s on M4). Never launch concurrent Chrome CDP renders.
3. **Dual-Version FFmpeg Muxing & Cleanup**:
   - Master MP4: `libx264 -preset slow -crf 15 -pix_fmt yuv420p -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart -shortest`.
   - Pure BGM MP4: stream-copy video (`-c:v copy`) + `*_bgm_only.wav`.
   - Immediately `rm -rf frames qa_frames` and verify `1920x1080`, `60/1 fps`, `nb_frames=1380`, `duration=23.000000` (`ffprobe`) + `volumedetect` (`mean_volume ≈ -16 dB`, `max_volume ≤ -2.5 dB`).

---

## 6. Bundled Golden References

- **Verified 1080p60 Reference Engine (`THE LONG WAY HOME.` Rescue Drama)**: [style12_terrain_v2_long_way_home_1080p60.html](file://./references/style12_terrain_v2_long_way_home_1080p60.html)
- **Verified 16-Frame Storyboard QA Benchmark**: [qa_sheet.png](file://./references/qa_sheet.png)
- **Verified Audio & Drama Foley Mastering Script**: [make_audio_terrain.py](file://./scripts/make_audio_terrain.py)
