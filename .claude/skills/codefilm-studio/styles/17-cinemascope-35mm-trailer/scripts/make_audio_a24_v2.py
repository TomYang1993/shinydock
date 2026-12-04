#!/usr/bin/env python3
"""
Style 4 v2: A24 CinemaScope 35mm Teaser — Audio Master
Uses user's uploaded Suno Track A orchestral score (A minor, 28.08s) aligned to
t_rec = 1.725s, duration = 26.00s, preserving dramatic cinema dynamic range
(timpani shock strike at 4.35s, brass crescendo at 8.80-11.0s, silent piano
suspense 12.1-19.8s, resonant epilogue 19.83-26.0s), plus ultra-subtle 35mm
projector booth warmth & film-splice cue at 10.60s.
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 26.0
N = int(SR * DUR)
SRC_PATH = "./user_track_raw.wav"
OUT_MIX = "./a24_v2_master.wav"
OUT_BGM = "./a24_v2_score_only.wav"

T_REC_START = 1.725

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

def make_35mm_projector_bed(rng, dur_s=2.4):
    # Ultra-subtle warm 24fps 35mm cinema booth sprocket flutter
    n = int(dur_s * SR)
    t = np.arange(n) / SR
    noise = biquad_lp(rng.normal(0, 1.0, n), 1400.0)
    flutter = 0.65 + 0.35 * np.sin(2 * np.pi * 24.0 * t)
    env = np.minimum(1.0, t / 0.25) * np.minimum(1.0, (dur_s - t) / 0.85)
    return noise * flutter * env * 0.018

def make_sub_impact(freq=55.0):
    # Subtle A1 (55Hz, A minor root!) cinema hall sub-bass reinforcement under shock cut
    n = int(0.85 * SR)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * (freq + 30.0 * np.exp(-t / 0.035)) * t) * np.exp(-t / 0.26)
    return sig * (1.0 - np.exp(-t / 0.005)) * 0.28

def make_film_splice_pop(rng):
    # Brief 35mm celluloid splice optical thump (at 10.60s film-burn flash)
    n = int(0.08 * SR)
    t = np.arange(n) / SR
    pop = np.sin(2 * np.pi * 110.0 * t) * np.exp(-t / 0.015) * 0.5 + biquad_lp(rng.normal(0, 0.4, n), 2400.0) * np.exp(-t / 0.012)
    return pop * 0.25

def main():
    rng = np.random.default_rng(35)
    raw = load_wav_stereo(SRC_PATH)
    i0 = int(round(T_REC_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    # Gentle prestige theater gain (+5.5 dB -> active RMS ~ -17.5 dB, preserving full orchestral dynamics!)
    bgm *= 10.0 ** (5.2 / 20.0)
    # Soft analog tape knee so loud timpani peaks stay rich & unclipped
    bgm = np.tanh(bgm * 1.15) / 1.15

    t = np.arange(N) / SR
    env = np.clip(t / 0.03, 0.0, 1.0) * np.clip((DUR - t) / 1.60, 0.0, 1.0)
    bgm *= env[:, None]

    save_wav_stereo(OUT_BGM, bgm)

    foley = np.zeros((N, 2), dtype=np.float64)
    # Faint 35mm cinema projector booth ambience on black opening
    add_stereo(foley, 0.00, make_35mm_projector_bed(rng, 2.5), gain=1.0, pan=0.0)
    # Deep A1 (55Hz) theater sub resonance right on Crimson Shock Cut (4.35s) & Brass Swell (8.80s)
    add_stereo(foley, 4.35, make_sub_impact(55.0), gain=0.65, pan=0.0)
    add_stereo(foley, 8.80, make_sub_impact(55.0), gain=0.55, pan=0.0)
    # Subtle 35mm optical splice thump on film-burn flash (10.60s)
    add_stereo(foley, 10.60, make_film_splice_pop(rng), gain=0.70, pan=0.0)

    master = np.tanh((bgm + foley) * 1.05) / 1.05
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
