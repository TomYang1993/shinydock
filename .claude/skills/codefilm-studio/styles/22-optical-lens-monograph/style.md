> **Style Pack ID**: `22-optical-lens-monograph`  
> **Category**: Hardware & Optics  
> **Aesthetic Benchmark (Inspired by)**: Leica Monochrome Optical Monograph  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Leica Wetzlar Optical Craft & Silver-Gelatin Monograph Film (`1080p 60fps · Pure WebGL2`)

Produce luxury **Leica Camera AG Wetzlar (`M11 Monochrom` × `Q3` × `Q3 43`)** optical hardware & fine-art photography monograph commercials in **100% pure local code (zero Blender, zero AI video credits)**, uniting **4 distinct WebGL2 3D Optical Worlds** with **museum archival gallery spreads** and **intimate European chamber piano & solo cello scoring + Leica mechanical shutter foley**.

## 1. Visual & Optical Laws (Calibrated Against Official Leica Launch Films)

NEVER build generic camera slideshows! Real Leica Wetzlar films alternate between **nocturnal German precision engineering** and **luminous gallery fine-art photography**:

1. **Act 1 — Physical 9-Blade Summilux Mechanical Iris (`Leica Q3` Opening Homage)**:
   - **CRITICAL MATH LESSON (QA-Verified!)**: A convex 9-blade polygonal aperture hole is the intersection of 9 half-planes — therefore you MUST compute **`MAX`** (`maxBlade > 0.0` = steel blade, `maxBlade <= 0.0` = open optical chamber), NEVER `minBlade`!
   - **Canvas-to-GLSL Texture Orientation Rule**: Flip `ruv.y = 1.0 - ruv.y` when sampling a top-down 2D Canvas lens-bezel engraving ring (`SUMMILUX-M 1:1.4/50 ASPH. · LEITZ WETZLAR · E46 GERMANY`) inside bottom-up WebGL2 `ndc` space so lettering is never mirror-flipped!
   - Render matte-steel brushed blades (`0.14–0.25` luminance + crisp `0.28` inner machined bevel rim + overlapping blade seam shadows) opening smoothly from `f/16` (`r = 0.055`) → `f/1.4` (`r = 0.425`), veiled by subtle convex emerald (`#22A878`) & violet (`#8C35A8`) anti-reflective optical coating arcs that NEVER obscure the crisp iris blades.
2. **Act 2 — 3D Raymarched Matte Black-Paint Brass Shutter-Speed Dial (`M11 Monochrom` Homage)**:
   - Raymarch the curved matte black-paint brass Leica top-plate, pebbled vulcanite leatherette body texture, knurled machined shutter-speed dial (`u_dialTex`: white enamel `4000 · 2000 · 1000 · 500 · 250 · 125 · 60 · 30 · 15 · 8 · B` + single Leica crimson `A`), machined shutter release collar, and crimson index dot.
   - Click the dial mechanically one stop at a time (`easeOutCubic` 140ms snap) synchronized directly to subtle milled-brass detent clicks!
3. **Act 3 — Floating Aspherical Glass Lens Stack Over Sunlit Oak (`Leica Q3 43` Homage)**:
   - Hard cut to warm sunlit pale oak (`#E7DDD0`) with soft diagonal window-leaf dappled shadows (`fbm2` dapple) and a **focused golden optical caustic ring** glowing directly beneath the floating stack.
   - **Crystal Glass Realism Rule (QA-Verified!)**: Real thick optical glass elements must show **high-contrast dark total-internal-reflection (TIR) bevel rims** (`edgeBevel * 0.72 + fres * 0.45` mixed toward `#242B2E`) paired with razor-sharp white overhead softbox specular streaks (`pow(..., 180.0)`), NEVER flat milky cream!
