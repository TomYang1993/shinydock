#!/usr/bin/env python3
"""
Style 2 v2: Teenage Engineering × Dieter Rams Industrial Manual — Audio Master
Uses user's uploaded Suno Track A recording (123.0 BPM, G minor) trimmed cleanly
to Bar 1 Beat 1 (t_rec = 1.360s, duration = 24.000s), normalized to -15.5 dBFS,
plus ultra-dry subtle tactile hardware foley (scissor-switch keycap clicks,
machined aluminum encoder detents, and magnetic exploded-assembly lock clack).
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 24.0
N = int(SR * DUR)
SRC_PATH = "./user_track_raw.wav"
OUT_MIX = "./te_v2_master_with_foley.wav"
OUT_BGM = "./te_v2_bgm_only.wav"

T_REC_START = 1.360  # Verified within +-2ms of Suno Track A Bar 1 Beat 1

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

def make_tactile_key_click(rng, pitch=1.0):
    # Ultra-dry OP-1 / OP-XY low-profile scissor-switch tactile micro-click (14ms)
    n = int(0.016 * SR)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * 420 * pitch * t) * np.exp(-t / 0.0022) * 0.55
    dome = np.sin(2 * np.pi * 2650 * pitch * t) * np.exp(-t / 0.0014) * 0.45
    air = rng.normal(0, 0.25, n) * np.exp(-t / 0.0009)
    return body + dome + air

def make_encoder_detent(rng, pitch=1.0):
    # Delicate milled aluminum rotary detent tick (9ms)
    n = int(0.011 * SR)
    t = np.arange(n) / SR
    tick = np.sin(2 * np.pi * 3400 * pitch * t) * np.exp(-t / 0.0009) * 0.55
    metal = np.sin(2 * np.pi * 1568 * pitch * t) * np.exp(-t / 0.0025) * 0.30  # G6 subtle harmonic
    return tick + metal

def make_magnetic_assemble_clack(rng):
    # Precision CNC 6061 anodized aluminum magnetic snap (when exploded assembly closes)
    n = int(0.095 * SR)
    t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * (145 * np.exp(-t / 0.015) + 98.0) * t) * np.exp(-t / 0.022) * 0.78  # G2=98Hz
    ring = (np.sin(2 * np.pi * 783.99 * t) * 0.28 + np.sin(2 * np.pi * 1567.98 * t) * 0.16) * np.exp(-t / 0.032)
    snap = rng.normal(0, 0.42, n) * np.exp(-t / 0.0018)
    return thump + ring + snap

def main():
    rng = np.random.default_rng(2026)
    raw = load_wav_stereo(SRC_PATH)
    i0 = int(round(T_REC_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    # Measure active RMS (bars 3..10) and normalize cleanly to -15.5 dBFS
    ref_rms = math.sqrt(float(np.mean(bgm[int(4.0*SR):int(19.5*SR)] ** 2)))
    target_rms = 10.0 ** (-15.5 / 20.0)
    bgm *= (target_rms / max(ref_rms, 1e-9))

    # Gentle intro micro-fade (15ms) and smooth natural outro fade (22.6s -> 24.0s)
    t = np.arange(N) / SR
    env = np.clip(t / 0.015, 0.0, 1.0) * np.clip((DUR - t) / 1.40, 0.0, 1.0)
    bgm *= env[:, None]

    save_wav_stereo(OUT_BGM, bgm)

    # Layer subtle, tasteful Scandinavian tactile hardware foley
    foley = np.zeros((N, 2), dtype=np.float64)

    # Act 1 (0.00 - 3.92s): Crisp tactile keycap presses synced to darkroom LED beats
    act1_beats = [0.011, 0.499, 0.988, 1.476, 1.964, 2.452, 2.941, 3.429]
    for i, bt in enumerate(act1_beats):
        pan = -0.35 + 0.70 * (i / 7.0)
        add_stereo(foley, bt, make_tactile_key_click(rng, 0.94 + 0.03 * i), gain=0.22, pan=pan)

    # Act 2 (3.92 - 7.82s): Delicate encoder detent clicks during macro studio showcase
    for i, bt in enumerate([4.405, 4.893, 5.380, 6.356, 6.844, 7.332]):
        add_stereo(foley, bt, make_encoder_detent(rng, 0.95 + 0.06 * (i % 3)), gain=0.14, pan=(-0.2 if i % 2 == 0 else 0.2))

    # Act 3 (9.771s Bar 6 Beat 1): Crisp optical CAD blueprint scanner engage click
    add_stereo(foley, 9.771, make_tactile_key_click(rng, 1.18), gain=0.24, pan=0.0)

    # Act 4 (13.674s Bar 8 Beat 1): Exploded teardown lift micro-click + 17.577s Bar 10 Beat 1 magnetic re-assembly clack!
    add_stereo(foley, 13.674, make_encoder_detent(rng, 0.85), gain=0.22, pan=0.0)
    add_stereo(foley, 17.577, make_magnetic_assemble_clack(rng), gain=0.38, pan=0.0)

    master = np.tanh((bgm + foley) * 1.04) / 1.04
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
