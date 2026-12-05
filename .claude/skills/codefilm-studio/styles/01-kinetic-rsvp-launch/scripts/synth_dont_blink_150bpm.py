#!/usr/bin/env python3
"""
Synthesizes a commercial-grade 32.00-second (20 bars @ 150 BPM = 1,920 frames @ 60fps)
Apple 'Don't Blink'-style studio percussion & precision mechanical foley master WAV.

Exact integer-frame sync at 60fps:
  BPM          = 150.0
  1 beat (1/4) = 0.400 s = 24 frames
  1/2 beat     = 0.200 s = 12 frames (200ms RSVP golden reading window)
  1/4 beat     = 0.100 s =  6 frames (16th-note drum roll / colorway strobe)
  1 bar        = 1.600 s = 96 frames
  20 bars      = 32.000 s = 1,920 frames
"""
import argparse
import numpy as np
import wave

SR = 48000
DUR = 32.0
N = int(SR * DUR)
BAR = 1.600
STEP = 0.100


def add_stereo(buf, t_sec, sig_l, sig_r=None, gain=1.0):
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
        buf[i0:i1, 0] += sig_l[:k] * gain
        buf[i0:i1, 1] += sig_r[:k] * gain


def onepole_lp(x, cutoff_hz):
    rc = 1.0 / (2.0 * np.pi * cutoff_hz)
    dt = 1.0 / SR
    a = dt / (rc + dt)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc)
        y[i] = acc
    return y


def onepole_hp(x, cutoff_hz):
    return x - onepole_lp(x, cutoff_hz)


