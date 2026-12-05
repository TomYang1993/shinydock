> **Style Pack ID**: `32-high-contrast-mincho-teaser`  
> **Category**: Consumer & Sci-Fi  
> **Aesthetic Benchmark (Inspired by)**: Anno / Matisse Mincho High-Contrast Teaser  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# EVA / Hideaki Anno High-Contrast Ultra-Bold Mincho Teaser Film (`1080p @ 60fps`)

Direct and render Studio Khara / *Neon Genesis Evangelion* / *Shin Godzilla* theatrical high-contrast Mincho teaser films in pure local code (HTML5 2D Tactical Canvas + WebGL2 AT-Field & 35mm Film Halation Post-Pass + Python DSP Foley Mixer). Zero Blender, zero AI video credits.

## 1. Visual DNA & Non-Negotiable Calibrations

Calibrated directly against *Evangelion: 3.0+1.0* Teaser 3, *The End of Evangelion* title sequence, and *Shin Godzilla* trailers:

- **Authentic Ultra-Bold Condensed Mincho (Matisse-EB Emulation)**:
  - Use macOS native **`"Toppan Bunkyu Midashi Mincho Extrabold", "凸版文久見出し明朝 Extrabold"`** at weight `900`, horizontally compressed via `ctx.scale(0.72..0.78, 1.0)` with tight tracking (`-0.04em` to `0.02em`).
  - **Forbidden Fallback Glyphs (`〇` Trap)**: NEVER use `U+3007` (`〇`) for countdowns or years (`〇三`, `二〇二六`), as macOS Mincho falls back to a thin hairline circle. Always use:
    - Bold Arabic numerals for years (`西暦2026`, `2026年 緊急公開`)
    - Heavy formal Kanji numerals for countdown slams (**`参 → 弐 → 壱 → 起動`**)
- **Strict 4-Color Theatrical Palette (Zero Soft Gradients or Glassmorphism)**:
  - Pitch Black `#000000` / `#050406`
  - Blinding Pure White `#FFFFFF` (reserved for shock intercuts & Act 5 theatrical title lockup)
  - NERV Signal Amber `#FF9400` & Emergency Crimson `#D6001C` / `#E8001D`
  - MAGI Consensus Mint `#36E8A4` (only for `承認` approved cores & secondary oscilloscope channel)
- **Dynamic Hazard Bar Sizing**:
  - In `drawHazardBar()`, ALWAYS set `ctx.font` BEFORE measuring `label` and compute `boxW = Math.max(640, Math.ceil(ctx.measureText(label).width + 96))` so bilingual labels (`INTERNAL POWER // 内部電源`, `EMERGENCY // 非常事態`) sit centered inside their black-bordered cutout with crisp padding and never bleed onto the diagonal stripes.
- **WebGL2 Hexagonal AT-Field & 35mm Film Gate Post-Pass**:
  - Real-time GLSL ES 3.00 hexagonal honeycomb (`hexEdge`) + expanding concentric octagonal barrier shockwaves (`sdOctagon`) behind transparent Act 4 typography.
  - Subtle `±1.2px` R/B chromatic gate fringe, luminance-weighted celluloid grain (`0.028` darks / `0.012` whites so pure-white title cards stay razor clean), gentle theater lens vignette, and exponential micro-impact shake (`exp(-dt * 24.0)`) on exact slam timestamps.

## 2. Conflict-First 5-Act Theatrical Structure (`23.50s · 1,410 frames @ 60fps`)

Never build an aimless typography reel. Every film MUST tell a razor-sharp crisis story synchronized to exact orchestral hit milestones (`T_ACT2`, `T_ACT3`, `T_ACT4`, `T_WHITE`, `T_BLACK`):

1. **Act 1 (`0.00–3.80s`) — Stark Theatrical Opening**:
   - Pitch black + monumental condensed **`特報`** → asymmetric split **`西暦2026` / red rule / `限界突破`** → sudden blinding-white shock cut **`緊急事態`** + flashing crimson `EMERGENCY // CORE ANOMALY` stamp.
2. **Act 2 (`3.80–7.20s`) — MAGI 3-Core Split-Vote Conflict**:
   - Framed NERV MAGI schematic with 3 trapezoid cores (`MELCHIOR·01`, `BALTHASAR·02`, `CASPER·03`) linked by a central `MAGI` hexagon.
   - Core 1 (`承認`) & Core 2 (`承認`) turn mint green on exact beats, then Core 3 (`HUMAN CORE`) slams blood-red **`否決`** (2:1 split vote) -> full frame flips crimson + harsh `DENIED` buzzer!
3. **Act 3 (`7.20–12.30s`) — NERV Emergency Countdown & Flash-Card Intercuts**:
   - Moving top/bottom diagonal warning bars (`EMERGENCY // 非常事態`, `INTERNAL POWER // 内部電源`), giant racing internal battery clock (`04:59:98` dropping down), and dual-channel harmonic sync oscilloscope surging from `78%` past `400% OVERLOAD` (shifting amber → crimson).
   - Punctuated by 3 sub-second (`0.42s`) high-contrast Anno flash-cards: white vertical **`逃げるな`**, crimson **`制御不能`**, black **`限界を超えろ`**.
