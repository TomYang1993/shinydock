#!/usr/bin/env python3
"""
High-Energy French-Touch / Nu-Disco Funk-Pop 120 BPM Soundtrack (36.00s @ 48kHz Stereo)
Bespoke for Botogether ("Your bots. One team.") — completely distinct from dark electro-house!

Key: Eb Major (Fm9 -> Bb13 -> Ebmaj9 -> Cm9)
Timbre: Tight studio disco drums + 16th shaker + bouncy octave slap-funk bass +
        sparkling Wurlitzer/Rhodes chord stabs + playful marimba/bell hook + brass hits + UI foley.
"""
import argparse
import numpy as np
import wave

SR = 48000
DUR = 36.0
N = int(SR * DUR)
BEAT = 0.500
BAR = 2.000
SIXTEENTH = 0.125

rng = np.random.default_rng(20261129)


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


def biquad_lp(x, hz):
    freqs = np.fft.rfftfreq(len(x), 1.0 / SR)
    X = np.fft.rfft(x)
    H = 1.0 / np.sqrt(1.0 + (freqs / max(20.0, hz)) ** 4)
    return np.fft.irfft(X * H, n=len(x))


def biquad_hp(x, hz):
    freqs = np.fft.rfftfreq(len(x), 1.0 / SR)
    X = np.fft.rfft(x)
    H = 1.0 / np.sqrt(1.0 + (max(20.0, hz) / np.maximum(freqs, 1e-3)) ** 4)
    H[0] = 0.0
    return np.fft.irfft(X * H, n=len(x))


def band_noise(ln, lo_hz, hi_hz):
    return biquad_hp(biquad_lp(rng.standard_normal(ln), hi_hz), lo_hz)


def make_disco_kick(punch=1.0):
    ln = int(SR * 0.24); t = np.arange(ln) / SR
    f = 48.0 + 115.0 * np.exp(-t / 0.014)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.088)
    beater = band_noise(ln, 1500.0, 5800.0) * np.exp(-t / 0.003) * 0.36 * punch
    s = np.tanh((body * 1.35 + beater) * 1.15)
    return s, s


def make_tight_snare():
    ln = int(SR * 0.19); t = np.arange(ln) / SR
    tone = np.sin(2 * np.pi * (215.0 + 85.0 * np.exp(-t / 0.010)) * t) * np.exp(-t / 0.036) * 0.65
    wires_l = band_noise(ln, 1400.0, 11000.0) * np.exp(-t / 0.052) * 0.85
    wires_r = band_noise(ln, 1400.0, 11000.0) * np.exp(-t / 0.052) * 0.85
    # Crisp layered studio handclap on top
    env_c = np.zeros(ln)
    for ms, a in [(0.0, 0.7), (9.0, 0.9), (16.0, 1.0)]:
        d = int(ms * SR / 1000.0)
        env_c[d:] += a * np.exp(-(np.arange(ln - d) / SR) / 0.028)
    clap = band_noise(ln, 1100.0, 7000.0) * env_c * 0.45
    return np.tanh((tone + wires_l + clap) * 1.18), np.tanh((tone + wires_r + clap) * 1.18)


def make_rimshot():
    ln = int(SR * 0.06); t = np.arange(ln) / SR
    s = (np.sin(2 * np.pi * 880 * t) * 0.5 + np.sin(2 * np.pi * 1720 * t) * 0.35 +
         band_noise(ln, 1800.0, 7000.0) * 0.45) * np.exp(-t / 0.007)
    return np.tanh(s * 1.3), np.tanh(s * 1.25)


def make_shaker(accent=1.0):
    ln = int(SR * 0.065); t = np.arange(ln) / SR
    n = band_noise(ln, 5200.0, 15500.0)
    env = (t / 0.012) * np.exp(-(t / 0.012)) * 2.2
    return n * env * 0.24 * accent, n * env * 0.24 * accent


def make_hat(open_hat=False):
    ln = int(SR * (0.20 if open_hat else 0.04)); t = np.arange(ln) / SR
    nl = band_noise(ln, 7200.0, 16500.0)
    nr = band_noise(ln, 7200.0, 16500.0)
    env = np.exp(-t / (0.072 if open_hat else 0.011))
    return nl * env * 0.46, nr * env * 0.46


