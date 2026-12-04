#!/usr/bin/env python3
"""
Synthesizes paired boutique studio soundtracks & frame-synced tactile foley for
GitHub Repo Showcase Films (30.00s 16:9 Director's Cut + 6.00s 2x3 Showcase Grid).

Warm Rhodes electric piano + bright Kalimba arpeggios + soft felt groove +
frame-exact pops, whooshes, chat pings, and warm darkroom sub-cut at m738 (24.60s).
"""
import argparse
import math
import wave
import numpy as np

SR = 48000

KEY_SEMITONES = {"C": -7, "D": -5, "E": -3, "F": -2, "G": 0, "A": 2}


def mix(buf, t0, sig, gain=1.0, pan=0.0):
    i0 = int(round(t0 * SR))
    if i0 < 0 or i0 >= len(buf):
        return
    i1 = min(len(buf), i0 + len(sig))
    s = sig[: i1 - i0] * gain
    lg = math.cos((pan + 1.0) * math.pi / 4.0)
    rg = math.sin((pan + 1.0) * math.pi / 4.0)
    buf[i0:i1, 0] += s * lg
    buf[i0:i1, 1] += s * rg


def rhodes(freq, dur=1.5):
    n = int(SR * dur)
    t = np.linspace(0, dur, n, endpoint=False)
    env = (1.0 - np.exp(-t * 90.0)) * np.exp(-t * 1.75)
    tine_env = (1.0 - np.exp(-t * 280.0)) * np.exp(-t * 20.0)
    body = (np.sin(2 * np.pi * freq * t) +
            0.20 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t * 3.0) +
            0.05 * np.sin(2 * np.pi * freq * 3.0 * t) * np.exp(-t * 5.2))
    tine = 0.14 * np.sin(2 * np.pi * freq * 6.98 * t) * tine_env
    return (body * env + tine) * (1.0 + 0.04 * np.sin(2 * np.pi * 4.0 * t))


def kalimba(freq, dur=0.36):
    n = int(SR * dur)
    t = np.linspace(0, dur, n, endpoint=False)
    env = (1.0 - np.exp(-t * 360.0)) * np.exp(-t * 11.0)
    return (np.sin(2 * np.pi * freq * t) * env +
            0.24 * np.sin(2 * np.pi * freq * 3.99 * t) * np.exp(-t * 38.0))


def bass(freq, dur=0.52):
    n = int(SR * dur)
    t = np.linspace(0, dur, n, endpoint=False)
    env = (1.0 - np.exp(-t * 75.0)) * np.exp(-t * 4.0)
    return (np.sin(2 * np.pi * freq * t) + 0.24 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t * 6.5)) * env


def felt_kick(dur=0.17):
    n = int(SR * dur)
    t = np.linspace(0, dur, n, endpoint=False)
    f = 102.0 * np.exp(-t * 28.0) + 48.0
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * (1.0 - np.exp(-t * 170.0)) * np.exp(-t * 16.0)


def shaker(seed=0, dur=0.05):
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    t = np.linspace(0, dur, n, endpoint=False)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    spec = np.fft.rfft(rng.standard_normal(n))
    out = np.fft.irfft(spec * np.exp(-0.5 * ((freqs - 7200.0) / 2400.0) ** 2), n=n)
    out /= (np.max(np.abs(out)) + 1e-9)
    return out * (1.0 - np.exp(-t * 180.0)) * np.exp(-t * 50.0)


def rim(dur=0.04):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    return (np.sin(2 * np.pi * 880 * t) + 0.45 * np.sin(2 * np.pi * 1760 * t)) * np.exp(-t * 98.0)


def pop(f0=240.0, f1=580.0, dur=0.085):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    ph = 2 * np.pi * np.cumsum(f0 + (f1 - f0) * (1.0 - np.exp(-t * 34.0))) / SR
    return np.sin(ph) * np.sin(np.minimum(1.0, t / 0.008) * np.pi / 2.0) * np.exp(-t * 32.0)


def whoosh(dur=0.25, fc=920.0):
    rng = np.random.default_rng(31)
    n = int(SR * dur)
    t = np.linspace(0, dur, n, endpoint=False)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    spec = np.fft.rfft(rng.standard_normal(n))
    out = np.fft.irfft(spec * np.exp(-0.5 * ((freqs - fc) / 480.0) ** 2), n=n)
    out /= (np.max(np.abs(out)) + 1e-9)
    return out * (np.sin(np.pi * t / dur) ** 1.5)


def warm_sub_cut():
    dur = 0.95
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    sub = np.sin(2 * np.pi * np.cumsum(88.0 * np.exp(-t * 2.2) + 49.0) / SR) * (1.0 - np.exp(-t * 85.0)) * np.exp(-t * 3.0)
    rng = np.random.default_rng(88)
    snap = (rng.standard_normal(len(t)) * np.exp(-t * 105.0) * 0.45 +
            np.sin(2 * np.pi * 720 * t) * np.exp(-t * 70.0) * 0.45)
    return sub * 0.85 + snap * 0.4


