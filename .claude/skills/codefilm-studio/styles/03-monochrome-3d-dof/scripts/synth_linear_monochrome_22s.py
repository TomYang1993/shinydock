#!/usr/bin/env python3
"""
Style 7 v2 — Linear Releases & Reviews (22.00s · 48 kHz Stereo · Minimalist Monochrome Cinema Score)
Restrained Felt-Piano Harmonics, Warm Analog Sub-Pulse, Micro-Mechanical Relay Ticks & Museum Space
Strict 1D/2D NumPy shapes (Zero OOM risk)
"""
import os
import wave
import numpy as np

SR = 48000
DUR = 22.00
N = int(round(SR * DUR))
OUT_WAV = "./audio_22s.wav"

rng = np.random.default_rng(20260722)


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


def felt_piano_note(hz: float, dur_s: float = 2.6) -> np.ndarray:
    """Intimate muted Nils Frahm / Nordic felt piano tone."""
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    att = 1.0 - np.exp(-t / 0.012)
    y = (
        0.68 * np.sin(2.0 * np.pi * hz * t) * att * np.exp(-t / 1.15)
        + 0.22 * np.sin(2.0 * np.pi * (hz * 2.001) * t) * att * np.exp(-t / 0.42)
        + 0.07 * np.sin(2.0 * np.pi * (hz * 3.003) * t) * att * np.exp(-t / 0.16)
    )
    # Whisper-soft felt hammer thud
    thud = np.sin(2.0 * np.pi * 115.0 * t) * np.exp(-t / 0.014) * 0.08
    return (y + thud).astype(np.float32)


def analog_pad(midis, dur_s: float) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    att = 1.0 - np.exp(-t / 0.42)
    rel = np.clip((dur_s - t) / 0.55, 0.0, 1.0)
    env = att * rel
    y = np.zeros(n, dtype=np.float64)
    for idx, m in enumerate(midis):
        hz = midi_to_hz(m)
        det = 1.0 + (idx - 1.5) * 0.0018
        y += 0.72 * np.sin(2.0 * np.pi * hz * det * t) + 0.14 * np.sin(4.0 * np.pi * hz * det * t) * np.exp(-t / 2.0)
    return (y / max(len(midis), 1) * env).astype(np.float32)


def relay_micro_click(pitch: float = 1.0) -> np.ndarray:
    """Precision Swiss watch / optical relay micro-click."""
    n = int(round(0.036 * SR))
    t = np.arange(n, dtype=np.float64) / SR
    body = np.sin(2.0 * np.pi * (220.0 * pitch) * t * np.exp(-t * 24.0)) * np.exp(-t / 0.009)
    tick = np.sin(2.0 * np.pi * (3100.0 * pitch) * t) * np.exp(-t / 0.003)
    return (0.58 * body + 0.32 * tick).astype(np.float32)


def deep_heart_pulse(dur_s: float = 0.45) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    freq = 40.0 + 48.0 * np.exp(-t / 0.035)
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    env = (1.0 - np.exp(-t / 0.006)) * np.exp(-t / 0.14)
    return (np.sin(ph) * env).astype(np.float32)


def silver_converge_swell(dur_s: float = 1.45) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    p = t / dur_s
    env = (p ** 1.8) * np.exp(-np.maximum(p - 0.78, 0.0) * 14.0)
    y = (
        0.55 * np.sin(2.0 * np.pi * midi_to_hz(69) * t)
        + 0.30 * np.sin(2.0 * np.pi * midi_to_hz(76) * t)
        + 0.15 * np.sin(2.0 * np.pi * midi_to_hz(81) * t)
    ) * env
    return y.astype(np.float32)


def hall_reverb(mix: np.ndarray) -> np.ndarray:
    out = mix.copy()
    for d_s, gl, gr in [(0.037, 0.22, 0.16), (0.083, 0.17, 0.21), (0.149, 0.13, 0.11), (0.241, 0.09, 0.11)]:
        d = int(round(d_s * SR))
        if d < N:
            out[d:, 0] += mix[:-d, 1] * gl
            out[d:, 1] += mix[:-d, 0] * gr
    return out


