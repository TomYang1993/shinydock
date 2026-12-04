> **Style Pack ID**: `15-tactile-gouache-motion`  
> **Category**: Brand & Editorial  
> **Aesthetic Benchmark (Inspired by)**: Ordinary Folk / BUCK Tactile Gouache  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Ordinary Folk / BUCK Tactile Gouache Narrative Film (`1080p 60fps · 120.0 BPM`)

Direct, animate, score, visually QA, and render boutique **Ordinary Folk / BUCK–grade tactile gouache brand commercials** in pure local code (HTML5 2D Canvas + WebGL2 12fps paper-tooth post-pass + headless Chrome CDP + FFmpeg).

---

## 1. Ironclad Creative Law: Story-First, NEVER Empty Abstract Shapes

> [!IMPORTANT]
> **Critical Lesson Learned from v1 → v2 Iteration**:
> Visually gorgeous bouncing spheres, Venn rings, and tunnels WITHOUT a concrete subject feel like an unreadable abstract motion reel — viewers immediately ask *"What is this video even about?"*
> **Every Ordinary Folk / BUCK commercial MUST tell a crystal-clear, 1-sentence concrete story that a viewer understands in 2 seconds EVEN WITH THE SOUND MUTED.**

### Mandatory Story-First Checklist (Before Writing 1 Line of Code)
1. **Concrete Subject & Brand**: Establish a real or sharply defined brand/product/ritual (e.g., `TIDY. — Turn Chaos into Craft.` workspace app, a specialty coffee roaster, an AI chore-delegation assistant, a creative studio tool).
2. **Readable Chapter Headlines**: Place a crisp, high-contrast rounded geometric chapter title in the dedicated top breathing zone (`y = 114px`, `66px` bold sans + small `18px` `01 / KICKER` above) so every act states its narrative beat in 2–4 punchy words.
3. **Expressive Minimalist Protagonist (`Jelly Buddy`)**: A stippled gouache sphere with minimalist pill eyes (`happy`, `wide`, `dizzy`, `squint ^_^`) and volume-preserving squash-and-stretch (`sx * sy ≈ 1.0`). Zero cheesy cartoon mouths or over-detailed limbs — emotion comes purely from eye gaze, blinking, sweat drops, and elastic deformation.
4. **Tactile Everyday Props**: Replace generic geometric primitives with unmistakable, charming hand-crafted props — crooked sticky notes (`TODO ???`, `URGENT!`), browser tabs (`v2_FINAL_2`), red notification pills (`99+`), color-coded workspace cards (`NOTES`, `TASKS`, `IDEAS`), ascending workflow milestone blocks (`DRAFT → PLAN → BUILD → TEST → READY ✓`), and a folded paper airplane.
5. **Color-Coding Continuity**: If `NOTES = Butter (#F4C844)`, `TASKS = Cobalt (#4E718F)`, and `IDEAS = Coral (#E85A42)` in Act 2, keep those EXACT category colors through Act 3 and Act 5's closing pills!

---

## 2. Curated Ordinary Folk Gouache Palette (Zero Neon / Zero Flat SaaS Glow)

| Role | Token | Hex | Usage |
| :--- | :--- | :--- | :--- |
| Warm Oatmeal Paper | `oat` | `#EAE1D5` | Intro, Act 1, Act 5 gallery paper canvas |
| Card Cream | `cardCream` | `#FAF6F0` | Clean workspace cards, notebook, paper airplane top wing |
| Fresh Sage Mint | `sage` | `#D8E8D4` | Act 2 clarity/sorting backdrop |
| Warm Terracotta | `terracotta` | `#E89852` | Act 3 momentum staircase backdrop |
| Deep Ink Plum | `plum` | `#221C29` | Primary typography, hand-inked creases, Act 4 sky core |
| Hero Coral | `coral` | `#E85A42` | Protagonist Jelly Buddy, `IDEAS` category, tagline accent |
| Butter Ochre | `butter` | `#F4C844` | `NOTES` category, companion buddy, sticky notes |
| Studio Cobalt | `cobalt` | `#4E718F` | `TASKS` category, companion buddy, browser tabs |
| Botanical Emerald | `emerald` | `#1F8E52` | Completed checkmarks `✓`, `READY` milestone block |
| Soft Lilac | `lilac` | `#B59EC4` | Secondary notes, `BUILD` milestone block |
| Alert Vermilion | `vermilion` | `#D93B32` | Chaotic `99+` notification badges ONLY in Act 1 |

