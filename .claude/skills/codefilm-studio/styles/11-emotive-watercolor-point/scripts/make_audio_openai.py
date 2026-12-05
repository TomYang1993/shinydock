#!/usr/bin/env python3
"""
Style 24 v2: OpenAI — The Emotive Point (Studio Dumbar) x The Intelligence Age (Pointillism)
Audio Mixer: F major · 116 BPM · 38.40s (2,304 frames @ 60fps)
Outputs:
  - style24_openai_master.wav (Suno V6 BGM + poetic F-major water-droplet & pointillist shimmer foley)
  - style24_openai_bgm_only.wav (Clean level-matched BGM-only master)
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 38.40
N = int(round(DUR * SR))
T_START = 0.610  # Exact active onset in suno_48k.wav

rng = np.random.default_rng(2026242)


def load_suno_segment(path: str) -> np.ndarray:
    with wave.open(path, "rb") as w:
        sr = w.getframerate()
        assert sr == SR
        raw = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        st = raw.reshape(-1, 2)
    i0 = int(round(T_START * SR))
    seg = st[i0 : i0 + N].copy()
    if len(seg) < N:
        seg = np.pad(seg, ((0, N - len(seg)), (0, 0)))
    fin = int(0.015 * SR)
    seg[:fin] *= np.linspace(0.0, 1.0, fin)[:, None]
    fout = int(0.75 * SR)
    seg[-fout:] *= (np.linspace(1.0, 0.0, fout) ** 1.6)[:, None]
    return seg


def add_stereo(buf: np.ndarray, t_s: float, sig: np.ndarray, gain: float = 1.0, pan: float = 0.0):
    i0 = int(round(t_s * SR))
    if i0 >= N:
        return
    i1 = min(N, i0 + len(sig))
    if i1 <= 0:
        return
    s0 = max(0, -i0)
    d0 = max(0, i0)
    chunk = sig[s0 : s0 + (i1 - d0)] * gain
    lg = math.cos((pan + 1.0) * math.pi * 0.25)
    rg = math.sin((pan + 1.0) * math.pi * 0.25)
    buf[d0:i1, 0] += chunk * lg
    buf[d0:i1, 1] += chunk * rg


def synth_liquid_drop(f0: float = 440.0, f1: float = 880.0, dur: float = 0.19) -> np.ndarray:
    """Delicate organic OpenAI Emotive Point water-drop resonance."""
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    f = f0 + (f1 - f0) * (u ** 0.62)
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.exp(-t * 19.0) * (1.0 - np.exp(-t * 320))
    return (np.sin(ph) * env).astype(np.float32)


def synth_glass_harp(freqs, dur: float = 0.85) -> np.ndarray:
    """Ethereal F-major glass-harp overtone halo."""
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros_like(t)
    for k, f in enumerate(freqs):
        env = np.exp(-t * (3.8 + k * 0.8)) * (1.0 - np.exp(-t * 180))
        out += (0.40 / len(freqs)) * (np.sin(2 * np.pi * f * t) + 0.16 * np.sin(2 * np.pi * 2 * f * t)) * env
    return out.astype(np.float32)


def synth_stipple_shimmer(dur: float = 0.45) -> np.ndarray:
    """Subtle organic raindrop/pointillist micro-sparkle when 1,400 dots morph forms."""
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros_like(t)
    scale = [523.25, 587.33, 659.25, 698.46, 880.0, 1046.5, 1318.5]  # F major pentatonic
    for k in range(9):
        t0 = k * (dur * 0.085)
        f = scale[k % len(scale)]
        dt = np.maximum(0.0, t - t0)
        mask = (t >= t0).astype(np.float32)
        out += mask * np.sin(2 * np.pi * f * dt) * np.exp(-dt * 42.0) * 0.14
    return out.astype(np.float32)


def synth_airy_swell(dur: float = 0.38, f0: float = 349.23, f1: float = 783.99) -> np.ndarray:
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    env = np.sin(np.pi * u) ** 1.8
    noise = rng.standard_normal(len(t))
    kern = np.ones(24) / 24.0
    air = np.convolve(noise, kern, mode="same") * 0.34
    ph = 2 * np.pi * np.cumsum(f0 + (f1 - f0) * u) / SR
    tone = np.sin(ph) * 0.20
    return ((air + tone) * env).astype(np.float32)


def synth_felt_sub(freq: float = 87.31, dur: float = 0.28) -> np.ndarray:
    """Warm F2 (87.31 Hz) soft felt-piano sub resonance."""
    t = np.arange(int(dur * SR)) / SR
    f = freq * (1.0 + 0.32 * np.exp(-t * 34))
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.exp(-t * 10.5) * (1.0 - np.exp(-t * 340))
    return (np.sin(ph) * env).astype(np.float32)


def synth_soft_key(pitch: float = 1.0) -> np.ndarray:
    dur = 0.032
    t = np.arange(int(dur * SR)) / SR
    return (0.45 * np.sin(2 * np.pi * 240 * pitch * t) * np.exp(-t * 145)
            + 0.35 * np.sin(2 * np.pi * 1950 * pitch * t) * np.exp(-t * 280)).astype(np.float32)


def write_wav(path: str, stereo: np.ndarray, label: str):
    rms = np.sqrt(np.mean(stereo ** 2)) + 1e-12
    pk = np.max(np.abs(stereo)) + 1e-12
    rms_db = 20 * math.log10(rms)
    pk_db = 20 * math.log10(pk)
    pcm = np.clip(stereo * 32767.0, -32767, 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"Wrote {path} ({DUR:.2f}s) | {label} | RMS={rms_db:.2f} dB, Peak={pk_db:.2f} dB")


def main():
    bgm_raw = load_suno_segment("suno_48k.wav")
    cur_rms = np.sqrt(np.mean(bgm_raw ** 2)) + 1e-12
    bgm = bgm_raw * ((10 ** (-16.2 / 20.0)) / cur_rms)
    bgm = np.tanh(bgm * 1.04) * 0.88
    write_wav("style24_openai_bgm_only.wav", bgm, "BGM ONLY")

    foley = np.zeros_like(bgm)

    # Shot 1 (0.00 - 2.10s): Delicate single pulse as "It begins with a point●" appears
    add_stereo(foley, 0.72, synth_liquid_drop(349.23, 523.25, 0.16), gain=0.12)

    # Shot 2 (2.10s): Silky Watercolor Emotive Point blooms!
    add_stereo(foley, 2.10, synth_liquid_drop(440.0, 880.0, 0.22), gain=0.20)
    add_stereo(foley, 2.12, synth_glass_harp([349.23, 523.25, 659.25, 880.0], 0.95), gain=0.17)

    # Shot 3 (5.60s): Dissolve into 1,400 pointillist dots (Flame -> Wheel)
    add_stereo(foley, 5.60, synth_stipple_shimmer(0.55), gain=0.22, pan=-0.10)
    add_stereo(foley, 7.50, synth_stipple_shimmer(0.50), gain=0.19, pan=0.12)

    # Shot 4 (9.40s): 3D Double Helix -> Living Stippled Iris
    add_stereo(foley, 9.40, synth_airy_swell(0.36, 349.23, 698.46), gain=0.13)
    add_stereo(foley, 11.20, synth_stipple_shimmer(0.52), gain=0.20, pan=0.0)

    # Shot 5 (13.00s): Serene Piano Breath ("Intelligence, made human●")
    add_stereo(foley, 13.00, synth_airy_swell(0.38, 698.46, 349.23), gain=0.10)

    # Shot 6 (16.00s): Frameless Living Prompt typing ("What would you like to discover?●")
    for k in range(18):
        add_stereo(foley, 16.35 + k * 0.105, synth_soft_key(0.94 + 0.12 * (k % 3) / 2.0), gain=0.08, pan=-0.15 + 0.018 * k)

    # Shot 7 (19.60s): Emotive Point state transitions (Listening -> Thinking -> Speaking)
    add_stereo(foley, 19.60, synth_liquid_drop(523.25, 783.99, 0.18), gain=0.16)
    add_stereo(foley, 20.85, synth_liquid_drop(587.33, 880.0, 0.16), gain=0.15)
    add_stereo(foley, 22.05, synth_glass_harp([523.25, 659.25, 880.0], 0.55), gain=0.16)

    # Shot 8 (23.20s): Obsidian Neural Pointillist Wave-Field
    add_stereo(foley, 23.20, synth_airy_swell(0.42, 349.23, 987.77), gain=0.15)
    add_stereo(foley, 23.45, synth_stipple_shimmer(0.65), gain=0.20)

    # Shot 9 (26.00s): Void-Black Twilight Emotive Point Awakening
    add_stereo(foley, 26.00, synth_felt_sub(87.31, 0.34), gain=0.22)
    add_stereo(foley, 26.02, synth_glass_harp([349.23, 523.25, 659.25, 1046.5], 0.90), gain=0.17)

    # Shot 10 (28.20 - 30.20s): 4-Beat Kinetic Strobe (ASK● / THINK● / IMAGINE● / CREATE●)
    for b in range(4):
        tb = 28.20 + b * 0.50
        add_stereo(foley, tb, synth_felt_sub(87.31, 0.22), gain=0.22)
        add_stereo(foley, tb, synth_soft_key(1.0 + b * 0.12), gain=0.14, pan=-0.18 + b * 0.12)

    # Shot 11 (30.20s): Grand Climax — Emotive Point x Orbital Pointillist Symphony!
    add_stereo(foley, 30.20, synth_felt_sub(87.31, 0.36), gain=0.24)
    add_stereo(foley, 30.22, synth_liquid_drop(349.23, 1046.5, 0.25), gain=0.19)
    add_stereo(foley, 30.24, synth_glass_harp([349.23, 440.0, 523.25, 659.25, 1046.5], 1.15), gain=0.19)

    # Shot 12 (33.40s): Return to Pure Gallery White -> Blossom Crystallization
    add_stereo(foley, 33.40, synth_airy_swell(0.40, 880.0, 349.23), gain=0.13)

    # Shot 13 (35.40s): Museum OpenAI Lockup Shimmer
    add_stereo(foley, 35.40, synth_glass_harp([349.23, 523.25, 659.25, 783.99, 880.0], 1.50), gain=0.16)

    mix = bgm * 0.94 + foley * 0.86
    fout = int(0.75 * SR)
    mix[-fout:] *= (np.linspace(1.0, 0.0, fout) ** 1.5)[:, None]
    mix_rms = np.sqrt(np.mean(mix ** 2)) + 1e-12
    mix = mix * ((10 ** (-16.4 / 20.0)) / mix_rms)
    mix = np.tanh(mix * 1.02) * 0.89
    write_wav("style24_openai_master.wav", mix, "MASTER + FOLEY")


if __name__ == "__main__":
    main()
