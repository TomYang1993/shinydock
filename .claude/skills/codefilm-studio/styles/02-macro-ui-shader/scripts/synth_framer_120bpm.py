#!/usr/bin/env python3
"""
Synthesizes a 36.00-second (18 bars @ 120 BPM = 2,160 frames @ 60fps)
Framer #5-inspired Silicon Valley electronic launch soundtrack + crisp macOS UI clicks,
soft keystrokes, and live shader transformation sweeps.

Exact integer-frame sync at 60fps:
  120 BPM -> 1 beat = 0.500s (30f) | 1/2 beat = 0.250s (15f) | 1 bar = 2.000s (120f)
  Matches Framer #5's exact energy dips at 11s, 20s, 26s and 0.25s 6-shader burst at 26.5-28.0s!
"""
import argparse
import numpy as np
import wave

SR = 48000
DUR = 36.0
N = int(SR * DUR)
BEAT = 0.500
BAR = 2.000

rng = np.random.default_rng(20261201)


def add_stereo(buf, t_sec, sig_l, sig_r=None, gain=1.0, pan=0.0):
    if sig_r is None:
        sig_r = sig_l
    i0 = int(round(t_sec * SR))
    if i0 >= N:
        return
    ln = len(sig_l)
    if i0 < 0:
        sig_l, sig_r, ln, i0 = sig_l[-i0:], sig_r[-i0:], ln + i0, 0
    i1 = min(N, i0 + ln)
    k = i1 - i0
    if k > 0:
        lg = np.cos((pan + 1.0) * np.pi / 4.0) * np.sqrt(2.0)
        rg = np.sin((pan + 1.0) * np.pi / 4.0) * np.sqrt(2.0)
        buf[i0:i1, 0] += sig_l[:k] * gain * lg
        buf[i0:i1, 1] += sig_r[:k] * gain * rg


def lp(x, hz):
    rc = 1.0 / (2.0 * np.pi * hz)
    a = (1.0 / SR) / (rc + 1.0 / SR)
    y = np.empty_like(x); acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc); y[i] = acc
    return y


def hp(x, hz):
    return x - lp(x, hz)


def make_kick(punch=1.0):
    ln = int(SR * 0.24); t = np.arange(ln) / SR
    f = 46.0 + 112.0 * np.exp(-t / 0.020)
    body = np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-t / 0.088)
    click = lp(rng.standard_normal(ln), 3200.0) * np.exp(-t / 0.004) * 0.24 * punch
    s = np.tanh((body * 1.25 + click) * 1.12)
    return s, s


def make_clap():
    ln = int(SR * 0.19); t = np.arange(ln) / SR
    nl = hp(lp(rng.standard_normal(ln), 5600.0), 1000.0)
    nr = hp(lp(rng.standard_normal(ln), 5600.0), 1000.0)
    env = np.zeros(ln)
    for ms, a, dec in [(0.0, 0.72, 0.008), (8.5, 0.88, 0.010), (17.0, 1.0, 0.044)]:
        d = int(ms * SR / 1000.0)
        env[d:] += a * np.exp(-(np.arange(ln - d) / SR) / dec)
    return nl * env * 0.85, nr * env * 0.85


def make_hat(open_hat=False):
    ln = int(SR * (0.18 if open_hat else 0.042)); t = np.arange(ln) / SR
    nl = hp(rng.standard_normal(ln), 7400.0); nr = hp(rng.standard_normal(ln), 7400.0)
    env = np.exp(-t / (0.068 if open_hat else 0.011))
    return nl * env * 0.52, nr * env * 0.52


