#!/usr/bin/env python3
"""
Style 33 v2 (Story-First Director's Cut) — "Friday 18:00 · Escape the Week"
5-Act narrative soundtrack & frame-synced tactile foley (32.00s · 120.0 BPM · 16 Bars · F Major):
  Act 1 (0–6s):   17:59 office clock ticks -> 18:00 bell chime + inflation burst into warm F-major groove
  Act 2 (6–12s):  Suitcase drop squish + 3 rising packing plops + brass latch snap + launch whoosh
  Act 3 (12–18s): Soaring lush pads + soft pillowy cloud-parting whooshes
  Act 4 (18–25s): Brass key unlock click + warm lantern chord bloom + 3 clay chimney puffs
  Act 5 (25–32s): Crisp camera shutter click + peaceful golden-hour Rhodes & marimba resolve
"""
import os
import wave
import numpy as np

SR = 48000
BPM = 120.0
BEAT = 60.0 / BPM       # 0.500s
BAR = 4.0 * BEAT        # 2.000s
TOTAL_BARS = 16
DUR = TOTAL_BARS * BAR  # 32.000s (1,920 frames @ 60fps)
N = int(round(DUR * SR))

# F Major uplifting journey progression
CHORDS = [
    [53, 57, 60, 64, 67],  # Fmaj9
    [50, 53, 57, 60, 64],  # Dm9
    [46, 50, 53, 57, 60],  # Bbmaj9
    [48, 53, 55, 58, 62],  # C11/9
]
BASS_ROOTS = [41, 38, 34, 36]


def m2hz(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def add_stereo(buf: np.ndarray, t0: float, sig: np.ndarray, gain: float = 1.0, pan: float = 0.0):
    i0 = int(round(t0 * SR))
    if i0 >= len(buf) or len(sig) == 0:
        return
    if i0 < 0:
        sig = sig[-i0:]
        i0 = 0
    k = min(len(sig), len(buf) - i0)
    if k <= 0:
        return
    s = sig[:k] * gain
    p = float(np.clip(pan, -1.0, 1.0))
    buf[i0:i0 + k, 0] += s * np.sqrt(0.5 * (1.0 - p))
    buf[i0:i0 + k, 1] += s * np.sqrt(0.5 * (1.0 + p))


def rhodes(hz, dur=2.0):
    t = np.arange(int(dur * SR), dtype=np.float64) / SR
    sig = (
        np.sin(2.0 * np.pi * hz * t) * 0.72
        + np.sin(2.0 * np.pi * hz * 2.0 * t) * 0.20 * np.exp(-t * 2.8)
        + np.sin(2.0 * np.pi * hz * 3.0 * t) * 0.12 * np.exp(-t * 8.0)
        + np.sin(2.0 * np.pi * hz * 7.0 * t) * 0.08 * np.exp(-t * 32.0)
    )
    trem = 1.0 + 0.05 * np.sin(2.0 * np.pi * 4.0 * t)
    env = np.minimum(1.0, t / 0.008) * np.exp(-t * 1.1)
    fade = np.minimum(1.0, np.maximum(0.0, (dur - t) / 0.08))
    return sig * trem * env * fade


def marimba(hz, dur=0.55):
    t = np.arange(int(dur * SR), dtype=np.float64) / SR
    return (
        np.sin(2.0 * np.pi * hz * t) * np.exp(-t * 8.0)
        + np.sin(2.0 * np.pi * hz * 3.985 * t) * np.exp(-t * 28.0) * 0.24
    ) * np.minimum(1.0, t / 0.002)


def bass(hz, dur=0.55):
    t = np.arange(int(dur * SR), dtype=np.float64) / SR
    sig = np.sin(2.0 * np.pi * hz * t) * 0.82 + np.sin(2.0 * np.pi * hz * 2.0 * t) * 0.22 * np.exp(-t * 5.0)
    env = np.minimum(1.0, t / 0.008) * np.exp(-t * 2.5)
    fade = np.minimum(1.0, np.maximum(0.0, (dur - t) / 0.03))
    return np.tanh(sig * 1.15) * env * fade


def soft_kick(dur=0.20):
    t = np.arange(int(dur * SR), dtype=np.float64) / SR
    freq = 44.0 + 96.0 * np.exp(-t * 38.0)
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    return np.tanh(np.sin(ph) * 1.25) * np.minimum(1.0, t / 0.003) * np.exp(-t * 15.0)


def shaker(rng, dur=0.07, accent=False):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)
    hp = np.concatenate([[0.0, 0.0], np.diff(noise, n=2)]) * 0.42
    return hp * np.minimum(1.0, t / 0.005) * np.exp(-t * (26.0 if accent else 48.0))


