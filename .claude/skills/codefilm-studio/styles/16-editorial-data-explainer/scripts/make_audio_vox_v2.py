#!/usr/bin/env python3
"""
Style 5 v2: Vox / NYT Visual Journalism Editorial Data Explainer — Audio Master
Uses user's uploaded Suno Track A recording (112.5 BPM, D major, 25.60s)
aligned cleanly to t_rec = 0.840s, duration = 25.00s, normalized to -15.5 dBFS,
plus authentic dry tactile paper-desk foley (felt-tip highlighter swipes,
editorial card paper slides, pencil annotation scratch, paper cutout slaps).
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 25.0
N = int(SR * DUR)
SRC_PATH = "./user_track_raw.wav"
OUT_MIX = "./vox_v2_master.wav"
OUT_BGM = "./vox_v2_bgm_only.wav"

T_REC_START = 0.840  # Verified against Suno audio-analysis Bars 5/7/9 within +-4ms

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

def make_marker_swipe(rng, dur_s=0.38):
    # Dry felt-tip highlighter swipe across textured newsprint paper
    n = int(dur_s * SR)
    t = np.arange(n) / SR
    noise = rng.normal(0, 1.0, n)
    # Bandpass around 1.2kHz - 4.2kHz for realistic felt-on-paper friction
    bp = biquad_lp(noise, 4200.0) - biquad_lp(noise, 1100.0)
    env = np.sin(np.pi * (t / dur_s)) ** 0.85
    # Slight paper grain modulation
    mod = 0.82 + 0.18 * np.sin(2 * np.pi * 38.0 * t)
    return bp * env * mod * 0.34

def make_paper_slide(rng, dur_s=0.22):
    # Crisp cardstock slide across studio table
    n = int(dur_s * SR)
    t = np.arange(n) / SR
    noise = rng.normal(0, 1.0, n)
    bp = biquad_lp(noise, 2900.0) - biquad_lp(noise, 420.0)
    env = (t / dur_s) ** 0.5 * np.exp(-t / (dur_s * 0.38))
    return bp * env * 0.45

def make_paper_slap(rng, pitch=1.0):
    # Tactile cardstock cutout landing flat on newsprint desk (45ms)
    n = int(0.055 * SR)
    t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * 165 * pitch * t) * np.exp(-t / 0.008) * 0.55
    crisp = (biquad_lp(rng.normal(0, 1.0, n), 4600.0) - biquad_lp(rng.normal(0, 1.0, n), 900.0)) * np.exp(-t / 0.006) * 0.45
    return thump + crisp

def main():
    rng = np.random.default_rng(112)
    raw = load_wav_stereo(SRC_PATH)
    i0 = int(round(T_REC_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    # Normalize cleanly to -15.5 dBFS RMS
    cur_rms = math.sqrt(float(np.mean(bgm[:int(23.5*SR)] ** 2)))
    target_rms = 10.0 ** (-15.5 / 20.0)
    bgm *= (target_rms / max(cur_rms, 1e-9))

    t = np.arange(N) / SR
    env = np.clip(t / 0.02, 0.0, 1.0) * np.clip((DUR - t) / 0.85, 0.0, 1.0)
    bgm *= env[:, None]

    save_wav_stereo(OUT_BGM, bgm)

    foley = np.zeros((N, 2), dtype=np.float64)
    # Act 1: Two felt-tip yellow highlighter swipes + masthead paper slap
    add_stereo(foley, 0.682, make_marker_swipe(rng, 0.42), gain=0.42, pan=-0.18)
    add_stereo(foley, 2.283, make_marker_swipe(rng, 0.42), gain=0.42, pan=0.18)
    add_stereo(foley, 3.351, make_paper_slap(rng, 0.95), gain=0.35, pan=0.0)

    # Act 2: Slide onto dark editorial desk + hand-drawn pink circle marker
    add_stereo(foley, 4.419, make_paper_slide(rng, 0.24), gain=0.38, pan=-0.10)
    add_stereo(foley, 6.556, make_marker_swipe(rng, 0.34), gain=0.36, pan=0.15)

    # Act 3: Split into LINEAR vs LOG side-by-side boards + punch-in annotation
    add_stereo(foley, 8.689, make_paper_slide(rng, 0.26), gain=0.40, pan=0.0)
    add_stereo(foley, 12.949, make_marker_swipe(rng, 0.32), gain=0.32, pan=0.12)

    # Act 4: Archival paper desk return + 3 tactile cutout block slaps (2018 / 2022 / 2026) + stat banner
    add_stereo(foley, 15.079, make_paper_slap(rng, 1.15), gain=0.34, pan=-0.32)
    add_stereo(foley, 16.145, make_paper_slap(rng, 1.00), gain=0.38, pan=0.0)
    add_stereo(foley, 17.211, make_paper_slap(rng, 0.82), gain=0.44, pan=0.28)
    add_stereo(foley, 19.343, make_marker_swipe(rng, 0.36), gain=0.36, pan=0.0)

    # Act 5: Editorial sign-off paper slide
    add_stereo(foley, 21.477, make_paper_slide(rng, 0.24), gain=0.35, pan=0.0)

    master = np.tanh((bgm + foley) * 1.04) / 1.04
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
