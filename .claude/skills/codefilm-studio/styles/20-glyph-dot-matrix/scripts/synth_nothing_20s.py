#!/usr/bin/env python3
"""
Style 8 — Nothing Glyph Matrix & Nothing OS (20.00s · 48 kHz Stereo · 128 BPM)
London Minimalist UK-2-Step Electro + Teenage Engineering / Nothing 1-Bit Glyph Tones & Hardware Clicks
Strict 1D/2D NumPy shapes (Zero OOM risk)
"""
import os
import wave
import numpy as np

SR = 48000
DUR = 20.00
N = int(round(SR * DUR))
OUT_WAV = "./audio_20s.wav"

rng = np.random.default_rng(20260808)


def midi_to_hz(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def add_stereo(buf: np.ndarray, start_s: float, sig: np.ndarray, pan: float = 0.0, gain: float = 1.0):
    i0 = int(round(start_s * SR))
    if i0 >= N:
        return
    ang = (np.clip(pan, -1.0, 1.0) + 1.0) * (np.pi * 0.25)
    lg, rg = np.cos(ang) * gain, np.sin(ang) * gain
    L = len(sig)
    if i0 < 0:
        sig = sig[-i0:]
        i0 = 0
        L = len(sig)
    end = min(N, i0 + L)
    k = end - i0
    if k > 0:
        buf[i0:end, 0] += sig[:k] * lg
        buf[i0:end, 1] += sig[:k] * rg


def glyph_blip(hz: float, dur_s: float = 0.095) -> np.ndarray:
    """Signature Nothing Glyph hardware 1-bit / soft-square micro-tone."""
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    att = 1.0 - np.exp(-t / 0.0018)
    env = att * np.exp(-t / (dur_s * 0.34))
    # Pure sine + gentle odd-harmonic hardware buzz
    y = (
        0.68 * np.sin(2.0 * np.pi * hz * t)
        + 0.22 * np.sin(2.0 * np.pi * (hz * 3.0) * t) * np.exp(-t / 0.025)
        + 0.10 * np.sin(2.0 * np.pi * (hz * 5.0) * t) * np.exp(-t / 0.012)
    ) * env
    return y.astype(np.float32)


def uk_kick(dur_s: float = 0.19) -> np.ndarray:
    """Punchy dry London 2-step electronic kick."""
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    freq = 46.0 + 118.0 * np.exp(-t / 0.016)
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    env = (1.0 - np.exp(-t / 0.0015)) * np.exp(-t / 0.052)
    return (np.sin(ph) * env).astype(np.float32)


def rim_snare() -> np.ndarray:
    """Dry crisp TE Pocket Operator rimshot / wood-electronic clap."""
    n = int(round(0.085 * SR))
    t = np.arange(n, dtype=np.float64) / SR
    tone = np.sin(2.0 * np.pi * 430.0 * t * np.exp(-t * 14.0)) * np.exp(-t / 0.014)
    snap = np.diff(rng.standard_normal(n), prepend=0.0) * np.exp(-t / 0.018) * 0.42
    return (0.55 * tone + snap).astype(np.float32)


def micro_hat(open_hat: bool = False) -> np.ndarray:
    dur = 0.09 if open_hat else 0.032
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    hp = np.diff(rng.standard_normal(n), prepend=0.0)
    env = np.exp(-t / (0.032 if open_hat else 0.009))
    return (hp * env * 0.28).astype(np.float32)


def dry_sub_note(hz: float, dur_s: float = 0.32) -> np.ndarray:
    """Playful syncopated UK garage sub-bass pluck."""
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    att = 1.0 - np.exp(-t / 0.006)
    rel = np.clip((dur_s - t) / 0.06, 0.0, 1.0)
    y = (0.78 * np.sin(2.0 * np.pi * hz * t) + 0.22 * np.sin(4.0 * np.pi * hz * t) * np.exp(-t / 0.09)) * att * rel
    return y.astype(np.float32)


def mech_switch_click(pitch: float = 1.0) -> np.ndarray:
    n = int(round(0.038 * SR))
    t = np.arange(n, dtype=np.float64) / SR
    b = np.sin(2.0 * np.pi * (290.0 * pitch) * t * np.exp(-t * 20.0)) * np.exp(-t / 0.008)
    c = np.sin(2.0 * np.pi * (3400.0 * pitch) * t) * np.exp(-t / 0.003)
    return (0.55 * b + 0.45 * c).astype(np.float32)


def short_room(mix: np.ndarray) -> np.ndarray:
    """Tight dry London studio room (minimal tail so 128 BPM clicks stay razor-crisp!)."""
    out = mix.copy()
    for d_s, gl, gr in [(0.019, 0.11, 0.08), (0.043, 0.07, 0.09)]:
        d = int(round(d_s * SR))
        if d < N:
            out[d:, 0] += mix[:-d, 1] * gl
            out[d:, 1] += mix[:-d, 0] * gr
    return out


def main():
    mix = np.zeros((N, 2), dtype=np.float64)
    beat = 60.0 / 128.0  # 0.46875s per beat, 16th = 0.1171875s
    six = beat * 0.25

    # 1. Playful 128 BPM London 2-Step UK Garage Percussion (0.20s -> 16.75s)
    total_bars = int(16.75 / (beat * 4))
    for bar in range(total_bars):
        b0 = bar * beat * 4.0
        # Syncopated 2-step kick pattern (1, 2.75, 4.5 feel)
        kick_steps = [0, 7, 10] if (bar % 2 == 0) else [0, 6, 10, 14]
        for st in kick_steps:
            t_hit = b0 + st * six
            if 0.10 <= t_hit < 16.70:
                add_stereo(mix, t_hit, uk_kick(), pan=0.0, gain=0.56)
        # Crisp dry rimshot snare on beats 2 & 4 (steps 4 & 12)
        for st in [4, 12]:
            t_hit = b0 + st * six
            if 0.40 <= t_hit < 16.70:
                add_stereo(mix, t_hit, rim_snare(), pan=0.04, gain=0.44)
        # Shuffle micro-hats on 16ths
        for st in range(16):
            t_hit = b0 + st * six
            if 0.40 <= t_hit < 16.70 and (st % 2 == 1 or st in [2, 6, 14]):
                is_open = (st == 14 and bar % 2 == 1)
                add_stereo(mix, t_hit, micro_hat(is_open), pan=-0.28 if (st % 4 < 2) else 0.28, gain=0.22 if is_open else 0.14)

    # 2. Playful Syncopated UK Sub-Bass Groove (F minor pentatonic: F1=41, Ab1=44, Bb1=46, C2=48)
    bass_pattern = [
        (0, 41, 0.35), (3, 41, 0.22), (7, 44, 0.32), (10, 46, 0.28), (14, 48, 0.22)
    ]
    for bar in range(1, total_bars):
        b0 = bar * beat * 4.0
        shift = 0 if (bar % 4 < 2) else (3 if bar % 4 == 2 else -2)
        for st, note, d in bass_pattern:
            t_hit = b0 + st * six
            if t_hit < 16.65:
                add_stereo(mix, t_hit, dry_sub_note(midi_to_hz(note + shift), d), pan=0.0, gain=0.46)

    # 3. Signature Nothing Glyph 1-Bit Hardware Arp & Rhythmic Melodic Blips!
    # Act 1 (0.25..3.95s): Ignition dot-matrix blips
    act1_notes = [77, 80, 84, 89, 84, 80, 82, 84]
    for i in range(16):
        t_hit = 0.24 + i * (six * 2)
        if t_hit < 3.95:
            add_stereo(mix, t_hit, glyph_blip(midi_to_hz(act1_notes[i % len(act1_notes)]), 0.085), pan=np.sin(i * 1.1) * 0.42, gain=0.24)

    # Act 2 (4.00..8.45s): Audio-reactive Glyph Matrix hardware tones!
    act2_notes = [72, 77, 80, 84, 79, 84, 87, 89]
    for i in range(28):
        t_hit = 4.02 + i * (six * 1.33)
        if t_hit < 8.40:
            add_stereo(mix, t_hit, glyph_blip(midi_to_hz(act2_notes[i % len(act2_notes)]), 0.11), pan=np.cos(i * 0.9) * 0.46, gain=0.26)

    # Act 3 (8.50..12.95s): Nothing OS widget pop-ins & tactile toggle switch snaps!
    for i, st in enumerate([8.52, 8.66, 8.80, 8.94]):
        add_stereo(mix, st, mech_switch_click(0.92 + i * 0.08), pan=-0.35 + i * 0.23, gain=0.42)
    # Red toggle clicks at 10.10s, 11.40s & clock tick at 10.60s
    add_stereo(mix, 10.10, mech_switch_click(1.25), pan=0.30, gain=0.52)
    add_stereo(mix, 10.60, glyph_blip(midi_to_hz(89), 0.12), pan=-0.30, gain=0.34)
    add_stereo(mix, 11.40, mech_switch_click(1.38), pan=0.32, gain=0.52)

    # Act 4 (13.00..16.75s): High-velocity Manifesto Word Hits ("PURE." / "TACTILE." / "PLAYFUL.")
    for st, m in [(13.00, 84), (14.10, 87), (15.20, 89), (16.25, 96)]:
        add_stereo(mix, st, uk_kick(0.24), pan=0.0, gain=0.60)
        add_stereo(mix, st, glyph_blip(midi_to_hz(m), 0.18), pan=0.0, gain=0.42)

    # Act 5 (16.80..20.00s): Iconic Nothing 4-Note Glyph Hardware Finale Chime (clean & memorable!)
    finale_chime = [(16.84, 77, -0.20), (17.02, 80, 0.20), (17.20, 84, -0.15), (17.42, 89, 0.0)]
    for st, m, pan in finale_chime:
        add_stereo(mix, st, glyph_blip(midi_to_hz(m), 0.55), pan=pan, gain=0.44)
    add_stereo(mix, 16.84, dry_sub_note(midi_to_hz(41), 1.40), pan=0.0, gain=0.42)

    # 4. Tight Studio Room + Clean Broadcast Mastering (-13.8 dBFS RMS / -1.0 dBTP)
    mix = short_room(mix)
    t_all = np.arange(N, dtype=np.float64) / SR
    fade_in = np.clip(t_all / 0.02, 0.0, 1.0)
    fade_out = np.clip((DUR - 0.02 - t_all) / 0.85, 0.0, 1.0) ** 1.4
    mix *= (fade_in * fade_out)[:, None]

    rms = np.sqrt(np.mean(mix ** 2) + 1e-12)
    mix *= (10.0 ** (-14.0 / 20.0)) / rms
    mix = np.tanh(mix * 1.15) / np.tanh(1.15) * 0.891

    pcm = np.clip(np.round(mix * 32767.0), -32768, 32767).astype(np.int16)
    os.makedirs(os.path.dirname(OUT_WAV), exist_ok=True)
    with wave.open(OUT_WAV, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())

    final_rms = 20.0 * np.log10(np.sqrt(np.mean((pcm / 32768.0) ** 2)) + 1e-12)
    final_peak = 20.0 * np.log10(np.max(np.abs(pcm / 32768.0)) + 1e-12)
    clipped = int(np.sum(np.abs(pcm) >= 32767))
    print(f"Saved {OUT_WAV} | {DUR:.2f}s | 48kHz stereo | RMS={final_rms:.2f} dBFS | Peak={final_peak:.2f} dBFS | Clipped={clipped}")


if __name__ == "__main__":
    main()
