#!/usr/bin/env python3
"""
High-Energy, Pumping 120 BPM Electronic Keynote / Electro-House Score (36.00s @ 48kHz Stereo)
Tailored frame-for-frame to OpenPencil v3 Director's Cut (2,160 frames @ 60fps).

Features:
- Sub-punchy trailer kick + true sidechain ducking on supersaws & bass
- Driving 16th-note rolling synth bassline + stereo 7-voice detuned supersaw stabs
- Crisp layered clap/snare + 16th-note percussion + open-hat drive
- Tension risers, snare-build rolls, sub impacts & crash cymbals on exact scene drops
- Frame-locked UI foley: marquee drag, macro prompt typing, CLI keystrokes, wipe whooshes & giant CTA hit
"""
import argparse
import numpy as np
import wave

SR = 48000
DUR = 36.0
N = int(SR * DUR)
BEAT = 0.500   # 120 BPM -> 30 frames @ 60fps
BAR = 2.000    # 4 beats -> 120 frames @ 60fps
SIXTEENTH = 0.125

rng = np.random.default_rng(20261128)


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
    # Fast vectorized FFT low-pass filter (ultra-clean & 50x faster than Python loop)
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
    n = rng.standard_normal(ln)
    return biquad_hp(biquad_lp(n, hi_hz), lo_hz)


def make_kick(punch=1.0):
    ln = int(SR * 0.28)
    t = np.arange(ln) / SR
    f = 42.0 + 138.0 * np.exp(-t / 0.017) + 45.0 * np.exp(-t / 0.055)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.115)
    sub = np.sin(2 * np.pi * 45.0 * t) * np.exp(-t / 0.16) * 0.35
    click = band_noise(ln, 1200.0, 6500.0) * np.exp(-t / 0.0035) * 0.42 * punch
    s = np.tanh((body * 1.45 + sub + click) * 1.25)
    return s, s


def make_snare_clap():
    ln = int(SR * 0.22)
    t = np.arange(ln) / SR
    # Layered punchy 200Hz snare tone + wide crisp stereo clap
    tone = np.sin(2 * np.pi * (185.0 + 75.0 * np.exp(-t / 0.014)) * t) * np.exp(-t / 0.048) * 0.65
    nl = band_noise(ln, 900.0, 9500.0)
    nr = band_noise(ln, 900.0, 9500.0)
    env = np.zeros(ln)
    for ms, a, dec in [(0.0, 0.80, 0.009), (7.5, 0.92, 0.012), (15.0, 1.0, 0.058)]:
        d = int(ms * SR / 1000.0)
        env[d:] += a * np.exp(-(np.arange(ln - d) / SR) / dec)
    sl = np.tanh((tone + nl * env * 1.05) * 1.2)
    sr = np.tanh((tone + nr * env * 1.05) * 1.2)
    return sl, sr


def make_hat(open_hat=False):
    ln = int(SR * (0.22 if open_hat else 0.045))
    t = np.arange(ln) / SR
    nl = band_noise(ln, 6800.0, 16000.0)
    nr = band_noise(ln, 6800.0, 16000.0)
    env = np.exp(-t / (0.082 if open_hat else 0.012))
    return nl * env * 0.58, nr * env * 0.58


def make_crash(dur=1.4):
    ln = int(SR * dur)
    t = np.arange(ln) / SR
    nl = band_noise(ln, 3800.0, 16500.0)
    nr = band_noise(ln, 3800.0, 16500.0)
    env = (1.0 - np.exp(-t / 0.004)) * np.exp(-t / 0.44)
    return nl * env * 0.42, nr * env * 0.42


def make_sub_impact(dur=0.85):
    ln = int(SR * dur)
    t = np.arange(ln) / SR
    f = 34.0 + 76.0 * np.exp(-t / 0.085)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.34)
    boom = band_noise(ln, 80.0, 420.0) * np.exp(-t / 0.14) * 0.35
    s = np.tanh((body * 1.35 + boom) * 1.25)
    return s, s


