> **Style Pack ID**: `33-inflatable-ceramic-3d`  
> **Category**: Consumer, Tactile 3D & Experimental  
> **Aesthetic Benchmark (Inspired by)**: Airbnb Summer 2025 3D Icons × Spline Tactile Matte Ceramic & Soft-Body Storytelling  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, `../../scripts/mux_dual_masters.sh`, and `../../scripts/verify_film.py`.  
> *Trademark Notice: Brand names above are cited solely as visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Inflatable Matte Ceramic 3D Soft-Body Story Film (`1080p 60fps · Pure Local WebGL2`)

Produce warm, Pixar/Airbnb-grade **matte ceramic & inflatable soft-body 3D narrative films** in **100% pure local WebGL2 GLSL + HTML5 Canvas 2D** — zero Blender, zero polygon meshes, zero AI video credits.

---

## 1. Story-First Narrative Mandate (CRITICAL — Never Build a Feature Checklist!)

- **NEVER ship a disconnected shader showcase** ("01 Inflation → 02 Bounce → 03 Metaballs → 04 Material Roughness HUD"). Matte clay 3D only hits emotionally when **recurring 3D objects live out ONE continuous, relatable human story** from second `0.0` to `32.0`.
- **Dynamic Emotional Lighting Arc**: Shift the studio cyclorama mood with the story — e.g., overcast cool office slate (`FRI 17:59`) → burst into warm sunlit cream (`FRI 18:00`) → golden-apricot sunset sky → cozy glowing honey-amber indoor lantern twilight!
- **Recurring Character Props**: Reuse 2–3 signature handcrafted SDF objects across multiple acts so the viewer feels continuity (e.g., the Sage Ceramic Camera packed into the suitcase in Act 2 reappears in Act 5 to snap the photo of the glowing cottage!).
- **Zero Tech-Demo Overlays**: Ban material parameter readouts (`Roughness 0.82`, `Pure WebGL2`) and numbered chapter pills. Use only brief, human emotional captions (`Close the tabs.`, `Pack only what glows.`, `Home, away.`).

---

## 2. Visual & Optical Craft Laws

1. **Infinite Studio Soft-Box Cyclorama (`#F2EFE9 → #F7F5F0`)**:
   - Seamless cyclorama sweep fading smoothly into the sky backdrop (`smoothstep(4.2, 12.0, length(pos.xz))`) with zero horizon seam.
   - Calibrate linear backdrop values (`1.1–1.5`) before ACES Filmic tone mapping so studio white stays luminous and airy.
   - Never inject hard `opUnion` nearest-object color switches onto the floor (causes sharp Voronoi seams); use warm-tinted soft shadows + 5-tap AO + smooth radial point-light spill from emissive elements (`mat = 4.0`).
2. **Matte Ceramic Clay / Soft-Touch Silicone BRDF**:
   - **High Roughness (`0.78–0.86`)**: Broad satin sheen (`pow(NdotH, 11.0) * 0.13`) — zero cheap glossy plastic glare.
   - **Wrapped Diffuse + Subsurface Scattering (SSS)**: Wrap diffuse (`(dot(N, L) + 0.38) / 1.38`) + warm Fresnel rim glow so coral, sage, ochre, and cobalt objects feel like tactile bisque porcelain or matte silicone.
   - **Micro-Bisque Grain**: Subtle 3D normal noise (`noise3(pos * 46.0) * 0.022`).
   - **Accent Materials**: Reserve brushed champagne brass (`mat = 2.0`), glossy obsidian glass (`mat = 3.0`), and warm emissive lantern glow (`mat = 4.0`) strictly for key story props (keys, buckles, camera lenses, lit doorways).
3. **SDF Geometry & WebGL2 Safety**:
   - Never use ternary `?:` on `struct Hit` in GLSL ES 3.00 (`if (a.d < b.d) return a; return b;`).
   - When adding straps/buckles onto a `sdRoundBox(p, b, r)`, remember outer extent is `b + r`, and always carve recessed slots (`opSub`) *before* attaching handles so handles stay unbroken.
   - Apply 2-tap rotated-grid supersampling (`(-0.25, +0.25)` & `(+0.25, -0.25)`) for crisp antialiased edges.

---

## 3. Verified 5-Act Story Architecture (`32.00s · 1,920 frames @ 60fps · 120.0 BPM`)

Reference film: **"Friday 18:00 · Escape the Week"**
1. **Act 1 (`0.0–6.0s`) — Overcast Office → 18:00 Liberation**: Cool grey stacked office slabs with anxious red notification dot; `FRI 17:59` flips to coral `FRI 18:00` at `t = 2.00s`, flinging slabs aside as lighting turns warm sunlit cream and a Coral-Roofed Ceramic Cottage inflates in place.
2. **Act 2 (`6.0–12.0s`) — Packing the Suitcase**: Strapped cream ceramic suitcase with brass buckles drops and squishes; Butter-Ochre Sun, Sage Camera, and Cobalt Tag arc inside one by one, puffing the suitcase before it crouches and blasts upward into the sky.
3. **Act 3 (`12.0–18.0s`) — Above the Clouds**: Plump coral-and-bisque clay airplane with spinning ochre propeller glides through golden-hour sky, parting 3 fluffy `smin` metaball clay clouds.
4. **Act 4 (`18.0–25.0s`) — Seaside Arrival & Brass Key Unlock**: On a seamless circular sandy-pebble island with sage-teal wave ring, a brushed brass key glides in and turns 90° (`t = 20.88s`), igniting warm honey lantern light inside the doorway & porthole while 3 round clay smoke puffs drift from the brass chimney.
5. **Act 5 (`25.0–32.0s`) — Snapshot & Serene Finale**: The Sage Camera from Act 2 pops in briefly (`click!` shutter flash at `t = 26.20s`), then retreats as the glowing island cottage settles left beside the calm right-side brand lockup.

---

## 4. Bundled Reference Assets

- [references/style33_v2_escape_1080p60.html](./references/style33_v2_escape_1080p60.html) — Story-First 5-Act 1080p60 WebGL2 Raymarched SDF + Minimal Story Caption Engine.
- [scripts/make_audio_v2.py](./scripts/make_audio_v2.py) — 120.0 BPM F-major 5-Act narrative Rhodes/Marimba score + office ticks, 18:00 chime, packing plops, cloud whooshes, brass key click, chimney puffs, and mechanical shutter foley.
