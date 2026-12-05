#!/usr/bin/env python3
"""
Style 12 v2: Cinematic 3D Topographic Rescue Drama ("THE LONG WAY HOME.")
Uses lossless Suno Pro V6 Track B (120.0 BPM, D minor, 23.96s) trimmed cleanly to
Bar 1 Beat 1 (T_START = 0.123s, duration = 23.00s -> Section B cello surge = 8.000s!),
plus restrained D-minor narrative drama foley: SOS distress pulse, blizzard swell,
Plan A BLOCKED warning double-thud at 6.50s, Plan B canyon lock at 8.00s,
hoist lock at 14.00s, and warm emerald rescue relief chord at 17.50s!
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 23.0
N = int(SR * DUR)
SRC_PATH = "./suno_track_b_48k.wav"
OUT_MIX = "./style12_terrain_master.wav"
OUT_BGM = "./style12_terrain_bgm_only.wav"

T_START = 0.123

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

def make_lidar_ping(freq=587.33, dur=0.55):
    n = int(dur * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * freq * t) + 0.22 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t / 0.09))
    env = np.minimum(1.0, t / 0.004) * np.exp(-t / 0.14)
    return sig * env * 0.35

def make_sos_pulse(freq=880.0):
    n = int(0.22 * SR)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * freq * t) + 0.15 * np.sin(2 * np.pi * freq * 1.5 * t)
    env = np.minimum(1.0, t / 0.004) * np.exp(-t / 0.060)
    return sig * env * 0.28

def make_blocked_alert():
    # Crisp cinema double-pulse alert when PLAN A is blocked by the blizzard (F4 + C4 muted saw/sine)
    n = int(0.32 * SR)
    t = np.arange(n) / SR
    p1 = np.exp(-((t - 0.04) / 0.025) ** 2)
    p2 = np.exp(-((t - 0.16) / 0.032) ** 2)
    env = p1 + p2 * 0.9
    sig = (np.sin(2 * np.pi * 349.23 * t) * 0.7 + np.sin(2 * np.pi * 174.61 * t) * 0.5 + np.sin(2 * np.pi * 523.25 * t) * 0.25)
    return sig * env * 0.42

def make_relief_chord():
    # Warm resonant D-major / A-fifth relief bloom at 17.50s (2 / 2 RESCUED!)
    n = int(1.20 * SR)
    t = np.arange(n) / SR
    notes = [587.33, 880.00, 1174.66]  # D5, A5, D6 pure open fifth resolution!
    sig = sum(np.sin(2 * np.pi * f * t) * (1.0 / (i + 1.0)) for i, f in enumerate(notes))
    env = np.minimum(1.0, t / 0.012) * np.exp(-t / 0.36)
    return sig * env * 0.32

def make_hud_tick(freq=1174.66):
    n = int(0.030 * SR)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.006)
    return sig * np.minimum(1.0, t / 0.001) * 0.35

def make_wind_swell(rng, dur=1.20):
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = rng.normal(0, 1.0, n)
    bp = biquad_lp(noise, 1150.0) - biquad_lp(noise, 160.0)
    env = np.sin(np.pi * t / dur) ** 1.3
    return bp * env * 0.32

def main():
    rng = np.random.default_rng(4540)
    raw = load_wav_stereo(SRC_PATH)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    cur_rms = math.sqrt(float(np.mean(bgm[:int(22.0 * SR)] ** 2)))
    target_rms = 10.0 ** (-15.8 / 20.0)
    bgm *= (target_rms / max(cur_rms, 1e-9))

    t = np.arange(N) / SR
    env = np.clip(t / 0.018, 0.0, 1.0) * np.clip((DUR - t) / 0.85, 0.0, 1.0)
    bgm *= env[:, None]

    save_wav_stereo(OUT_BGM, bgm)

    foley = np.zeros((N, 2), dtype=np.float64)

    # Act 1 (0.00 - 4.00s): Crisis SOS pulses on the dark ridge
    add_stereo(foley, 0.02, make_lidar_ping(587.33, 0.55), gain=0.32, pan=0.0)
    for ts in [0.50, 1.50, 2.50, 3.50]:
        add_stereo(foley, ts, make_sos_pulse(880.0), gain=0.22, pan=0.12)

    # Act 2 (4.00 - 8.00s): Plan A launches -> Blizzard swells (5.3s) -> PLAN A BLOCKED alert (6.50s)!
    add_stereo(foley, 4.00, make_hud_tick(1174.66), gain=0.30, pan=-0.2)
    add_stereo(foley, 5.20, make_wind_swell(rng, 1.50), gain=0.40, pan=-0.25)
    add_stereo(foley, 6.50, make_blocked_alert(), gain=0.45, pan=-0.10)

    # Act 3 (8.00 - 14.00s, Exact Section B Cello Surge!): HARD CUT to PLAN B East Canyon!
    add_stereo(foley, 7.94, make_wind_swell(rng, 0.42), gain=0.32, pan=0.0)
    add_stereo(foley, 8.00, make_hud_tick(1174.66), gain=0.34, pan=0.0)
    add_stereo(foley, 8.04, make_lidar_ping(880.0, 0.40), gain=0.26, pan=0.15)
    for ts, f, pn in [(10.00, 698.46, 0.0), (12.00, 880.00, 0.20)]:
        add_stereo(foley, ts, make_hud_tick(f), gain=0.26, pan=pn)

    # Act 4 (14.00 - 19.50s): HARD CUT to Summit Hoist -> Tense ticks -> 17.50s RESCUED RELIEF CHORD!
    add_stereo(foley, 14.00, make_hud_tick(1174.66), gain=0.32, pan=0.0)
    add_stereo(foley, 15.50, make_hud_tick(1396.91), gain=0.22, pan=0.0)
    add_stereo(foley, 16.50, make_hud_tick(1396.91), gain=0.26, pan=0.0)
    add_stereo(foley, 17.50, make_relief_chord(), gain=0.46, pan=0.0)

    # Act 5 (19.50 - 23.00s): Quiet Epilogue settle
    add_stereo(foley, 19.50, make_wind_swell(rng, 0.55), gain=0.20, pan=0.0)

    master = np.tanh((bgm + foley) * 1.04) / 1.04
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
