#!/usr/bin/env python3
"""
Style 15 Director's Cut: Anthropic Warm Parchment & Editorial Serif AI Launch Film ("Introducing Clio.")
39.20s (2,352 frames @ 60fps) · 14-Shot Virtual-Camera High-Density Edition!
Uses user's recorded 40s Suno V6 Track B (116.1 BPM, F major, piano + chamber strings)
trimmed cleanly at T_START = 1.297s, with restrained F-major tactile foley synced to all 14 shots.
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 39.20
N = int(round(SR * DUR))
SRC_PATH = "./user_rec_40s_48k.wav"
OUT_MIX = "./style15_anthropic_dc_master.wav"
OUT_BGM = "./style15_anthropic_dc_bgm_only.wav"

T_START = 1.297  # Exact first piano transient onset in 40s recording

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

def make_paper_brush(rng, dur=0.40, fc=1450.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = lp_filter(rng.normal(0, 1.0, n), fc)
    env = np.sin(np.pi * t / dur) ** 1.4
    return noise * env * 0.20

def make_soft_key(rng, pitch=1.0):
    n = int(0.030 * SR)
    t = np.arange(n) / SR
    thock = np.sin(2 * np.pi * (235.0 * pitch) * t) * np.exp(-t / 0.006)
    click = lp_filter(rng.normal(0, 1.0, n), 2700.0 * pitch) * np.exp(-t / 0.003)
    return (thock * 0.55 + click * 0.45) * 0.34

def make_warm_chime(freq=698.46, dur=0.55):
    # Restrained F-major Rhodes/wood-marimba confirmation harmonic (F5/A5/C6/F6)
    n = int(dur * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.16) +
           0.20 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t / 0.06))
    return sig * np.minimum(1.0, t / 0.004) * 0.26

def make_mouse_click(rng):
    n = int(0.062 * SR)
    t = np.arange(n) / SR
    p1 = lp_filter(rng.normal(0, 1.0, n), 3400.0) * np.exp(-t / 0.004)
    t2 = np.maximum(0.0, t - 0.030)
    m2 = (t >= 0.030).astype(np.float64)
    p2 = lp_filter(rng.normal(0, 1.0, n), 4200.0) * np.exp(-t2 / 0.003) * m2 * 0.72
    return (p1 + p2) * 0.44

def main():
    rng = np.random.default_rng(1540)
    raw = load_wav_stereo(SRC_PATH)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    # Normalize gently over main body (0 - 35s) while keeping natural 35-39.2s decay untouched!
    cur_rms = math.sqrt(float(np.mean(bgm[:int(35.0 * SR)] ** 2)))
    target_rms = 10.0 ** (-16.0 / 20.0)
    bgm *= (target_rms / max(cur_rms, 1e-9))

    t = np.arange(N) / SR
    env = np.clip(t / 0.025, 0.0, 1.0) * np.clip((DUR - t) / 0.65, 0.0, 1.0)
    bgm *= env[:, None]

    save_wav_stereo(OUT_BGM, bgm)

    foley = np.zeros((N, 2), dtype=np.float64)

    # Shot 1 (0.00 - 3.20s): 3-Panel editorial slides + dry pastel stroke
    add_stereo(foley, 0.08, make_paper_brush(rng, 0.34), gain=0.22, pan=-0.35)
    add_stereo(foley, 0.56, make_paper_brush(rng, 0.34), gain=0.22, pan=0.0)
    add_stereo(foley, 1.06, make_paper_brush(rng, 0.44), gain=0.24, pan=0.35)
    add_stereo(foley, 1.68, make_paper_brush(rng, 0.55, 1100.0), gain=0.24, pan=0.35)

    # Shot 3 (4.35 - 7.40s): Macro prompt typing + Submit click
    for k in range(20):
        ts = 4.90 + k * 0.072 + (k % 3) * 0.012
        add_stereo(foley, ts, make_soft_key(rng, 0.92 + (k % 5) * 0.04), gain=0.19, pan=-0.12 + (k % 4) * 0.07)
    add_stereo(foley, 6.72, make_mouse_click(rng), gain=0.34, pan=0.25)

    # Shot 4 (7.40 - 10.50s): Thinking chain unfolding chimes (F5 -> A5)
    add_stereo(foley, 7.50, make_warm_chime(698.46, 0.45), gain=0.24, pan=0.0)
    add_stereo(foley, 8.55, make_warm_chime(880.00, 0.38), gain=0.18, pan=0.15)

    # Shot 6 & 7 (11.65 - 17.20s): CLIO CODE diff write + streaming test triad!
    add_stereo(foley, 11.72, make_soft_key(rng, 0.85), gain=0.30, pan=0.0)
    for k, ts in enumerate([13.00, 13.45, 13.90]):
        add_stereo(foley, ts, make_soft_key(rng, 1.0 + k * 0.06), gain=0.20, pan=-0.1)
    for k, ts in enumerate([15.10, 15.65, 16.20]):
        freq = [698.46, 880.00, 1046.50][k]  # F5 -> A5 -> C6
        add_stereo(foley, ts, make_warm_chime(freq, 0.38), gain=0.24, pan=(-0.15 + k * 0.15))

    # Shot 9 - 12 (18.45 - 28.85s): 4-Discipline High-Density Montage subtle tactile cues!
    # 9: Research highlighter stroke
    add_stereo(foley, 18.85, make_paper_brush(rng, 0.48, 1250.0), gain=0.26, pan=-0.25)
    add_stereo(foley, 19.75, make_warm_chime(880.00, 0.32), gain=0.18, pan=0.25)
    # 10: Finance live cells tick + chart swell
    add_stereo(foley, 21.45, make_soft_key(rng, 1.08), gain=0.22, pan=-0.2)
    add_stereo(foley, 22.15, make_warm_chime(1046.50, 0.36), gain=0.20, pan=0.2)
    # 11: Live UI Prototype slider glide
    add_stereo(foley, 24.05, make_paper_brush(rng, 0.42, 1600.0), gain=0.22, pan=0.15)
    add_stereo(foley, 24.95, make_warm_chime(1174.66, 0.34), gain=0.18, pan=0.2)
    # 12: Security audit patch verify
    add_stereo(foley, 27.15, make_mouse_click(rng), gain=0.30, pan=0.0)
    add_stereo(foley, 27.35, make_warm_chime(1396.91, 0.45), gain=0.22, pan=0.0)  # F6 clean verify

    # Shot 13 (28.85 - 33.60s): Grand Synthesis Climax -> Macro Merge Pull Request Click at 31.65s!
    add_stereo(foley, 28.95, make_paper_brush(rng, 0.45), gain=0.22, pan=0.0)
    add_stereo(foley, 31.65, make_mouse_click(rng), gain=0.46, pan=0.25)
    add_stereo(foley, 31.74, make_warm_chime(1046.50, 0.72), gain=0.28, pan=0.25)

    # Shot 14 (33.60 - 39.20s): Breathing Parchment Finale (let natural piano/cello decay shine!)
    add_stereo(foley, 33.68, make_paper_brush(rng, 0.45), gain=0.16, pan=0.0)
    add_stereo(foley, 35.35, make_warm_chime(698.46, 0.95), gain=0.18, pan=0.0)

    master = np.tanh((bgm + foley) * 1.02) / 1.02
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
