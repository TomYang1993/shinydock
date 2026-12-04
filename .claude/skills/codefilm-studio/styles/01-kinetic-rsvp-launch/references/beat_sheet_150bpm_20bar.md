# 20-Bar (`32.00s · 1,920 frames @ 60fps · 150 BPM`) Master Beat Sheet

Exact integer-frame sync at `150 BPM @ 60fps`:
- **1 bar** = `1.600s` = `96 frames`
- **1 beat (1/4)** = `0.400s` = `24 frames`
- **1/2 beat (1/8 RSVP window)** = `0.200s` = `12 frames` (`200ms`)
- **1/4 beat (1/16 strobe)** = `0.100s` = `6 frames` (`100ms`)

| Bar | Time | Frames | Audio Cue (`synth_dont_blink_150bpm.py`) | Visual Role & Fusion Pattern |
|---|---|---|---|---|
| **1** | `0.00–1.60s` | `0–95` | Rimstick intro → Kick+Clap (`0.80s`) → Kick+Snare (`1.20s`) | Minimalist eye/brand mark opens & blinks (`f024`) → 12f RSVP bursts: `别眨眼。` → `DON'T` (black) → `BLINK.` (white) → `PRODUCT NAME` (`#FF4524` burst) |
| **2** | `1.60–3.20s` | `96–191` | Syncopated dry kick/snare/rim groove | Material + weight RSVP (`五级` / `钛金属。` / `58` / `克。`) intercut with two 24-frame darkroom macro hardware sweeps (`Clip 1`) |
| **3** | `3.20–4.80s` | `192–287` | 5× dial detent clicks (`3.60s`) → **Hero Mechanical Shutter Snap (`4.20s = f252`)** | Tactile mechanism showcase: `物理` / `滚花快门` → 36f macro dial rotation (`Clip 1`) → `#FF4524` `咔嚓。` + 1-frame white flash → 24f button press (`Clip 1`) |
| **4** | `4.80–6.40s` | `288–383` | Driving groove → 16th-note tom fill (`6.00–6.30s`) | Key optical/core spec (`f/1.4` / `蓝宝石镜组`) → Full-word **`O` Punch-Through**: scale entire word uniformly around center `O` hole (`f336–f383`) flying straight into `Clip 2` optical macro! |
| **5–6** | `6.40–9.60s` | `384–575` | Heavy groove + glass pings + shutter snaps (`7.20s`, `8.40s`) | Extended hero optical/core macro (`Clip 2`, e.g., 9-blade iris opening wide) intercut on exact snare/shutter hits with 12-frame white/black staccato cards (`九叶片` / `机械光圈` / `多层镀膜` / `暗光通透。`) |
| **7** | `9.60–11.20s` | `576–671` | Syncopated woodblock + dial clicks (last 4 16th-notes!) | **Apple Colorway Flash**: 3 angle-locked studio stills (`24f` each: Finish 1 → Finish 2 → Finish 3) with seamless edge-matched studio background + top editorial label, ending in rapid `6f` colorway strobe + stark black summary card! |
| **8** | `11.20–12.80s` | `672–767` | Punchy kick/clap/rim | Thinness/form-factor reveal: `薄至` → `12.8 mm` → 42f razor-thin side profile (`Clip 3` mid-rotation) with clean top header (zero overlap on metal body!) → `随手放进` → `衬衫口袋。` (`#007AFF`) |
| **9–10** | `12.80–16.00s` | `768–959` | **Hero Shutter Snap (`13.10s = f786`)** + crystal chimes → **Tape Stop (`15.84s`)** | Action-to-output cuts: 20f trigger press (`Clip 1`) → flash → rapid staccato alternation of 3 hero output artifacts (photos/UI/samples) and 12f RSVP cards (`按下` / `即成片。` / `零后期` / `直出。`) |
| **11–13** | `16.00–20.80s` | `960–1247` | **HARD SILENCE (`16.00s`)** → subtle clock ticks (`17.00s`, `19.10s`) → 4 accelerating rimstick clicks (`20.00–20.60s`) | **Apple Deadpan Product Comedy Brake**: Serene `#FAFAFA` white: `等等。` (`f960`) → `屏幕呢？` (`f1020`) → Calm 180° studio spin (`Clip 3` `f1080`) dissolving to crisp laser-engraved rear still (`没有屏幕。`) → `挺好。` (`f1200`) → hard black invert `继续。` (`f1224`)! |
| **14** | `20.80–22.40s` | `1248–1343` | **Double-Time Climax** (4-on-floor + claps + woodblocks) | 8 alternating 12-frame slots: `[Spec Card]` ↔ `[Extreme Macro Clip]` (`58g` ↔ edge, `f/1.4` ↔ iris, `0.03s` ↔ dial, `14 天` ↔ Space Black punch-in) |
| **15** | `22.40–24.00s` | `1344–1439` | Driving double-time percussion | **Swiss 4-Quadrant Spec Grid**: 4 key product specs (`#FF4524`, `#007AFF`, `#000000`, `#FFFFFF`) lighting up sequentially on 12f beats, then alternating strobe |
| **16** | `24.00–25.60s` | `1440–1535` | Escalating 16th-note snare/tom roll crescendo | Punchline + price flash + full-screen `3` (`f1488`) → `2` (`f1504`) → `1` (`f1520`) countdown |
| **17–18** | `25.60–28.80s` | `1536–1727` | **Sub-Drop + Shutter + Major-9th Chord Resolve** | **Iconic Apple Daylight White Studio Hero**: Locked `hero_main.png` gently pushing `0.84 → 0.90` on exact edge-matched studio white below centered `PRODUCT NAME` + tagline |
| **19–20** | `28.80–32.00s` | `1728–1919` | Crisp double-hit ending → clean silence → **Final Cheeky Shutter/Wink (`31.30s = f1878`)** | Pure `#FFFFFF` closing pricing signature (`PRODUCT NAME` · `¥2,499 起` · finishes · credit footer) with minimalist vector eye above that **blinks ONCE** on exact `f1878`! |

## Cupertino Typography & Layout Defaults (`1920×1080`)
- **Font stack**: `-apple-system, BlinkMacSystemFont, "SF Pro Display", "PingFang SC", "Helvetica Neue", sans-serif`
- **RSVP single words**: `220px–340px`, `font-weight: 800`, `letter-spacing: -0.045em`, sharp `easeOutExpo` scale settle (`1.14 → 1.0` or `0.90 → 1.0` over `7–10` frames).
- **Deadpan silence cards**: `74px–82px`, `font-weight: 500`, `color: #1d1d1f` on `#fafafa`, calm `easeOutCubic` opacity fade.
- **Studio hero headers**: `top: 64px`, title `82px–100px` (`#1d1d1f`), subtitle `24px–34px` (`#6e6e73`), product image shifted down `offsetY: +84..+108px` at `scale: 0.84..0.90`.
