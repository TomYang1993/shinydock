#!/usr/bin/env python3
"""
Style 21 (Arc Browser — Elastic Window Morphing, Spaces & Split-View Film)
D-Major Tactile Elastic UI Foley & User-Recording BGM Mixer (40.75s @ 48kHz Stereo)
"""
import os, wave
import numpy as np

SR = 48000
DUR = 40.75
N = int(round(DUR * SR))
T_START = 0.569  # Exact active start from user_rec_48k.wav analysis

DIR = "./style21_arc"
REC_WAV = os.path.join(DIR, "user_rec_48k.wav")
OUT_MASTER = os.path.join(DIR, "style21_arc_master.wav")
OUT_BGM = os.path.join(DIR, "style21_arc_bgm_only.wav")

def load_stereo(path):
    with wave.open(path, "rb") as w:
        assert w.getframerate() == SR and w.getnchannels() == 2
        raw = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16)
    return raw.reshape(-1, 2).astype(np.float64) / 32768.0

def save_stereo(path, arr):
    clipped = np.clip(arr, -0.985, 0.985)
    pcm = (clipped * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    rms = 20 * np.log10(np.sqrt(np.mean(clipped**2)) + 1e-12)
    pk = 20 * np.log10(np.max(np.abs(clipped)) + 1e-12)
    print(f"Wrote {path} ({len(arr)/SR:.2f}s) | RMS={rms:.2f} dB, Peak={pk:.2f} dB")

def add_stereo(buf, t_sec, sig, gain=1.0, pan=0.0):
    i0 = int(round(t_sec * SR))
    if i0 >= len(buf) or i0 + len(sig) <= 0:
        return
    s0 = max(0, -i0)
    d0 = max(0, i0)
    ln = min(len(sig) - s0, len(buf) - d0)
    if ln <= 0:
        return
    gL = gain * np.cos((pan + 1.0) * np.pi / 4.0)
    gR = gain * np.sin((pan + 1.0) * np.pi / 4.0)
    buf[d0:d0+ln, 0] += sig[s0:s0+ln] * gL
    buf[d0:d0+ln, 1] += sig[s0:s0+ln] * gR

def soft_click(freq=1950.0, dur=0.028):
    t = np.arange(int(dur * SR)) / SR
    env = np.exp(-t * 175.0)
    s = np.sin(2 * np.pi * freq * t) * 0.55 + np.sin(2 * np.pi * 230.0 * t) * np.exp(-t * 120.0) * 0.45
    return s * env * 0.72

def elastic_whoosh(dur=0.28, f0=280.0, f1=980.0):
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    env = np.sin(np.pi * u) ** 1.3
    rng = np.random.default_rng(21)
    air = np.convolve(rng.standard_normal(len(t)), np.ones(16)/16, mode="same") * 0.35
    glide = np.sin(2 * np.pi * (f0 * t + 0.5 * (f1 - f0) * t * u)) * 0.30
    return (air + glide) * env

def warm_bell(freqs, dur=0.62):
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros_like(t)
    for i, f in enumerate(freqs):
        d = i * 0.026
        tt = np.maximum(0.0, t - d)
        mask = t >= d
        env = (1.0 - np.exp(-tt * 150.0)) * np.exp(-tt * 5.8) * mask
        out += (np.sin(2 * np.pi * f * tt) + 0.18 * np.sin(2 * np.pi * f * 2.0 * tt)) * env
    return out / max(1, len(freqs)) * 0.85

def cushion_sub(freq=73.42, dur=0.40):  # D2 = 73.42 Hz!
    t = np.arange(int(dur * SR)) / SR
    f = freq * (1.0 + 1.15 * np.exp(-t * 26.0))
    phase = 2 * np.pi * np.cumsum(f) / SR
    env = (1.0 - np.exp(-t * 180.0)) * np.exp(-t * 7.2)
    return np.sin(phase) * env * 0.85

def main():
    raw = load_stereo(REC_WAV)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0+avail]

    # Smooth 0.02s fade-in and graceful 0.75s outro fade-to-silence!
    fi = int(0.02 * SR)
    bgm[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    fo = int(0.75 * SR)
    bgm[-fo:] *= (np.linspace(1.0, 0.0, fo) ** 1.4)[:, None]

    # Normalize active body (3.0s..37.5s) to -15.6 dBFS
    body_rms = np.sqrt(np.mean(bgm[int(3.0*SR):int(37.5*SR)]**2))
    target_rms = 10 ** (-15.6 / 20.0)
    bgm *= (target_rms / max(body_rms, 1e-9))

    save_stereo(OUT_BGM, bgm)

    # D-major pentatonic: D5=587.33, E5=659.25, F#5=739.99, A5=880.00, B5=987.77, D6=1174.66
    fx = np.zeros((N, 2), dtype=np.float64)

    # Shot 2 (3.00s FIRST IMPACT): Goodbye Tab Chaos banner slam!
    add_stereo(fx, 3.00, cushion_sub(73.42, 0.42), gain=0.22, pan=0.0)
    add_stereo(fx, 3.02, elastic_whoosh(0.28, 320, 1180), gain=0.14, pan=0.0)

    # Shot 3 (4.70s): Vacuum collapse into serene Arc Window + Sidebar slide
    add_stereo(fx, 4.70, elastic_whoosh(0.32, 920, 360), gain=0.12, pan=0.0)
    add_stereo(fx, 5.45, warm_bell([587.33, 739.99, 880.00], 0.45), gain=0.11, pan=-0.2)

    # Shot 4 (7.00s): Cmd+T Command Bar pop + crisp typing clicks + Enter
    add_stereo(fx, 7.00, soft_click(2100), gain=0.13, pan=0.0)
    for k in range(10):
        add_stereo(fx, 7.45 + k * 0.12, soft_click(1750 + (k % 3) * 140, 0.018), gain=0.08, pan=-0.1 + (k % 2) * 0.2)
    add_stereo(fx, 9.05, warm_bell([587.33, 880.00, 1174.66], 0.40), gain=0.11, pan=0.0)

    # Shot 5 (9.80s): Split View tab grab + 50/50 elastic drop!
    add_stereo(fx, 10.10, soft_click(1900), gain=0.13, pan=-0.35)
    add_stereo(fx, 11.20, cushion_sub(73.42, 0.36), gain=0.18, pan=0.0)
    add_stereo(fx, 11.22, warm_bell([587.33, 739.99, 1174.66], 0.46), gain=0.12, pan=0.2)

    # Shot 7 (15.20s): Color Wheel orb glide + palette shimmer
    add_stereo(fx, 15.55, soft_click(1850), gain=0.12, pan=0.2)
    add_stereo(fx, 16.50, warm_bell([659.25, 880.00, 987.77], 0.50), gain=0.10, pan=0.0)

    # Shot 8 (18.50s): Little Arc Peek open + Expand click
    add_stereo(fx, 18.70, elastic_whoosh(0.24, 340, 1050), gain=0.12, pan=0.0)
    add_stereo(fx, 20.40, soft_click(2200), gain=0.14, pan=0.25)
    add_stereo(fx, 20.42, elastic_whoosh(0.28, 420, 1280), gain=0.13, pan=0.0)

    # Shot 9 (21.80s): Arc Max Tidy Tabs click + magical folder sort sparkle!
    add_stereo(fx, 23.10, soft_click(2300), gain=0.14, pan=-0.3)
    add_stereo(fx, 23.14, warm_bell([587.33, 739.99, 880.00, 1174.66], 0.65), gain=0.14, pan=0.0)

    # Shot 10 (25.20s): Arc Boosts Palette + Serif + Zap clicks!
    add_stereo(fx, 26.20, soft_click(1950), gain=0.13, pan=0.3)
    add_stereo(fx, 26.90, soft_click(2100), gain=0.13, pan=0.3)
    add_stereo(fx, 27.60, soft_click(2450), gain=0.15, pan=0.2)
    add_stereo(fx, 27.62, warm_bell([739.99, 987.77, 1174.66], 0.52), gain=0.12, pan=0.0)

    # Shot 11 (28.60s): 4-Space Panoramic Carousel glide!
    add_stereo(fx, 28.60, elastic_whoosh(0.38, 280, 1150), gain=0.14, pan=0.0)

    # Shot 12 (32.50s BIGGEST PEAK -13.1 dB): 4-Beat Tactile Word Strobe!
    add_stereo(fx, 32.50, cushion_sub(73.42, 0.44), gain=0.24, pan=0.0)
    for idx, ts in enumerate([32.50, 33.11, 33.72, 34.33]):
        add_stereo(fx, ts, soft_click(1800 + idx * 220), gain=0.14, pan=(-0.3 if idx % 2 == 0 else 0.3))

    # Shot 13 (34.95s): Elastic Window-to-Arc-Emblem Finale Morph!
    add_stereo(fx, 34.95, cushion_sub(73.42, 0.48), gain=0.22, pan=0.0)
    add_stereo(fx, 35.00, warm_bell([587.33, 739.99, 880.00, 1174.66, 1479.98], 0.90), gain=0.14, pan=0.0)

    master = bgm * 0.94 + fx
    peak = np.max(np.abs(master))
    if peak > 0.78:
        master = np.tanh(master / 0.88) * 0.86

    save_stereo(OUT_MASTER, master)

if __name__ == "__main__":
    main()
