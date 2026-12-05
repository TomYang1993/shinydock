#!/usr/bin/env python3
"""
Style 28: Perplexity — Editorial Deep-Teal Knowledge Engine & Citation Synthesis Audio Mixer
Duration: 41.6667s (2500 frames @ 60fps, exact 21.00 bars @ 121.02 BPM, natural D-major resolution!)
Outputs:
  - style28_perplexity_master.wav (Suno V6 BGM + refined D-major editorial foley)
  - style28_perplexity_bgm_only.wav (clean Suno V6 BGM only, matched RMS ~-17.4 dB)
"""
import wave
import numpy as np

SR = 48000
FPS = 60
TOTAL_FRAMES = 2500
DUR = TOTAL_FRAMES / FPS  # 41.666667s
N_SAMP = int(round(DUR * SR))

T_START = 0.1080
BPM = 121.02
BEAT = 60.0 / BPM      # 0.495786s
BAR  = 4.0 * BEAT      # 1.983143s

# D Major crystalline editorial harmonic palette
D2  = 73.42
A2  = 110.00
D4  = 293.66
E4  = 329.63
FS4 = 369.99
A4  = 440.00
B4  = 493.88
CS5 = 554.37
D5  = 587.33
E5  = 659.25
FS5 = 739.99
A5  = 880.00
D6  = 1174.66

rng = np.random.default_rng(280121)


def load_suno_trim(path: str) -> np.ndarray:
    with wave.open(path, 'rb') as w:
        sr = w.getframerate()
        assert sr == SR
        ch = w.getnchannels()
        raw = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).reshape(-1, ch).astype(np.float32) / 32768.0
    i0 = int(round(T_START * SR))
    seg = raw[i0:i0 + N_SAMP]
    if len(seg) < N_SAMP:
        seg = np.vstack([seg, np.zeros((N_SAMP - len(seg), 2), dtype=np.float32)])
    # Ultra-clean 8ms head fade & gentle tail polish after natural D-major decay (40.9 -> 41.62s)
    fi = int(0.008 * SR)
    seg[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)[:, None]
    f0 = int(40.95 * SR)
    f1 = int(41.62 * SR)
    ramp = 0.5 * (1.0 + np.cos(np.linspace(0.0, np.pi, f1 - f0, dtype=np.float32)))
    seg[f0:f1] *= ramp[:, None]
    seg[f1:] = 0.0
    return seg


def add_stereo(buf: np.ndarray, t_sec: float, mono: np.ndarray, gain: float = 1.0, pan: float = 0.0):
    i0 = int(round(t_sec * SR))
    if i0 >= len(buf) or i0 + len(mono) <= 0:
        return
    s0 = max(0, -i0)
    d0 = max(0, i0)
    length = min(len(mono) - s0, len(buf) - d0)
    if length <= 0:
        return
    ang = (pan + 1.0) * 0.25 * np.pi
    gl, gr = np.cos(ang) * gain, np.sin(ang) * gain
    seg = mono[s0:s0 + length]
    buf[d0:d0 + length, 0] += seg * gl
    buf[d0:d0 + length, 1] += seg * gr


