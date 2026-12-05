#!/usr/bin/env python3
"""
Style 19 (Figma Config Infinite Canvas & Multiplayer Cursor — FORMA.)
F-Major Tactile UI Foley & User-Recording BGM Mixer (38.80s @ 48kHz Stereo)
"""
import os, wave
import numpy as np

SR = 48000
DUR = 38.80
N = int(round(DUR * SR))
T_START = 0.459  # Exact active start from user_rec_48k.wav analysis

DIR = "./style19_figma"
REC_WAV = os.path.join(DIR, "user_rec_48k.wav")
OUT_MASTER = os.path.join(DIR, "style19_figma_master.wav")
OUT_BGM = os.path.join(DIR, "style19_figma_bgm_only.wav")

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

def ui_click(freq=1850.0, dur=0.032):
    t = np.arange(int(dur * SR)) / SR
    env = np.exp(-t * 165.0)
    body = np.sin(2 * np.pi * freq * t) * 0.55 + np.sin(2 * np.pi * (freq * 2.1) * t) * 0.25
    thock = np.sin(2 * np.pi * 240.0 * t) * np.exp(-t * 110.0) * 0.50
    return (body * env + thock) * 0.75

def pop_marimba(freq, dur=0.22):
    t = np.arange(int(dur * SR)) / SR
    env = (1.0 - np.exp(-t * 320.0)) * np.exp(-t * 15.0)
    s = (np.sin(2 * np.pi * freq * t)
         + 0.28 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t * 28.0)
         + 0.14 * np.sin(2 * np.pi * freq * 3.98 * t) * np.exp(-t * 45.0))
    return s * env * 0.65

def snap_whoosh(dur=0.26, f0=320.0, f1=1280.0):
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    env = np.sin(np.pi * u) ** 1.4
    rng = np.random.default_rng(42)
    noise = rng.standard_normal(len(t))
    # Simple moving-average smoothing for clean airy texture
    k = 14
    air = np.convolve(noise, np.ones(k)/k, mode="same") * 0.45
    sweep = np.sin(2 * np.pi * (f0 * t + 0.5 * (f1 - f0) * t * u)) * 0.28
    return (air + sweep) * env

def sub_drop(freq=43.65, dur=0.48):  # F1 = 43.65 Hz!
    t = np.arange(int(dur * SR)) / SR
    f = freq * (1.0 + 1.3 * np.exp(-t * 28.0))
    phase = 2 * np.pi * np.cumsum(f) / SR
    env = (1.0 - np.exp(-t * 200.0)) * np.exp(-t * 6.5)
    return np.sin(phase) * env * 0.90

def sparkle_chord(freqs, dur=0.65):
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros_like(t)
    for idx, f in enumerate(freqs):
        delay = idx * 0.028
        mask = t >= delay
        tt = np.maximum(0.0, t - delay)
        env = (1.0 - np.exp(-tt * 140.0)) * np.exp(-tt * 6.5) * mask
        out += (np.sin(2 * np.pi * f * tt) + 0.22 * np.sin(2 * np.pi * f * 2.0 * tt)) * env
    return out / max(1, len(freqs)) * 0.85