def make_crash(dur=1.35):
    ln = int(SR * dur); t = np.arange(ln) / SR
    nl = band_noise(ln, 4200.0, 16500.0) * np.exp(-t / 0.40) * 0.36
    nr = band_noise(ln, 4200.0, 16500.0) * np.exp(-t / 0.40) * 0.36
    return nl, nr


def make_funk_bass(freq, dur=0.18, pop=False):
    """Bouncy French-Touch / Nu-Disco slap & finger electric bass."""
    ln = int(SR * dur); t = np.arange(ln) / SR
    # Slight expressive pitch glide on slap pops
    f_arr = freq * (1.0 + (0.06 if pop else 0.02) * np.exp(-t / 0.014))
    ph = 2 * np.pi * np.cumsum(f_arr) / SR
    s = (
        np.sin(ph) * 0.78 +
        np.sin(ph * 2.0) * (0.52 if pop else 0.36) * np.exp(-t / 0.09) +
        np.sin(ph * 3.0) * (0.34 if pop else 0.16) * np.exp(-t / 0.045) +
        np.sin(ph * 5.0) * (0.18 if pop else 0.05) * np.exp(-t / 0.022)
    )
    if pop:
        s += band_noise(ln, 1800.0, 6200.0) * np.exp(-t / 0.005) * 0.32
    env = (1.0 - np.exp(-t / 0.002)) * np.exp(-t / (0.11 if pop else 0.14))
    out = np.tanh(s * env * 1.45)
    return out, out


def make_wurli_chord(freqs, dur=0.28, bright=1.0):
    """Sparkling Wurlitzer / Rhodes funk keyboard stab (warm bark + bell tine)."""
    ln = int(SR * dur); t = np.arange(ln) / SR
    sl = np.zeros(ln); sr = np.zeros(ln)
    for idx, f in enumerate(freqs):
        # Warm electric piano body + metallic tine ping
        body = (
            np.sin(2 * np.pi * f * t) * 0.65 +
            np.sin(2 * np.pi * f * 2 * t) * 0.28 * np.exp(-t / 0.10) +
            np.sin(2 * np.pi * f * 3 * t) * 0.14 * bright * np.exp(-t / 0.045)
        )
        tine = np.sin(2 * np.pi * f * 7.0 * t) * 0.08 * bright * np.exp(-t / 0.018)
        v = (body + tine)
        pan_l = 0.65 if idx % 2 == 0 else 0.35
        sl += v * pan_l
        sr += v * (1.0 - pan_l)
    sl /= max(1, len(freqs) * 0.45)
    sr /= max(1, len(freqs) * 0.45)
    env = (1.0 - np.exp(-t / 0.004)) * np.exp(-t / (dur * 0.72))
    return np.tanh(sl * env * 1.25), np.tanh(sr * env * 1.25)


def make_brass_stab(freqs, dur=0.22):
    """Punchy modern funk-pop synth brass hit."""
    ln = int(SR * dur); t = np.arange(ln) / SR
    sl = np.zeros(ln); sr = np.zeros(ln)
    for f in freqs:
        for d, side in [(-0.004, 0), (0.0, 2), (0.004, 1)]:
            ff = f * (1.0 + d)
            v = (
                np.sin(2 * np.pi * ff * t) * 0.5 +
                np.sin(2 * np.pi * ff * 2 * t) * 0.35 +
                np.sin(2 * np.pi * ff * 3 * t) * 0.24 +
                np.sin(2 * np.pi * ff * 4 * t) * 0.16 +
                np.sin(2 * np.pi * ff * 5 * t) * 0.10
            )
            if side == 0: sl += v
            elif side == 1: sr += v
            else: sl += v * 0.7; sr += v * 0.7
    norm = len(freqs) * 2.2
    env = (1.0 - np.exp(-t / 0.012)) * np.exp(-t / (dur * 0.65))
    return np.tanh((sl / norm) * env * 1.35), np.tanh((sr / norm) * env * 1.35)


