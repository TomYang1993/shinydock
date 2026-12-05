> **Style Pack ID**: `25-amber-quant-terminal`  
> **Category**: Fintech & Markets  
> **Aesthetic Benchmark (Inspired by)**: Bloomberg Terminal × TradingView Supercharts  
> **Shared Engine**: Use `../../scripts/render_parallel_cdp.mjs`, `../../scripts/beat_probe.py`, `../../scripts/qa_sheet.py`, and `../../scripts/mux_dual_masters.sh`.  
> *Trademark Notice: Brand names above are cited solely as historical visual/motion design inspiration. Always substitute the user's own product copy and marks in production outputs.*

# Bloomberg Terminal × TradingView — Institutional Trading Floor & Supercharts Film Skill

Produce authoritative Wall Street institutional trading, quant, crypto exchange, and real-time financial telemetry launch films calibrated directly to **Bloomberg's *Power of GO* × TradingView *Supercharts*** (`1920×1080 @ 60fps · ~41.83s · 2,510 frames · 9 institutional shots · 22.00 bars @ 126.20 BPM`) in 100% deterministic local code.

## 1. Visual & Data-Architecture Grammar (Authentic Institutional Desk DNA)

- **Signature Wall Street Palette**:
  - Obsidian Floor `#040507`, Pane Surface `#0A0D12`, Active Header `#11161F`, Hairline Grid `rgba(255,255,255,0.055)`
  - Bloomberg Signature Electric Amber: `#FF9800` (highlight `#FFB74D`, border `rgba(255,152,0,0.22)`)
  - Bid / Bullish / Execution `<GO>`: `#00E676` (`#00C853` keycap top)
  - Ask / Bearish / `<CANCEL>`: `#FF2E54`
  - Sector & Indicator Accents: Bloomberg Yellow Sector Key `#FFD600` (`GOVT / CORP / EQUITY / INDEX`), Bloomberg Blue Nav `#2979FF`, VWAP Cyan `#00E5FF`.
- **Mandatory Institutional UI Craft Rules (Learned from Full-Res QA)**:
  - **Dynamic Header Measurement**: ALWAYS compute `const symW = c.measureText(symbol).width;` before positioning live price and `% change` labels in chart headers so long instrument titles (`NVDA US EQUITY · INSTITUTIONAL BREAKOUT`) NEVER collide with tabular numerals.
  - **Independent Multi-Pane Waveforms & Shifted Resistance Labels**: In 4-quadrant desks, give every instrument (`NVDA`, `BTCUSD`, `SPX`, `XAUUSD`) its own distinct realistic OHLC profile (`waveMode = 0, 1, 2, 3`), compute resistance callouts using true shifted values `(resistance + seedShift).toFixed(2)`, and widen the Y-axis column (`axisW = 86px`) for 6-digit prices (`104277.53`).
  - **Clipped Top Ticker Tape**: Wrap scrolling amber ticker tapes inside `ctx.rect(0, 0, W - 252, 44); ctx.clip();` so symbols never graze the pinned right-hand `NYC 09:30:XX.XX` market chronometer.
  - **ZERO Generic 4-Beat Verb Strobes**: Drive dramatic escalation exclusively through real market narrative arcs (pre-market countdown → physical `<GO>` slam → accumulation → resistance compression → **`axis-rescale-shock` breakout** → depth wall & tape → Treemap heatmap → 4-quadrant desk).

## 2. 9-Shot Market-Open-to-Breakout Storyboard (`22.00 Bars @ 126.20 BPM`)

| Shot | Musical Span | Institutional Market Narrative |
|---|---|---|
| **01** | Bars 0.0–2.0 | **Pre-Market Countdown & Amber Command Line**: `09:29:57 → 09:30:00.00` NYSE open chronometer + `CMD 1> NVDA US <EQUITY> GP <GO>` live typing |
| **02** | Bars 2.0–4.0 | **Physical Bloomberg Starboard Keyboard**: Color-coded mechanical keycaps (`CANCEL`, `GOVT`, `CORP`, `EQUITY`, `INDEX`, `PANEL`, `NEWS`) + dramatic punch-in slam on the glowing double-height **Emerald `<GO>` key** |
| **03** | Bars 4.0–8.0 | **Full-Screen Supercharts Live Feed**: Candlesticks printing left-to-right with EMA20 (amber), VWAP (cyan), volume histogram, and persistent scrolling top amber ticker tape |
| **04** | Bars 8.0–10.0 | **Resistance Compression & Bid Stack**: Price coiling tightly under `$148.00` (left 68%) while Level 2 institutional bid liquidity stacks `64% → 88%` (right 30%) |
| **05** | Bars 10.0–12.0 | **`AXIS-RESCALE-SHOCK` Breakout**: Violent emerald institutional candle blasts through `$148.00 → $159.33` as the right-hand Y-axis dynamically rescales (`150 → 162`) with glowing amber highlight & `BREAKOUT TRIGGERED` badge |
| **06** | Bars 12.0–15.0 | **Level 2 Order-Book Depth Wall + Institutional Block Tape**: Live emerald bid wall vs crimson ask wall (`$148.2M vs $89.6M`) paired with flashing block/sweep executions (`150,000 SH`) |
| **07** | Bars 15.0–17.0 | **S&P 500 Sector Treemap Heatmap (`IMAP`)**: Exact non-overlapping Wall Street treemap (`NVDA +5.68%`, `MSFT`, `AAPL`, `META`, `AMZN`, `TSLA`, `AVGO`, `JPM`, `LLY`, `XOM`) pulsing live |
| **08** | Bars 17.0–20.0 | **4-Quadrant Institutional Desk Expansion**: Smooth single-chart shrink into 4 independent live markets (`NVDA US EQUITY`, `BTCUSD SPOT`, `SPX INDEX`, `XAUUSD GOLD`) |
| **09** | Bars 20.0–22.0 | **`TERMINAL · POWER OF <GO>` Finale**: Glowing Emerald `<GO>` keycap above crisp obsidian lockup & global exchange cities (`NEW YORK · LONDON · TOKYO · SINGAPORE · HONG KONG`) resolving on the natural C-minor chord |