4. **Act 4 (`12.30–19.00s`) — WebGL2 Hexagonal Barrier Breach & 4-Beat Countdown**:
   - Real-time glowing amber/crimson honeycomb + octagonal AT-Field barrier behind monumental white Mincho: **`防壁突破`** → 50/50 crimson-black split **`最終｜決戦`** → **`零号覚醒`** → rapid 4-beat polarity-inverting countdown (**`参`** black → **`弐`** white → **`壱`** crimson → **`起動`** black).
5. **Act 5 (`19.00–23.50s`) — Blinding-White Theater Title → Sudden-Silence Black Card**:
   - On the exact orchestral climax peak (`19.00s`), hard-cut to blinding `#FFFFFF` full-screen title card (**`零号計画：新世界`** + crimson rule + `PROTOCOL ZERO // YOU CAN (NOT) REVERT.` + theater billing footer).
   - On the exact final orchestral slam into reverb silence (`21.40s`), hard-cut to pure `#000000` release card (**`2026年 緊急公開`**) fading gently over the final `0.40s`.

## 3. Music & Foley Production Protocol

- **Suno Pro Prompting (Zero Artist Names!)**:
  - NEVER include composer names (e.g., `Shiro Sagisu`) in Suno `style` tags — Suno blocks artist names.
  - Describe pure instrumentation instead: e.g., `90s Japanese theatrical anime orchestral score, thunderous timpani war drums, aggressive staccato low strings, dramatic brass stabs, tense military snare cadence, E minor, 142 BPM, instrumental only, no vocals, sudden massive orchestral climax slam into reverb silence`.
  - Respect the Suno credit gate: either ask the user before calling `audio-download(confirm: true)` or align directly to a user-uploaded recording (`ffmpeg -i input.webm -ar 48000 -ac 2 user_rec_48k.wav`).
- **Exact Onset & Hit Detection**:
  - Analyze RMS energy envelope in Python to locate exact `T_START` (first transient onset), orchestral climax peak (`T_WHITE`), and final slam into silence (`T_BLACK`). Set `TOTAL_FRAMES = round(DUR * 60)`.
- **Dual-Track Delivery**:
  - Use `scripts/make_audio_eva.py` as the base template to synthesize key-matched E-minor foley: MAGI confirmation relays (`E6` / `G6`), dissonant dual-tone `DENIED` buzzer (`E4 + F4`), NERV klaxon sweep (`440→659 Hz`), and sub-impact shutter slams on every title cut.
  - Always output BOTH `*_master.wav` (BGM + Foley, normalized near `-16 dB` mean / `-2 dB` peak) and `*_bgm_only.wav` (pure BGM) and mux both MP4s (`-c:v copy` for the second pass).

## 4. Mandatory QA & 16 GB Mac Render Pipeline

1. **16-Frame Visual Contact Sheet QA**:
   - Capture 16 representative frames spanning all 5 acts (`--workers 2 --format png`), stitch a 4×4 `qa_sheet.png`, and inspect with `read_file` BEFORE full render.
   - Verify: zero thin-circle `〇` fallbacks, zero label overflow on hazard bars, crisp high-contrast black/white/red separation, legible oscilloscope & MAGI labels.
2. **Serial 1080p 60fps Render (`--workers 2` Safety Cap)**:
   ```bash
   node ../../scripts/render_parallel_cdp.mjs \
     --html <project>/teaser_1080p60.html \
     --out <project>/frames \
     --width 1920 --height 1080 --workers 2 --format jpeg \
     --total 1410 --frames all
   ```
3. **Dual-Master Encode, Cleanup & Verification**:
   ```bash
   ffmpeg -y -framerate 60 -i <project>/frames/frame_%04d.jpg \
     -i <project>/master.wav \
     -c:v libx264 -preset slow -crf 15 -pix_fmt yuv420p \
     -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart -shortest \
     <project>/output_1080p60.mp4

   ffmpeg -y -i <project>/output_1080p60.mp4 -i <project>/bgm_only.wav \
     -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 256k -ar 48000 -ac 2 \
     -movflags +faststart -shortest <project>/output_bgm_only_1080p60.mp4

   rm -rf <project>/frames <project>/qa_frames
   ```
   - Verify exact dimensions (`1920x1080`), framerate (`60/1`), frame count (`1410`), and audio loudness (`volumedetect`) via `ffprobe` & `ffmpeg`.

## 5. Bundled Reference Assets

- **Verified 1080p60 WebGL2 + Canvas Engine**: [style14_eva_1080p60.html](references/style14_eva_1080p60.html)
- **Verified 16-Frame QA Contact Sheet**: [qa_sheet.png](references/qa_sheet.png)
- **Audio Mastering & NERV Foley Mixer**: [make_audio_eva.py](scripts/make_audio_eva.py)