def synth_soft_key(pitch: float = 1900.0) -> np.ndarray:
    """Muted scissor-switch / editorial tactile keystroke."""
    n = int(0.022 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    click = np.sin(2 * np.pi * pitch * t) * np.exp(-t / 0.0020) * 0.55
    body = np.sin(2 * np.pi * 240.0 * t) * np.exp(-t / 0.0060) * 0.45
    air = rng.normal(0, 1, n).astype(np.float32) * np.exp(-t / 0.0018) * 0.22
    return (click + body + air) * 0.6


def synth_glass_chime(freq: float, dur: float = 0.28) -> np.ndarray:
    """Pure editorial glass-celesta harmonic ping for citations & verified proofs."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    sig = (np.sin(2 * np.pi * freq * t) * 0.72 +
           np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t / 0.05) * 0.22 +
           np.sin(2 * np.pi * freq * 3.0 * t) * np.exp(-t / 0.025) * 0.08)
    env = (1.0 - np.exp(-t / 0.003)) * np.exp(-t / (dur * 0.36))
    return sig * env * 0.55


def synth_paper_glide(dur: float = 0.24, upward: bool = True) -> np.ndarray:
    """Soft Swiss rolodex card slide / editorial page glide."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    u = t / dur
    env = np.maximum(0.0, np.sin(np.pi * u)) ** 1.6
    noise = rng.normal(0, 1, n).astype(np.float32)
    # Soft warm bandpass feel via moving average difference
    ma_s = np.convolve(noise, np.ones(8, dtype=np.float32) / 8.0, mode='same')
    ma_l = np.convolve(noise, np.ones(36, dtype=np.float32) / 36.0, mode='same')
    band = (ma_s - ma_l) * 1.4
    tone_f = (360 + 480 * u) if upward else (760 - 420 * u)
    tone = np.sin(2 * np.pi * np.cumsum(tone_f) / SR) * 0.14
    return (band * 0.42 + tone) * env


def synth_warm_sub(freq: float = D2, dur: float = 0.22) -> np.ndarray:
    """Understated warm chamber D2 pulse for statement transitions."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    env = (1.0 - np.exp(-t / 0.006)) * np.exp(-t / 0.085)
    return (np.sin(2 * np.pi * freq * t) * 0.85 + np.sin(2 * np.pi * freq * 2 * t) * 0.18) * env


def main():
    bgm_raw = load_suno_trim('./suno_48k.wav')
    # Normalize BGM to refined broadcast commercial RMS ~ -17.5 dB
    cur_rms = float(np.sqrt(np.mean(bgm_raw ** 2) + 1e-12))
    target_rms = 10 ** (-17.5 / 20.0)
    bgm = bgm_raw * (target_rms / cur_rms)

    sfx = np.zeros((N_SAMP, 2), dtype=np.float32)

    # Shot 1 (0.00 - 2.97s): Prism draw & soft editorial open chime
    add_stereo(sfx, 0.15, synth_paper_glide(0.32, True), 0.14, 0.0)
    add_stereo(sfx, 0.72, synth_glass_chime(D5, 0.38), 0.12, -0.10)
    add_stereo(sfx, 1.00, synth_glass_chime(A5, 0.42), 0.11, 0.10)

    # Shot 2 (2.97 - 6.94s): Search bar live query typing + submit click
    add_stereo(sfx, BAR * 1.5, synth_paper_glide(0.22, True), 0.13, 0.0)
    for k in range(28):
        t_key = BAR * 1.65 + k * 0.088 + (0.015 if k % 5 == 0 else 0.0)
        add_stereo(sfx, t_key, synth_soft_key(1750 + (k % 6) * 110), 0.085, -0.22 + (k / 28.0) * 0.44)
    # Focus chips & Submit click
    add_stereo(sfx, BAR * 3.05, synth_soft_key(2200), 0.16, -0.15)
    add_stereo(sfx, BAR * 3.30, synth_soft_key(2450), 0.22, 0.25)
    add_stereo(sfx, BAR * 3.31, synth_glass_chime(FS5, 0.28), 0.13, 0.25)

    # Shot 3 (6.94 - 10.91s): Deep Research reasoning steps + 6 rolodex source cards fanning in
    add_stereo(sfx, BAR * 3.5, synth_paper_glide(0.26, True), 0.16, 0.0)
    for i, note in enumerate([D5, E5, FS5, A5, B4 * 2, D6]):
        t_c = BAR * 3.8 + i * 0.24
        add_stereo(sfx, t_c, synth_paper_glide(0.14, True), 0.08, -0.25 + i * 0.10)
        add_stereo(sfx, t_c + 0.02, synth_glass_chime(note, 0.22), 0.08, -0.25 + i * 0.10)

    # Shot 4 (10.91 - 14.87s): Streaming answer & inline [1][2][3][4] citation pops
    for i, note in enumerate([D5, FS5, A5, D6]):
        t_cit = BAR * 5.8 + i * BEAT * 1.4
        add_stereo(sfx, t_cit, synth_glass_chime(note, 0.26), 0.13, -0.2 + i * 0.14)

    # Shot 5 (14.87 - 17.85s): Macro citation [2] hover & Source Proof drawer unfold
    add_stereo(sfx, BAR * 7.5, synth_paper_glide(0.24, True), 0.16, 0.0)
    add_stereo(sfx, BAR * 7.95, synth_soft_key(2350), 0.18, 0.05)
    add_stereo(sfx, BAR * 7.97, synth_glass_chime(A5, 0.35), 0.15, 0.20)
    add_stereo(sfx, BAR * 8.15, synth_glass_chime(D6, 0.32), 0.12, 0.25)

    # Shot 6 (17.85 - 19.83s): Deep Abyssal Teal editorial interlude
    add_stereo(sfx, BAR * 9.0, synth_warm_sub(D2, 0.28), 0.22, 0.0)
    add_stereo(sfx, BAR * 9.02, synth_glass_chime(D5, 0.45), 0.12, 0.0)

    # Shot 7 (19.83 - 23.80s): Comparison table & projection chart synthesis
    add_stereo(sfx, BAR * 10.0, synth_paper_glide(0.25, True), 0.16, 0.0)
    for k, note in enumerate([D5, E5, FS5, A5]):
        add_stereo(sfx, BAR * 10.3 + k * 0.42, synth_soft_key(2050 + k * 90), 0.10, -0.25 + k * 0.18)
        add_stereo(sfx, BAR * 10.3 + k * 0.42, synth_glass_chime(note, 0.22), 0.09, -0.25 + k * 0.18)

    # Shot 8 (23.80 - 27.76s): 3D Knowledge Graph Constellation
    add_stereo(sfx, BAR * 12.0, synth_warm_sub(D2, 0.24), 0.20, 0.0)
    for k in range(6):
        add_stereo(sfx, BAR * 12.2 + k * 0.48, synth_glass_chime([D5, FS5, A5, E5, FS5, D6][k], 0.26), 0.085, -0.4 + k * 0.16)

    # Shot 9 (27.76 - 31.73s): 4.0s continuous Stargazing parabolic orbit-to-editorial glide (ZERO strobe!)
    add_stereo(sfx, BAR * 14.0, synth_warm_sub(D2, 0.36), 0.16, 0.0)
    add_stereo(sfx, BAR * 14.05, synth_paper_glide(0.42, True), 0.15, -0.15)
    add_stereo(sfx, BAR * 14.65, synth_glass_chime(D5, 0.50), 0.11, -0.20)
    add_stereo(sfx, BAR * 15.15, synth_glass_chime(FS5, 0.55), 0.11, 0.05)
    add_stereo(sfx, BAR * 15.60, synth_glass_chime(A5, 0.60), 0.12, 0.22)

    # Shot 10 (31.73 - 35.70s): Continuous parabolic multi-domain pan
    add_stereo(sfx, BAR * 16.0, synth_paper_glide(0.34, False), 0.15, 0.0)
    for k, pan in enumerate([-0.32, 0.0, 0.32]):
        add_stereo(sfx, BAR * 16.3 + k * 0.35, synth_glass_chime([D5, FS5, A5][k], 0.34), 0.10, pan)

    # Shot 11 (35.70 - 38.67s): Follow-up Thread & calm cursor click
    add_stereo(sfx, BAR * 18.0, synth_paper_glide(0.24, True), 0.12, 0.0)
    add_stereo(sfx, BAR * 18.65, synth_soft_key(2200), 0.15, 0.0)
    add_stereo(sfx, BAR * 18.66, synth_glass_chime(A5, 0.36), 0.11, 0.0)

    # Shot 12 (38.67 - 41.67s): Perplexity book-page opening & natural D-major finale lockup
    add_stereo(sfx, BAR * 19.5, synth_paper_glide(0.42, True), 0.13, 0.0)
    add_stereo(sfx, BAR * 20.0, synth_glass_chime(D5, 0.58), 0.12, -0.08)
    add_stereo(sfx, BAR * 20.0 + 0.08, synth_glass_chime(A5, 0.68), 0.11, 0.08)

    master = bgm + sfx
    pk_m = float(np.max(np.abs(master)))
    if pk_m > 0.91:
        master = np.tanh(master * (0.91 / pk_m) * 1.12) / np.tanh(1.12) * 0.91

    bgm_only = bgm.copy()
    pk_b = float(np.max(np.abs(bgm_only)))
    if pk_b > 0.91:
        bgm_only *= (0.91 / pk_b)

    def save_wav(path: str, arr: np.ndarray):
        pcm = np.clip(arr * 32767.0, -32768, 32767).astype(np.int16)
        with wave.open(path, 'wb') as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        rms_db = 20.0 * np.log10(float(np.sqrt(np.mean(arr ** 2) + 1e-12)))
        pk_db = 20.0 * np.log10(float(np.max(np.abs(arr)) + 1e-12))
        print(f"Saved {path}: dur={len(arr)/SR:.3f}s | RMS={rms_db:.2f} dB | Peak={pk_db:.2f} dBFS")

    save_wav('./style28_perplexity_master.wav', master)
    save_wav('./style28_perplexity_bgm_only.wav', bgm_only)


if __name__ == '__main__':
    main()
