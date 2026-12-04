#!/usr/bin/env python3
"""
Style 16: Raycast 3D Hyper-Kinetic Command-Bar & Bento Launch Film ("KINETIC.")
39.20s (2,352 frames @ 60fps) · 16-Shot 128.5 BPM Director's Cut!
Uses user's recorded 40s Suno V6 Track A (128.5 BPM, C minor, minimal house/electronic)
trimmed cleanly at T_START = 1.390s, layered with razor-crisp C-minor tactile foley
(machined mechanical keycap clicks, hotkey chord, Bento beat ticks, window snap whooshes,
Focus mode chime, scramble-mono decode ticks, and final 37.0s keycap lock).
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 39.20
N = int(round(SR * DUR))
SRC_PATH = "./user_rec_48k.wav"
OUT_MIX = "./style16_raycast_master.wav"
OUT_BGM = "./style16_raycast_bgm_only.wav"

T_START = 1.390  # Exact first transient onset in 40s recording

def load_wav_stereo(path):
    with wave.open(path, "rb") as w:
        assert w.getframerate() == SR
        assert w.getnchannels() == 2
        raw = w.readframes(w.getnframes())
    return np.frombuffer(raw, dtype=np.int16).reshape(-1, 2).astype(np.float64) / 32768.0

def save_wav_stereo(path, data):
    peak = np.max(np.abs(data))
    if peak > 0.94:
        data = data * (0.94 / peak)
    pcm = np.clip(data * 32767.0, -32768, 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    rms_db = 20 * np.log10(np.sqrt(np.mean(data ** 2)) + 1e-12)
    pk_db = 20 * np.log10(np.max(np.abs(data)) + 1e-12)
    print(f"Wrote {path} ({DUR:.2f}s) | RMS={rms_db:.2f} dB, Peak={pk_db:.2f} dB")

def lp_filter(x, fc):
    alpha = math.exp(-2.0 * math.pi * fc / SR)
    y = np.zeros_like(x)
    prev = 0.0
    for i in range(len(x)):
        prev = (1.0 - alpha) * x[i] + alpha * prev
        y[i] = prev
    return y

def add_stereo(buf, t_sec, sig, gain=1.0, pan=0.0):
    i0 = int(round(t_sec * SR))
    if i0 >= N or i0 + len(sig) <= 0:
        return
    s0 = max(0, -i0)
    d0 = max(0, i0)
    ln = min(len(sig) - s0, N - d0)
    if ln <= 0:
        return
    gL = gain * math.cos((pan + 1.0) * math.pi * 0.25)
    gR = gain * math.sin((pan + 1.0) * math.pi * 0.25)
    chunk = sig[s0:s0 + ln]
    buf[d0:d0 + ln, 0] += chunk * gL
    buf[d0:d0 + ln, 1] += chunk * gR

def make_mech_key(rng, pitch=1.0):
    # Tactile machined CNC aluminum mechanical switch thock + crisp top click
    n = int(0.036 * SR)
    t = np.arange(n) / SR
    thock = np.sin(2 * np.pi * (195.0 * pitch) * t * np.exp(-t * 14.0)) * np.exp(-t / 0.008)
    click = lp_filter(rng.normal(0, 1.0, n), 3800.0 * pitch) * np.exp(-t / 0.0025)
    return (thock * 0.62 + click * 0.45) * 0.42

def make_glass_ping(freq=523.25, dur=0.32):
    # Sleek C-minor crystalline UI confirmation ping (C5 / Eb5 / G5 / C6)
    n = int(dur * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.095) +
           0.28 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t / 0.04))
    return sig * np.minimum(1.0, t / 0.002) * 0.34

def make_snap_whoosh(rng, dur=0.28, fc=1900.0):
    # Tight crisp window-tiling magnetic air snap
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = lp_filter(rng.normal(0, 1.0, n), fc)
    env = np.sin(np.pi * t / dur) ** 1.5
    return noise * env * 0.30

def make_sub_impact(freq=65.41, dur=0.35):
    # Sleek C2 dark-tech sub drop hit on major scene drops (14.0s, 30.0s, 37.0s)
    n = int(dur * SR)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * (freq * (1.0 + 0.8 * np.exp(-t * 28.0))) * t) * np.exp(-t / 0.12)
    return sig * np.minimum(1.0, t / 0.003) * 0.44

def main():
    rng = np.random.default_rng(1628)
    raw = load_wav_stereo(SRC_PATH)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    # Normalize cleanly over main body (0 - 37.5s) preserving natural ending decay!
    cur_rms = math.sqrt(float(np.mean(bgm[:int(37.5 * SR)] ** 2)))
    target_rms = 10.0 ** (-15.8 / 20.0)
    bgm *= (target_rms / max(cur_rms, 1e-9))

    t = np.arange(N) / SR
    env = np.clip(t / 0.015, 0.0, 1.0) * np.clip((DUR - t) / 0.45, 0.0, 1.0)
    bgm *= env[:, None]

    save_wav_stereo(OUT_BGM, bgm)

    foley = np.zeros((N, 2), dtype=np.float64)

    # Shot 1 (0.00 - 3.20s): Macro search pill typing "clipboar"
    for k in range(8):
        add_stereo(foley, 1.65 + k * 0.11, make_mech_key(rng, 0.94 + (k % 4) * 0.04), gain=0.28, pan=-0.1 + k * 0.03)
    add_stereo(foley, 2.65, make_glass_ping(523.25, 0.28), gain=0.25, pan=0.0)

    # Shot 3 (4.35 - 7.20s): 3D Hotkey recording (⌘ -> ⇧ -> V!)
    add_stereo(foley, 5.10, make_mech_key(rng, 0.85), gain=0.40, pan=-0.25)
    add_stereo(foley, 5.58, make_mech_key(rng, 1.02), gain=0.40, pan=0.0)
    add_stereo(foley, 6.06, make_mech_key(rng, 1.20), gain=0.42, pan=0.25)
    add_stereo(foley, 6.22, make_glass_ping(783.99, 0.36), gain=0.28, pan=0.0)  # G5 locked!

    # Shot 4 (7.20 - 10.40s): 3D Clipboard History scroll ticks
    for k, ts in enumerate([7.85, 8.45, 9.05, 9.65]):
        add_stereo(foley, ts, make_mech_key(rng, 1.08 + k * 0.05), gain=0.24, pan=-0.15)

    # Shot 6 -> Shot 7 (12.00 - 16.80s): Quick AI type -> 13.85s Enter -> 14.00s FIRST DROP!
    for k in range(10):
        add_stereo(foley, 12.25 + k * 0.11, make_mech_key(rng, 0.96 + (k % 3) * 0.05), gain=0.24, pan=0.0)
    add_stereo(foley, 13.85, make_mech_key(rng, 0.78), gain=0.42, pan=0.0)
    add_stereo(foley, 14.00, make_sub_impact(65.41, 0.35), gain=0.38, pan=0.0)
    add_stereo(foley, 15.85, make_glass_ping(1046.50, 0.35), gain=0.26, pan=0.2)  # Copied!

    # Shot 9 (18.00 - 20.80s): Window Tiling elastic magnetic snaps!
    for k, ts in enumerate([18.45, 19.15, 19.85]):
        add_stereo(foley, ts, make_snap_whoosh(rng, 0.24, 2100.0), gain=0.32, pan=(-0.3 + k * 0.3))
        add_stereo(foley, ts + 0.08, make_mech_key(rng, 1.15), gain=0.30, pan=(-0.3 + k * 0.3))

    # Shot 11 (22.00 - 25.60s): 128.5 BPM Bento Grid Strobe beat ticks (every 0.467s!)
    bento_pitches = [523.25, 622.25, 783.99, 932.33, 1046.50, 1244.51]  # C minor pentatonic!
    for k in range(6):
        ts = 22.10 + k * 0.467
        add_stereo(foley, ts, make_glass_ping(bento_pitches[k], 0.18), gain=0.24, pan=(-0.35 + k * 0.14))

    # Shot 12 (25.60 - 28.20s): Focus Mode emerald target lock
    add_stereo(foley, 25.75, make_glass_ping(783.99, 0.45), gain=0.30, pan=0.0)

    # Shot 14 (30.00 - 33.80s): MASSIVE 30.00s PEAK DROP!
    add_stereo(foley, 30.00, make_sub_impact(65.41, 0.42), gain=0.46, pan=0.0)
    add_stereo(foley, 30.04, make_glass_ping(1046.50, 0.50), gain=0.28, pan=0.0)

    # Shot 15 -> Shot 16 (33.80 - 39.20s): Scramble-mono ticks + 37.00s Final ⌘ Space Hit!
    for k in range(7):
        add_stereo(foley, 34.40 + k * 0.085, make_mech_key(rng, 1.18 + k * 0.04), gain=0.22, pan=0.0)
    add_stereo(foley, 37.00, make_sub_impact(65.41, 0.38), gain=0.40, pan=0.0)
    add_stereo(foley, 37.02, make_mech_key(rng, 0.85), gain=0.38, pan=-0.18)
    add_stereo(foley, 37.14, make_mech_key(rng, 1.05), gain=0.38, pan=0.18)
    add_stereo(foley, 37.18, make_glass_ping(1046.50, 0.70), gain=0.28, pan=0.0)

    master = np.tanh((bgm + foley) * 1.03) / 1.03
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
