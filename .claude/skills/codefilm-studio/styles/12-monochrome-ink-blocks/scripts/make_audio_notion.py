#!/usr/bin/env python3
"""
Style 22 (Notion — Monochrome Ink-Line Illustration & Modular Blocks Film)
C-Major Tactile Paper/Woodblock/Keystroke Foley & Lossless Suno WAV Mixer (40.65s @ 48kHz Stereo)
"""
import os, wave
import numpy as np

SR = 48000
DUR = 40.65
N = int(round(DUR * SR))
T_START = 0.099  # Exact active start from suno_48k.wav analysis

DIR = "./style22_notion"
REC_WAV = os.path.join(DIR, "suno_48k.wav")
OUT_MASTER = os.path.join(DIR, "style22_notion_master.wav")
OUT_BGM = os.path.join(DIR, "style22_notion_bgm_only.wav")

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

def key_tap(freq=1850.0, dur=0.022):
    t = np.arange(int(dur * SR)) / SR
    env = np.exp(-t * 195.0)
    body = np.sin(2 * np.pi * freq * t) * 0.50 + np.sin(2 * np.pi * 260.0 * t) * np.exp(-t * 130.0) * 0.45
    return body * env * 0.68

def wood_pop(freq=523.25, dur=0.14):  # Warm wooden Lego-block snap!
    t = np.arange(int(dur * SR)) / SR
    env = (1.0 - np.exp(-t * 360.0)) * np.exp(-t * 24.0)
    s = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2.75 * t) * np.exp(-t * 50.0)
    return s * env * 0.72

def paper_swish(dur=0.24, f0=360.0, f1=980.0):
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    env = np.sin(np.pi * u) ** 1.4
    rng = np.random.default_rng(22)
    noise = np.convolve(rng.standard_normal(len(t)), np.ones(14)/14, mode="same") * 0.40
    sweep = np.sin(2 * np.pi * (f0 * t + 0.5 * (f1 - f0) * t * u)) * 0.22
    return (noise + sweep) * env

def c_maj_chime(freqs, dur=0.58):
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros_like(t)
    for i, f in enumerate(freqs):
        d = i * 0.025
        tt = np.maximum(0.0, t - d)
        mask = t >= d
        env = (1.0 - np.exp(-tt * 160.0)) * np.exp(-tt * 6.2) * mask
        out += (np.sin(2 * np.pi * f * tt) + 0.16 * np.sin(2 * np.pi * f * 2.0 * tt)) * env
    return out / max(1, len(freqs)) * 0.80

def main():
    raw = load_stereo(REC_WAV)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0+avail]

    # Smooth 0.02s fade-in and graceful 0.80s jazz-piano outro fade!
    fi = int(0.02 * SR)
    bgm[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    fo = int(0.80 * SR)
    bgm[-fo:] *= (np.linspace(1.0, 0.0, fo) ** 1.35)[:, None]

    # Normalize main body (7.0s..38.0s) to -15.8 dBFS
    body_rms = np.sqrt(np.mean(bgm[int(7.0*SR):int(38.0*SR)]**2))
    target_rms = 10 ** (-15.8 / 20.0)
    bgm *= (target_rms / max(body_rms, 1e-9))

    save_stereo(OUT_BGM, bgm)

    # C-major pentatonic wood/bell accents: C5=523.25, D5=587.33, E5=659.25, G5=783.99, A5=880.00, C6=1046.50
    fx = np.zeros((N, 2), dtype=np.float64)

    # Shot 1: Subtle typing clicks for "One workspace. Every team."
    for k in range(12):
        add_stereo(fx, 0.85 + k * 0.12, key_tap(1750 + (k % 3) * 140), gain=0.08, pan=-0.1 + (k % 2) * 0.2)

    # Shot 2: Typing "/" -> Slash menu pop -> click Table view
    add_stereo(fx, 3.65, key_tap(2200), gain=0.12, pan=-0.1)
    add_stereo(fx, 5.40, wood_pop(659.25), gain=0.14, pan=0.0)

    # Shot 3 (7.20s Groove Lift): 6-dot handle grab + 2-column elastic Lego snap!
    add_stereo(fx, 8.10, key_tap(1950), gain=0.12, pan=-0.3)
    add_stereo(fx, 9.55, wood_pop(523.25), gain=0.16, pan=0.2)
    add_stereo(fx, 9.58, c_maj_chime([523.25, 659.25, 783.99], 0.42), gain=0.11, pan=0.1)

    # Shot 5 -> 6: Click Board tab + drag Launch Film card into Shipped ✓!
    add_stereo(fx, 14.35, key_tap(2100), gain=0.13, pan=-0.2)
    add_stereo(fx, 16.10, key_tap(1900), gain=0.11, pan=0.0)
    add_stereo(fx, 17.40, wood_pop(783.99), gain=0.16, pan=0.35)
    add_stereo(fx, 17.43, c_maj_chime([523.25, 659.25, 783.99, 1046.50], 0.48), gain=0.12, pan=0.25)

    # Shot 7: Click Timeline -> Click Calendar!
    add_stereo(fx, 18.80, paper_swish(0.22), gain=0.10, pan=0.0)
    add_stereo(fx, 20.40, key_tap(2150), gain=0.13, pan=0.15)
    add_stereo(fx, 20.42, wood_pop(659.25), gain=0.12, pan=0.0)

    # Shot 9 (23.30s): Notion AI prompt sparkle + 2 checkbox ticks!
    add_stereo(fx, 23.50, c_maj_chime([587.33, 783.99, 1046.50], 0.46), gain=0.11, pan=0.0)
    add_stereo(fx, 25.60, wood_pop(783.99), gain=0.14, pan=-0.2)
    add_stereo(fx, 26.30, wood_pop(1046.50), gain=0.14, pan=-0.2)

    # Shot 10: Connected Workspace camera pull-out
    add_stereo(fx, 27.20, paper_swish(0.32, 320, 860), gain=0.12, pan=0.0)

    # Shot 12 (33.00s HUGE FINALE PEAK -14.4 dB): 4-Beat Ink Strobe!
    for idx, ts in enumerate([33.00, 33.60, 34.20, 34.80]):
        add_stereo(fx, ts, wood_pop([523.25, 659.25, 783.99, 1046.50][idx]), gain=0.14, pan=(-0.3 if idx % 2 == 0 else 0.3))

    # Shot 13 (35.40s): Modular Block Cascade -> 3D N Cube lock!
    add_stereo(fx, 36.85, wood_pop(523.25), gain=0.15, pan=0.0)
    add_stereo(fx, 36.88, c_maj_chime([523.25, 659.25, 783.99, 1046.50], 0.72), gain=0.12, pan=0.0)

    master = bgm * 0.94 + fx
    peak = np.max(np.abs(master))
    if peak > 0.78:
        master = np.tanh(master / 0.88) * 0.86

    save_stereo(OUT_MASTER, master)

if __name__ == "__main__":
    main()