def make_marimba_hook(freq, dur=0.18):
    """Bright playful marimba / pluck lead (distinctly friendly & clever!)."""
    ln = int(SR * dur); t = np.arange(ln) / SR
    s = (
        np.sin(2 * np.pi * freq * t) * 0.75 +
        np.sin(2 * np.pi * freq * 3.98 * t) * 0.28 * np.exp(-t / 0.022) +
        np.sin(2 * np.pi * freq * 2.0 * t) * 0.16 * np.exp(-t / 0.05)
    )
    env = (1.0 - np.exp(-t / 0.0018)) * np.exp(-t / 0.075)
    return s * env, s * env * 0.94


def make_mouse_click():
    ln = int(SR * 0.042); t = np.arange(ln) / SR
    n = band_noise(ln, 1600.0, 10500.0)
    c1 = (n * 0.75 + np.sin(2 * np.pi * 3800 * t) * 0.45) * np.exp(-t / 0.0018)
    d2 = int(0.015 * SR); c2 = np.zeros(ln)
    tt = np.arange(ln - d2) / SR
    c2[d2:] = (n[:ln - d2] * 0.45 + np.sin(2 * np.pi * 2900 * tt) * 0.28) * np.exp(-tt / 0.0022)
    return np.tanh((c1 + c2) * 1.45), np.tanh((c1 + c2) * 1.40)


def make_key_tap(pitch=1.0):
    ln = int(SR * 0.032); t = np.arange(ln) / SR
    s = (np.sin(2 * np.pi * (310 * pitch) * t) * np.exp(-t / 0.005) * 0.52 +
         band_noise(ln, 1100.0, 5200.0) * np.exp(-t / 0.0026) * 0.48)
    return s, s * 0.96


def make_whoosh(dur=0.40, up=True):
    ln = int(SR * dur); t = np.arange(ln) / SR
    u = t / dur
    f0, f1 = (340.0, 1750.0) if up else (1550.0, 340.0)
    f = f0 + (f1 - f0) * (u ** 1.35)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.28
    n = band_noise(ln, 900.0, 7500.0) * 0.34
    env = np.sin(np.pi * u) ** 1.4
    return (s + n) * env, (s * 0.92 + n) * env