def main():
    mix = np.zeros((N, 2), dtype=np.float64)

    # 1. Restrained Monochrome Analog Pad Beds (Am9 -> Silence Breath -> Fmaj7 -> Dm9 -> Am9 resolve)
    pads = [
        (0.00, 5.15, [45, 52, 57, 60, 64], 0.36),  # Act 1: Converging silver delta (Am)
        (7.20, 5.20, [41, 53, 57, 60, 64], 0.38),  # Act 3: 3 Monolithic Slabs (Fmaj7)
        (12.40, 5.40, [50, 57, 60, 64, 69], 0.38), # Act 4: Macro Reviews Window (Dm9)
        (17.85, 4.15, [45, 52, 59, 64, 69], 0.42), # Act 5: Monochrome Linear Resolve (Am9)
    ]
    for st, dur, notes, g in pads:
        p = analog_pad(notes, dur)
        add_stereo(mix, st, p, pan=-0.18, gain=g * 0.62)
        add_stereo(mix, st + 0.015, p, pan=0.18, gain=g * 0.62)

    # 2. Intimate Felt Piano Ostinato (sparse, museum-grade Nordic minimalism)
    piano_events = [
        # Act 1: Silver tributaries converging
        (0.35, 69, -0.22, 0.34), (1.05, 72, 0.18, 0.32), (1.75, 76, -0.14, 0.34),
        (2.45, 71, 0.22, 0.30), (3.15, 69, -0.10, 0.34), (3.85, 81, 0.08, 0.36),
        # Act 2: Pure breath intertitle ("PLAN AND TRACK RELEASES") — ONE solitary resonant high piano chime!
        (5.32, 81, 0.0, 0.42), (5.34, 69, 0.0, 0.26),
        # Act 3: 3 Slabs sliding into staggered alignment
        (7.28, 65, -0.35, 0.36), (7.52, 69, 0.0, 0.36), (7.76, 72, 0.35, 0.36),
        (8.65, 76, -0.18, 0.32), (9.45, 72, 0.20, 0.30), (10.30, 79, -0.12, 0.34), (11.15, 76, 0.16, 0.30),
        # Act 4: Linear Reviews Window
        (12.60, 62, -0.28, 0.34), (13.30, 69, 0.15, 0.34), (14.05, 72, -0.15, 0.32),
        (14.80, 76, 0.22, 0.34), (15.60, 74, -0.18, 0.32), (16.40, 72, 0.12, 0.30),
        # Act 5: Linear Finale Resolve
        (18.00, 69, -0.15, 0.42), (18.06, 76, 0.15, 0.36), (18.14, 83, 0.0, 0.34),
    ]
    for st, m, pan, g in piano_events:
        add_stereo(mix, st, felt_piano_note(midi_to_hz(m), 2.8), pan=pan, gain=g)

    # 3. Restrained Deep Pulse Heartbeat (Acts 1, 3, 4 — architectural, never EDM)
    pulse_times = [0.4, 1.8, 3.2, 4.4, 7.3, 8.7, 10.1, 11.5, 12.6, 14.0, 15.4, 16.8, 18.0]
    for pt in pulse_times:
        add_stereo(mix, pt, deep_heart_pulse(0.45), pan=0.0, gain=0.44)

    # 4. Frame-Synced Precision Architectural Foley
    # Act 1: Convergence swell right as streams unite at LAUNCH v2.4 (3.0 -> 4.45s)
    add_stereo(mix, 3.05, silver_converge_swell(1.45), pan=0.0, gain=0.28)
    # Act 3: Subtle mechanical relay clicks as each slab glides in
    for i, st in enumerate([7.25, 7.49, 7.73]):
        add_stereo(mix, st, relay_micro_click(0.92 + i * 0.08), pan=-0.32 + i * 0.32, gain=0.34)
    # Act 4: Reviews selection click (12.95s) + 7 crisp micro-ticks as PR rows cascade in!
    add_stereo(mix, 12.95, relay_micro_click(0.84), pan=-0.35, gain=0.46)
    for i in range(7):
        add_stereo(mix, 13.18 + i * 0.16, relay_micro_click(1.04 + (i % 3) * 0.06), pan=-0.10 + i * 0.06, gain=0.24)

    # 5. Architectural Museum Hall Reverb + Clean Broadcast Mastering
    mix = hall_reverb(mix)
    t_all = np.arange(N, dtype=np.float64) / SR
    fade_in = np.clip(t_all / 0.04, 0.0, 1.0)
    fade_out = np.clip((DUR - 0.02 - t_all) / 1.25, 0.0, 1.0) ** 1.4
    mix *= (fade_in * fade_out)[:, None]

    rms = np.sqrt(np.mean(mix ** 2) + 1e-12)
    mix *= (10.0 ** (-14.8 / 20.0)) / rms
    mix = np.tanh(mix * 1.10) / np.tanh(1.10) * 0.891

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
