> **Style Pack ID**: `23-luminous-mesh-fintech`  
> **Category**: Fintech & Markets  
> **Aesthetic Benchmark (Inspired by)**: Stripe Luminous Mesh & Global Payment Flow  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Stripe Luminous Silk Mesh & 3D Titanium Card Film (`1080p 60fps · Pure Local WebGL2`)

Direct, raymarch, score, visually QA, and render **Stripe Sessions × Apple Card–grade Silicon Valley fintech launch films** in pure local code (WebGL2 fluid silk shader + true 3D raymarched PBR titanium card + crisp 2D architectural UI & 3D dot-matrix payment globe + headless Chrome CDP + FFmpeg).

---

## 1. Story-First Mandate: Trace One Real Global Transaction

Never ship an empty floating gradient + spinning credit card. Ground every film in **one crystal-clear, relatable global commerce journey** readable in 2 seconds muted:

| Act | Time (Beats @ ~120 BPM) | Backdrop Mode | Narrative Beat & Visual Payoff |
| :--- | :--- | :--- | :--- |
| **Act 1** | `0.00–3.98s` (Bars 1–2) | Gallery White (`#F6F9FC`) + upper 10° slanted Silk Mesh | **`One tap in Tokyo.`** True 3D raymarched brushed titanium card enters right-center, catching dynamic studio softbox sheen and rainbow silk reflections on its chamfered edges. |
| **Act 2** | `3.98–7.96s` (Bars 3–4) | Slanted Silk + White | **`¥6,800 → ✓ APPROVED IN 23MS`**. Titanium card glides left and pulses concentric NFC ripples; crisp floating white Checkout Card shows live multi-currency FX (`USD / EUR / GBP`) and snaps emerald `✓ APPROVED IN 23MS` on exact beat (`5.47s`) with `F5 → C6` chime! |
| **Act 3** | `7.96–13.92s` (Bars 5–7) | Stripe Midnight Indigo (`#0A0B24`) + subtle silk aurora | **`Zero borders.`** Oversized Stripe Sessions left data column (`135+ Currencies · 23ms Auth · 99.999% SLA`) paired with a rotating **3D Dot-Matrix Payment Globe** shooting glowing multi-color great-circle arcs (`TOKYO → SINGAPORE → LONDON → NEW YORK → SF`). |
| **Act 4** | `13.92–17.89s` (Bars 8–9) | Full-bleed animated 4-color Silk Mesh | **`One unified financial stack.`** Three crisp white elevated fintech bento modules (`Instant FX` curve, `Radar AI` `99.98%` ring, `Live Treasury` `$1,420,890` bars) spring in on consecutive beats. |
| **Act 5** | `17.89–23.00s` (Bars 10–11+) | Gallery White + upper-right 10° Silk Ribbon | **`MERIDIAN.`** Bold `#0A2540` wordmark with signature `#635BFF` blurple period `.` left-aligned, balanced by the hero 3D brushed titanium card hovering cleanly on the right. |

---

## 2. Calibrated Stripe Sessions Palette

| Role | Hex | Usage |
| :--- | :--- | :--- |
| Stripe Blurple | `#635BFF` | Primary silk anchor, brand period `.`, CTA / accent badges |
| Electric Violet | `#A960EE` | Fluid silk wave midtone, settlement arcs |
| Warm Coral-Apricot | `#FF705C` | Diagonal warm silk ribbon, Live Treasury highlight |
| Sunlit Gold | `#FFCB57` | Fluid silk highlight, Tokyo hub, champagne EMV chip |
| Glacier Cyan | `#00D4FF` | Cool silk edge, Singapore arc, Midnight data accent |
| Editorial Gallery White | `#F6F9FC` | Clean studio lower half (Acts 1, 2, 5) |
| Deep Ink Navy | `#0A2540` | Crisp Stripe typography on white |
| Stripe Midnight Indigo | `#0A0B24` | Act 3 global settlement network dark stage |
| Approval Emerald | `#059669` | `✓ APPROVED IN 23MS` CTA & `Radar AI` ring |

---

## 3. Core 3D Graphics & Shader Engineering

### A. Domain-Warped 4-Color Stripe Silk + 10° Architectural Slant
- Warp normalized coordinates via 3 coupled low-frequency trigonometric waves (`w1, w2, w3`) mixing Blurple → Violet → Coral → Gold → Cyan with a subtle satin sheen highlight.
- Slice cleanly against pure gallery white or midnight indigo via `smoothstep(u_slantCut - 0.004, u_slantCut + 0.004, uv.y + uv.x * 0.21)`.