def main():
    raw = load_stereo(REC_WAV)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0+avail]

    # Smooth 0.02s fade-in and gentle clean outro safety fade on last 0.35s
    fi = int(0.02 * SR)
    bgm[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    fo = int(0.35 * SR)
    bgm[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]

    # Normalize BGM active body (1.0s..34.0s) to -15.8 dBFS preserving outro decay
    body_rms = np.sqrt(np.mean(bgm[int(1.0*SR):int(34.0*SR)]**2))
    target_rms = 10 ** (-15.8 / 20.0)
    bgm *= (target_rms / max(body_rms, 1e-9))

    # Save clean BGM-only version
    save_stereo(OUT_BGM, bgm)

    # Build F-Major Tactile Studio Foley Layer
    # F major pentatonic: F5=698.46, G5=783.99, A5=880.00, C6=1046.50, D6=1174.66, F6=1396.91
    fx = np.zeros((N, 2), dtype=np.float64)

    # Shot 1: Frame tool click + drag release
    add_stereo(fx, 0.25, ui_click(1900), gain=0.14, pan=-0.2)
    add_stereo(fx, 1.55, pop_marimba(698.46), gain=0.12, pan=0.1)

    # Shot 2: 4 multiplayer cursors swoop in with playful F-major pops!
    for t_pop, freq, pan in [
        (2.90, 698.46, -0.45),
        (3.25, 880.00,  0.40),
        (3.60, 1046.50, -0.25),
        (3.95, 1174.66, 0.35),
        (4.45, 1396.91, 0.00),
    ]:
        add_stereo(fx, t_pop, pop_marimba(freq), gain=0.11, pan=pan)

    # Shot 3: Config Violet cut
    add_stereo(fx, 5.20, snap_whoosh(0.22, 360, 1100), gain=0.14, pan=0.0)

    # Shot 4 (7.50s FIRST DROP): Auto-Layout Spring Snap + Responsive Reflow!
    add_stereo(fx, 7.50, sub_drop(43.65, 0.42), gain=0.22, pan=0.0)
    add_stereo(fx, 8.35, ui_click(2100), gain=0.16, pan=-0.15)
    add_stereo(fx, 8.42, sparkle_chord([698.46, 880.00, 1046.50], 0.42), gain=0.13, pan=0.0)
    add_stereo(fx, 9.65, snap_whoosh(0.28, 420, 960), gain=0.10, pan=0.25)

    # Shot 5: Component Variant switches
    for t_c, freq in [(11.35, 880.00), (12.05, 1046.50), (12.75, 1396.91)]:
        add_stereo(fx, t_c, ui_click(2050), gain=0.14, pan=0.35)
        add_stereo(fx, t_c + 0.03, pop_marimba(freq, 0.18), gain=0.10, pan=-0.1)

    # Shot 6: Config Black Sticker Burst
    add_stereo(fx, 13.40, snap_whoosh(0.20, 300, 1350), gain=0.15, pan=0.0)

    # Shot 7: Figma Motion Bezier Drag + Playhead
    add_stereo(fx, 15.65, ui_click(1800), gain=0.13, pan=0.2)
    add_stereo(fx, 16.85, pop_marimba(1046.50, 0.25), gain=0.11, pan=-0.2)

    # Shot 8: Comment Pins Pop + Resolve
    add_stereo(fx, 18.70, pop_marimba(783.99), gain=0.12, pan=-0.35)
    add_stereo(fx, 19.55, pop_marimba(880.00), gain=0.12, pan=0.30)
    add_stereo(fx, 20.55, sparkle_chord([880.00, 1046.50, 1396.91], 0.45), gain=0.12, pan=0.0)

    # Shot 9: Config Mint Cut + Dev Mode Toggle
    add_stereo(fx, 21.40, snap_whoosh(0.22, 340, 1250), gain=0.14, pan=0.0)
    add_stereo(fx, 22.10, ui_click(2300), gain=0.15, pan=0.0)

    # Shot 10: Dev Mode Inspect + Copy CSS
    add_stereo(fx, 23.45, ui_click(1950), gain=0.13, pan=-0.25)
    add_stereo(fx, 24.75, sparkle_chord([698.46, 1046.50, 1396.91], 0.40), gain=0.12, pan=0.25)

    # Shot 11 (25.40s PEAK DROP!!): Bird's-Eye Infinite Canvas Pull-Out + 12 Cursors!
    add_stereo(fx, 25.40, sub_drop(43.65, 0.50), gain=0.26, pan=0.0)
    add_stereo(fx, 25.42, snap_whoosh(0.42, 240, 1600), gain=0.16, pan=0.0)
    for k, f in enumerate([698.46, 783.99, 880.00, 1046.50, 1174.66, 1396.91]):
        add_stereo(fx, 26.00 + k * 0.36, pop_marimba(f, 0.18), gain=0.09, pan=-0.5 + k * 0.2)

    # Shot 12: 4-Beat Config Poster Strobe (DRAW / LAYOUT / ANIMATE / SHIP)
    for idx, t_s in enumerate([28.60, 29.30, 30.00, 30.70]):
        add_stereo(fx, t_s, ui_click(1700 + idx * 240), gain=0.16, pan=(-0.3 if idx % 2 == 0 else 0.3))
        add_stereo(fx, t_s, pop_marimba([698.46, 880.00, 1046.50, 1396.91][idx], 0.20), gain=0.11, pan=0.0)

    # Shot 13: 5 Cursors Snap Emblem Together
    add_stereo(fx, 31.40, snap_whoosh(0.26, 360, 1150), gain=0.13, pan=0.0)
    add_stereo(fx, 33.15, ui_click(2200), gain=0.16, pan=0.0)
    add_stereo(fx, 33.18, sparkle_chord([698.46, 880.00, 1046.50, 1396.91], 0.65), gain=0.14, pan=0.0)

    # Shot 14/15: Final Share Click Sparkle right on 37.50s chord peak!
    add_stereo(fx, 37.45, ui_click(2350), gain=0.14, pan=0.15)
    add_stereo(fx, 37.50, sparkle_chord([698.46, 880.00, 1046.50, 1396.91], 0.85), gain=0.12, pan=0.0)

    # Gentle mix + soft ceiling limiter preserving full dynamic punch
    master = bgm * 0.94 + fx
    peak = np.max(np.abs(master))
    if peak > 0.78:
        master = np.tanh(master / 0.88) * 0.86

    save_stereo(OUT_MASTER, master)

if __name__ == "__main__":
    main()