def make_riser(dur=1.5):
    ln = int(SR * dur)
    t = np.arange(ln) / SR
    u = t / dur
    # Pitch-rising stereo supersaw + sweeping filtered white noise
    f = 220.0 * (2.0 ** (u * 2.2))
    ph = 2 * np.pi * np.cumsum(f) / SR
    saw_l = np.sin(ph) * 0.4 + np.sin(ph * 2.005) * 0.25 + np.sin(ph * 3.01) * 0.15
    saw_r = np.sin(ph * 0.996) * 0.4 + np.sin(ph * 1.995) * 0.25 + np.sin(ph * 2.99) * 0.15
    nl = band_noise(ln, 600.0, 11000.0) * (u ** 2.2) * 0.65
    nr = band_noise(ln, 600.0, 11000.0) * (u ** 2.2) * 0.65
    env = (u ** 1.9) * np.minimum(1.0, (dur - t) / 0.02)
    return (saw_l * 0.45 + nl) * env, (saw_r * 0.45 + nr) * env


def make_rolling_bass(freq, dur=0.14, accent=1.0):
    """Fat rolling 16th-note electro-house saw bass."""
    ln = int(SR * dur)
    t = np.arange(ln) / SR
    # Rich sawtooth via additive harmonics (up to 8th) with fast filter-like harmonic decay
    s = np.zeros(ln)
    for h in range(1, 9):
        dec = max(0.015, 0.095 / (h ** 0.7))
        s += (1.0 / h) * np.sin(2 * np.pi * freq * h * t) * (0.35 + 0.65 * np.exp(-t / dec))
    sub = np.sin(2 * np.pi * freq * t) * 0.65
    env = (1.0 - np.exp(-t / 0.002)) * np.exp(-t / (0.095 * (0.9 + 0.25 * accent)))
    out = np.tanh((s * 0.85 + sub) * env * (1.35 + 0.25 * accent))
    return out, out


def make_supersaw_chord(freqs, dur, bright=1.0):
    """Wide, detuned 7-voice stereo supersaw anthem chord."""
    ln = int(SR * dur)
    t = np.arange(ln) / SR
    sl = np.zeros(ln)
    sr = np.zeros(ln)
    detunes = [-0.009, -0.005, -0.002, 0.0, 0.002, 0.005, 0.009]
    for f in freqs:
        for idx, d in enumerate(detunes):
            ff = f * (1.0 + d)
            # Crisp 6-harmonic saw
            v = (
                np.sin(2 * np.pi * ff * t) * 0.55 +
                np.sin(2 * np.pi * ff * 2 * t) * 0.30 * bright +
                np.sin(2 * np.pi * ff * 3 * t) * 0.20 * bright +
                np.sin(2 * np.pi * ff * 4 * t) * 0.14 * bright +
                np.sin(2 * np.pi * ff * 5 * t) * 0.09 * bright
            )
            if idx % 2 == 0:
                sl += v
            else:
                sr += v
    norm = len(freqs) * 3.5
    sl /= norm; sr /= norm
    env = np.clip(np.minimum(1.0, t / 0.018) * np.minimum(1.0, (dur - t) / 0.08), 0.0, 1.0)
    return np.tanh(sl * env * 1.45), np.tanh(sr * env * 1.45)


def make_lead_arp(freq, dur=0.16, bright=1.0):
    """Piercing bright festival electro-lead / pluck."""
    ln = int(SR * dur)
    t = np.arange(ln) / SR
    s1 = (
        np.sin(2 * np.pi * freq * t) * 0.60 +
        np.sin(2 * np.pi * freq * 2.002 * t) * 0.38 * bright * np.exp(-t / 0.07) +
        np.sin(2 * np.pi * freq * 3.0 * t) * 0.24 * bright * np.exp(-t / 0.045) +
        np.sin(2 * np.pi * freq * 4.0 * t) * 0.14 * bright * np.exp(-t / 0.03)
    )
    s2 = (
        np.sin(2 * np.pi * freq * 0.997 * t) * 0.60 +
        np.sin(2 * np.pi * freq * 1.996 * t) * 0.38 * bright * np.exp(-t / 0.07) +
        np.sin(2 * np.pi * freq * 2.995 * t) * 0.24 * bright * np.exp(-t / 0.045)
    )
    env = (1.0 - np.exp(-t / 0.002)) * np.exp(-t / 0.085)
    return np.tanh(s1 * env * 1.4), np.tanh(s2 * env * 1.4)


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
    s = (np.sin(2 * np.pi * (280 * pitch) * t) * np.exp(-t / 0.005) * 0.55 +
         band_noise(ln, 1000.0, 5200.0) * np.exp(-t / 0.0028) * 0.50)
    return s, s * 0.96