4. **Act 4 — Optical Rangefinder Viewfinder → Cloth Shutter Blackout → Archival Monograph Spread**:
   - Raymarch a dramatic **Ansel Adams / Alan Schaller high-contrast B&W Namib Star-Dune Crest** (use smooth `sqrt(d*d + 0.004)` ridge profiles and high-precision `140`-step `max(0.012, d * 0.28)` marching so knife-edge dune crests have ZERO stair-step artifacts!).
   - Overlay illuminated white `50mm` brightline corner brackets, bottom Leica red LED exposure telemetry (`1/500 · f/1.4 · ISO 125`), and a **center split-image rangefinder focusing patch** whose horizontal ghost offset glides smoothly to `0.0px` (`FOCUS LOCK`) right before a **2-frame mechanical cloth shutter blackout (`16.18–16.28s`)**.
   - Instantly reveal the frozen silver-gelatin photograph mounted inside a warm museum archival rag mat (`#F2EFE8`) alongside italic Georgia essay typography (`"A symphony in light and shadow."`) and clean Wetzlar EXIF specifications.
5. **Act 5 — Wetzlar Crimson-Dot Lockup**:
   - Deep matte obsidian (`#0B0B0C`) + ONE enameled crimson optical dot (`#D9141E` with subtle radial specular sheen) + ultra-light tracked wordmark (`OPTIK M · WETZLAR` / `DAS WESENTLICHE · 50MM 1:1.4 ASPH.`).

## 2. Suno Pro MCP Chamber Score & Mechanical Shutter Foley Protocol

1. **Generate Luxury European Neoclassical Chamber Score via Suno Pro MCP**:
   - `model: "v6"`, `instrumental: true`, `duration: 24`, `duration_strict: false`
   - `controls: { weirdness: 0.18, style_influence: 0.85, variety: 0 }`
   - `style: "Leica Camera luxury optical commercial score, steady 96 BPM 4/4 time, intimate European neoclassical minimalism, warm close-mic felt grand piano chords, expressive lyrical solo cello melody, subtle airy chamber strings swell, ultra-delicate crisp mechanical watch-tick minimalist percussion pulse, refined Wetzlar German luxury craftsmanship atmosphere, clean intimate audiophile studio recording"`
   - `negative_style: "vocals, singing, EDM, pop drums, rock guitar, dubstep, heavy bass, cheesy corporate, upbeat dance, irregular tempo, muddy reverb"`
2. **Audiophile Mastering & Leica Mechanical Foley (`scripts/make_audio_leica_v2.py`)**:
   - Normalize active body cleanly to `-16.0 to -17.2 dBFS` RMS (intimate luxury headroom, zero harsh limiting).
   - Layer ultra-delicate authentic mechanical foley: milled brass shutter-dial detent clicks (`4.97s, 5.62s, 6.28s, 6.94s, 7.59s`), subtle G5 optical glass alignment harmonic (`8.24s`), and the **signature whisper-crisp two-curtain Leica M rubberized cloth focal-plane shutter ("tsk-clack")** at `16.18s` timed directly to the 2-frame blackout!

## 3. Technical Guardrails & Mandatory QA

- **GLSL ES 3.00 Strictness**: Always use `mix()` (NEVER `lerp()`), fullscreen 6-vertex VBO (`in vec2 aPos;`), ZERO reserved keywords (`active`, `sample`, `input`, `output`, `filter`, `smooth`), deterministic `window.setFrame(frameIdx)`.
- **Mandatory 16-Frame Visual QA**: Capture 16 frames spanning tight/half/wide iris opening, clicking brass dial stops, floating/compressed glass elements & oak caustics, split-image rangefinder focusing → lock → 2-frame blackout → museum monograph spread, and Wetzlar red-dot lockup (`--workers 2 --format png`), inspect both `qa_sheet.png` and full-res detail frames via `read_file`.
- **16 GB Mac Render Discipline**: Render serially with `--workers 2 --format jpeg`, mux with `libx264 -preset slow -crf 15 -pix_fmt yuv420p -movflags +faststart` + `aac 256k 48kHz stereo`, verify `ffprobe` & `volumedetect`, and immediately delete `frames/` and `qa_frames/`.

## Reference Implementation & Scripts

- Reference 1080p60 WebGL2 Leica Optical Monograph Film: [style6_leica_v2_1080p60.html](references/style6_leica_v2_1080p60.html)
- Chamber Score & Mechanical Brass/Cloth-Shutter Foley Script: [make_audio_leica_v2.py](scripts/make_audio_leica_v2.py)