def add_music(buf, dur_sec, bpm=112.0, transpose=1.0, is_full=True):
    beat = 60.0 / bpm
    chords = [
        (98.00,  [196.00, 246.94, 293.66, 369.99, 440.00]),
        (82.41,  [164.81, 246.94, 293.66, 369.99, 392.00]),
        (65.41,  [130.81, 196.00, 246.94, 329.63, 392.00]),
        (73.42,  [146.83, 220.00, 246.94, 329.63, 369.99]),
    ]
    arps = [
        [392.00, 493.88, 587.33, 739.99, 587.33, 493.88, 880.00, 739.99],
        [329.63, 392.00, 493.88, 587.33, 739.99, 587.33, 493.88, 392.00],
        [261.63, 329.63, 392.00, 493.88, 659.25, 493.88, 392.00, 329.63],
        [293.66, 369.99, 440.00, 493.88, 659.25, 587.33, 493.88, 440.00],
    ]
    bar_dur = 4 * beat
    stop_t = 24.4 if is_full else dur_sec

    for bar in range(int(math.ceil(stop_t / bar_dur))):
        bt0 = bar * bar_dur
        if bt0 >= stop_t:
            break
        bf0, notes0 = chords[bar % 4]
        bf = bf0 * transpose
        notes = [f * transpose for f in notes0]
        arp = [f * transpose for f in arps[bar % 4]]

        if is_full:
            intro = bt0 < 2.5
            chat = bt0 >= 19.5
            cg = 0.14 if intro else (0.12 if chat else 0.17)
            ag = 0.08 if intro else (0.06 if chat else 0.10)
            drums = (not intro) and (bt0 < 24.0)
            ds = 0.55 if chat else 1.0
        else:
            cg, ag, drums, ds = 0.17, 0.10, True, 0.9

        for idx, nf in enumerate(notes):
            mix(buf, bt0 + idx * 0.017, rhodes(nf, bar_dur * 0.95), gain=cg / len(notes) * 2.2, pan=(idx - 2) * 0.14)
        if not (is_full and bt0 < 2.5):
            for idx, nf in enumerate(notes[1:4]):
                ts = bt0 + 2.5 * beat + idx * 0.014
                if ts < stop_t:
                    mix(buf, ts, rhodes(nf, 0.85), gain=cg * 0.4, pan=(idx - 1) * 0.2)
        if drums:
            mix(buf, bt0, bass(bf, 0.65), gain=0.19 * ds)
            if bt0 + 2 * beat < stop_t:
                mix(buf, bt0 + 2 * beat, bass(bf * (1.5 if bar % 2 == 1 else 1.0), 0.5), gain=0.14 * ds)
        for step in range(8):
            ts = bt0 + step * (beat * 0.5)
            if ts >= stop_t:
                break
            if step in (0, 2, 3, 5, 6, 7):
                vel = 1.0 if step in (0, 3, 6) else 0.65
                mix(buf, ts, kalimba(arp[step], 0.32), gain=ag * vel, pan=math.sin(step * 0.9) * 0.35)
        if drums:
            for b in range(4):
                tb = bt0 + b * beat
                if tb >= stop_t:
                    break
                if b in (0, 2):
                    mix(buf, tb, felt_kick(), gain=0.22 * ds)
                if b in (1, 3):
                    mix(buf, tb, rim(), gain=0.075 * ds, pan=0.18)
                mix(buf, tb + 0.5 * beat, shaker(bar * 8 + b), gain=0.048 * ds, pan=-0.22)


def write_wav(path, buf, gain_peak=0.86):
    buf = np.tanh(buf * 1.12)
    buf = buf / (np.max(np.abs(buf)) + 1e-9) * gain_peak
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes((buf * 32767.0).astype(np.int16).tobytes())


