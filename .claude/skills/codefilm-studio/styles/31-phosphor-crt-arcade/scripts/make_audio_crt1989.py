#!/usr/bin/env python3
"""
Style 10: 1989 Curved CRT Phosphor Terminal — Audio Master
Mixes Suno Pro V6 Track A (118.0 BPM, Bb major) trimmed to exact pickup/downbeat
with key-matched (Bb major) 1989 CRT hardware foley:
- Mechanical rocker power switch clunk + HV static ignition (0.00s)
- PC-98 / NEC BIOS boot chirp tuned to Bb5 (0.512s = Bar 1 Beat 1)
- Buckling-spring keyboard clicks & floppy stepper seeks during CLI typing
- Authentic Sony Trinitron CRT Degauss coil thump + 60Hz decay (8.659s = Bar 5 Beat 1)
- Relay snaps on kinetic manifesto cards (12.728s..15.778s)
- Bb major fifth chime on TERMINAL 89 lockup (16.793s = Bar 9 Beat 1)
- Physical CRT power-off switch clunk + HV discharge collapse (19.250s)
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 20.0
N = int(SR * DUR)
SRC_PATH = "./suno_track_a_raw.wav"
OUT_MIX = "./crt1989_master_suno_foley.wav"
OUT_BGM = "./crt1989_suno_only.wav"

# Exact pickup start: Bar 0 Beat 4 = 0.65315s -> Bar 1 Beat 1 lands at t_vid = 0.51189s
T_SRC_START = 0.65315

def load_wav_stereo(path):
    with wave.open(path, "rb") as w:
        assert w.getframerate() == SR, f"Expected {SR}, got {w.getframerate()}"
        assert w.getnchannels() == 2
        raw = w.readframes(w.getnframes())
    data = np.frombuffer(raw, dtype=np.int16).reshape(-1, 2).astype(np.float64) / 32768.0
    return data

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

def biquad_lp(x, fc):
    # Simple one-pole cascade lowpass for warm analog filtering
    alpha = math.exp(-2.0 * math.pi * fc / SR)
    y = np.zeros_like(x)
    prev = 0.0
    for i in range(len(x)):
        prev = (1.0 - alpha) * x[i] + alpha * prev
        y[i] = prev
    return y

def make_rocker_switch(rng):
    # Two-stage plastic+spring mechanical rocker switch clunk (45ms)
    n = int(0.055 * SR)
    t = np.arange(n) / SR
    click1 = np.exp(-t / 0.003) * (np.sin(2 * np.pi * 185 * t) * 0.7 + rng.normal(0, 0.5, n))
    t2 = np.maximum(0.0, t - 0.011)
    m2 = (t >= 0.011).astype(np.float64)
    click2 = m2 * np.exp(-t2 / 0.0045) * (np.sin(2 * np.pi * 115 * t2) * 0.9 + np.sin(2 * np.pi * 920 * t2) * 0.35 + rng.normal(0, 0.45, n))
    sig = click1 + click2
    return biquad_lp(sig, 4200.0)

def make_crt_power_on(rng):
    # Static HV glass crackle + subtle rising CRT cathode warm whine (0.48s)
    n = int(0.50 * SR)
    t = np.arange(n) / SR
    # Fine glass static bursts
    noise = rng.normal(0, 1.0, n)
    env_static = np.exp(-t / 0.14) * (1.0 - np.exp(-t / 0.006))
    # High-pass static sparkle
    static = (noise - biquad_lp(noise, 2600.0)) * env_static * 0.28
    # Warm 120Hz transformer surge
    hum = np.sin(2 * np.pi * 116.54 * t) * np.exp(-t / 0.22) * 0.22  # Bb2 tuned!
    # Gentle soft high-freq glass shimmer (6.8kHz -> 9.2kHz, non-harsh)
    freq_sweep = 5800.0 + 3400.0 * (1.0 - np.exp(-t / 0.12))
    phase = 2.0 * np.pi * np.cumsum(freq_sweep) / SR
    whine = np.sin(phase) * np.exp(-t / 0.16) * (1.0 - np.exp(-t / 0.02)) * 0.045
    return static + hum + whine

def make_bios_beep(freq=932.33, dur=0.085):
    # Classic NEC PC-98 / IBM warm filtered square-wave BIOS beep (Bb5 = 932.33 Hz)
    n = int(dur * SR)
    t = np.arange(n) / SR
    # Band-limited odd harmonics (warm analog speaker)
    sig = (np.sin(2 * np.pi * freq * t)
           + 0.30 * np.sin(2 * np.pi * 3 * freq * t)
           + 0.12 * np.sin(2 * np.pi * 5 * freq * t))
    env = np.minimum(1.0, t / 0.004) * np.minimum(1.0, (dur - t) / 0.008)
    return sig * env * 0.42

def make_key_click(rng, pitch_var=1.0):
    # IBM Model M buckling-spring key click (18ms)
    n = int(0.022 * SR)
    t = np.arange(n) / SR
    spring = np.sin(2 * np.pi * 2450 * pitch_var * t) * np.exp(-t / 0.0022) * 0.45
    thock = np.sin(2 * np.pi * 340 * pitch_var * t) * np.exp(-t / 0.0038) * 0.65
    snap = rng.normal(0, 0.35, n) * np.exp(-t / 0.0014)
    return biquad_lp(spring + thock + snap, 5200.0)

def make_floppy_seek(rng):
    # Retro 5.25" floppy stepper purr (4 quick pulses over 0.24s)
    n = int(0.28 * SR)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for k, dt in enumerate([0.0, 0.055, 0.11, 0.165]):
        tk = np.maximum(0.0, t - dt)
        mk = (t >= dt).astype(np.float64)
        f = 116.54 if k % 2 == 0 else 146.83  # Bb2 / D3
        sig += mk * np.exp(-tk / 0.018) * (np.sin(2 * np.pi * f * tk) + 0.5 * np.sin(2 * np.pi * 2 * f * tk) + rng.normal(0, 0.12, n))
    return biquad_lp(sig, 1800.0) * 0.35

def make_degauss():
    # Authentic Sony Trinitron CRT Degauss coil: deep electromagnetic thump + 58.27Hz (Bb1) ringing decay
    n = int(0.85 * SR)
    t = np.arange(n) / SR
    # Initial magnetic coil punch
    punch = np.sin(2 * np.pi * (95.0 * np.exp(-t / 0.04) + 58.27) * t) * np.exp(-t / 0.09) * 0.9
    # Ringing electromagnetic buzz (Bb1=58.27Hz + Bb2=116.54Hz + F3=174.61Hz)
    ring = (0.55 * np.sin(2 * np.pi * 58.27 * t)
            + 0.35 * np.sin(2 * np.pi * 116.54 * t)
            + 0.18 * np.sin(2 * np.pi * 174.61 * t)
            + 0.08 * np.sin(2 * np.pi * 349.23 * t))
    # Subtle 12Hz flutter modulation like AC coil saturation
    mod = 1.0 + 0.25 * np.sin(2 * np.pi * 14.0 * t) * np.exp(-t / 0.25)
    env = (1.0 - np.exp(-t / 0.005)) * np.exp(-t / 0.26)
    return (punch + ring * mod * env) * 0.65

def make_relay_snap(rng):
    # Crisp hardware relay tick for kinetic card transitions
    n = int(0.03 * SR)
    t = np.arange(n) / SR
    s = (np.sin(2 * np.pi * 1380 * t) * 0.4 + np.sin(2 * np.pi * 260 * t) * 0.7 + rng.normal(0, 0.4, n)) * np.exp(-t / 0.0025)
    return biquad_lp(s, 4800.0)

def make_lockup_chime():
    # Warm 1989 DX7-like bell fifth chime in Bb major (Bb4=466.16Hz, F5=698.46Hz, Bb5=932.33Hz)
    n = int(0.65 * SR)
    t = np.arange(n) / SR
    f1, f2, f3 = 466.16, 698.46, 932.33
    # FM crystal sparkle
    fm1 = np.sin(2 * np.pi * f1 * t + 0.9 * np.exp(-t / 0.08) * np.sin(2 * np.pi * 2 * f1 * t))
    fm2 = np.sin(2 * np.pi * f2 * t + 0.7 * np.exp(-t / 0.06) * np.sin(2 * np.pi * 2 * f2 * t))
    fm3 = np.sin(2 * np.pi * f3 * t) * np.exp(-t / 0.16)
    env = (1.0 - np.exp(-t / 0.004)) * np.exp(-t / 0.24)
    return (0.45 * fm1 + 0.35 * fm2 + 0.20 * fm3) * env * 0.38

def make_crt_power_off(rng):
    # CRT power-off collapse: downward HV sweep zap + glass static tail (0.55s)
    n = int(0.55 * SR)
    t = np.arange(n) / SR
    # Classic descending cathode collapse chirp (4200Hz -> 90Hz in 180ms)
    freq = 90.0 + 4100.0 * np.exp(-t / 0.045)
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    zap = np.sin(phase) * np.exp(-t / 0.085) * (1.0 - np.exp(-t / 0.002)) * 0.36
    # Low chassis thump
    thump = np.sin(2 * np.pi * 72.0 * t) * np.exp(-t / 0.05) * 0.55
    # Static discharge crackle
    noise = rng.normal(0, 1.0, n)
    crackle = (noise - biquad_lp(noise, 3200.0)) * np.exp(-t / 0.11) * 0.22
    return zap + thump + crackle

def main():
    rng = np.random.default_rng(1989)
    raw = load_wav_stereo(SRC_PATH)
    i_start = int(round(T_SRC_START * SR))
    bgm = raw[i_start:i_start + N].copy()

    # Measure RMS and normalize Suno BGM cleanly to ~ -15.5 dBFS RMS
    cur_rms = math.sqrt(float(np.mean(bgm ** 2)))
    target_rms = 10.0 ** (-15.5 / 20.0)
    bgm *= (target_rms / max(cur_rms, 1e-9))

    # Pure BGM version with smooth intro/outro fades
    bgm_only = bgm.copy()
    t = np.arange(N) / SR
    fade_in_only = np.clip(t / 0.18, 0.0, 1.0)
    fade_out_only = np.clip((DUR - t) / 0.60, 0.0, 1.0)
    bgm_only *= (fade_in_only * fade_out_only)[:, None]
    save_wav_stereo(OUT_BGM, bgm_only)

    # Master mix: Suno BGM with CRT power-on open & power-off tape-stop cut at 19.25s
    mix = bgm.copy()
    # Gentle volume swell during 0.00-0.512s CRT warm-up, full level at Bar 1 Beat 1 (0.512s)
    env_bgm = np.ones(N, dtype=np.float64)
    warm_n = int(0.48 * SR)
    env_bgm[:warm_n] = 0.25 + 0.75 * (np.linspace(0.0, 1.0, warm_n) ** 1.4)

    # At 19.250s, simulate CRT monitor power switch cut (brief 95ms power-down pitch drop + silence)
    cut_i = int(19.250 * SR)
    drop_n = int(0.11 * SR)
    # Resample 110ms with decelerating tape/capacitor playback speed
    speed = np.linspace(1.0, 0.22, drop_n)
    src_idx = cut_i + np.cumsum(speed)
    src_idx = np.clip(src_idx, 0, N - 2)
    i_lo = src_idx.astype(np.int64)
    frac = (src_idx - i_lo)[:, None]
    dropped = bgm[i_lo] * (1.0 - frac) + bgm[i_lo + 1] * frac
    drop_env = np.linspace(1.0, 0.0, drop_n) ** 1.3
    mix[cut_i:cut_i + drop_n] = dropped * drop_env[:, None]
    env_bgm[cut_i + drop_n:] = 0.0
    mix *= env_bgm[:, None]

    # Build foley layer
    foley = np.zeros((N, 2), dtype=np.float64)

    # 1. Power-on rocker switch + HV tube ignition
    add_stereo(foley, 0.015, make_rocker_switch(rng), gain=0.45, pan=-0.15)
    add_stereo(foley, 0.030, make_crt_power_on(rng), gain=0.42, pan=0.0)

    # 2. Bar 1 Beat 1 (0.512s): PC-98 BIOS beep in Bb5
    add_stereo(foley, 0.512, make_bios_beep(932.33, 0.085), gain=0.22, pan=0.0)
    # Bar 2 Beat 1 (2.554s): Short memory-ok double tick
    add_stereo(foley, 2.554, make_bios_beep(698.46, 0.045), gain=0.14, pan=0.08)

    # 3. Act 2 CLI typing (4.590s -> 8.2s) + floppy seek
    add_stereo(foley, 4.590, make_floppy_seek(rng), gain=0.28, pan=0.22)
    # Crisp rhythmic mechanical typing bursts aligned to command input
    type_times = [
        4.72, 4.80, 4.87, 4.95, 5.03, 5.10, 5.19, 5.26, 5.34, 5.42, 5.51, 5.58,
        5.82, 5.90, 5.98, 6.06, 6.13, 6.22, 6.30, 6.38,
        6.72, 6.80, 6.89, 6.96, 7.05, 7.13, 7.21
    ]
    for idx, tt in enumerate(type_times):
        pv = 0.94 + 0.14 * ((idx * 7) % 5) / 4.0
        pan = -0.18 + 0.36 * ((idx * 3) % 7) / 6.0
        add_stereo(foley, tt, make_key_click(rng, pv), gain=0.19, pan=pan)

    # 4. Bar 5 Beat 1 (8.659s, Section B!): Sony Trinitron DEGAUSS coil thump!
    add_stereo(foley, 8.659, make_degauss(), gain=0.52, pan=0.0)
    # Bar 6 Beat 1 (10.693s): Radar HUD mode click
    add_stereo(foley, 10.693, make_relay_snap(rng), gain=0.25, pan=-0.12)

    # 5. Act 4 Kinetic Manifesto Cards (Bars 7-8 exact beats)
    for idx, tt in enumerate([12.728, 13.745, 14.762, 15.778, 16.032, 16.286, 16.540]):
        g = 0.28 if idx < 4 else 0.18
        add_stereo(foley, tt, make_relay_snap(rng), gain=g, pan=(-0.15 if idx % 2 == 0 else 0.15))

    # 6. Bar 9 Beat 1 (16.793s, Section C Chorus Peak!): Warm DX7 Bb major fifth chime
    add_stereo(foley, 16.793, make_lockup_chime(), gain=0.26, pan=0.0)

    # 7. CRT Power-Off switch clunk + HV collapse zap (19.250s)
    add_stereo(foley, 19.245, make_rocker_switch(rng), gain=0.52, pan=0.15)
    add_stereo(foley, 19.255, make_crt_power_off(rng), gain=0.46, pan=0.0)

    # Combine with soft limiter
    master = mix + foley
    # Gentle soft-clip safety above 0.92
    master = np.tanh(master * 1.05) / 1.05
    save_wav_stereo(OUT_MIX, master)

if __name__ == "__main__":
    main()