def synth_master():
    drums = np.zeros((N, 2), dtype=np.float64)
    music = np.zeros((N, 2), dtype=np.float64)
    fx = np.zeros((N, 2), dtype=np.float64)

    kick = make_disco_kick(1.1)
    kick_hi = make_disco_kick(1.4)
    snare = make_tight_snare()
    rim = make_rimshot()
    hh_c = make_hat(False)
    hh_o = make_hat(True)
    sh_lo = make_shaker(0.75)
    sh_hi = make_shaker(1.25)
    crash = make_crash(1.4)
    click = make_mouse_click()

    # Sunny French-Touch / Nu-Disco progression in Eb Major:
    # Fm9 -> Bb13 -> Ebmaj9 -> Cm9 (joyful, smart, bouncy, unmistakably distinct!)
    chords = [
        (43.65, [174.61, 207.65, 261.63, 311.13, 392.00], [523.25, 622.25, 698.46, 783.99, 932.33]),  # Fm9
        (58.27, [174.61, 207.65, 233.08, 293.66, 392.00], [466.16, 587.33, 698.46, 783.99, 932.33]),  # Bb13
        (38.89, [155.56, 196.00, 233.08, 293.66, 349.23], [466.16, 587.33, 622.25, 783.99, 932.33]),  # Ebmaj9
        (65.41, [196.00, 233.08, 261.63, 311.13, 392.00], [523.25, 622.25, 783.99, 932.33, 1046.50]), # Cm9
    ]

    # Funky syncopated 16-step groove patterns!
    bass_pat = [
        (0, 1.0, False), (3, 1.0, False), (4, 2.0, True),
        (6, 1.5, False), (8, 1.0, False), (10, 2.0, True),
        (12, 1.0, False), (14, 1.5, True), (15, 1.25, False)
    ]
    wurli_steps = [0, 3, 6, 10, 12, 14]
    melody_steps = [(0, 0), (2, 2), (3, 3), (6, 4), (8, 2), (10, 3), (12, 1), (14, 4)]

    # Gentle disco sidechain pump
    t_all = np.arange(N) / SR
    beat_phase = (t_all % BEAT) / BEAT
    pump = 0.44 + 0.56 * (1.0 - np.exp(-beat_phase / 0.18))

    for bar in range(18):
        t0 = bar * BAR
        bf, ch, mel = chords[bar % 4]

        # Bar 17 (34.0-36.0s): Bright resolving Ebmaj9 electric piano + sparkle chime
        if bar == 17:
            add_stereo(music, t0, *make_wurli_chord([155.56, 196.00, 233.08, 293.66, 349.23, 466.16], 1.9, bright=1.2), gain=0.62)
            add_stereo(music, t0 + 0.04, *make_brass_stab([311.13, 392.00, 466.16, 622.25], 0.9), gain=0.32)
            add_stereo(fx, t0, *crash, gain=0.38)
            break

        is_intro = (bar == 0)
        is_build = bar in (2, 12)
        is_groove = bar in (3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 14, 15)
        is_peak = bar in (13, 14)
        is_cta = (bar == 16)

        # 1. FUNKY DISCO DRUMS + SHAKER + RIMSHOTS
        for kb in [0.0, 0.5, 1.0, 1.5]:
            if is_cta and t0 + kb > 33.6:
                continue
            add_stereo(drums, t0 + kb, *(kick_hi if is_peak else kick), gain=0.88 if is_peak else (0.76 if not is_intro else 0.62))

        if not is_intro:
            add_stereo(drums, t0 + 0.5, *snare, gain=0.68 if is_groove else 0.54)
            if not (is_cta and t0 + 1.5 > 33.6):
                add_stereo(drums, t0 + 1.5, *snare, gain=0.72 if is_groove else 0.58)

        # Funky syncopated rimshots + 16th shaker groove
        for s in range(16):
            ts = t0 + s * SIXTEENTH
            if is_cta and ts > 33.6:
                continue
            add_stereo(drums, ts, *(sh_hi if s % 4 == 2 else sh_lo), gain=0.45 if is_groove else 0.30, pan=(0.28 if s % 2 else -0.28))
            if s % 4 == 2:
                add_stereo(drums, ts, *hh_o, gain=0.36 if is_groove else 0.24, pan=-0.20)
            elif s % 2 == 1:
                add_stereo(drums, ts, *hh_c, gain=0.22, pan=0.20)
            if s in (7, 11) and is_groove:
                add_stereo(drums, ts, *rim, gain=0.28, pan=0.35)

        # Funky drum fill at end of build bars
        if is_build:
            for k, step in enumerate([10, 11, 12, 13, 14, 15]):
                add_stereo(drums, t0 + step * SIXTEENTH, *snare, gain=0.38 + k * 0.08)

        # 2. BOUNCY OCTAVE SLAP-FUNK BASSLINE!
        for step, mult, is_pop in bass_pat:
            ts = t0 + step * SIXTEENTH
            if is_cta and ts > 33.6:
                continue
            if is_intro and step not in (0, 4, 8, 12):
                continue
            add_stereo(music, ts, *make_funk_bass(bf * mult, 0.16 if is_pop else 0.19, pop=is_pop),
                       gain=0.62 if is_peak else (0.54 if is_groove else 0.42))

        # 3. SPARKLING WURLITZER / RHODES SYNCOPATED CHORD STABS!
        for step in wurli_steps:
            ts = t0 + step * SIXTEENTH
            if is_cta and ts > 33.6:
                continue
            add_stereo(music, ts, *make_wurli_chord(ch, 0.26, bright=1.2 if is_peak else 0.95),
                       gain=0.46 if is_peak else 0.38)

        # 4. PUNCHY BRASS HITS ON DOWNBEATS & PEAK BARS!
        if bar in (3, 5, 7, 11, 13, 14, 15):
            add_stereo(music, t0, *make_brass_stab(ch[1:], 0.28), gain=0.36 if is_peak else 0.26)
            add_stereo(music, t0 + 1.0, *make_brass_stab(ch[1:], 0.22), gain=0.28 if is_peak else 0.20)
            add_stereo(fx, t0, *crash, gain=0.36 if is_peak else 0.26)

        # 5. PLAYFUL CATCHY MARIMBA / BELL MELODY HOOK!
        if not is_intro:
            for step, deg in melody_steps:
                ts = t0 + step * SIXTEENTH
                if is_cta and ts > 33.6:
                    continue
                note = mel[(deg + (bar % 2)) % len(mel)]
                if is_peak and step in (6, 14):
                    note *= 2.0
                add_stereo(music, ts, *make_marimba_hook(note, 0.17),
                           gain=0.32 if is_peak else 0.24, pan=np.sin(step * 0.7) * 0.42)

    music *= pump[:, None]
    i_end = int(34.0 * SR)
    music[i_end:, :] /= np.maximum(pump[i_end:, None], 0.4) * 0.9

    # -----------------------------------------------------------------------
    # FRAME-LOCKED BOTOGETHER UI FOLEY (100% synced to Botogether's 9 acts!)
    # -----------------------------------------------------------------------
    # Act 1 buddy bounce pop (0.15s)
    add_stereo(fx, 0.15, *make_marimba_hook(622.25, 0.22), gain=0.35)
    add_stereo(fx, 0.32, *make_marimba_hook(783.99, 0.26), gain=0.32)

    # Act 2 light-mode composer typing (2.7s..5.1s) + macOS click ↑ at 5.60s!
    for i in range(22):
        add_stereo(fx, 2.75 + i * 0.10, *make_key_tap(0.96 + (i % 5) * 0.04), gain=0.28, pan=(i % 3 - 1) * 0.12)
    add_stereo(fx, 5.60, *click, gain=0.96)
    add_stereo(fx, 5.75, *make_whoosh(0.35, True), gain=0.40)

    # Act 4 Group Chat "Inspect Diff ->" click at 11.20s!
    add_stereo(fx, 11.20, *click, gain=0.92)
    add_stereo(fx, 11.75, *make_whoosh(0.32, True), gain=0.32)

    # Act 6 "Accept Delivery ✓" click at 17.85s + joyful chime!
    add_stereo(fx, 17.85, *click, gain=0.98)
    add_stereo(fx, 17.92, *make_marimba_hook(783.99, 0.35), gain=0.36)
    add_stereo(fx, 18.02, *make_marimba_hook(932.33, 0.42), gain=0.36)

    # Act 7 Giant Wipe Handle grab at 22.90s -> smooth paper-wipe whooshes!
    add_stereo(fx, 22.90, *click, gain=0.95)
    add_stereo(fx, 23.00, *make_whoosh(0.70, True), gain=0.42)
    add_stereo(fx, 24.80, *make_whoosh(0.58, False), gain=0.40)

    # Act 8A: 6 rapid 0.25s tactile strobe pops (26.50..27.75s)!
    for k in range(6):
        add_stereo(fx, 26.50 + k * 0.25, *click, gain=0.72, pan=(k % 2 - 0.5) * 0.48)
    add_stereo(fx, 28.00, *make_whoosh(0.60, True), gain=0.44)

    # Act 9: Giant #2563EB "Start for Free" click at 33.80s + joyful triumphant chime!
    add_stereo(fx, 33.80, *click, gain=1.08)
    add_stereo(fx, 33.83, *make_marimba_hook(622.25, 0.6), gain=0.38)
    add_stereo(fx, 33.88, *make_marimba_hook(783.99, 0.7), gain=0.38)
    add_stereo(fx, 33.94, *make_marimba_hook(932.33, 0.8), gain=0.40)

    buf = drums * 0.90 + music * 0.92 + fx * 0.88
    buf[:, 0] = biquad_hp(buf[:, 0], 26.0)
    buf[:, 1] = biquad_hp(buf[:, 1], 26.0)

    buf = np.tanh(buf * 1.24)
    peak = np.max(np.abs(buf))
    if peak > 0:
        buf *= (0.94 / peak)
    fade_n = int(0.22 * SR)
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
    print(f"Synthesized 36.00s Nu-Disco Funk 120 BPM score -> {args.out} (peak={np.max(np.abs(audio)):.3f}, rms={rms:.3f})")


if __name__ == "__main__":
    main()