def build_30s(out_wav, bpm=112.0, transpose=1.0):
    dur = 30.0
    buf = np.zeros((int(SR * dur), 2), dtype=np.float64)
    add_music(buf, dur, bpm=bpm, transpose=transpose, is_full=True)

    # Beat 1: Mascot bounce + stamp pop
    mix(buf, 8 / 30, pop(200, 470, 0.09), gain=0.26, pan=-0.12)
    mix(buf, 26 / 30, pop(260, 540, 0.08), gain=0.20, pan=0.05)
    mix(buf, 42 / 30, whoosh(0.24, 1100), gain=0.11, pan=0.22)
    mix(buf, 62 / 30, pop(350, 820, 0.09), gain=0.30)

    # Beat 2 & 3: Headline words + Pill spring open
    mix(buf, 84 / 30, pop(380, 680, 0.06), gain=0.12, pan=-0.2)
    mix(buf, 93 / 30, pop(440, 760, 0.06), gain=0.12, pan=0.2)
    mix(buf, 182 / 30, whoosh(0.22, 980), gain=0.15)
    mix(buf, 184 / 30, pop(300, 700, 0.09), gain=0.25)

    # Beat 4: 4 Showcase Cards stagger + 4 spotlight focus bells
    for i, f0 in enumerate([280, 330, 390, 450]):
        mix(buf, (250 + i * 5) / 30, pop(f0, f0 * 1.85, 0.075), gain=0.19, pan=-0.3 + i * 0.2)
    for i, kf in enumerate([587.33, 659.25, 739.99, 880.00]):
        mix(buf, (272 + i * 32) / 30, kalimba(kf * transpose, 0.32), gain=0.17, pan=-0.25 + i * 0.17)

    # Beat 5A & 5B: Vertical Trio + Flagship Detail Swish
    mix(buf, 414 / 30, whoosh(0.26, 820), gain=0.15)
    for i in range(3):
        mix(buf, (416 + i * 6) / 30, pop(260 + i * 70, 560 + i * 90, 0.08), gain=0.20, pan=-0.25 + i * 0.25)
    mix(buf, 506 / 30, whoosh(0.24, 1250), gain=0.14)
    mix(buf, 514 / 30, whoosh(0.42, 1450) * 0.7, gain=0.13)

    # Beat 6: macOS Window Chat Bubbles + Zoom + Live Output Card
    mix(buf, 588 / 30, whoosh(0.22, 760), gain=0.12)
    mix(buf, 594 / 30, pop(460, 880, 0.07), gain=0.20, pan=0.22)
    mix(buf, 612 / 30, pop(320, 620, 0.07), gain=0.18, pan=-0.20)
    mix(buf, 632 / 30, whoosh(0.30, 660), gain=0.12)
    mix(buf, 644 / 30, pop(460, 880, 0.07), gain=0.20, pan=0.22)
    mix(buf, 666 / 30, pop(280, 640, 0.09), gain=0.24, pan=-0.12)
    mix(buf, 694 / 30, pop(340, 660, 0.07), gain=0.18, pan=-0.18)

    # Beats 7-8: Warm Espresso Darkroom Cut (m738 = 24.60s) + Resolving Chord
    mix(buf, 738 / 30, warm_sub_cut(), gain=0.40)
    for idx, nf in enumerate([196.00, 246.94, 293.66, 369.99, 440.00, 587.33]):
        mix(buf, 739 / 30 + idx * 0.024, rhodes(nf * transpose, 3.2), gain=0.12, pan=(idx - 2.5) * 0.14)
    mix(buf, 756 / 30, whoosh(0.24, 980), gain=0.11)
    mix(buf, 826 / 30, pop(320, 680, 0.085), gain=0.20)
    for idx, nf in enumerate([392.00, 493.88, 587.33, 739.99]):
        mix(buf, 828 / 30 + idx * 0.028, rhodes(nf * transpose, 2.4), gain=0.10, pan=(idx - 1.5) * 0.18)

    fade_n = int(SR * 0.7)
    buf[-fade_n:, :] *= np.linspace(1.0, 0.0, fade_n)[:, None]
    write_wav(out_wav, buf, 0.86)
    print(f"Synthesized 30.00s repo showcase soundtrack -> {out_wav}")


def build_6s_grid(out_wav, bpm=112.0, transpose=1.0):
    dur = 6.0
    buf = np.zeros((int(SR * dur), 2), dtype=np.float64)
    add_music(buf, dur, bpm=bpm, transpose=transpose, is_full=False)
    for i, tp in enumerate([0.27, 1.10, 2.15, 3.20, 4.30, 5.15]):
        mix(buf, tp, pop(300 + i * 35, 620 + i * 45, 0.07), gain=0.12)
    fi, fo = int(SR * 0.08), int(SR * 0.35)
    buf[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    buf[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
    write_wav(out_wav, buf, 0.85)
    print(f"Synthesized 6.00s 2x3 grid soundtrack -> {out_wav}")


def main():
    ap = argparse.ArgumentParser(description="Synthesize paired 30s HD + 6s 2x3 grid repo showcase WAV tracks.")
    ap.add_argument("--out30", required=True, help="Output 30.00s stereo WAV")
    ap.add_argument("--out6", required=True, help="Output 6.00s grid stereo WAV")
    ap.add_argument("--bpm", type=float, default=112.0)
    ap.add_argument("--key", choices=list(KEY_SEMITONES.keys()), default="G")
    args = ap.parse_args()
    tr = 2.0 ** (KEY_SEMITONES[args.key] / 12.0)
    build_30s(args.out30, bpm=args.bpm, transpose=tr)
    build_6s_grid(args.out6, bpm=args.bpm, transpose=tr)


if __name__ == "__main__":
    main()