def make_synth_pluck(freq, dur=0.28, bright=0.6):
    """Crisp Framer-style modern electro-pop pluck / arp."""
    ln = int(SR * dur); t = np.arange(ln) / SR
    # Saw-like harmonic stack filtered by fast decay envelope
    s = (
        np.sin(2*np.pi*freq*t) * 0.65 +
        np.sin(2*np.pi*freq*2*t) * 0.32 * np.exp(-t / (0.09 * bright + 0.02)) +
        np.sin(2*np.pi*freq*3*t) * 0.18 * np.exp(-t / (0.05 * bright + 0.01)) +
        np.sin(2*np.pi*freq*4*t) * 0.10 * np.exp(-t / 0.025)
    )
    env = (1.0 - np.exp(-t / 0.003)) * np.exp(-t / 0.11)
    out = np.tanh(s * env * 1.25)
    return out, out * 0.96


def make_bass_synth(freq, dur=0.26):
    ln = int(SR * dur); t = np.arange(ln) / SR
    s = (
        np.sin(2*np.pi*freq*t) * 0.82 +
        np.sin(2*np.pi*freq*2*t) * 0.34 * np.exp(-t / 0.075) +
        np.sin(2*np.pi*freq*3*t) * 0.14 * np.exp(-t / 0.035)
    )
    env = (1.0 - np.exp(-t / 0.003)) * np.exp(-t / 0.12)
    out = np.tanh(s * env * 1.35)
    return out, out


def make_warm_chord(freqs, dur, attack=0.12, release=0.55):
    ln = int(SR * dur); t = np.arange(ln) / SR
    sl = np.zeros(ln); sr = np.zeros(ln)
    for f in freqs:
        sl += np.sin(2*np.pi*(f*0.998)*t)*0.68 + np.sin(2*np.pi*(f*1.996)*t)*0.20
        sr += np.sin(2*np.pi*(f*1.002)*t)*0.68 + np.sin(2*np.pi*(f*2.004)*t)*0.20
    sl /= len(freqs); sr /= len(freqs)
    env = np.clip(np.minimum(1.0, t/max(0.01, attack)) * np.minimum(1.0, (dur - t)/max(0.01, release)), 0.0, 1.0) ** 1.3
    return sl * env, sr * env


def make_mouse_click():
    """Crisp authentic macOS trackpad / mouse click (double micro-transient)."""
    ln = int(SR * 0.045); t = np.arange(ln) / SR
    n = hp(lp(rng.standard_normal(ln), 9500.0), 1600.0)
    c1 = (n * 0.7 + np.sin(2*np.pi*3600*t)*0.45) * np.exp(-t / 0.0020)
    d2 = int(0.016 * SR); c2 = np.zeros(ln)
    tt = np.arange(ln - d2) / SR
    c2[d2:] = (n[:ln-d2] * 0.45 + np.sin(2*np.pi*2800*tt)*0.28) * np.exp(-tt / 0.0024)
    return np.tanh((c1 + c2) * 1.35), np.tanh((c1 + c2) * 1.30)


def make_key_tap(pitch=1.0):
    ln = int(SR * 0.036); t = np.arange(ln) / SR
    s = (np.sin(2*np.pi*(260*pitch)*t)*np.exp(-t/0.006)*0.55 +
         hp(lp(rng.standard_normal(ln), 4200.0), 900.0)*np.exp(-t/0.003)*0.45)
    return s, s * 0.96


def make_shader_sweep(dur=0.45, up=True):
    ln = int(SR * dur); t = np.arange(ln) / SR
    # Harmonic digital shimmer sweep for live GLSL shader morph
    f0, f1 = (320.0, 1480.0) if up else (1280.0, 340.0)
    f = f0 + (f1 - f0) * (t / dur) ** 1.5
    s = np.sin(2*np.pi*np.cumsum(f)/SR) * 0.35 + np.sin(2*np.pi*np.cumsum(f*1.5)/SR) * 0.20
    n = hp(lp(rng.standard_normal(ln), 6200.0), 1400.0) * 0.25
    env = np.sin(np.pi * t / dur) ** 1.5
    return (s + n) * env, (s * 0.94 + n) * env