---

## 3. Exact 5-Act 120.0 BPM Narrative Architecture (`23.00s · 1,380 frames`)

Every single beat is an exact integer `30 frames` (`0.500s` at `60fps`). Musical Bar 1 Beat 1 lands at `1.000s` (following a 2-beat pickup intro `0.00–1.00s`):

| Section | Time (Frames) | Beat Anchor | Story Beat & Visual Action | Seamless Transition Out |
| :--- | :--- | :--- | :--- | :--- |
| **Intro** | `0.00–1.00s` (`0–60`) | Pickup | **`A NEW IDEA.`** Clean notebook opens; Jelly Buddy peeks happily, then looks UP startled as an overhead shadow looms. | Immediate beat-1 slam |
| **Act 1** | `1.00–5.00s` (`60–300`) | Bars 1–2 | **`TOO MANY TABS.`** Sticky notes, browser tabs & red `99+` pills slam down every `0.50s` beat; Buddy squishes & sweats nervously, then inhales deeply at `4.55s`. | Expanding circular sage-mint gouache bloom (`4.72–5.00s`) |
| **Act 2A** | `5.00–7.00s` (`300–420`) | Bar 3 | **`SORT IT OUT.`** All messy notes swoop along curved Bezier paths into 3 stippled color hoops (`NOTES` / `TASKS` / `IDEAS`); each ring bounces elastically & pops a `✓`. | Continuous morph into cards (`7.00–7.52s`) |
| **Act 2B** | `7.00–11.00s` (`420–660`) | Bars 4–5 (Section B) | **`EVERYTHING CLICKS.`** Hoops expand into 3 tidy workspace cards; Buddy hops across the top edge on beats `8.0, 8.5, 9.0s`, flipping every row to emerald `✓`. | Curved rising terracotta gouache curtain (`10.60–11.00s`) |
| **Act 3** | `11.00–15.00s` (`660–900`) | Bars 6–7 | **`MAKE IT MOVE.`** Buddy hops beat-by-beat up 5 ascending milestone blocks (`DRAFT → PLAN → BUILD → TEST → READY ✓`), lighting each block + confetti burst, then folds the final card into a paper airplane. | Deep plum circular iris wipe (`14.68–15.00s`) |
| **Act 4** | `15.00–19.00s` (`900–1140`) | Bars 8–9 (Reprise) | **`SHIP TOGETHER.`** Concentric color-block perspective tunnel rushing outward + floating clouds + Paper Airplane piloted by Coral Buddy with Cobalt & Butter wingmates in V-formation. | Curved oatmeal paper sheet sweep (`18.62–19.00s`) |
| **Act 5** | `19.00–23.00s` (`1140–1380`) | Bars 10–11 | **`TIDY.`** Paper airplane loops into overhead emblem; giant bold wordmark rises; at `20.50s` Buddy bounces in and lands squarely as the coral period `.`, compresses (`1.36× / 0.73×`), and double-blinks! Tagline + 3 color-matched pills below. | Hold & smooth audio fade-out |

---

## 4. Core Visual & Rendering Engineering

### A. Tactile Gouache Dissolve-Brush Stippling
- Generate a deterministic `256×256` offscreen stipple pattern (`6,200` warm plum + cream dots via `hash1()`) once at boot.
- Inside every hero circle/character, clip and layer:
  1. Lower-right radial shade crescent (`darkCol`)
  2. Upper-left soft highlight crescent (`lightCol`)
  3. Tileable dissolve-brush stipple overlay (`globalAlpha = 0.36`)

### B. WebGL2 12fps Paper-Tooth Boil & Risograph Registration Post-Pass
- Always composite the 2D Canvas (`sceneCanvas`) into a WebGL2 quad (`u_tex`) using an explicit **6-vertex VBO** (`in vec2 aPos;` — required for ANGLE/Metal headless Chrome stability; never rely on `gl_VertexID` alone).
- Step `u_boil = Math.floor(frameIdx / 5)` for authentic **12fps hand-painted boil** on top of silky **60fps character physics**.
- Apply delicate `±0.4px` horizontal R/B risograph registration micro-offset, dual-octave cotton rag paper fiber + fine grain (`* 0.036`), and a gentle gallery vignette (`0.84–1.02`).
- **GLSL Reserved Words**: Never name uniforms/variables `active`, `sample`, `input`, `output`, `filter`, or `smooth`, and always use `mix()` (never `lerp()`).

