# CodeFilm Studio — Universal Craft & Anti-AI-Cliché Rules

Battle-tested across 33 production-rendered 1080p60 commercial launch films. Follow every rule below without exception.

## 1. Benchmark-First, Anti-Slideshow & Camera Continuity
- **NEVER copy a 4-beat 0.5s word-strobe across unrelated styles.** High-velocity RSVP strobes belong ONLY to kinetic hardware/percussion styles (e.g. `01-kinetic-rsvp-launch`, `19-crank-1bit-handheld`, `20-glyph-dot-matrix`). Calm editorial or intellectual styles (`08-editorial-teal-search`, `10-parchment-serif-editorial`, `11-emotive-watercolor-point`) MUST preserve deliberate 2.5–4.0s "Stargazing" pacing, continuous glides, and breathing room.
- **Ban "Web-PPT" layouts (No static left-image / right-bullet slides).** Never repeat a rigid 50/50 split card with bullet points fading in and out. Treat the 1920×1080 frame as a continuous cinema stage: use macro single-control hero framing, full-bleed 3D spatial depth, typographic sentences with embedded live UI controls, or focused optical close-ups with generous negative space.
- **Ban lazy opacity crossfades between unrelated shots.** Never glue every shot together with generic 0.5s fade-to-white/black slideshows. Connect consecutive shots with motivated cinema handoffs:
  - **Spatial continuity**: dolly through a hero control, pull back from a macro detail to the full workspace, or pan smoothly along a cursor trajectory.
  - **Physical & optical transitions**: fluted glass curtain wipe, occlusion sweep, rack-focus plane shift, element morph-carry, or geometric match-cut on shared radius/axis.
  - **Musical hard cuts**: clean zero-frame hard cuts locked directly to verified bar/beat downbeats.
- **Vary shot cadence (Burst & Breath).** Never hold every shot for the exact same metronomic duration unless a style explicitly calls for rhythmic symmetry; pair energetic visual escalation with intentional 0.4–1.0s readable settle holds on key claims and lockups.
- **Avoid generic SaaS bento-PPT clutter.** Calibrate every color swatch, typeface pairing, icon silhouette, and transition mechanic directly to the style's real-world visual grammar.

## 2. Deterministic Render Contract (Zero Frame Drift)
- Always expose `window.setFrame = window.renderFrame = window.__RENDER_FRAME` and `window.__TOTAL_FRAMES = TOTAL_FRAMES`.
- Drive **100%** of animation strictly from `t = frameIdx / 60`. Never read `Date.now()`, `performance.now()`, or `Math.random()` inside `renderFrame`.
- Guard live browser RAF preview with `if (!new URLSearchParams(location.search).get('capture'))` so headless CDP capture is never polluted by background frames.

## 3. Canvas 2D & Geometry Safety Guards
- **Per-frame state reset**: Start every `render2D(frameIdx)` with:
  ```js
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.globalAlpha = 1.0;
  ctx.shadowColor = 'transparent';
  ctx.shadowBlur = 0;
  ctx.shadowOffsetX = 0;
  ctx.shadowOffsetY = 0;
  ```
- **Negative-radius crash guard**: Inside every `roundRect(c, x, y, w, h, r)`, clamp `w = Math.max(0, w); h = Math.max(0, h); r = Math.max(0, Math.min(r, w * 0.5, h * 0.5));` and early-return icon helpers if `size < 6`. This prevents Frame-0 `scale = 0` `IndexSizeError` exceptions from leaking an unrestored transform matrix onto all subsequent frames.
- **Dynamic text positioning (`measureText`)**: Never hardcode X-offsets after variable-length titles or symbols in headers/pills — always measure `ctx.measureText(label).width` so adjacent prices, badges, or percentages can NEVER collide.
- **Unclipped chart endpoints**: Pad animated line-chart clip rectangles horizontally by at least `±16px` (`gx0 - 16`, `(gw + 32) * p`) so circular endpoint markers never slice off at `0%` or `100%`.
- **Clipped scrolling tickers**: Always wrap scrolling marquee/ticker bars in an explicit `ctx.clip()` region stopping cleanly before pinned clock/status badges.

## 4. Visual Purity Rules
- **ZERO glossy OS emojis on flat vector UI**: Never draw system emojis (`💎`, `👑`, `⚡`, `🎯`, `🎁`, `💬`) on top of crisp flat-vector art. Draw clean geometric Canvas path icons instead.
- **ZERO erratic fake-jitter cursors**: When visualizing "raw vs. smooth" motion or UI clicks, animate clean Bezier splines (`easeInOutCubic`), never high-frequency sinusoidal mouse shaking.
- **Pixel-exact 1-bit / dot-matrix screens**: When rendering bitmap displays (`19-crank-1bit-handheld`, `20-glyph-dot-matrix`), render into a true integer-resolution offscreen buffer with `ctx.imageSmoothingEnabled = false`.

## 5. Mandatory 16-Frame Visual QA, Delivery Gate & 16 GB RAM Render Cap
- Always capture 16 representative PNGs spanning every shot, stitch `qa_sheet.png` via `scripts/qa_sheet.py`, and visually inspect BOTH `qa_sheet.png` AND at least 3–4 full-res hero frames before committing to the full render.
- On 16 GB machines, strictly cap CDP capture at `--workers 2`, render serially (never two renders concurrently), and delete temporary `frames/` and `qa_frames/` immediately after muxing.
- Always run `python3 scripts/verify_film.py <final_1080p60.mp4>` (invoked automatically by `scripts/mux_dual_masters.sh`) to verify resolution, `yuv420p`, `+faststart`, A/V sync, broadcast loudness, and zero prolonged blackouts or dead-air freezes before delivering to the user.
