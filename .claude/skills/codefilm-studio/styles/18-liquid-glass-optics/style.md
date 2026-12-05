> **Style Pack ID**: `18-liquid-glass-optics`  
> **Category**: Hardware & Optics  
> **Aesthetic Benchmark (Inspired by)**: Apple WWDC25 Liquid Glass SDF Refraction  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Apple WWDC Liquid Glass Optical Launch Film (`1080p 60fps · Pure Local WebGL2`)

Produce authentic **Apple WWDC 2025 Keynote–grade Liquid Glass** product launch films in **100% pure local code (zero Blender, zero AI video credits)** using a verified **2-Texture Hybrid WebGL2 Optical Engine** calibrated directly against Apple's official WWDC25 footage (`Session 219: Meet Liquid Glass` & `iOS 26: Introducing Liquid Glass`).

## 1. Product-Fit Gate (CRITICAL — Check Before Building)

Liquid Glass is **NOT** universal. Evaluate the target product first:
- **PERFECT FIT**: Products where a lush, colorful, or atmospheric world flows *behind* minimal, bold, floating UI controls — e.g., **macOS/iOS utilities** (Raycast, NotchNook, Arc/Dia, widgets, menu bar apps), **photography/camera/grading apps** (Halide, Kino, Darkroom), **spatial audio / music / meditation apps**, **weather / maps / AI desktop companions**.
- **POOR FIT (Route Elsewhere)**: Dense high-precision vector/CAD editors or spreadsheet/IDE grids (e.g., Figma/OpenPencil/VS Code). Route those to `framer-macro-ui-shader-film` or Swiss Industrial Manual aesthetics instead.

## 2. The 5 Verified Apple Liquid Glass Optical Laws

1. **Rich Living Backdrop (`u_bgTex`)**: Never float glass over flat solid white or plain black grids. Always drive a vibrant `1920×1080` animated 2D canvas behind the glass (sunlit sculptural sand dunes, macOS Tahoe cobalt-turquoise-coral silk aurora, Mediterranean sky + floating color blooms, anodized slate darkroom, pure studio alabaster with pastel caustic aura).
2. **2-Texture Hybrid Compositor**:
   - `u_bgTex` (`TEXTURE0`): Everything *behind* the glass — gets refracted, frosted, dispersed, shadowed, and caustic-lit by WebGL2.
   - `u_fgTex` (`TEXTURE1`, transparent): Crisp SF Pro Display labels, official SVG brand marks (`Path2D`), widget text, and interactive states floating cleanly *inside/over* the glass so typography stays 100% legible.
3. **Apple's Convex Bevel Lensing Profile**: Keep the inner ~75% of any glass pill/card optically clean (gentle magnification + controlled 13-tap Gaussian frosted blur), and concentrate steep convex lens bending + subtle RGB chromatic dispersion + dual directional Fresnel specular rim lighting inside the outer `bevelW` (`0.038–0.054`) meniscus.
4. **Smoked Contrast Tint for Light-Mode Widgets**: When placing white UI text over bright daylight backdrops (Act 3 cards/widgets), mix a cool smoked translucent body tint (`vec3(0.14–0.46, 0.22–0.58, 0.36–0.72)` at `0.24–0.34`) rather than a white veil so white numerals and text pop with effortless contrast.
5. **Seamless Viscoelastic `smin()` Morphing (Zero Seam Bug)**: When fusing two shapes (e.g. `⌘` + `space` keycaps -> unified Command Bar), smoothly shrink the secondary shape AND ramp `smin` smoothing radius `k` down to `0.0` as `morphP -> 1.0`, leaving one mathematically straight capsule with zero center pinch/bulge.

## 3. Recommended 5-Act Architecture (`24.00s · 1,440 frames @ 60fps`)

