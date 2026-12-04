#!/usr/bin/env python3
"""
Style 29: Duolingo — F-Major Bubbly Marimba, Tactile Candy-Button & Gamified Reward Foley Mixer
Duration: 42.3333s (2540 frames @ 60fps, 22.49 bars @ 127.5 BPM — natural happy F-major ending!)
Outputs:
  - style29_duolingo_master.wav (Suno V6 BGM + F-major bubbly game-reward foley)
  - style29_duolingo_bgm_only.wav (clean Suno V6 BGM only, matched RMS ~-17.2 dB)
"""
import wave
import numpy as np

SR = 48000
FPS = 60
TOTAL_FRAMES = 2540
DUR = TOTAL_FRAMES / FPS  # 42.333333s
N_SAMP = int(round(DUR * SR))

T_START = 1.6317
BPM = 127.5
BEAT = 60.0 / BPM      # 0.470588s
BAR  = 4.0 * BEAT      # 1.882353s

# F Major joyful scale (strictly in key!)
F2  = 87.31
C3  = 130.81
F4  = 349.23
G4  = 392.00
A4  = 440.00
BB4 = 466.16
C5  = 523.25
D5  = 587.33
E5  = 659.25
F5  = 698.46
G5  = 783.99
A5  = 880.00
C6  = 1046.50
F6  = 1396.91

rng = np.random.default_rng(290127)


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
    # Clean 6ms head fade & gentle tail polish right at natural fadeout (41.4 -> 42.28s)
    fi = int(0.006 * SR)
    seg[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)[:, None]
    f0 = int(41.55 * SR)
    f1 = int(42.28 * SR)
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


def synth_candy_pop(base_f: float = 540.0, dur: float = 0.055) -> np.ndarray:
    """Bouncy tactile 3D candy-button bubble pop (pitch sweeps slightly upward!)."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = base_f * (1.0 + 0.55 * (1.0 - np.exp(-t / 0.012)))
    phase = 2 * np.pi * np.cumsum(f) / SR
    env = (1.0 - np.exp(-t / 0.002)) * np.exp(-t / 0.018)
    click = np.sin(2 * np.pi * 2200 * t) * np.exp(-t / 0.0022) * 0.25
    return (np.sin(phase) * env * 0.8 + click) * 0.72


def synth_marimba(freq: float, dur: float = 0.22) -> np.ndarray:
    """Bright sparkling wooden marimba / game chime note."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    sig = (np.sin(2 * np.pi * freq * t) * 0.78 +
           np.sin(2 * np.pi * freq * 4.0 * t) * np.exp(-t / 0.016) * 0.28 +
           np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t / 0.055) * 0.14)
    env = (1.0 - np.exp(-t / 0.002)) * np.exp(-t / (dur * 0.32))
    return sig * env * 0.65


def synth_correct_ding(dur: float = 0.34) -> np.ndarray:
    """Iconic cheerful 2-note ascending F-major 'ding-DING!' lesson reward chime."""
    n = int(dur * SR)
    out = np.zeros(n, dtype=np.float32)
    n1 = synth_marimba(A5, 0.18)
    n2 = synth_marimba(C6, 0.24)
    out[:len(n1)] += n1 * 0.75
    off = int(0.088 * SR)
    out[off:off + len(n2)] += n2 * 0.95
    return out