def make_whoosh(dur=0.42, up=True):
    ln = int(SR * dur); t = np.arange(ln) / SR
    u = t / dur
    f0, f1 = (280.0, 1680.0) if up else (1480.0, 300.0)
    f = f0 + (f1 - f0) * (u ** 1.4)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.30
    n = band_noise(ln, 800.0, 7500.0) * 0.40
    env = np.sin(np.pi * u) ** 1.4
    return (s + n) * env, (s * 0.92 + n) * env


def synth_master():
    drums = np.zeros((N, 2), dtype=np.float64)
    music = np.zeros((N, 2), dtype=np.float64)
    fx = np.zeros((N, 2), dtype=np.float64)

    kick = make_kick(1.2)
    kick_max = make_kick(1.5)
    snare = make_snare_clap()
    hh_c = make_hat(False)
    hh_o = make_hat(True)
    crash = make_crash(1.5)
    impact = make_sub_impact(0.9)
    click = make_mouse_click()

    # High-energy anthem progression in F# minor / D / A / E (modern Silicon Valley launch energy!)
    chords = [
        (46.25, [185.00, 220.00, 277.18, 329.63, 369.99], [369.99, 440.00, 554.37, 659.25, 739.99]),  # F#m7
        (36.71, [146.83, 185.00, 220.00, 277.18, 293.66], [293.66, 369.99, 440.00, 554.37, 659.25]),  # Dmaj9
        (55.00, [220.00, 277.18, 329.63, 415.30, 440.00], [440.00, 554.37, 659.25, 830.61, 880.00]),  # Amaj7
        (41.20, [164.81, 207.65, 246.94, 329.63, 369.99], [329.63, 415.30, 493.88, 659.25, 739.99]),  # Eadd9
    ]

    # True 120 BPM sidechain pump envelope (ducks music sharply on every 1/4 beat kick!)
    t_all = np.arange(N) / SR
    beat_phase = (t_all % BEAT) / BEAT
    # Sharp duck at beat start -> fast pumping recovery
    pump_env = 0.26 + 0.74 * (1.0 - np.exp(-beat_phase / 0.22))

    # 18 bars (0.0s .. 36.0s)
    for bar in range(18):
        t0 = bar * BAR
        bf, ch, arp = chords[bar % 4]

        # Bar 17 (34.0-36.0s): Epic closing anthem chord + sub tail
        if bar == 17:
            add_stereo(music, t0, *make_supersaw_chord([185.00, 277.18, 369.99, 440.00, 554.37], 2.0, bright=0.85), gain=0.42)
            add_stereo(fx, t0, *crash, gain=0.45)
            add_stereo(fx, t0, *impact, gain=0.65)
            break

        # Energy curve mapped directly to OpenPencil v3's 9 Worlds!
        # Bar 0-1 (0-4s): Kinetic Marquee + Prompt buildup (punchy pulse)
        # Bar 2 (4-6s): Snare build + riser -> MASSIVE DROP at 6.0s (Act 3 Drone Flyover!)
        # Bar 3-4 (6-10s): FULL DROP (Drone Flyover across 6 apps!)
        # Bar 5-6 (10-14s): Driving tech groove (CLI <-> Pricing live mutation!)
        # Bar 7-8 (14-18s): High-momentum groove (Real demo.mp4 + Compiler launch!)
        # Bar 9-10 (18-22s): Melodic overdrive (Multi-target compiler -> Wipe intro!)
        # Bar 11-12 (22-26s): Full energy + massive riser at bar 12 (24-26s)!
        # Bar 13 (26-28s): MAXIMUM OVERDRIVE STROBE DROP (0.25s 6-Archetype Strobe!)
        # Bar 14 (28-30s): Soaring 3D Exploded .op Stack Anthem!
        # Bar 15-16 (30-34s): Punchy 3-word climax + Giant Export Code Click!
        is_build = bar in (2, 12)
        is_drop = bar in (3, 4, 7, 8, 9, 10, 11, 13, 14, 15)
        is_max = bar in (13, 14)
        is_cta = (bar == 16)

        # 1. WIDE SUPERSAW ANTHEM CHORDS (sidechain-pumped!)
        saw_gain = 0.44 if is_max else (0.36 if is_drop else (0.26 if not is_cta else 0.34))
        saw_bright = 1.15 if is_max else (0.95 if is_drop else 0.72)
        add_stereo(music, t0, *make_supersaw_chord(ch, BAR * 1.02, bright=saw_bright), gain=saw_gain)

        # 2. DRIVING 4-ON-THE-FLOOR KICK + LAYERED CLAP/SNARE + 16TH HATS
        if bar == 0:
            # Immediate punchy intro kick so energy grabs viewer from 0.0s!
            for kb in [0.0, 0.5, 1.0, 1.5]:
                add_stereo(drums, t0 + kb, *kick, gain=0.68)
            add_stereo(drums, t0 + 1.5, *snare, gain=0.45)
        elif is_cta:
            for kb in [0.0, 0.5, 1.0, 1.5]:
                if t0 + kb <= 33.6:
                    add_stereo(drums, t0 + kb, *kick_max, gain=0.82)
            add_stereo(drums, t0 + 0.5, *snare, gain=0.58)
            add_stereo(drums, t0 + 1.5, *snare, gain=0.62)
        else:
            for kb in [0.0, 0.5, 1.0, 1.5]:
                add_stereo(drums, t0 + kb, *(kick_max if is_max else kick), gain=0.92 if is_max else 0.82)
            add_stereo(drums, t0 + 0.5, *snare, gain=0.64 if is_drop else 0.50)
            add_stereo(drums, t0 + 1.5, *snare, gain=0.70 if is_drop else 0.55)

        # Snare roll builds at the end of build bars (Bar 2 -> 6s drop, Bar 12 -> 26s strobe!)
        if is_build:
            for s in range(8, 16):
                add_stereo(drums, t0 + s * SIXTEENTH, *snare, gain=0.25 + (s - 8) * 0.085)
            add_stereo(fx, t0 + 0.5, *make_riser(1.5), gain=0.46)

        # Crisp 16th-note driving hats & off-beat open hats
        for s in range(16):
            ts = t0 + s * SIXTEENTH
            if is_cta and ts > 33.6:
                continue
            if s % 4 == 2:
                add_stereo(drums, ts, *hh_o, gain=0.34 if is_drop else 0.24, pan=0.18)
            elif s % 2 == 1:
                add_stereo(drums, ts, *hh_c, gain=0.20 if is_drop else 0.13, pan=-0.22)
            elif is_max:
                add_stereo(drums, ts, *hh_c, gain=0.16, pan=0.22)

        # 3. ROLLING 16TH-NOTE ELECTRO BASSLINE (off-beat & octave jumps!)
        for s in range(16):
            ts = t0 + s * SIXTEENTH
            if is_cta and ts > 33.6:
                continue
            if s % 4 == 0 and bar > 0:
                continue  # Leave clean pocket for kick transient!
            oct_mul = 2.0 if (s % 4 == 2 or (is_max and s % 2 == 1)) else 1.0
            bass_g = 0.56 if is_max else (0.48 if is_drop else 0.36)
            add_stereo(music, ts, *make_rolling_bass(bf * oct_mul, 0.13, accent=1.2 if s % 4 == 2 else 0.8), gain=bass_g)

        # 4. SOARING 16TH-NOTE ELECTRO ARPEGGIO / FESTIVAL LEAD!
        arp_step_count = 16 if (is_drop or is_max) else 8
        arp_dt = BAR / arp_step_count
        pattern = [0, 2, 1, 3, 4, 3, 2, 1, 0, 3, 2, 4, 3, 4, 2, 1]
        for s in range(arp_step_count):
            ts = t0 + s * arp_dt
            if is_cta and ts > 33.6:
                continue
            note = arp[pattern[s % len(pattern)] % len(arp)]
            if is_max and s % 4 == 3:
                note *= 2.0
            ag = 0.32 if is_max else (0.24 if is_drop else 0.16)
            add_stereo(music, ts, *make_lead_arp(note, 0.15, bright=1.2 if is_max else 0.9),
                       gain=ag, pan=np.sin(s * 0.9) * 0.42)

        # 5. CRASH + SUB IMPACT ON BIG SCENE DROPS!
        if bar in (3, 5, 7, 11, 13, 14):
            add_stereo(fx, t0, *crash, gain=0.46 if is_max else 0.34)
            add_stereo(fx, t0, *impact, gain=0.58 if is_max else 0.42)

    # Apply true 120 BPM sidechain pump to the music bus (leaving drums & clicks 100% crisp!)
    music *= pump_env[:, None]
    # Keep bar 17 closing tail un-pumped so it rings out grandly
    i_end = int(34.0 * SR)
    music[i_end:, :] /= np.maximum(pump_env[i_end:, None], 0.25) * 0.85

    # -----------------------------------------------------------------------
    # FRAME-EXACT OPENPENCIL V3 UI FOLEY & TRANSITION WHOOSHES
    # -----------------------------------------------------------------------
    # Act 1: Vector marquee drag whoosh (0.15s) + lock click (1.20s)
    add_stereo(fx, 0.15, *make_whoosh(0.55, True), gain=0.34)
    add_stereo(fx, 1.20, *click, gain=0.72)

    # Act 2: Macro prompt typing (2.7s..5.1s) + macOS click ↑ at 5.60s -> BOOM!
    for i in range(24):
        add_stereo(fx, 2.75 + i * 0.095, *make_key_tap(0.95 + (i % 5) * 0.04), gain=0.28, pan=(i % 3 - 1) * 0.12)
    add_stereo(fx, 5.60, *click, gain=0.95)
    add_stereo(fx, 5.72, *make_whoosh(0.32, True), gain=0.45)

    # Act 4: CLI rapid typing (10.1s..13.0s) + button click at 11.20s!
    for i in range(18):
        add_stereo(fx, 10.15 + i * 0.085, *make_key_tap(1.02 + (i % 4) * 0.03), gain=0.25)
    add_stereo(fx, 11.20, *click, gain=0.90)
    add_stereo(fx, 11.88, *make_whoosh(0.35, True), gain=0.38)

    # Act 6: Compiler tab clicks at 17.85s (SwiftUI) and 19.60s (Flutter)
    add_stereo(fx, 17.85, *click, gain=0.92)
    add_stereo(fx, 17.95, *make_whoosh(0.38, True), gain=0.36)
    add_stereo(fx, 19.60, *click, gain=0.86)

    # Act 7: Giant Before/After Wipe Handle grab at 22.90s -> smooth sweep whooshes!
    add_stereo(fx, 22.90, *click, gain=0.95)
    add_stereo(fx, 23.00, *make_whoosh(0.75, True), gain=0.48)
    add_stereo(fx, 24.80, *make_whoosh(0.60, False), gain=0.45)

    # Act 8A: 6 rapid 0.25s strobe punch hits (26.50..27.75s)!
    for k in range(6):
        add_stereo(fx, 26.50 + k * 0.25, *click, gain=0.72, pan=(k % 2 - 0.5) * 0.5)
    add_stereo(fx, 28.00, *make_whoosh(0.65, True), gain=0.50)

    # Act 9: Giant #1FA2DF Export Code Click at exact 33.80s + triumphant bright chord!
    add_stereo(fx, 33.80, *click, gain=1.08)
    add_stereo(fx, 33.82, *make_lead_arp(554.37, 0.8, 1.2), gain=0.38)
    add_stereo(fx, 33.86, *make_lead_arp(659.25, 0.8, 1.2), gain=0.34)
    add_stereo(fx, 33.90, *make_lead_arp(739.99, 1.0, 1.2), gain=0.36)

    buf = drums * 0.92 + music * 0.88 + fx * 0.90
    buf[:, 0] = biquad_hp(buf[:, 0], 26.0)
    buf[:, 1] = biquad_hp(buf[:, 1], 26.0)

    # Punchy broadcast mastering limiter (soft saturation -> loud, clean, zero harsh clip)
    buf = np.tanh(buf * 1.28)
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
    print(f"Synthesized 36.00s HYPE 120 BPM score -> {args.out} (peak={np.max(np.abs(audio)):.3f}, rms={rms:.3f})")


if __name__ == "__main__":
    main()
