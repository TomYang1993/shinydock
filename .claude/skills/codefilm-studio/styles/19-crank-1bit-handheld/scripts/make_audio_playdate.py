#!/usr/bin/env python3
"""
Style 27: Playdate (Panic x Teenage Engineering) — C-Major 1-Bit Synth & Tactile Crank Foley Mixer
Duration: 41.1667s (2470 frames @ 60fps, exact 22.00 bars @ 128.26 BPM)
Outputs:
  - style27_playdate_master.wav (Suno V6 BGM + calibrated C-major 1-bit & mechanical crank foley)
  - style27_playdate_bgm_only.wav (clean Suno V6 BGM only, matched RMS ~-17.2 dB)
"""
import wave
import numpy as np

SR = 48000
FPS = 60
TOTAL_FRAMES = 2470
DUR = TOTAL_FRAMES / FPS  # 41.166667s
N_SAMP = int(round(DUR * SR))

T_START = 0.5552  # Verified hard transient onset of Suno track
BPM = 128.26
BEAT = 60.0 / BPM      # 0.467800s
BAR = 4.0 * BEAT       # 1.871200s

# C Major frequency palette (strictly in key!)
C2 = 65.41
C3 = 130.81
G3 = 196.00
C4 = 261.63
D4 = 293.66
E4 = 329.63
G4 = 392.00
A4 = 440.00
B4 = 493.88
C5 = 523.25
D5 = 587.33
E5 = 659.25
G5 = 783.99
C6 = 1046.50

rng = np.random.default_rng(270128)


def load_suno_trim(path: str) -> np.ndarray:
    with wave.open(path, 'rb') as w:
        sr = w.getframerate()
        assert sr == SR, f"Expected {SR}Hz, got {sr}"
        ch = w.getnchannels()
        raw = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).reshape(-1, ch).astype(np.float32) / 32768.0
    i0 = int(round(T_START * SR))
    seg = raw[i0:i0 + N_SAMP]
    if len(seg) < N_SAMP:
        pad = np.zeros((N_SAMP - len(seg), 2), dtype=np.float32)
        seg = np.vstack([seg, pad])
    # Very gentle 6ms anti-click head fade & musical tail fade (39.60s -> 41.02s)
    fade_in = int(0.006 * SR)
    seg[:fade_in] *= np.linspace(0.0, 1.0, fade_in, dtype=np.float32)[:, None]
    f0 = int(39.55 * SR)
    f1 = int(41.00 * SR)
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


def synth_tactile_button(pitch: float = 1850.0, dur: float = 0.032) -> np.ndarray:
    """Crisp Teenage Engineering / Playdate matte-ABS dome switch click."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    click = np.sin(2 * np.pi * pitch * t) * np.exp(-t / 0.0032)
    body = np.sin(2 * np.pi * 290.0 * t) * np.exp(-t / 0.0085) * 0.55
    noise = rng.normal(0, 1, n).astype(np.float32) * np.exp(-t / 0.0022) * 0.35
    return (click * 0.7 + body + noise) * 0.65


def synth_crank_unfold(dur: float = 0.26) -> np.ndarray:
    """Brushed stainless steel crank sliding & latching 90 degrees open."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Smooth metallic friction glide + crisp detent latch at 0.20s
    glide_noise = rng.normal(0, 1, n).astype(np.float32)
    # Simple moving-diff bandpass feel
    glide_hp = np.diff(glide_noise, prepend=0)
    env = np.maximum(0.0, np.sin(np.pi * np.clip(t / 0.21, 0, 1))) ** 1.4
    ring = np.sin(2 * np.pi * (1420 + 680 * t / dur) * t) * env * 0.18
    sig = glide_hp * env * 0.14 + ring
    # Mechanical detent click at 0.20s
    lat_i = int(0.20 * SR)
    lt = np.arange(n - lat_i, dtype=np.float32) / SR
    latch = (np.sin(2 * np.pi * 2450 * lt) * np.exp(-lt / 0.003) +
             np.sin(2 * np.pi * 410 * lt) * np.exp(-lt / 0.011) * 0.8) * 0.85
    sig[lat_i:] += latch
    return sig