def wood_tick(rng, dur=0.045, pitch=1.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    tone = np.sin(2.0 * np.pi * 880.0 * pitch * t) * 0.65 + np.sin(2.0 * np.pi * 1820.0 * pitch * t) * 0.35
    tick = rng.standard_normal(n) * np.exp(-t * 160.0) * 0.16
    return (tone * np.exp(-t * 68.0) + tick) * np.minimum(1.0, t / 0.001)


def warm_pad(midis, dur=2.2):
    t = np.arange(int(dur * SR), dtype=np.float64) / SR
    sig = np.zeros_like(t)
    for m in midis:
        hz = m2hz(m)
        sig += np.sin(2.0 * np.pi * hz * t) * 0.5 + np.sin(2.0 * np.pi * hz * 1.003 * t) * 0.25 + np.sin(2.0 * np.pi * hz * 0.997 * t) * 0.25
    u = t / dur
    return (sig / max(1, len(midis))) * (np.maximum(0.0, np.sin(np.pi * u)) ** 0.85)


# --- Story-Specific Tactile Foley ---

def foley_bell_chime(midi_notes=(77, 81, 84), dur=1.2):
    """Joyful 18:00 off-work ceramic bell triad."""
    n = int(dur * SR)
    out = np.zeros(n, dtype=np.float64)
    for idx, m in enumerate(midi_notes):
        off = int(idx * 0.045 * SR)
        rem = n - off
        if rem <= 0:
            continue
        t = np.arange(rem, dtype=np.float64) / SR
        hz = m2hz(m)
        s = (np.sin(2.0 * np.pi * hz * t) * 0.65 + np.sin(2.0 * np.pi * hz * 2.0 * t) * 0.25 * np.exp(-t * 5.0))
        out[off:] += s * np.minimum(1.0, t / 0.003) * np.exp(-t * 2.6)
    return out / len(midi_notes)


def foley_air_whoosh(rng, dur=0.65, f0=150.0, f1=420.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    u = t / dur
    raw = rng.standard_normal(n)
    bp = (np.convolve(raw, np.ones(10) / 10, mode="same") - np.convolve(raw, np.ones(44) / 44, mode="same")) * 2.2
    env = np.maximum(0.0, np.sin(np.pi * u)) ** 1.45
    ph = 2.0 * np.pi * np.cumsum(f0 + (f1 - f0) * (u ** 0.7)) / SR
    return bp * env * 0.45 + np.sin(ph) * env * 0.28


def foley_squish(dur=0.25, base_hz=115.0):
    t = np.arange(int(dur * SR), dtype=np.float64) / SR
    freq = base_hz * (0.70 + 0.58 * (1.0 - np.exp(-t * 28.0)) + 0.32 * np.exp(-t * 55.0))
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    return np.tanh(np.sin(ph) * 1.15) * np.minimum(1.0, t / 0.003) * np.exp(-t * 16.0)


def foley_pack_plop(midi_note=72, dur=0.16):
    t = np.arange(int(dur * SR), dtype=np.float64) / SR
    hz = m2hz(midi_note)
    freq = hz * (0.60 + 0.45 * (1.0 - np.exp(-t * 52.0)))
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    return np.sin(ph) * np.minimum(1.0, t / 0.002) * np.exp(-t * 24.0)


def foley_brass_click(rng, dur=0.09, bright=1.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    s = (
        np.sin(2.0 * np.pi * 1650.0 * bright * t) * 0.45 * np.exp(-t * 48.0)
        + np.sin(2.0 * np.pi * 3420.0 * bright * t) * 0.35 * np.exp(-t * 72.0)
        + rng.standard_normal(n) * np.exp(-t * 210.0) * 0.25
    )
    return s * np.minimum(1.0, t / 0.001)


def foley_shutter(rng, dur=0.14):
    """Authentic two-stage mechanical camera shutter (mirror up + curtain snap)."""
    n = int(dur * SR)
    out = np.zeros(n, dtype=np.float64)
    c1 = foley_brass_click(rng, 0.045, 1.35)
    c2 = foley_brass_click(rng, 0.055, 0.92)
    out[:len(c1)] += c1 * 0.85
    off = int(0.055 * SR)
    out[off:off + len(c2)] += c2 * 0.95
    return out


def foley_smoke_poof(rng, dur=0.22, pitch=1.0):
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    u = t / dur
    raw = rng.standard_normal(n)
    lp = np.convolve(raw, np.ones(28) / 28, mode="same") * 1.8
    pop = np.sin(2.0 * np.pi * (240.0 * pitch + 90.0 * u) * t) * np.exp(-t * 26.0) * 0.45
    return (lp * (np.maximum(0.0, np.sin(np.pi * u)) ** 1.6) * 0.55 + pop)


def reverb(buf, wet=0.20):
    out = buf.copy()
    for d_s, g, c in [(0.025, 0.38, -0.32), (0.050, 0.26, 0.34), (0.088, 0.17, -0.24), (0.132, 0.11, 0.20)]:
        d = int(d_s * SR)
        if d < len(buf):
            dl = np.zeros_like(buf)
            dl[d:, 0] = buf[:-d, 0] * (1.0 - max(0.0, c)) + buf[:-d, 1] * max(0.0, c)
            dl[d:, 1] = buf[:-d, 1] * (1.0 + min(0.0, c)) + buf[:-d, 0] * abs(min(0.0, c))
            out += dl * (g * wet)
    return out


def normalize(buf, target_db=-17.4):
    fi, fo = int(0.015 * SR), int(1.0 * SR)
    buf[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    buf[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
    rms = float(np.sqrt(np.mean(buf ** 2) + 1e-12))
    buf *= (10.0 ** (target_db / 20.0)) / rms
    return 0.89 * np.tanh(buf / 0.89)


def save_wav(path, buf):
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    pcm = np.clip(buf * 32767.0, -32768, 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def main():
    rng = np.random.default_rng(3302)
    bgm = np.zeros((N, 2), dtype=np.float64)
    foley = np.zeros((N, 2), dtype=np.float64)

    # Bar 0 (0.0–2.0s): FRI 17:59 — muted office tension (minimal tick-tock + quiet Dm7 chord)
    for k in range(4):
        add_stereo(bgm, k * BEAT, wood_tick(rng, 0.04, 1.15 if k % 2 == 0 else 0.88), 0.18, -0.10 if k % 2 == 0 else 0.10)
    for j, m in enumerate([50, 53, 57, 60]):
        add_stereo(bgm, j * 0.025, rhodes(m2hz(m), 1.9), 0.09, -0.2 + 0.13 * j)

    # Bars 1..15 (2.0–32.0s): FRI 18:00 liberation -> playful journey -> cozy seaside sunset!
    mel_idx = [0, 2, 4, 3, 2, 1, 4, 2]
    for b in range(1, TOTAL_BARS):
        tb = b * BAR
        ch = CHORDS[0] if b == 15 else CHORDS[(b - 1) % len(CHORDS)]
        rt = BASS_ROOTS[0] if b == 15 else BASS_ROOTS[(b - 1) % len(BASS_ROOTS)]

        # Narrative dynamics:
        # Bars 1–2 (2–6s): Burst awake!
        # Bars 3–5 (6–12s): Playful packing bounce
        # Bars 6–8 (12–18s): Soaring cloud flight (lush pads + high marimba sparkle)
        # Bars 9–12 (18–26s): Cozy cottage arrival (warm intimate Rhodes + gentle groove)
        # Bars 13–15 (26–32s): Golden-hour sunset resolve
        soaring = (6 <= b <= 8)
        cozy = (9 <= b <= 12)
        finale = (b >= 13)

        # Warm Rhodes chord
        for j, m in enumerate(ch):
            add_stereo(bgm, tb + j * 0.020, rhodes(m2hz(m), BAR * 0.98), 0.18 if cozy or finale else 0.16, -0.26 + 0.13 * j)

        # Lush swelling pad (strongest during cloud flight & cozy sunset)
        pad_g = 0.22 if soaring else (0.17 if cozy or finale else 0.12)
        add_stereo(bgm, tb, warm_pad([ch[0] - 12, ch[2], ch[3] + (12 if soaring else 0)], min(BAR * 1.15, DUR - tb)), pad_g, 0.0)

        if b < 14:
            for s in range(8):
                ts = tb + s * (BEAT * 0.5)
                m = ch[mel_idx[s] % len(ch)] + (12 if (soaring or s in (2, 6)) else 0)
                pan = -0.34 + 0.68 * (s / 7.0)
                if not (cozy and s % 2 == 1):
                    add_stereo(bgm, ts, marimba(m2hz(m), BEAT * 0.95), 0.21 if not cozy else 0.16, pan)
                if s in (0, 3, 4, 6):
                    add_stereo(bgm, ts, bass(m2hz(rt + (7 if s == 6 else 0)), BEAT * 0.68), 0.24 if not cozy else 0.18, -0.04)
                if s in (0, 4):
                    add_stereo(bgm, ts, soft_kick(0.20), 0.36 if not cozy else 0.22, 0.0)
                if s in (2, 6) and not cozy:
                    add_stereo(bgm, ts, wood_tick(rng, 0.048, 1.0), 0.16, 0.18)
                if soaring or (3 <= b <= 5):
                    add_stereo(bgm, ts, shaker(rng, 0.068, accent=(s % 2 == 1)), 0.14, -0.26 if s % 2 else 0.26)
        else:
            # Bars 14–15 (28–32s): Serene sunset resolution
            if b == 14:
                add_stereo(bgm, tb, bass(m2hz(rt), BAR * 0.95), 0.20, 0.0)
                for j, m in enumerate(ch):
                    add_stereo(bgm, tb + 2.0 * BEAT + j * 0.08, marimba(m2hz(m + 12), 1.4), 0.18, -0.28 + 0.14 * j)
            else:
                add_stereo(bgm, tb, bass(m2hz(41), min(BAR, DUR - tb)), 0.22, 0.0)
                for j, m in enumerate([65, 69, 72, 76, 79]):
                    add_stereo(bgm, tb + j * 0.06, marimba(m2hz(m), 1.9), 0.21, -0.28 + 0.14 * j)

    # --- Story Frame-Synced Foley ---
    # Act 1 (t=2.00s): 18:00 bell chime + inflation burst!
    add_stereo(foley, 2.00, foley_bell_chime((77, 81, 84), 1.3), 0.36, 0.0)
    add_stereo(foley, 2.05, foley_air_whoosh(rng, 0.72, 140.0, 410.0), 0.34, 0.0)
    add_stereo(foley, 2.75, foley_squish(0.26, 112.0), 0.26, 0.0)

    # Act 2 (6–12s): Suitcase lands (6.28s) + 3 props jump in (7.45s, 8.25s, 9.05s) + latch snap (10.20s) + takeoff (11.20s)
    add_stereo(foley, 6.28, foley_squish(0.28, 98.0), 0.38, 0.0)
    add_stereo(foley, 6.32, wood_tick(rng, 0.06, 0.85), 0.24, 0.0)
    for tp, note, pan in [(7.45, 72, -0.25), (8.25, 76, 0.0), (9.05, 79, 0.25)]:
        add_stereo(foley, tp, foley_pack_plop(note, 0.18), 0.32, pan)
        add_stereo(foley, tp + 0.08, foley_squish(0.16, 138.0), 0.20, pan)
    add_stereo(foley, 10.20, foley_brass_click(rng, 0.09, 1.15), 0.34, 0.0)
    add_stereo(foley, 11.15, foley_air_whoosh(rng, 0.70, 180.0, 520.0), 0.32, 0.0)

    # Act 3 (12–18s): Clay jet parts 3 soft clouds
    for tc, pan in [(13.45, -0.28), (15.10, 0.28), (16.55, -0.15)]:
        add_stereo(foley, tc, foley_air_whoosh(rng, 0.55, 130.0, 290.0), 0.26, pan)

    # Act 4 (18–25s): Brass key turns (20.90s) -> warm house lights glow (21.00s) -> 3 chimney smoke puffs
    add_stereo(foley, 20.88, foley_brass_click(rng, 0.10, 1.30), 0.36, 0.12)
    add_stereo(foley, 21.00, foley_bell_chime((65, 72, 76, 79), 1.5), 0.32, 0.0)
    for ts_p, pit in [(21.65, 0.92), (22.65, 1.05), (23.65, 1.18)]:
        add_stereo(foley, ts_p, foley_smoke_poof(rng, 0.24, pit), 0.26, -0.12)

    # Act 5 (25–32s): Sage camera shutter click at 26.20s!
    add_stereo(foley, 26.20, foley_shutter(rng, 0.14), 0.42, 0.18)

    bgm = reverb(bgm, 0.20)
    foley = reverb(foley, 0.15)

    out_dir = os.path.dirname(os.path.abspath(__file__))
    p_m = os.path.join(out_dir, "style33_v2_escape_master.wav")
    p_b = os.path.join(out_dir, "style33_v2_escape_bgm_only.wav")
    m_buf = normalize(bgm + foley * 0.88, -17.4)
    b_buf = normalize(bgm.copy(), -17.4)
    save_wav(p_m, m_buf)
    save_wav(p_b, b_buf)
    for lbl, p, a in [("Master", p_m, m_buf), ("BGM-Only", p_b, b_buf)]:
        rms = 20.0 * np.log10(float(np.sqrt(np.mean(a ** 2) + 1e-12)))
        pk = 20.0 * np.log10(float(np.max(np.abs(a)) + 1e-12))
        print(f"{lbl:8s}: {p} | RMS={rms:.2f} dB | Peak={pk:.2f} dBFS")


if __name__ == "__main__":
    main()
