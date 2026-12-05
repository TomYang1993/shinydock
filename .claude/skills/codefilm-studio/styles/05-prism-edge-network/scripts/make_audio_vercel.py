#!/usr/bin/env python3
"""
Style 18: Vercel Ship Dark Optical Prism Dispersion & Live Edge-Deploy Film ("APEX.")
39.30s (2,358 frames @ 60fps) · 126.3 BPM A-minor Director's Cut!
Uses user's recorded 40s Suno V6 Track A (126.3 BPM, A minor, 5-section electronic)
trimmed cleanly at T_START = 1.596s, layered with razor-clean A-minor crystalline prism
chimes, mechanical git-push typing, Edge PoP pings, 40ms rollback click, and prism swells.
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 39.30
N = int(round(SR * DUR))
SRC_PATH = "./user_rec_48k.wav"
OUT_MIX = "./style18_vercel_master.wav"
OUT_BGM = "./style18_vercel_bgm_only.wav"

T_START = 1.596  # Exact first transient onset in 40s recording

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

def make_prism_shimmer(dur=1.40, base_f=440.0):
    # Shimmering glass-prism A-minor9 harmonic chord (A4, C5, E5, G5, B5)
    n = int(dur * SR)
    t = np.arange(n) / SR
    freqs = [base_f, base_f * 1.1892, base_f * 1.4983, base_f * 1.7818, base_f * 2.2449]
    sig = np.zeros(n)
    for i, f in enumerate(freqs):
        sig += (0.28 / (1.0 + i * 0.25)) * np.sin(2 * np.pi * f * t)
    env = np.minimum(1.0, t / 0.14) * np.exp(-t / (dur * 0.42))
    return sig * env * 0.34

def make_glass_ping(freq=880.0, dur=0.28):
    n = int(dur * SR)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.085) + 0.25 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t / 0.035)
    return sig * np.minimum(1.0, t / 0.002) * 0.30

def make_key_click(rng, pitch=1.0):
    n = int(0.030 * SR)
    t = np.arange(n) / SR
    thock = np.sin(2 * np.pi * (220.0 * pitch) * t) * np.exp(-t / 0.006)
    click = lp_filter(rng.normal(0, 1.0, n), 3600.0 * pitch) * np.exp(-t / 0.0025)
    return (thock * 0.52 + click * 0.48) * 0.36

def make_sub_hit(freq=55.0, dur=0.38):
    # Clean A1 sub drop accent on 11.0s, 19.0s, 30.0s drops!
    n = int(dur * SR)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * (freq * (1.0 + 0.75 * np.exp(-t * 26.0))) * t) * np.exp(-t / 0.13)
    return sig * np.minimum(1.0, t / 0.003) * 0.42

def main():
    rng = np.random.default_rng(1826)
    raw = load_wav_stereo(SRC_PATH)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    # Normalize cleanly over main body (0 - 36s) preserving natural shimmering decay!
    cur_rms = math.sqrt(float(np.mean(bgm[:int(36.0 * SR)] ** 2)))
    target_rms = 10.0 ** (-16.0 / 20.0)
    bgm *= (target_rms / max(cur_rms, 1e-9))

    t = np.arange(N) / SR
    env = np.clip(t / 0.020, 0.0, 1.0) * np.clip((DUR - t) / 0.55, 0.0, 1.0)
    bgm *= env[:, None]

    save_wav_stereo(OUT_BGM, bgm)

    foley = np.zeros((N, 2), dtype=np.float64)

    # Shot 1 (0.00 - 3.50s): Laser hits prism -> optical rainbow refraction shimmer!
    add_stereo(foley, 0.85, make_prism_shimmer(1.80, 440.0), gain=0.36, pan=0.0)

    # Shot 3 (4.90 - 7.90s): v0 black pill wheel scroll clicks
    for k, ts in enumerate([5.45, 6.25, 7.05]):
        add_stereo(foley, ts, make_key_click(rng, 0.95 + k * 0.08), gain=0.28, pan=0.0)
    add_stereo(foley, 7.55, make_glass_ping(880.0, 0.25), gain=0.26, pan=0.0)

    # Shot 4 (7.90 - 11.00s): git push origin main keystrokes -> 11.00s FIRST DROP!
    for k in range(14):
        add_stereo(foley, 8.15 + k * 0.09, make_key_click(rng, 0.94 + (k % 4) * 0.04), gain=0.22, pan=-0.1 + k * 0.015)
    add_stereo(foley, 11.00, make_sub_hit(55.0, 0.40), gain=0.42, pan=0.0)

    # Shot 5 (11.00 - 13.40s): 4 Parallel Build DAG stages lighting up (A minor pentatonic!)
    for k, (ts, f) in enumerate([(11.20, 440.0), (11.75, 523.25), (12.30, 659.25), (12.85, 880.0)]):
        add_stereo(foley, ts, make_glass_ping(f, 0.26), gain=0.24, pan=(-0.35 + k * 0.23))

    # Shot 6 (13.40s): Cobalt pixel contrast cut tick
    add_stereo(foley, 13.40, make_key_click(rng, 1.25), gain=0.32, pan=0.0)

    # Shot 9 (19.00 - 23.00s): 19.00s GLOBAL EDGE DROP + 118 PoP node pings!
    add_stereo(foley, 19.00, make_sub_hit(55.0, 0.42), gain=0.44, pan=0.0)
    pop_notes = [523.25, 659.25, 783.99, 880.0, 1046.50, 1318.51]
    for k in range(6):
        add_stereo(foley, 19.35 + k * 0.475, make_glass_ping(pop_notes[k], 0.24), gain=0.22, pan=(-0.45 + k * 0.18))

    # Shot 11 (24.30 - 27.00s): 40ms Atomic Rollback click at 25.65s!
    add_stereo(foley, 25.65, make_key_click(rng, 1.10), gain=0.40, pan=0.20)
    add_stereo(foley, 25.72, make_glass_ping(1046.50, 0.45), gain=0.28, pan=0.20)

    # Shot 13 (29.80 - 34.40s): 30.00s FULL-SPECTRUM OPTICAL PRISM CLIMAX!
    add_stereo(foley, 30.00, make_sub_hit(55.0, 0.46), gain=0.46, pan=0.0)
    add_stereo(foley, 30.05, make_prism_shimmer(2.10, 440.0), gain=0.40, pan=0.0)

    # Shot 14 (34.40 - 39.30s): Crystalline Finale Lockup whisper
    add_stereo(foley, 34.45, make_glass_ping(880.0, 0.90), gain=0.22, pan=0.0)

    master = np.tanh((bgm + foley) * 1.03) / 1.03
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