def synth_crank_ratchet_tick(pitch: float = 2200.0) -> np.ndarray:
    """Micro optical/mechanical crank gear tick (subtle, tactile)."""
    n = int(0.016 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    return (np.sin(2 * np.pi * pitch * t) * np.exp(-t / 0.0018) * 0.7 +
            np.sin(2 * np.pi * 620.0 * t) * np.exp(-t / 0.0035) * 0.3)


def synth_1bit_blip(freq: float, dur: float = 0.095, duty: float = 0.25) -> np.ndarray:
    """Authentic 1-bit pulse/triangle Playdate chiptune note (smoothly band-limited)."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Softened pulse using first 5 harmonics so it sounds musical, never harsh
    sig = np.zeros(n, dtype=np.float32)
    for k in range(1, 6):
        amp = (2.0 / (k * np.pi)) * np.sin(k * np.pi * duty)
        sig += amp * np.sin(2 * np.pi * freq * k * t)
    env = (1.0 - np.exp(-t / 0.0025)) * np.exp(-t / (dur * 0.34))
    return sig * env * 0.55


def synth_sub_thump(freq: float = C2, dur: float = 0.16) -> np.ndarray:
    """Warm C2 hardware drop / strobe punch."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = freq * (1.0 + 1.2 * np.exp(-t / 0.018))
    phase = 2 * np.pi * np.cumsum(f) / SR
    env = (1.0 - np.exp(-t / 0.002)) * np.exp(-t / 0.055)
    return np.sin(phase) * env * 0.85


def synth_whoosh(dur: float = 0.22, upward: bool = True) -> np.ndarray:
    """Clean airy camera zoom transition whoosh."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    u = t / dur
    f = (280 + 820 * u) if upward else (980 - 680 * u)
    phase = 2 * np.pi * np.cumsum(f) / SR
    env = np.maximum(0.0, np.sin(np.pi * u)) ** 1.5
    air = rng.normal(0, 1, n).astype(np.float32)
    # Soft lowpass on air
    air = np.convolve(air, np.ones(12, dtype=np.float32) / 12.0, mode='same')
    return (np.sin(phase) * 0.22 + air * 0.25) * env


def main():
    bgm_raw = load_suno_trim('./suno_48k.wav')
    # Normalize BGM to target RMS ~ -17.3 dB (clean commercial loudness)
    cur_rms = float(np.sqrt(np.mean(bgm_raw ** 2) + 1e-12))
    target_rms = 10 ** (-17.4 / 20.0)
    bgm = bgm_raw * (target_rms / cur_rms)

    sfx = np.zeros((N_SAMP, 2), dtype=np.float32)

    # Shot 1 (0.00 - 2.81s): Boot chime + hardware drop onto studio tabletop
    add_stereo(sfx, 0.04, synth_1bit_blip(C5, 0.11, 0.25), 0.16, 0.0)
    add_stereo(sfx, 0.14, synth_1bit_blip(G5, 0.14, 0.25), 0.18, 0.05)
    add_stereo(sfx, BAR * 1.0, synth_sub_thump(C2, 0.18), 0.24, 0.0)  # 1.87s hardware lands
    add_stereo(sfx, BAR * 1.0 + 0.01, synth_tactile_button(1450, 0.04), 0.24, 0.0)
    add_stereo(sfx, BAR * 1.0 + 0.18, synth_1bit_blip(E5, 0.10, 0.25), 0.14, 0.0)
    add_stereo(sfx, BAR * 1.0 + 0.30, synth_1bit_blip(C6, 0.16, 0.25), 0.16, 0.0)

    # Shot 2 (2.81 - 5.61s): Macro zoom + Crank unfolds on Bar 2 (3.74s)
    add_stereo(sfx, BAR * 1.5, synth_whoosh(0.24, True), 0.18, 0.0)
    add_stereo(sfx, BAR * 2.0, synth_crank_unfold(0.28), 0.30, 0.35)
    for k in range(5):
        add_stereo(sfx, BAR * 2.35 + k * 0.11, synth_crank_ratchet_tick(2100 + k * 140), 0.12, 0.35)

    # Shot 3 (5.61 - 9.36s): Live 16-step 1-bit sequencer + crank sweep
    add_stereo(sfx, BAR * 3.0, synth_tactile_button(1950), 0.22, -0.25)
    seq_notes = [C5, E5, G5, C6, G5, E5, D5, G5]
    for i in range(16):
        t = BAR * 3.0 + i * (BEAT * 0.5)
        if i % 4 == 0:
            add_stereo(sfx, t, synth_tactile_button(1780), 0.16, 0.28)
        if i % 2 == 0:
            add_stereo(sfx, t, synth_1bit_blip(seq_notes[(i // 2) % len(seq_notes)], 0.08, 0.25), 0.11, -0.1 + 0.2 * ((i // 2) % 2))
        add_stereo(sfx, t + 0.05, synth_crank_ratchet_tick(2000 + (i % 8) * 90), 0.06, 0.40)

    # Shot 4 (9.36 - 12.16s): Macro 1-bit Sharp LCD pixel punch-in
    add_stereo(sfx, BAR * 5.0, synth_whoosh(0.22, True), 0.20, 0.0)
    for k, note in enumerate([C5, D5, E5, G5, C6]):
        add_stereo(sfx, BAR * 5.2 + k * BEAT * 0.5, synth_1bit_blip(note, 0.09, 0.5), 0.11, -0.2 + 0.1 * k)

    # Shot 5 (12.16 - 15.91s): Crank-driven Surfer time-scrub (forward & reverse!)
    add_stereo(sfx, BAR * 6.5, synth_whoosh(0.20, False), 0.16, 0.0)
    # Forward crank ticks
    for k in range(12):
        add_stereo(sfx, BAR * 6.6 + k * 0.14, synth_crank_ratchet_tick(1950 + k * 65), 0.09, 0.38)
    # Reverse crank rewind sweep!
    add_stereo(sfx, BAR * 7.65, synth_1bit_blip(G5, 0.08), 0.13, 0.1)
    for k in range(8):
        add_stereo(sfx, BAR * 7.7 + k * 0.09, synth_crank_ratchet_tick(2750 - k * 120), 0.11, 0.38)
    add_stereo(sfx, BAR * 8.15, synth_1bit_blip(C6, 0.14), 0.15, 0.0)

    # Shot 6 (15.91 - 18.71s): Tactile D-Pad + B/A arcade rhythm combo
    for k in range(10):
        t = BAR * 8.5 + k * (BEAT * 0.5)
        is_ab = (k % 2 == 1)
        add_stereo(sfx, t, synth_tactile_button(2250 if is_ab else 1600), 0.22, 0.30 if is_ab else -0.30)
        if is_ab:
            add_stereo(sfx, t, synth_1bit_blip([E5, G5, C6, D5, E5][(k // 2) % 5], 0.09), 0.13, 0.15)

    # Shot 7 (18.71 - 22.45s): 1-Bit 3D Bayer Wireframe Torus spun by crank
    add_stereo(sfx, BAR * 10.0, synth_whoosh(0.20, True), 0.17, 0.0)
    for k in range(14):
        add_stereo(sfx, BAR * 10.1 + k * 0.22, synth_crank_ratchet_tick(2050 + (k % 6) * 85), 0.08, 0.35)
    add_stereo(sfx, BAR * 11.0, synth_1bit_blip(G4, 0.14, 0.25), 0.12, -0.2)
    add_stereo(sfx, BAR * 11.5, synth_1bit_blip(C5, 0.14, 0.25), 0.12, 0.2)

    # Shot 8 (22.45 - 25.26s): Teenage Engineering Industrial Exploded Blueprint
    add_stereo(sfx, BAR * 12.0, synth_tactile_button(2400), 0.20, 0.0)
    for k, note in enumerate([C5, E5, G5, B4, C6]):
        add_stereo(sfx, BAR * 12.1 + k * 0.28, synth_tactile_button(2100 + k * 110, 0.025), 0.15, -0.35 + k * 0.17)
        add_stereo(sfx, BAR * 12.1 + k * 0.28, synth_1bit_blip(note, 0.07, 0.5), 0.09, -0.35 + k * 0.17)

    # Shot 9 (25.26 - 28.07s): Pocket Drum Machine + 3.5mm patch cable sync
    add_stereo(sfx, BAR * 13.5, synth_tactile_button(1400, 0.04), 0.24, -0.3)  # TRS cable plug-in!
    for k in range(8):
        t = BAR * 13.6 + k * (BEAT * 0.5)
        add_stereo(sfx, t, synth_1bit_blip([C4, G4, E5, G4, D5, G4, C5, E5][k], 0.08, 0.25), 0.12, -0.25 + 0.5 * (k % 2))

    # Shot 10 (28.07 - 29.94s): 1-Bit Ink Breath Reset — winding up the crank!
    add_stereo(sfx, BAR * 15.0, synth_sub_thump(C2, 0.16), 0.22, 0.0)
    for k in range(10):
        t = BAR * 15.05 + k * 0.165
        add_stereo(sfx, t, synth_crank_ratchet_tick(1800 + k * 170), 0.13, 0.0)
        if k >= 6:
            add_stereo(sfx, t, synth_1bit_blip([G4, A4, B4, C5][k - 6], 0.08), 0.13, 0.0)

    # Shot 11 (29.94 - 31.81s): 4-Beat Hardware Verb Strobe (PRESS / CRANK / PLAY / CREATE)
    strobe_notes = [C5, E5, G5, C6]
    for b in range(4):
        t = BAR * 16.0 + b * BEAT
        add_stereo(sfx, t, synth_sub_thump(C2, 0.15), 0.28, 0.0)
        add_stereo(sfx, t, synth_tactile_button(2000 + b * 220), 0.24, 0.0)
        add_stereo(sfx, t, synth_1bit_blip(strobe_notes[b], 0.12, 0.25), 0.16, -0.2 + b * 0.13)

    # Shot 12 (31.81 - 35.55s): Trio Multi-Cartridge Playdate Fan
    add_stereo(sfx, BAR * 17.0, synth_whoosh(0.24, False), 0.20, 0.0)
    for k in range(8):
        t = BAR * 17.0 + k * BEAT
        pan = [-0.45, 0.0, 0.45][k % 3]
        add_stereo(sfx, t, synth_tactile_button(1900 + (k % 3) * 200), 0.16, pan)
        add_stereo(sfx, t, synth_1bit_blip([C5, E5, G5, C6][k % 4], 0.09), 0.11, pan)

    # Shot 13 (35.55 - 38.36s): Hero Studio Lockup + Crank folds flush back in!
    add_stereo(sfx, BAR * 19.0, synth_whoosh(0.22, True), 0.18, 0.0)
    add_stereo(sfx, BAR * 19.85, synth_crank_unfold(0.26)[::-1].copy(), 0.28, 0.30)  # Crank folds shut!
    add_stereo(sfx, BAR * 20.02, synth_tactile_button(2400, 0.035), 0.26, 0.30)       # Crisp closed latch

    # Shot 14 (38.36 - 41.17s): Playdate Yellow Finale Lockup + Sign-off 1-bit chime
    add_stereo(sfx, BAR * 20.5, synth_sub_thump(C2, 0.20), 0.24, 0.0)
    add_stereo(sfx, BAR * 20.55, synth_1bit_blip(C5, 0.14, 0.25), 0.16, -0.1)
    add_stereo(sfx, BAR * 20.55 + 0.11, synth_1bit_blip(E5, 0.14, 0.25), 0.16, 0.0)
    add_stereo(sfx, BAR * 20.55 + 0.22, synth_1bit_blip(G5, 0.20, 0.25), 0.18, 0.1)
    add_stereo(sfx, BAR * 20.55 + 0.34, synth_1bit_blip(C6, 0.34, 0.25), 0.20, 0.0)
    # Clean hardware lock button click right as music resolves at 40.75s
    add_stereo(sfx, 40.72, synth_tactile_button(2200, 0.03), 0.24, 0.0)

    master = bgm + sfx
    # Soft-clip safety limiter at -0.8 dBFS (0.91)
    peak_m = float(np.max(np.abs(master)))
    if peak_m > 0.91:
        master = np.tanh(master * (0.91 / peak_m) * 1.15) / np.tanh(1.15) * 0.91

    bgm_only = bgm.copy()
    peak_b = float(np.max(np.abs(bgm_only)))
    if peak_b > 0.91:
        bgm_only *= (0.91 / peak_b)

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

    save_wav('./style27_playdate_master.wav', master)
    save_wav('./style27_playdate_bgm_only.wav', bgm_only)


if __name__ == '__main__':
    main()
