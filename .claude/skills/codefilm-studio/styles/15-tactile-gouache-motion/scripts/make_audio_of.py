#!/usr/bin/env python3
"""
Style 11 v2: Ordinary Folk / Buck Narrative Brand Film ("TIDY. — Turn Chaos into Craft.")
Uses lossless Suno Pro V6 Track A (120.1 BPM, G major, 23.60s) trimmed cleanly
to pickup beat 3 (T_START = 0.036s, duration = 23.00s -> Bar 1 Beat 1 = 1.000s),
plus G-major tuned tactile sticky-note pops, sorting snaps, milestone woodblock hops,
paper-airplane whoosh, and final period landing bounce.
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 23.0
N = int(SR * DUR)
SRC_PATH = "./suno_track_a_raw.wav"
OUT_MIX = "./style11_of_master.wav"
OUT_BGM = "./style11_of_bgm_only.wav"

T_START = 0.036  # Exact pickup beat 3 -> Bar 1 Beat 1 lands at 0.997s (~1.00s)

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

def biquad_lp(x, fc):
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

def make_jelly_pop(f0=392.0, f1=784.0, dur=0.095):
    n = int(dur * SR)
    t = np.arange(n) / SR
    freq = f0 + (f1 - f0) * (1.0 - np.exp(-t / 0.022))
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    env = np.minimum(1.0, t / 0.005) * np.exp(-t / 0.028)
    return np.sin(phase) * env * 0.55

def make_paper_slap(rng, pitch=340.0):
    # Soft tactile cardstock/sticky-note slap
    n = int(0.065 * SR)
    t = np.arange(n) / SR
    noise = rng.normal(0, 1.0, n)
    bp = biquad_lp(noise, 1800.0) - biquad_lp(noise, 240.0)
    thump = np.sin(2.0 * np.pi * pitch * t * np.exp(-t * 14.0)) * np.exp(-t / 0.015)
    env = np.minimum(1.0, t / 0.002) * np.exp(-t / 0.016)
    return (bp * 0.45 + thump * 0.55) * env * 0.55

def make_soft_whoosh(rng, dur=0.26):
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = rng.normal(0, 1.0, n)
    bp = biquad_lp(noise, 2500.0) - biquad_lp(noise, 300.0)
    env = np.sin(np.pi * t / dur) ** 1.25
    return bp * env * 0.36

def make_wood_bounce(freq=587.33):
    n = int(0.065 * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * freq * t) + 0.25 * np.sin(2 * np.pi * freq * 3.98 * t) * np.exp(-t / 0.008)) * np.exp(-t / 0.018)
    return sig * np.minimum(1.0, t / 0.002) * 0.45

def make_chime_tick(freq=783.99):
    # Crisp pleasing checkmark click-chime in G major
    n = int(0.09 * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 1.5 * t)) * np.exp(-t / 0.025)
    return sig * np.minimum(1.0, t / 0.002) * 0.38

def main():
    rng = np.random.default_rng(121)
    raw = load_wav_stereo(SRC_PATH)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    # Normalize cleanly to -15.5 dBFS RMS
    cur_rms = math.sqrt(float(np.mean(bgm[:int(22.0 * SR)] ** 2)))
    target_rms = 10.0 ** (-15.5 / 20.0)
    bgm *= (target_rms / max(cur_rms, 1e-9))

    t = np.arange(N) / SR
    env = np.clip(t / 0.015, 0.0, 1.0) * np.clip((DUR - t) / 0.75, 0.0, 1.0)
    bgm *= env[:, None]

    save_wav_stereo(OUT_BGM, bgm)

    foley = np.zeros((N, 2), dtype=np.float64)

    # Act 1 (1.00 - 4.50s): Sticky notes & notification badges piling up on every beat!
    act1_times = [1.00, 1.50, 2.00, 2.50, 3.00, 3.50, 4.00]
    act1_pans  = [-0.45, 0.42, -0.30, 0.35, -0.50, 0.48, 0.0]
    for idx, (ts, pn) in enumerate(zip(act1_times, act1_pans)):
        add_stereo(foley, ts, make_paper_slap(rng, 290.0 + idx * 24.0), gain=0.34, pan=pn)
        if idx in (1, 3, 5):
            add_stereo(foley, ts + 0.03, make_jelly_pop(493.88, 783.99, 0.07), gain=0.22, pan=pn)

    # 4.95s: Buddy clap-sweep into Act 2A (SORT IT OUT.)
    add_stereo(foley, 4.94, make_soft_whoosh(rng, 0.28), gain=0.40, pan=0.0)
    add_stereo(foley, 5.00, make_jelly_pop(392.0, 783.99, 0.10), gain=0.36, pan=0.0)

    # Act 2A (5.50, 6.00, 6.50s): Magnetic snap into NOTES / TASKS / IDEAS hoops
    for ts, f, pn in [(5.50, 392.00, -0.45), (6.00, 493.88, 0.0), (6.50, 587.33, 0.45)]:
        add_stereo(foley, ts, make_jelly_pop(f, f * 1.5, 0.085), gain=0.28, pan=pn)

    # Act 2B (7.00 - 10.50s): Clean workspace cards bloom + crisp checkmarks snapping!
    add_stereo(foley, 6.96, make_soft_whoosh(rng, 0.25), gain=0.35, pan=0.0)
    for ts, f, pn in [(8.00, 587.33, -0.42), (8.50, 659.25, 0.0), (9.00, 783.99, 0.42), (9.50, 987.77, 0.20)]:
        add_stereo(foley, ts, make_chime_tick(f), gain=0.30, pan=pn)

    # Act 3 (11.00 - 14.00s): 5 ascending milestone steps (DRAFT -> PLAN -> BUILD -> TEST -> READY)
    step_notes = [392.00, 440.00, 493.88, 587.33, 783.99]
    for i, f in enumerate(step_notes):
        ts = 11.00 + i * 0.50
        pn = -0.45 + 0.90 * (i / 4.0)
        add_stereo(foley, ts, make_wood_bounce(f), gain=0.32, pan=pn)
        if i == 4:
            add_stereo(foley, ts + 0.02, make_chime_tick(1174.66), gain=0.34, pan=0.45)

    # 14.40s: Card folds into paper airplane!
    add_stereo(foley, 14.35, make_paper_slap(rng, 420.0), gain=0.30, pan=0.2)

    # 14.94s (Act 4): Paper airplane launches into color-block sky tunnel!
    add_stereo(foley, 14.92, make_soft_whoosh(rng, 0.34), gain=0.44, pan=0.0)
    add_stereo(foley, 15.00, make_jelly_pop(493.88, 987.77, 0.11), gain=0.30, pan=0.0)

    # 18.88s (Act 5): Paper plane swoop into TIDY. lockup
    add_stereo(foley, 18.86, make_soft_whoosh(rng, 0.26), gain=0.34, pan=0.0)
    add_stereo(foley, 19.00, make_jelly_pop(392.0, 587.33, 0.09), gain=0.32, pan=-0.1)
    # 20.50s: Buddy lands squarely as the coral period "." of TIDY.
    add_stereo(foley, 20.50, make_jelly_pop(587.33, 1174.66, 0.12), gain=0.45, pan=0.22)

    master = np.tanh((bgm + foley) * 1.04) / 1.04
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