def build_soundtrack(seed=20261129, root_hz=73.42):
    rng = np.random.default_rng(seed)

    def make_kick(punch=1.0, dur=0.28):
        ln = int(SR * dur); t = np.arange(ln) / SR
        f = 46.0 + 135.0 * np.exp(-t / 0.022)
        body = np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-t / 0.095)
        click = np.sin(2*np.pi*1650*t) * np.exp(-t / 0.004) * 0.34 * punch
        noise = onepole_lp(rng.standard_normal(ln), 2800.0) * np.exp(-t / 0.005) * 0.24 * punch
        s = np.tanh((body * 1.35 + click + noise) * 1.15)
        return s, s

    def make_snare(tight=1.0):
        ln = int(SR * (0.20 if tight > 0.8 else 0.30)); t = np.arange(ln) / SR
        f = 165.0 + 55.0 * np.exp(-t / 0.015)
        shell = np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-t / 0.048) * 0.56
        nl = onepole_hp(onepole_lp(rng.standard_normal(ln), 8500.0), 1100.0)
        nr = onepole_hp(onepole_lp(rng.standard_normal(ln), 8500.0), 1100.0)
        env_n = np.exp(-t / (0.068 / tight)); snap = np.exp(-t / 0.006) * 0.44
        return np.tanh((shell + nl * env_n * 0.85 + nl * snap) * 1.1), np.tanh((shell + nr * env_n * 0.85 + nr * snap) * 1.1)

    def make_clap():
        ln = int(SR * 0.24); t = np.arange(ln) / SR
        nl = onepole_hp(onepole_lp(rng.standard_normal(ln), 5200.0), 850.0)
        nr = onepole_hp(onepole_lp(rng.standard_normal(ln), 5200.0), 850.0)
        env = np.zeros(ln)
        for ms, a, dec in [(0.0, 0.75, 0.009), (9.0, 0.85, 0.010), (18.5, 0.95, 0.011), (26.0, 1.0, 0.058)]:
            d = int(ms * SR / 1000.0)
            env[d:] += a * np.exp(-(np.arange(ln - d) / SR) / dec)
        return np.tanh(nl * env * 1.25), np.tanh(nr * env * 1.25)

    def make_rimstick(pitch=1.0):
        ln = int(SR * 0.065); t = np.arange(ln) / SR
        s = (np.sin(2*np.pi*(920*pitch)*t)*np.exp(-t/0.006)*0.55 +
             np.sin(2*np.pi*(1780*pitch)*t)*np.exp(-t/0.0045)*0.65 +
             np.sin(2*np.pi*(3120*pitch)*t)*np.exp(-t/0.003)*0.35)
        click = onepole_hp(rng.standard_normal(ln), 2500.0) * np.exp(-t / 0.0025) * 0.32
        out = np.tanh((s + click) * 1.3)
        return out, out * 0.96

    def make_shutter():
        ln = int(SR * 0.14); t = np.arange(ln) / SR
        n1 = onepole_hp(onepole_lp(rng.standard_normal(ln), 9200.0), 1450.0)
        n2 = onepole_hp(onepole_lp(rng.standard_normal(ln), 6800.0), 950.0)
        c1 = (n1 * 0.85 + np.sin(2*np.pi*3250*t) * 0.35) * np.exp(-t / 0.0040)
        thump = np.sin(2*np.pi*(165 + 90*np.exp(-t/0.012))*t) * np.exp(-t / 0.018) * 0.55
        d2 = int(0.022 * SR); c2 = np.zeros(ln); tt2 = np.arange(ln - d2) / SR
        c2[d2:] = (n2[:ln - d2] * 0.72 + np.sin(2*np.pi*2680*tt2) * 0.25) * np.exp(-tt2 / 0.0052)
        s = np.tanh((c1 + thump + c2) * 1.28)
        return s, s * 0.96

    def make_detent(pitch=1.0):
        ln = int(SR * 0.032); t = np.arange(ln) / SR
        s = (np.sin(2*np.pi*2980*pitch*t)*np.exp(-t/0.0022)*0.65 +
             np.sin(2*np.pi*5200*pitch*t)*np.exp(-t/0.0016)*0.42 +
             onepole_hp(rng.standard_normal(ln), 3500.0)*np.exp(-t/0.0018)*0.30)
        return s, s

    def make_woodblock(freq=740.0):
        ln = int(SR * 0.085); t = np.arange(ln) / SR
        s = np.sin(2*np.pi*freq*t)*np.exp(-t/0.016)*0.8 + np.sin(2*np.pi*freq*1.48*t)*np.exp(-t/0.008)*0.35
        return s, s

    def make_hihat(open_hat=False):
        ln = int(SR * (0.22 if open_hat else 0.048)); t = np.arange(ln) / SR
        nl = onepole_hp(rng.standard_normal(ln), 6800.0); nr = onepole_hp(rng.standard_normal(ln), 6800.0)
        env = np.exp(-t / (0.082 if open_hat else 0.013))
        return nl * env * 0.68, nr * env * 0.68

    def make_tom(base_hz=135.0):
        ln = int(SR * 0.20); t = np.arange(ln) / SR
        f = base_hz + base_hz * 0.55 * np.exp(-t / 0.024)
        s = np.tanh(np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-t / 0.082) * 1.2)
        return s, s

    def make_bass_stab(freq, dur=0.22):
        ln = int(SR * dur); t = np.arange(ln) / SR
        s = np.sin(2*np.pi*freq*t)*0.78 + np.sin(2*np.pi*freq*2.0*t)*0.28*np.exp(-t/0.06)
        out = np.tanh(s * (1.0 - np.exp(-t/0.003)) * np.exp(-t/0.085) * 1.35)
        return out, out

    def make_glass_ping(freq=1318.5, dur=0.85):
        ln = int(SR * dur); t = np.arange(ln) / SR
        s = (np.sin(2*np.pi*freq*t)*np.exp(-t/0.28)*0.65 + np.sin(2*np.pi*freq*2.002*t)*np.exp(-t/0.14)*0.26) * (1.0 - np.exp(-t/0.003))
        return s, s * 0.96

    def make_pad_chord(freqs, dur, attack=0.14, release=1.2):
        ln = int(SR * dur); t = np.arange(ln) / SR
        sl = np.zeros(ln); sr = np.zeros(ln)
        for f in freqs:
            sl += np.sin(2*np.pi*(f*0.9982)*t)*0.7 + np.sin(2*np.pi*(f*1.996)*t)*0.18
            sr += np.sin(2*np.pi*(f*1.0018)*t)*0.7 + np.sin(2*np.pi*(f*2.004)*t)*0.18
        sl /= len(freqs); sr /= len(freqs)
        env = np.clip(np.minimum(1.0, t/max(0.01, attack)) * np.minimum(1.0, (dur - t)/max(0.01, release)), 0.0, 1.0) ** 1.4
        return sl * env, sr * env

    def make_sub_drop(dur=1.45):
        ln = int(SR * dur); t = np.arange(ln) / SR
        f = 38.0 + 72.0 * np.exp(-t / 0.14)
        s = np.tanh(np.sin(2*np.pi*np.cumsum(f)/SR) * 1.5) * (1.0 - np.exp(-t/0.005)) * np.exp(-t/0.56)
        return s, s

    def make_tape_stop():
        ln = int(SR * 0.15); t = np.arange(ln) / SR
        f = 420.0 * np.exp(-t / 0.052) + 45.0
        s = np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-t / 0.062) * 0.55
        return s, s

    def make_soft_tick():
        ln = int(SR * 0.04); t = np.arange(ln) / SR
        s = np.sin(2*np.pi*2450*t)*np.exp(-t/0.0028)*0.55 + np.sin(2*np.pi*1120*t)*np.exp(-t/0.004)*0.30
        return s, s

    buf = np.zeros((N, 2), dtype=np.float64)
    kick_std, kick_hard = make_kick(1.0, 0.26), make_kick(1.35, 0.34)
    snare, snare_g, clap = make_snare(1.1), make_snare(1.45), make_clap()
    rim_hi, rim_lo = make_rimstick(1.06), make_rimstick(0.88)
    wb_hi, wb_lo = make_woodblock(940.0), make_woodblock(705.0)
    hh_c, hh_o = make_hihat(False), make_hihat(True)
    tom_hi, tom_mid, tom_lo = make_tom(195.0), make_tom(148.0), make_tom(108.0)
    shutter, tick = make_shutter(), make_soft_tick()

    # Bar 1: Eye/Hook intro
    add_stereo(buf, 0.000, *rim_hi, gain=0.68)
    add_stereo(buf, 0.400, *rim_lo, gain=0.52)
    add_stereo(buf, 0.800, *kick_hard, gain=0.88)
    add_stereo(buf, 0.800, *clap, gain=0.58)
    add_stereo(buf, 1.000, *rim_hi, gain=0.55)
    add_stereo(buf, 1.200, *kick_hard, gain=0.92)
    add_stereo(buf, 1.200, *snare, gain=0.72)
    add_stereo(buf, 1.400, *hh_c, gain=0.36)
    add_stereo(buf, 1.500, *snare_g, gain=0.38)

    # Bars 2..10: Syncopated 150 BPM groove + tactile hardware cues
    ratios = [1.0, 1.0, 1.189, 1.335, 1.0, 1.498, 1.335, 1.189, 1.0]
    for bar_idx in range(1, 10):
        t0 = bar_idx * BAR
        kick_steps = [0, 6, 10] if bar_idx % 2 == 1 else [0, 3, 6, 10, 14]
        for s in kick_steps:
            add_stereo(buf, t0 + s * STEP, *kick_std, gain=0.86 if s in (0, 6) else 0.70)
        for s in [4, 12]:
            add_stereo(buf, t0 + s * STEP, *snare, gain=0.74)
            add_stereo(buf, t0 + s * STEP, *clap, gain=0.54 if s == 12 else 0.44)
        for s in [2, 8, 14]:
            add_stereo(buf, t0 + s * STEP, *(rim_hi if s % 4 == 2 else rim_lo), gain=0.38)
        for s in range(0, 16, 2):
            add_stereo(buf, t0 + s * STEP, *hh_c, gain=0.22 if s % 4 == 0 else 0.14)
        if bar_idx in (3, 5, 7, 9):
            add_stereo(buf, t0 + 14 * STEP, *hh_o, gain=0.24)

        bf = root_hz * ratios[(bar_idx - 1) % len(ratios)]
        add_stereo(buf, t0 + 0 * STEP, *make_bass_stab(bf, 0.24), gain=0.46)
        add_stereo(buf, t0 + 6 * STEP, *make_bass_stab(bf * 1.189, 0.18), gain=0.36)
        add_stereo(buf, t0 + 10 * STEP, *make_bass_stab(bf, 0.20), gain=0.38)

        if bar_idx == 2:
            for k in range(5):
                add_stereo(buf, t0 + 0.400 + k * 0.11, *make_detent(0.95 + k * 0.05), gain=0.52)
            add_stereo(buf, t0 + 1.000, *shutter, gain=0.95)
        if bar_idx == 3:
            add_stereo(buf, t0 + 12 * STEP, *tom_hi, gain=0.72)
            add_stereo(buf, t0 + 13 * STEP, *tom_mid, gain=0.74)
            add_stereo(buf, t0 + 14 * STEP, *tom_lo, gain=0.80)
        if bar_idx == 4:
            add_stereo(buf, t0 + 0.000, *make_glass_ping(root_hz * 16.0, 0.75), gain=0.38)
            add_stereo(buf, t0 + 0.800, *shutter, gain=0.72)
        if bar_idx == 5:
            add_stereo(buf, t0 + 0.400, *shutter, gain=0.72)
            add_stereo(buf, t0 + 1.200, *make_glass_ping(root_hz * 20.16, 0.65), gain=0.34)
        if bar_idx == 6:
            for s, wb in [(0, wb_hi), (4, wb_lo), (8, wb_hi), (12, wb_hi), (13, wb_lo), (14, wb_hi), (15, wb_hi)]:
                add_stereo(buf, t0 + s * STEP, *wb, gain=0.45)
                add_stereo(buf, t0 + s * STEP, *make_detent(1.0 + s * 0.02), gain=0.36)
        if bar_idx == 8:
            add_stereo(buf, t0 + 0.300, *shutter, gain=1.00)
            add_stereo(buf, t0 + 0.400, *make_glass_ping(root_hz * 16.0, 0.70), gain=0.30)
            add_stereo(buf, t0 + 0.800, *make_glass_ping(root_hz * 20.16, 0.65), gain=0.28)
            add_stereo(buf, t0 + 1.200, *make_glass_ping(root_hz * 24.0, 0.65), gain=0.28)
        if bar_idx == 9:
            add_stereo(buf, t0 + 1.440, *make_tape_stop(), gain=0.68)

    # Bars 11..13: Deadpan silence comedy brake + 4-click count-in
    add_stereo(buf, 16.000, *rim_lo, gain=0.18)
    add_stereo(buf, 17.000, *tick, gain=0.36)
    add_stereo(buf, 18.000, *make_glass_ping(root_hz * 12.0, 0.55), gain=0.16)
    add_stereo(buf, 19.100, *tick, gain=0.28)
    for t_ck, g_ck in [(20.0, 0.74), (20.2, 0.78), (20.4, 0.86), (20.6, 0.94)]:
        add_stereo(buf, t_ck, *rim_hi, gain=g_ck)
    add_stereo(buf, 20.700, *snare, gain=0.84)

    # Bars 14..16: Double-time climax + 3-2-1 snare roll
    for bar_idx in range(13, 16):
        t0 = bar_idx * BAR
        for s in [0, 4, 8, 12]:
            add_stereo(buf, t0 + s * STEP, *kick_hard, gain=0.92)
        for s in [2, 6, 10, 14]:
            add_stereo(buf, t0 + s * STEP, *kick_std, gain=0.52)
            add_stereo(buf, t0 + s * STEP, *wb_hi, gain=0.38)
        for s in [4, 12]:
            add_stereo(buf, t0 + s * STEP, *snare, gain=0.84)
            add_stereo(buf, t0 + s * STEP, *clap, gain=0.68)
        for s in range(16):
            add_stereo(buf, t0 + s * STEP, *hh_c, gain=0.24 if s % 2 == 0 else 0.14)
        bf = root_hz * [1.0, 1.189, 1.498][bar_idx - 13]
        for s in [0, 4, 8, 12]:
            add_stereo(buf, t0 + s * STEP, *make_bass_stab(bf, 0.18), gain=0.50)
        if bar_idx == 13:
            add_stereo(buf, t0 + 0.800, *shutter, gain=0.70)
        if bar_idx == 15:
            for k in range(8):
                g = 0.44 + k * 0.072
                add_stereo(buf, t0 + (8 + k) * STEP, *snare, gain=g)
                if k % 2 == 0:
                    add_stereo(buf, t0 + (8 + k) * STEP, *tom_mid, gain=g * 0.72)

    # Bars 17..18: Hero Daylight Reveal Resolve
    add_stereo(buf, 25.600, *kick_hard, gain=1.00)
    add_stereo(buf, 25.600, *shutter, gain=0.90)
    add_stereo(buf, 25.600, *make_sub_drop(1.50), gain=0.72)
    add_stereo(buf, 25.600, *make_pad_chord([root_hz*2, root_hz*3, root_hz*3.78, root_hz*5.04, root_hz*8], 3.4, attack=0.08, release=1.2), gain=0.42)
    add_stereo(buf, 25.600, *make_glass_ping(root_hz * 16.0, 1.3), gain=0.38)
    for t_ev, inst, g_ev in [(26.4, clap, 0.54), (26.8, rim_hi, 0.44), (27.2, kick_std, 0.78), (27.6, rim_lo, 0.38), (28.0, clap, 0.58), (28.0, snare, 0.46), (28.4, rim_hi, 0.45)]:
        add_stereo(buf, t_ev, *inst, gain=g_ev)

    # Bars 19..20: Clean Closing + Final Cheeky Wink Shutter at 31.30s (f1878)
    add_stereo(buf, 28.800, *kick_hard, gain=0.80)
    add_stereo(buf, 28.800, *make_glass_ping(root_hz * 20.16, 1.0), gain=0.32)
    add_stereo(buf, 29.000, *clap, gain=0.52)
    add_stereo(buf, 31.300, *shutter, gain=0.76)

    buf[:, 0] = onepole_hp(buf[:, 0], 24.0)
    buf[:, 1] = onepole_hp(buf[:, 1], 24.0)
    buf = np.tanh(buf * 0.92)
    peak = np.max(np.abs(buf))
    if peak > 0:
        buf *= (0.89 / peak)
    fade_n = int(0.04 * SR)
    buf[-fade_n:, :] *= np.linspace(1.0, 0.0, fade_n)[:, None]
    return buf


def main():
    ap = argparse.ArgumentParser(description="Synthesize 32.00s 150 BPM Apple Don't Blink percussion & mechanical foley WAV.")
    ap.add_argument("--out", required=True, help="Output stereo 48kHz WAV path")
    ap.add_argument("--root-hz", type=float, default=73.42, help="Bass root frequency in Hz (default 73.42 = D2)")
    ap.add_argument("--seed", type=int, default=20261129, help="RNG seed for deterministic percussion transients")
    args = ap.parse_args()

    audio = build_soundtrack(seed=args.seed, root_hz=args.root_hz)
    pcm = np.clip(audio * 32767.0, -32768, 32767).astype(np.int16)
    with wave.open(args.out, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    rms = float(np.sqrt(np.mean(audio ** 2)))
    print(f"Synthesized 32.00s 150-BPM commercial master -> {args.out} (peak={np.max(np.abs(audio)):.3f}, rms={rms:.3f})")


if __name__ == "__main__":
    main()