### B. True 3D Raymarched PBR Brushed Titanium Card
- Render a procedural `1024×646` high-res card face (`u_cardTex`) containing brushed micro-lines, logo emblem, champagne-gold EMV chip with recessed contact grooves, contactless NFC waves, and laser-etched typography.
- Intersect a chamfered ISO 7810 ID-1 rounded box (`sdRoundBox(lp, vec3(0.86, 0.535, 0.015), 0.048)`) in 64 raymarch steps (`ro = vec3(0, 0, 3.35)`).
- Cast a soft physical drop shadow onto the background plane behind the card (`exp(-max(dShad, 0.0) * 6.8)`).
- Reflect the live `stripeSilk()` environment across the Fresnel grazing angles and chamfered metallic bevel edges (`isBevel * 0.35 + fresnel * 0.48`).

### C. Critical Pitfall Prevention (Verified in QA)
1. **Canvas 2D Shadow Reset Bug**: After drawing a drop-shadowed white card (`ctx.shadowBlur = 55; ctx.shadowOffsetY = 24;`), ALWAYS reset **ALL THREE** properties (`ctx.shadowColor = 'transparent'; ctx.shadowBlur = 0; ctx.shadowOffsetY = 0;`)! Clearing only `shadowBlur` leaves a sharp 24px ghost shadow behind every subsequent text line and chart inside the card.
2. **Brushed Titanium Overexposure Guard**: Keep primary specular (`spec1`) around `0.44` and diagonal light-ribbon sweep around `0.16` so front-facing metallic silver titanium never blows out to flat white — preserving the brushed metal grain, gold chip, and card numbers at every yaw angle.
3. **ANGLE/Metal VBO Safety**: Always bind an explicit 6-vertex fullscreen quad VBO (`in vec2 aPos;`), zero GLSL reserved words (`active`, `sample`, `input`, `output`, `filter`, `smooth`), and use `mix()` (never `lerp()`).

---

## 4. Audio & Beat-Sync Pipeline

1. **Music Style Prompt (Suno Pro V6, Instrumental)**:
   - `sleek Silicon Valley fintech product launch music, 120 bpm, F major, warm glossy Fender Rhodes chords, crisp tight minimalist electronic groove, silky analog sub-bass, sparkling marimba plucks, Stripe and Apple Card commercial soundtrack vibe, polished luxury modern optimistic energy, crisp clean studio mix`
2. **Zero-Credit Recording or Approved Lossless Download**:
   - Either trim a user-uploaded recording to exact `FirstSound` Bar 1 Beat 1 (`T_START`) verified via `suno.audio-analysis` OR download lossless WAV only after explicit user approval.
3. **F-Major Luxury Fintech Foley** ([make_audio_stripe.py](file://./scripts/make_audio_stripe.py)):
   - Export both `*_master.wav` (BGM + metallic titanium tap, glossy 2-note `F5 → C6` payment approval chime, airy silk transition whooshes, and F-major pentatonic settlement arc sparks) and `*_bgm_only.wav`.

---

## 5. Mandatory Visual QA & 1080p60 Render Workflow

1. **16-Frame QA Sheet FIRST**: Capture 16 frames across all 5 acts (`--workers 2 --format png`), stitch `qa_sheet.png`, and inspect BOTH `qa_sheet.png` AND 4 full-res key frames via `read_file` before full render.
2. **Serial Low-RAM Full Render (16 GB Mac Safe)**: Run `render_parallel_cdp.mjs` with `--workers 2 --format jpeg --total 1380 --frames all` (~43–50s on M4).
3. **Dual-Version FFmpeg Muxing & Cleanup**: Encode `libx264 -preset slow -crf 15 -pix_fmt yuv420p -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart -shortest`, stream-copy (`-c:v copy`) for the pure-BGM cut, delete `frames/` and `qa_frames/`, and verify via `ffprobe` + `volumedetect`.

---

## 6. Bundled Golden References

- **Verified 1080p60 Reference Engine (`MERIDIAN.`)**: [style13_stripe_meridian_1080p60.html](file://./references/style13_stripe_meridian_1080p60.html)
- **Verified 16-Frame Storyboard QA Benchmark**: [qa_sheet.png](file://./references/qa_sheet.png)
- **Verified Audio & Fintech Foley Script**: [make_audio_stripe.py](file://./scripts/make_audio_stripe.py)
