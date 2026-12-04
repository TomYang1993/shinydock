# CodeFilm Studio — Beat-Synced Audio & Procedural Foley Design

Every CodeFilm Studio deliverable ships **two loudness-matched 1080p60 MP4 masters**:
1. **`<name>_1080p60.mp4`** — Music bed + key-matched procedural foley SFX (`RMS ~-17.3 to -17.5 dB`, `Peak <= -1.5 dBFS`, zero clipping)
2. **`<name>_bgm_only_1080p60.mp4`** — Clean music bed only (matched RMS, video stream-copied via `-c:v copy` in <1s)

## 1. Four-Tier Soundtrack Pipeline (Gemini Lyria + Zero-Key Fallback)
Every Style Pack works out of the box with **no Suno account required**. Resolve the BGM track in this exact priority order so production never blocks:

- **Tier 1 — User's Local Audio File (Zero-Cost High-Quality Path)**:
  - Accepts any local `.mp3` / `.wav` / `.m4a` / `.webm` (royalty-free tracks or custom music).
  - Run `python3 scripts/beat_probe.py <input> <project>/bgm_48k.wav` to extract exact `T_START` onset, `BPM`, `BAR` duration, and the bar-by-bar RMS energy curve.
  - Align major narrative escalations (breakout shock, palette reveal, finale lockup) directly to the track's real bar transitions and resolution chord.
- **Tier 2 — Native Gemini API · Lyria (`scripts/gemini_bgm.py`, Recommended AI Path)**:
  - Uses only a standard `GEMINI_API_KEY` + `pip install "google-genai>=1.52.0"` — no external MCP server needed.
  - Maps all 32 Pack IDs to trademark-safe vocal-free instrumental prompts, exact BPM, and musical keys:
    ```bash
    # Default: models/lyria-realtime-exp (locks exact BPM + musical scale, streams 48kHz stereo WAV)
    python3 scripts/gemini_bgm.py --out <project>/bgm_48k.wav --style <pack_id> --duration 40 --probe --fallback-synth

    # Optional: Lyria 3 full arrangement (lyria-3-clip-preview ~30s, or lyria-3-pro-preview full track)
    python3 scripts/gemini_bgm.py --out <project>/bgm_48k.wav --style <pack_id> --mode pro --probe
    ```
  - Pass `--fallback-synth` in automated workflows so missing keys or SDKs seamlessly degrade to Tier 4 without failing the pipeline.
- **Tier 3 — Optional Suno MCP (If Installed & Approved)**:
  - Only use if the user's environment has Suno MCP connected and the user approves generating a track.
  - Always use `duration: 42, duration_strict: false, instrumental: true` with **zero artist or brand names** in the style prompt, and screen via `audio-analysis` to reject accidental vocals.
- **Tier 4 — Built-In Procedural BGM Synthesizer (`scripts/synth_bgm.py`, 100% Offline Fallback)**:
  - If the user has no local audio file and no API keys configured, run:
    ```bash
    python3 scripts/synth_bgm.py --out <project>/bgm_48k.wav --style <pack_id> --duration 40
    ```
  - Uses pure Python + NumPy with 6 commercial presets (`tech-pulse`, `minimal-felt`, `kinetic-drums`, `playful-marimba`, `editorial-jazz`, `tactical-tension`), auto-matched to all 32 Pack IDs with a 4-act energy arc (`Intro → Groove → Peak → Resolve`), `-17.4 dB` RMS, and zero clipping.
  - Note: 12 Style Packs (e.g. `01-kinetic-rsvp-launch`, `02-macro-ui-shader`, `03-monochrome-3d-dof`) also bundle bespoke pure-Python soundtrack scripts that need no external file at all.
- **1-Second Lossless BGM Swap (Post-Render)**:
  - Any rendered video can swap its soundtrack later without re-rendering frames:
    ```bash
    ffmpeg -y -i film_1080p60.mp4 -i new_bgm.mp3 -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 192k -shortest film_new_bgm.mp4
    ```

## 2. Key-Matched Procedural Foley Rules (Python + NumPy, 48 kHz Stereo)
- **Strict Harmonic Key Lock**: Every tonal chime, marimba hit, 1-bit blip, or sub-bass pulse MUST use frequencies strictly inside the BGM's detected musical key (e.g. C Major for `19-crank-1bit-handheld`, D Major for `08-editorial-teal-search`, F Major for `27-gamified-candy-3d`, C Minor for `25-amber-quant-terminal`).
- **NaN-Proof Envelopes**: Whenever raising a trigonometric envelope to a fractional power, always guard floating-point precision:
  ```python
  env = np.maximum(0.0, np.sin(np.pi * u)) ** 1.5
  ```
- **Soft-Clip Broadcast Headroom**: Normalize the BGM bed to `-17.4 dB` RMS, layer tasteful spatialized foley (`pan ∈ [-0.45, +0.45]`), and apply a gentle `tanh` soft-limiter ceiling at `0.91` (`-0.8 dBFS`) before PCM16 export.
- **Verify After Mux**: Confirm `ffmpeg -i <out.mp4> -af volumedetect -f null -` reports `mean_volume` between `-18.5 dB` and `-16.5 dB` with `max_volume <= -1.0 dB`.