### C. Critical Pitfall Prevention (Verified in QA)
1. **Concentric Tunnel Draw Order (Act 4)**: Always **sort rings by radius DESCENDING (`b.rad - a.rad`)** before drawing! If you draw small-to-large, the outermost ring paints over the entire canvas and turns Act 4 into a flat solid color.
2. **Figure-Ground Contrast in Act 4**: Add a subtle deep-plum radial scrim (`rgba(34,28,41,0.78 -> 0.0)`) centered behind the paper airplane & 3 Jelly Buddies AND a soft top gradient scrim behind `SHIP TOGETHER.` so neither the white title nor the Butter/Cobalt Buddies ever wash out against bright outer tunnel rings.
3. **Exact Wordmark + Period `.` Centering (Act 5)**: Measure `ctx.measureText(BRAND).width` dynamically so `BRAND` + `dotGap` + `BuddyPeriod` sits dead-center horizontally at every font rendering metric.

---

## 5. Audio & Beat-Sync Pipeline (Suno Pro MCP + Key-Matched Foley)

1. **Music Style Prompt (Suno Pro V6, Instrumental)**:
   - Warm boutique animation studio groove at **120 BPM**, **G major**, **4/4**, tactile marimba + wooden xylophone + pizzicato upright bass + soft brush snare + sunny acoustic guitar plucks + playful glockenspiel accents, clean crisp mix, no vocals.
2. **Download Credit Gate**:
   - Generate via `suno.audio-create` and analyze beat timestamps with free `suno.audio-analysis`.
   - **NEVER** call `suno.audio-download(..., confirm: true)` without explicit user approval (or let the user supply a local audio recording).
3. **Exact Beat-Grid Alignment & Foley Mixing**:
   - Reference script: [make_audio_of.py](file://./scripts/make_audio_of.py).
   - Trim start (`T_START`) so pickup leads directly into Bar 1 Beat 1 at `t = 1.000s`, normalize BGM to `-15.5 dBFS RMS`, and export BOTH:
     - `*_master.wav`: BGM + G-major tuned narrative foley (cardstock sticky-note slaps, upward bubble pops, checkmark chimes, G-major pentatonic woodblock step hops `392/440/494/587/784 Hz`, airy paper-plane whoosh, final period landing pop) soft-clipped with `tanh`.
     - `*_bgm_only.wav`: Pure Suno lossless master without foley.

---

## 6. Mandatory Visual QA & Deterministic 1080p60 Render Workflow

1. **16-Frame QA Contact Sheet FIRST** (never render 1,380 frames blind!):
   - Capture 16 key narrative frames covering Intro, Act 1 piling chaos, Act 2A sorting swirl, Act 2B clean cards + Buddy hops, Act 3 milestone stairs + airplane fold, Act 4 tunnel + 3 buddies, and Act 5 `BRAND.` lockup (`--workers 2 --format png`).
   - Stitch into `qa_sheet.png` (`4×4`, `1920×1080`) and visually inspect BOTH `qa_sheet.png` AND 3–4 full-res key PNGs via `read_file`. Fix any overlap, draw-order, or color-contrast issue before full render.
2. **Full Serial Render (16 GB Mac Safe)**:
   - Run `render_parallel_cdp.mjs` with `--workers 2 --format jpeg --total 1380 --frames all` (takes ~48–52s on Apple M4). Never launch concurrent Chrome CDP render jobs.
3. **Dual-Version FFmpeg Muxing & Cleanup**:
   - Encode master MP4: `libx264 -preset slow -crf 15 -pix_fmt yuv420p -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart -shortest`.
   - Stream-copy video (`-c:v copy`) + `*_bgm_only.wav` for the pure-BGM cut.
   - Immediately delete temporary `frames/` and `qa_frames/` directories.
   - Verify `1920x1080`, `60/1 fps`, `nb_frames=1380`, `duration=23.000000` via `ffprobe` and check `volumedetect` (`mean_volume ≈ -16 dB`, `max_volume ≤ -3.5 dB`).

---

## 7. Bundled Golden References

- **Verified 1080p60 Reference Engine (`TIDY.` Narrative Brand Film)**: [style11_ordinary_folk_v2_tidy_1080p60.html](file://./references/style11_ordinary_folk_v2_tidy_1080p60.html)
- **Verified 16-Frame Storyboard QA Benchmark**: [qa_sheet.png](file://./references/qa_sheet.png)
- **Verified Audio & Foley Mastering Script**: [make_audio_of.py](file://./scripts/make_audio_of.py)