1. **Act 1 (`0.0–4.6s`) — Signature Optical Gesture / Wake**: Iconic gesture or shortcut (`▶` Play lens → `< + ○` capsule over golden dunes, OR `⌘` + `space` Liquid Glass keycaps pressing & fusing into a Command Bar over Tahoe aurora).
2. **Act 2 (`4.6–10.6s`) — Live Product Magic & Fluid Morphing**: Floating Tab Bar / Command Bar interacting live (typing, currency calc, Quick AI card expansion, or roaming magnification droplet bending giant typography behind it).
3. **Act 3 (`10.6–15.6s`) — Floating Glass Modules + Fluted Prism Curtain**: 2–3 layered frosted glass widgets/modules (Calendar/Weather/Dock or Clipboard/Windows/Extensions) with diagonal softbox specular sweep, closed by a **Fluted / Ribbed Prism Glass curtain** sweeping left-to-right across the frame (`ribFreq = 46.0`).
4. **Act 4 (`15.6–20.2s`) — Anodized Darkroom Touch-Press & Luminance**: Matte dark slate studio (`darkMode = 1.0`) with tactile circular press lens emitting an internal radial caustic glow onto the surface + smooth glowing progress/slider rail.
5. **Act 5 (`20.2–24.0s`) — Studio Alabaster Iridescent Emblem Finale**: Pure bright studio alabaster (`#F5F7FA`, soft drop shadow `0.14`) where orbiting droplets coalesce into an iridescent pearl-rainbow Liquid Glass squircle/orb housing the product's official mark + SF Pro title lockup.

## 4. Technical & Low-RAM Render Contract (16 GB Mac Safe)

- **ANGLE/Metal GLSL ES 3.00 Safety**: Always bind a standard 6-vertex fullscreen quad VBO (`in vec2 aPos;`, NEVER VBO-less `gl_VertexID`), declare all GLSL helpers strictly top-down, and NEVER use reserved GLSL words (`active`, `sample`, `input`, `output`, `filter`).
- **Audio Synthesis (`scripts/synth_liquid_glass_keynote_24s.py` / `scripts/synth_raycast_24s.py`)**: 48 kHz stereo NumPy synth (`112–118 BPM`), strictly 1D/2D arrays (never accidental 3D broadcast!), matching warm Keynote chords + glass marimba + frame-synced tactile clicks/droplets/fluted-glass whoosh (`RMS ~ -13 to -14.5 dBFS`, `Peak < -0.5 dBFS`, `0` clipping).
- **Mandatory 16-Frame Visual QA**: Before full render, capture 16 key frames across all 5 Acts using `~/.gemini/config/skills/apple-commercial-launch-film/scripts/render_parallel_cdp.mjs` (`--workers 2 --format png`), tile via `prep_footage_and_qa.py --sheet`, and visually inspect EVERY frame with `read_file`. Fix any seam, overlap, or text-contrast issue before rendering all 1,440 frames.
- **Serial Low-RAM Full Render**: Run `--workers 2 --format jpeg --frames all --total 1440` strictly serially (never concurrent Chrome renders), mux via `ffmpeg` (`libx264 -crf 15 -preset medium -pix_fmt yuv420p -movflags +faststart`, `aac 256k 48kHz stereo`), verify with `ffprobe`, and delete temporary `frames/`, `qa_frames/`, and `.wav` immediately.

## 5. Bundled Reference Templates & Scripts

- [references/liquid_glass_v2_reference.html](./references/liquid_glass_v2_reference.html) — Pure Apple WWDC25 5-Act optical showcase (Dunes, Tahoe Aurora, Widgets + Dock, Darkroom Press, Iridescent Orb).
- [references/raycast_liquid_glass_reference.html](./references/raycast_liquid_glass_reference.html) — Product-applied macOS utility launch film (official SVG mark, `⌘+Space` keycap fusion, live typing & Quick AI, 3 power modules, dark-mode deploy).
- [scripts/synth_liquid_glass_keynote_24s.py](./scripts/synth_liquid_glass_keynote_24s.py) — 112 BPM Apple Keynote optical score + water droplet & fluted-glass foley.
- [scripts/synth_raycast_24s.py](./scripts/synth_raycast_24s.py) — 118 BPM macOS utility score + lubed mechanical keycap thock & deploy chime.
