#!/usr/bin/env python3
"""
Style 14: EVA / Anno Hideaki High-Contrast Ultra-Bold Mincho Teaser ("零号計画 · PROTOCOL ZERO")
Uses user's recorded Suno V6 Track B (142.1 BPM, E minor, timpani + orchestral, ActiveSpan = 23.43s)
trimmed cleanly at T_START = 1.203s (DUR = 23.50s = 1,410 frames @ 60fps),
with exact hits synced to 19.00s climax peak & 21.40s final slam into dramatic reverb silence,
plus crisp Japanese sci-fi cinema foley (MAGI vote relays, DENIED buzzer, EMERGENCY klaxon,
shutter clicks on title flashes, and hexagonal barrier shatter).
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 23.5
N = int(SR * DUR)
SRC_PATH = "./user_rec_48k.wav"
OUT_MIX = "./style14_eva_master.wav"
OUT_BGM = "./style14_eva_bgm_only.wav"

T_START = 1.203  # Exact first transient onset in recording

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

def make_magi_accept(freq=1318.51):
    # Crisp 90s Japanese tactical supercomputer confirmation relay beep (E6)
    n = int(0.085 * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * freq * 1.5 * t)) * np.exp(-t / 0.024)
    return sig * np.minimum(1.0, t / 0.002) * 0.38

def make_magi_denied():
    # Iconic harsh dual-tone tactical DENIED buzzer (E4 + F4 dissonance)
    n = int(0.38 * SR)
    t = np.arange(n) / SR
    p1 = ((t >= 0.0) & (t < 0.13)).astype(np.float64)
    p2 = ((t >= 0.18) & (t < 0.35)).astype(np.float64)
    env = biquad_lp(p1 + p2, 420.0)
    raw = np.tanh((np.sin(2 * np.pi * 329.63 * t) + np.sin(2 * np.pi * 349.23 * t) + 0.5 * np.sin(2 * np.pi * 164.81 * t)) * 1.6)
    return raw * env * 0.36

def make_klaxon_sweep(dur=0.65):
    # Subtle NERV-style urgent warning siren sweep (440 -> 659 Hz)
    n = int(dur * SR)
    t = np.arange(n) / SR
    freq = 440.0 + 220.0 * (t / dur)
    phase = 2 * np.pi * np.cumsum(freq) / SR
    sig = np.tanh(np.sin(phase) * 1.4) * np.sin(np.pi * t / dur) ** 0.7
    return biquad_lp(sig, 2200.0) * 0.26

def make_title_slam(rng, sub_f=65.41):
    # Crisp theatrical sub-impact + analog mechanical shutter snap
    n = int(0.28 * SR)
    t = np.arange(n) / SR
    sub = np.sin(2 * np.pi * sub_f * t * np.exp(-t * 4.0)) * np.exp(-t / 0.09)
    click = biquad_lp(rng.normal(0, 1.0, n), 3800.0) * np.exp(-t / 0.008)
    return (sub * 0.75 + click * 0.32) * 0.55

def main():
    rng = np.random.default_rng(140)
    raw = load_wav_stereo(SRC_PATH)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    # Normalize cleanly to -15.4 dBFS RMS
    cur_rms = math.sqrt(float(np.mean(bgm[:int(21.4 * SR)] ** 2)))
    target_rms = 10.0 ** (-15.4 / 20.0)
    bgm *= (target_rms / max(cur_rms, 1e-9))

    t = np.arange(N) / SR
    env = np.clip(t / 0.012, 0.0, 1.0) * np.clip((DUR - t) / 0.35, 0.0, 1.0)
    bgm *= env[:, None]

    save_wav_stereo(OUT_BGM, bgm)

    foley = np.zeros((N, 2), dtype=np.float64)

    # Act 1: Crisp title slams on 特報 / 西暦2026 / 緊急事態
    add_stereo(foley, 0.01, make_title_slam(rng, 82.41), gain=0.38, pan=0.0)
    add_stereo(foley, 1.70, make_title_slam(rng, 73.42), gain=0.28, pan=0.0)
    add_stereo(foley, 2.95, make_title_slam(rng, 82.41), gain=0.34, pan=0.0)

    # Act 2 (3.80 - 7.20s): MAGI 3-Core Voting -> LOGIC OK / ETHICS OK / HUMAN DENIED!
    add_stereo(foley, 4.65, make_magi_accept(1318.51), gain=0.38, pan=-0.35)
    add_stereo(foley, 5.50, make_magi_accept(1567.98), gain=0.38, pan=0.35)
    add_stereo(foley, 6.35, make_magi_denied(), gain=0.44, pan=0.0)

    # Act 3 (7.20 - 12.30s): NERV EMERGENCY klaxon + flash title snaps
    add_stereo(foley, 7.20, make_klaxon_sweep(0.65), gain=0.40, pan=0.0)
    add_stereo(foley, 9.75, make_klaxon_sweep(0.55), gain=0.26, pan=0.0)
    for ts in [8.90, 10.60, 11.45]:
        add_stereo(foley, ts, make_title_slam(rng, 92.5), gain=0.26, pan=0.0)

    # Act 4 (12.30 - 19.00s): Hexagonal Barrier Breach + Ultra-Bold Mincho barrage
    add_stereo(foley, 12.30, make_title_slam(rng, 65.41), gain=0.48, pan=0.0)
    for ts in [14.00, 15.70, 17.35]:
        add_stereo(foley, ts, make_title_slam(rng, 82.41), gain=0.32, pan=0.0)

    # Act 5: 19.00s BLINDING WHITE TITLE SLAM & 21.40s FINAL BLACK RELEASE CARD SLAM!
    add_stereo(foley, 19.00, make_title_slam(rng, 55.0), gain=0.52, pan=0.0)
    add_stereo(foley, 21.40, make_title_slam(rng, 49.0), gain=0.58, pan=0.0)

    master = np.tanh((bgm + foley) * 1.04) / 1.04
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
