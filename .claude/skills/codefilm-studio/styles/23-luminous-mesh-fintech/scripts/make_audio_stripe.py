#!/usr/bin/env python3
"""
Style 13: Stripe / Apple Card Luminous Mesh & 3D Titanium Card Film ("MERIDIAN.")
Uses user's recorded Suno V6 Track A (F major, 120.8 BPM, ActiveSpan = 23.77s) trimmed cleanly
at T_START = 1.352s (exact Bar 1 Beat 1 -> Bar 2 groove = 1.99s, Bar 3 = 3.98s, Bar 5 = 7.96s,
Bar 8 = 13.92s, Bar 10 = 17.89s, Section B resolve = 19.56s!), plus crisp F-major fintech foley
(titanium tap, Apple-Pay-style confirmation chime F5->C6, airy silk whoosh, currency settlement ticks).
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 23.0
N = int(SR * DUR)
SRC_PATH = "./user_rec_48k.wav"
OUT_MIX = "./style13_stripe_master.wav"
OUT_BGM = "./style13_stripe_bgm_only.wav"

T_START = 1.352  # Exact Bar 1 Beat 1 onset in recording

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

def make_pay_chime():
    # Iconic glossy 2-note F-major NFC payment confirmation chime (F5 -> C6)
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    n1 = (np.sin(2 * np.pi * 698.46 * t) + 0.25 * np.sin(2 * np.pi * 1396.91 * t)) * np.minimum(1.0, t / 0.003) * np.exp(-t / 0.085)
    t2 = np.maximum(0.0, t - 0.095)
    m2 = (t >= 0.095).astype(np.float64)
    n2 = (np.sin(2 * np.pi * 1046.50 * t2) + 0.25 * np.sin(2 * np.pi * 2093.00 * t2)) * np.minimum(1.0, t2 / 0.003) * np.exp(-t2 / 0.14) * m2
    return (n1 * 0.42 + n2 * 0.50)

def make_titanium_tap():
    # Crisp luxury anodized metal card tap
    n = int(0.06 * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * 2180.0 * t) * 0.4 + np.sin(2 * np.pi * 698.46 * t) * 0.5) * np.exp(-t / 0.011)
    return sig * np.minimum(1.0, t / 0.0015) * 0.42

def make_silk_whoosh(rng, dur=0.45):
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = rng.normal(0, 1.0, n)
    bp = biquad_lp(noise, 3400.0) - biquad_lp(noise, 450.0)
    env = np.sin(np.pi * t / dur) ** 1.35
    return bp * env * 0.28

def make_arc_spark(freq=1046.50):
    n = int(0.14 * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * freq * t) + 0.2 * np.sin(2 * np.pi * freq * 2.0 * t)) * np.exp(-t / 0.036)
    return sig * np.minimum(1.0, t / 0.003) * 0.26

def main():
    rng = np.random.default_rng(635)
    raw = load_wav_stereo(SRC_PATH)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    # Normalize cleanly to -15.6 dBFS RMS
    cur_rms = math.sqrt(float(np.mean(bgm[:int(20.0 * SR)] ** 2)))
    target_rms = 10.0 ** (-15.6 / 20.0)
    bgm *= (target_rms / max(cur_rms, 1e-9))

    t = np.arange(N) / SR
    env = np.clip(t / 0.018, 0.0, 1.0) * np.clip((DUR - t) / 0.90, 0.0, 1.0)
    bgm *= env[:, None]

    save_wav_stereo(OUT_BGM, bgm)

    foley = np.zeros((N, 2), dtype=np.float64)

    # 1.99s (Bar 2.1): Titanium card settles / sheen sweep
    add_stereo(foley, 1.99, make_titanium_tap(), gain=0.28, pan=0.0)
    # 3.98s (Bar 3.1): Act 2 NFC Tap!
    add_stereo(foley, 3.98, make_titanium_tap(), gain=0.38, pan=0.0)
    # 5.47s: Iconic Apple-Pay-style F5->C6 APPROVED chime!
    add_stereo(foley, 5.47, make_pay_chime(), gain=0.45, pan=0.0)

    # 7.96s (Bar 5.1): Silk whoosh into Stripe Midnight 3D Globe!
    add_stereo(foley, 7.86, make_silk_whoosh(rng, 0.48), gain=0.38, pan=0.0)
    # Global settlement arcs landing across cities (F major pentatonic: F5, G5, A5, C6)
    for ts, f, pn in [(8.96, 698.46, -0.35), (9.95, 783.99, -0.10), (10.95, 880.00, 0.18), (11.95, 1046.50, 0.38)]:
        add_stereo(foley, ts, make_arc_spark(f), gain=0.24, pan=pn)

    # 13.92s (Bar 8.1): Silk whoosh into Act 4 Global Scale Modules
    add_stereo(foley, 13.84, make_silk_whoosh(rng, 0.42), gain=0.34, pan=0.0)
    for ts, f, pn in [(14.42, 698.46, -0.35), (15.42, 880.00, 0.0), (16.41, 1046.50, 0.35)]:
        add_stereo(foley, ts, make_arc_spark(f), gain=0.22, pan=pn)

    # 17.89s (Bar 10.1): Sweep back into pure white + luminous silk MERIDIAN. closing lockup!
    add_stereo(foley, 17.80, make_silk_whoosh(rng, 0.50), gain=0.36, pan=0.0)
    add_stereo(foley, 18.89, make_pay_chime(), gain=0.30, pan=0.15)

    master = np.tanh((bgm + foley) * 1.04) / 1.04
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