def synth_bouncy_whoosh(dur: float = 0.26, upward: bool = True) -> np.ndarray:
    """Playful elastic theme-ripple / button-expansion wipe whoosh."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    u = t / dur
    f = (320 + 760 * u) if upward else (960 - 620 * u)
    phase = 2 * np.pi * np.cumsum(f) / SR
    env = np.maximum(0.0, np.sin(np.pi * u)) ** 1.4
    air = np.convolve(rng.normal(0, 1, n).astype(np.float32), np.ones(10, dtype=np.float32) / 10.0, mode='same')
    return (np.sin(phase) * 0.24 + air * 0.26) * env


def synth_confetti_sparkle(dur: float = 0.45) -> np.ndarray:
    """Festive F-major shimmering arpeggio cascade for lesson complete / streak celebration."""
    n = int(dur * SR)
    out = np.zeros(n, dtype=np.float32)
    notes = [F5, A5, C6, F6, C6, F6]
    for i, f in enumerate(notes):
        off = int(i * 0.052 * SR)
        m = synth_marimba(f, 0.16)
        L = min(len(m), n - off)
        if L > 0:
            out[off:off + L] += m[:L] * 0.55
    return out


def main():
    bgm_raw = load_suno_trim('./suno_48k.wav')
    cur_rms = float(np.sqrt(np.mean(bgm_raw ** 2) + 1e-12))
    target_rms = 10 ** (-17.3 / 20.0)
    bgm = bgm_raw * (target_rms / cur_rms)

    sfx = np.zeros((N_SAMP, 2), dtype=np.float32)

    # Shot 1 (0.00 - 2.82s): Duo eye-hook pop & cheerful welcome bounce
    add_stereo(sfx, 0.05, synth_bouncy_whoosh(0.26, True), 0.18, 0.0)
    add_stereo(sfx, 0.72, synth_candy_pop(580), 0.22, 0.0)
    add_stereo(sfx, 0.94, synth_marimba(F5, 0.18), 0.16, -0.1)
    add_stereo(sfx, 1.12, synth_marimba(A5, 0.22), 0.16, 0.1)

    # Shot 2 (2.82 - 6.59s): Spanish word-bank 3D tiles squishing into place + CHECK button press
    tile_notes = [F5, G5, A5, C6, A5]
    for i, fn in enumerate(tile_notes):
        t_p = BAR * 1.65 + i * 0.44
        add_stereo(sfx, t_p, synth_candy_pop(480 + i * 65), 0.24, -0.35 + i * 0.17)
        add_stereo(sfx, t_p + 0.01, synth_marimba(fn, 0.14), 0.14, -0.35 + i * 0.17)
    # Giant green CHECK button press!
    add_stereo(sfx, BAR * 3.18, synth_candy_pop(640), 0.28, 0.25)

    # Shot 3 (6.59 - 8.47s): Iconic Correct ding-DING! + Blue Button-Expansion Wipe
    add_stereo(sfx, BAR * 3.50, synth_correct_ding(0.36), 0.26, 0.0)
    add_stereo(sfx, BAR * 4.15, synth_bouncy_whoosh(0.30, True), 0.22, 0.0)

    # Shot 4 (8.47 - 12.24s): Duolingo Math — fraction dial clicks & number block snaps
    for i, fn in enumerate([F5, A5, C6, F6]):
        t_m = BAR * 4.75 + i * BEAT * 1.4
        add_stereo(sfx, t_m, synth_candy_pop(520 + i * 80), 0.22, -0.25 + i * 0.16)
        add_stereo(sfx, t_m + 0.01, synth_marimba(fn, 0.16), 0.14, -0.25 + i * 0.16)

    # Shot 5 (12.24 - 14.12s): Graphic Match-Cut Morph (Math -> Music) + Purple Theme Ripple!
    add_stereo(sfx, BAR * 6.50, synth_bouncy_whoosh(0.32, True), 0.22, 0.0)
    add_stereo(sfx, BAR * 6.85, synth_marimba(C6, 0.24), 0.18, 0.0)

    # Shot 6 (14.12 - 18.82s): Duolingo Music — 3D chunky piano melody hits!
    melody = [F5, G5, A5, C6, A5, G5, F5, A5, C6, F6]
    for i, fn in enumerate(melody):
        t_k = BAR * 7.60 + i * (BEAT * 0.90)
        add_stereo(sfx, t_k, synth_candy_pop(540 + (i % 5) * 60), 0.16, -0.35 + (i % 5) * 0.18)
        add_stereo(sfx, t_k, synth_marimba(fn, 0.20), 0.18, -0.35 + (i % 5) * 0.18)

    # Shot 7 (18.82 - 22.59s): Winding Stepping-Stone Learning Path hops
    add_stereo(sfx, BAR * 10.0, synth_bouncy_whoosh(0.26, False), 0.18, 0.0)
    for i, fn in enumerate([F5, G5, A5, C6]):
        t_h = BAR * 10.25 + i * BEAT * 1.5
        add_stereo(sfx, t_h, synth_candy_pop(500 + i * 90), 0.22, -0.22 + i * 0.15)
        add_stereo(sfx, t_h + 0.01, synth_marimba(fn, 0.16), 0.14, -0.22 + i * 0.15)

    # Shot 8 (22.59 - 26.35s): 5-in-a-Row Combo Escalation (rising F-major scale!)
    combo_notes = [F5, G5, A5, BB4 * 2, C6]
    for i, fn in enumerate(combo_notes):
        t_c = BAR * 12.15 + i * 0.56
        add_stereo(sfx, t_c, synth_candy_pop(520 + i * 95), 0.24, -0.28 + i * 0.14)
        add_stereo(sfx, t_c + 0.01, synth_marimba(fn, 0.20), 0.17, -0.28 + i * 0.14)
    add_stereo(sfx, BAR * 13.65, synth_correct_ding(0.36), 0.24, 0.0)

    # Shot 9 (26.35 - 30.12s): 365-Day Streak Flame Ignition & Week Checkmarks
    add_stereo(sfx, BAR * 14.0, synth_bouncy_whoosh(0.34, True), 0.24, 0.0)
    for d in range(7):
        t_d = BAR * 14.25 + d * 0.22
        add_stereo(sfx, t_d, synth_candy_pop(600 + d * 55), 0.17, -0.36 + d * 0.12)
    add_stereo(sfx, BAR * 15.15, synth_confetti_sparkle(0.45), 0.24, 0.0)

    # Shot 10 (30.12 - 33.88s): Diamond League #1 Climb!
    add_stereo(sfx, BAR * 16.0, synth_bouncy_whoosh(0.24, True), 0.18, 0.0)
    add_stereo(sfx, BAR * 16.7, synth_candy_pop(620), 0.22, 0.0)
    add_stereo(sfx, BAR * 17.15, synth_correct_ding(0.36), 0.25, 0.0)

    # Shot 11 (33.88 - 36.71s): Lesson Complete Confetti Explosion!
    add_stereo(sfx, BAR * 18.0, synth_confetti_sparkle(0.50), 0.28, 0.0)
    for k, fn in enumerate([F5, A5, C6]):
        add_stereo(sfx, BAR * 18.45 + k * 0.24, synth_candy_pop(580 + k * 90), 0.22, -0.3 + k * 0.3)

    # Shot 12 (36.71 - 39.53s): All-in-One Subject Constellation
    add_stereo(sfx, BAR * 19.5, synth_bouncy_whoosh(0.28, True), 0.20, 0.0)
    for k, fn in enumerate([F5, A5, C6]):
        add_stereo(sfx, BAR * 19.8 + k * 0.30, synth_marimba(fn, 0.18), 0.15, -0.3 + k * 0.3)

    # Shot 13 (39.53 - 42.33s): Stark White Duolingo End Card + Happy Sign-Off Ding!
    add_stereo(sfx, BAR * 21.0, synth_bouncy_whoosh(0.24, False), 0.18, 0.0)
    add_stereo(sfx, BAR * 21.25, synth_correct_ding(0.38), 0.24, 0.0)
    add_stereo(sfx, BAR * 21.85, synth_candy_pop(680), 0.22, 0.0)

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

    save_wav('./style29_duolingo_master.wav', master)
    save_wav('./style29_duolingo_bgm_only.wav', bgm_only)


if __name__ == '__main__':
    main()