## 3. Suno V6 Soundtrack & C-Minor Institutional Foley

- **Suno Pro V6 Prompting (`duration: 42, duration_strict: false`, ZERO brand/artist names)**:
  - `full-length high-tension sleek modern institutional finance and trading terminal soundtrack, 124 BPM, C minor, crisp mechanical chronometer hi-hat ticks, urgent tight staccato cello and string ostinato, deep pulsing analog sub-bass, gleaming minimal arpeggiated synth sequence, disciplined momentum building steadily into a dramatic triumphant market-breakout orchestral electronic climax and resolving cleanly on a razor-sharp resonant C minor power chord, pristine broadcast commercial mix, instrumental only, no vocals`
  - Auto-screen via `suno.audio-analysis` (target `>90% instrumental`, `no voice`, `cello / violin / orchestral / techno`, C minor, ~`126 BPM`, natural Bar 20–21 resolution).
- **C-Minor Institutional Foley (`scripts/make_audio_bloomberg.py`)**:
  - Quartz chronometer ticks on pre-market countdown & compression coil, heavy Bloomberg Starboard mechanical key clacks, deep `C2 (65.41 Hz)` sub impact on the `<GO>` slam and Bar 10 breakout shock, upward air/data sweep on Y-axis rescaling, and subtle C-minor (`C5 / Eb5 / G5 / C6`) institutional block-fill pings.
  - Export dual loudness-matched masters (`*_master.wav` + `*_bgm_only.wav`, `RMS ~-17.4 dB`, `Peak ~-2.3 dBFS`).

## 4. Mandatory QA & 16 GB Mac Render Pipeline

1. **Hook Contract**: Expose `window.setFrame = window.renderFrame = window.__RENDER_FRAME` and guard live RAF playback with `if (!new URLSearchParams(location.search).get('capture'))`.
2. **16-Frame Visual QA**: Capture 16 PNGs spanning all 9 shots (`105,195,285,395,650,840,1040,1195,1320,1520,1650,1840,2020,2160,2335,2450`), stitch 4×4 `qa_sheet.png`, and inspect full-res hero frames (`Shot 2 Physical Keyboard <GO>`, `Shot 5 Breakout Header & Axis Rescale`, `Shot 6 Depth Wall & Tape`, `Shot 8 4-Quadrant Distinct Charts & Clipped Ticker`) via `read_file`.
3. **Serial Render & Dual-Master Mux (`--workers 2` Safety Cap)**:
   ```bash
   node ../../scripts/render_parallel_cdp.mjs \
     --html <project>/style30_bloomberg_1080p60.html \
     --out <project>/frames \
     --width 1920 --height 1080 --workers 2 --format jpeg \
     --total 2510 --frames all
   ```
   Encode `*_1080p60.mp4` (`libx264 -preset slow -crf 15 -pix_fmt yuv420p -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart -shortest`), stream-copy (`-c:v copy`) for `*_bgm_only_1080p60.mp4`, delete `frames/` and `qa_frames/` immediately, and verify via `ffprobe` + `ffmpeg -af volumedetect`.

## 5. Reference Implementation Included

- Reference Bloomberg × TradingView Supercharts WebGL2 Engine: [style30_bloomberg_1080p60.html](references/style30_bloomberg_1080p60.html)
- Verified 16-Frame QA Contact Sheet: [qa_sheet.png](references/qa_sheet.png)
- C-Minor Institutional Keyboard & Tape Foley Mixer: [make_audio_bloomberg.py](scripts/make_audio_bloomberg.py)