def synth_master():
    buf = np.zeros((N, 2), dtype=np.float64)

    kick = make_kick(1.0)
    kick_hi = make_kick(1.3)
    clap = make_clap()
    hh_c = make_hat(False)
    hh_o = make_hat(True)
    click = make_mouse_click()

    # Modern upbeat Framer chord progression in A minor / C major (Am9 -> Fmaj9 -> Cmaj9 -> G6)
    chords = [
        (55.00, [220.00, 261.63, 329.63, 392.00, 493.88], [440.0, 523.25, 659.25, 783.99]),  # Am9
        (43.65, [174.61, 220.00, 261.63, 329.63, 392.00], [349.23, 440.0, 523.25, 659.25]),  # Fmaj9
        (65.41, [261.63, 329.63, 392.00, 493.88, 587.33], [523.25, 659.25, 783.99, 987.77]), # Cmaj9
        (49.00, [196.00, 246.94, 293.66, 329.63, 440.00], [392.00, 493.88, 587.33, 659.25]), # G6
    ]

    # 18 bars (0.0s .. 36.0s), mirroring Framer #5's exact energy dips (11s, 20s, 26s) & finale!
    for bar in range(18):
        t0 = bar * BAR
        bf, ch, arp = chords[bar % 4]

        # Closing logo bar (34.0-36.0s): clean resonant chord tail only
        if bar == 17:
            add_stereo(buf, t0, *make_warm_chord([261.63, 329.63, 392.00, 523.25], 2.0, attack=0.05, release=1.4), gain=0.28)
            break

        # Energy profile matching Framer #5 RMS curve
        is_intro = (bar == 0)
        is_dip = bar in (5, 10)  # 10-12s (just before 3-card fan) and 20-22s (just before shader prompt)
        is_strobe = (bar == 13)  # 26.0-28.0s (6-shader 0.25s burst!)
        is_publish = (bar == 16) # 32.0-34.0s (giant Publish button!)

        # Warm synth pad bed
        add_stereo(buf, t0, *make_warm_chord(ch, BAR * 1.04, attack=0.14, release=0.45), gain=0.22 if not is_publish else 0.26)

        # Punchy modern 120 BPM groove
        if not is_intro:
            kick_beats = [0.0, 0.5, 1.0, 1.5] if not is_dip else [0.0, 1.0]
            if is_publish:
                kick_beats = [0.0, 1.0]
            for kb in kick_beats:
                add_stereo(buf, t0 + kb, *(kick_hi if is_strobe else kick), gain=0.72 if not is_dip else 0.44)
            if not is_dip and not is_publish:
                add_stereo(buf, t0 + 0.5, *clap, gain=0.46)
                add_stereo(buf, t0 + 1.5, *clap, gain=0.50)
            for s in range(8):
                ts = t0 + s * 0.25
                if is_publish and ts > 33.6:
                    continue
                add_stereo(buf, ts, *(hh_o if (s == 7 and not is_dip) else hh_c), gain=0.20 if s % 2 == 1 else 0.12, pan=(-0.2 if s % 2 else 0.2))

        # Energetic syncopated electro bass + crisp arpeggio plucks!
        bass_steps = [0, 2, 3, 6] if not is_dip else [0, 4]
        if is_publish:
            bass_steps = [0, 4]
        for s in bass_steps:
            add_stereo(buf, t0 + s * 0.25, *make_bass_synth(bf * (1.0 if s != 3 else 1.5), 0.24), gain=0.44 if not is_dip else 0.28)

        # Signature bright Framer pluck sequence (intensifies on strobe bar 13!)
        for s in range(8):
            ts = t0 + s * 0.25
            if is_publish and ts > 33.6:
                continue
            note = arp[(s + bar) % 4] * (2.0 if (is_strobe and s % 2 == 1) else 1.0)
            g = 0.24 if is_strobe else (0.16 if not is_dip else 0.11)
            add_stereo(buf, ts, *make_synth_pluck(note, 0.24, bright=0.85 if is_strobe else 0.55), gain=g, pan=np.sin(s * 0.8) * 0.35)

    # -----------------------------------------------------------------------
    # FRAME-SYNCED UI CLICKS, TYPING & LIVE SHADER MORPH FOLEY!
    # -----------------------------------------------------------------------
    # Act 2 typing (2.2s .. 5.1s) + macOS cursor clicks ↑ at 5.60s!
    for i in range(28):
        add_stereo(buf, 2.20 + i * 0.095, *make_key_tap(0.95 + (i % 5) * 0.03), gain=0.24, pan=(i % 3 - 1) * 0.1)
    add_stereo(buf, 5.60, *click, gain=0.82)
    add_stereo(buf, 5.75, *make_shader_sweep(0.45, True), gain=0.32)

    # Act 4 typing (9.7s .. 10.9s) + cursor clicks ↑ at 11.20s -> 3-card fan bloom at 11.50s!
    for i in range(12):
        add_stereo(buf, 9.70 + i * 0.09, *make_key_tap(1.0 + (i % 4) * 0.03), gain=0.24)
    add_stereo(buf, 11.20, *click, gain=0.84)
    add_stereo(buf, 11.45, *make_shader_sweep(0.42, True), gain=0.38)

    # Act 6 Editor live monolith insert at 18.00s
    add_stereo(buf, 17.85, *click, gain=0.72)
    add_stereo(buf, 18.00, *make_shader_sweep(0.55, True), gain=0.34)

    # Act 7 LIVE SHADER TRANSFORMATION! Typing (21.0..22.5s) -> click ↑ (22.90s) -> Sweep!
    for i in range(15):
        add_stereo(buf, 21.00 + i * 0.095, *make_key_tap(0.96 + (i % 5) * 0.03), gain=0.24)
    add_stereo(buf, 22.90, *click, gain=0.88)
    add_stereo(buf, 23.00, *make_shader_sweep(0.75, True), gain=0.46)
    add_stereo(buf, 24.80, *make_shader_sweep(0.50, False), gain=0.34)

    # Act 8: 6 rapid 0.25s shader strobe hits (26.50..27.75s) -> Glowing Halftone Orb (28.00s)
    for k in range(6):
        add_stereo(buf, 26.50 + k * 0.25, *click, gain=0.55, pan=(k % 2 - 0.5) * 0.4)
    add_stereo(buf, 28.00, *make_shader_sweep(0.65, True), gain=0.40)

    # Act 9: GIANT #0099FF PUBLISH BUTTON CLICK AT 33.80s!
    add_stereo(buf, 33.80, *click, gain=1.00)
    add_stereo(buf, 33.82, *make_synth_pluck(523.25, 0.9, 0.9), gain=0.35)
    add_stereo(buf, 33.86, *make_synth_pluck(659.25, 0.9, 0.9), gain=0.30)
    add_stereo(buf, 33.90, *make_synth_pluck(783.99, 1.0, 0.9), gain=0.28)

    buf[:, 0] = hp(buf[:, 0], 24.0)
    buf[:, 1] = hp(buf[:, 1], 24.0)
    buf = np.tanh(buf * 0.92)
    peak = np.max(np.abs(buf))
    if peak > 0:
        buf *= (0.86 / peak)
    fade_n = int(0.25 * SR)
    buf[-fade_n:, :] *= np.linspace(1.0, 0.0, fade_n)[:, None]
    return buf


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    args = ap.parse_args()
    audio = synth_master()
    pcm = np.clip(audio * 32767.0, -32768, 32767).astype(np.int16)
    with wave.open(args.out, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    rms = float(np.sqrt(np.mean(audio ** 2)))
    print(f"Synthesized 36.00s Framer #5 soundtrack -> {args.out} (peak={np.max(np.abs(audio)):.3f}, rms={rms:.3f})")


if __name__ == "__main__":
    main()
