#!/usr/bin/env python3
"""
Style 25: Ramp — Modern Luxury Fintech & Mechanical Solari Split-Flap Launch Film
Audio Mixer: D minor · 125.7 BPM · 40.00s (2,400 frames @ 60fps)
Outputs:
  - style25_ramp_master.wav (Lossless Suno V6 BGM + physical Solari split-flap clatter & D-minor foley)
  - style25_ramp_bgm_only.wav (Clean level-matched lossless BGM-only master)
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 40.00
N = int(round(DUR * SR))

rng = np.random.default_rng(202625)


def load_suno_wav(path: str) -> np.ndarray:
    with wave.open(path, "rb") as w:
        sr = w.getframerate()
        assert sr == SR
        raw = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        st = raw.reshape(-1, 2)
    seg = st[:N].copy()
    if len(seg) < N:
        seg = np.pad(seg, ((0, N - len(seg)), (0, 0)))
    fin = int(0.012 * SR)
    seg[:fin] *= np.linspace(0.0, 1.0, fin)[:, None]
    fout = int(0.65 * SR)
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


def synth_flap_clack(pitch: float = 1.0) -> np.ndarray:
    """Authentic Solari mechanical split-flap tile snap (PVC flap hitting aluminum frame)."""
    dur = 0.026
    t = np.arange(int(dur * SR)) / SR
    housing = np.sin(2 * np.pi * (185 * pitch) * t) * np.exp(-t * 165)
    snap = np.sin(2 * np.pi * (1750 * pitch) * t) * np.exp(-t * 340)
    click = rng.standard_normal(len(t)) * np.exp(-t * 420)
    return (0.50 * housing + 0.34 * snap + 0.28 * click).astype(np.float32)


def add_flap_cascade(buf: np.ndarray, t0: float, count: int = 16, step: float = 0.048, gain: float = 0.14):
    """Realistic rippling Solari board cascade across columns."""
    for k in range(count):
        tk = t0 + k * step + float(rng.uniform(-0.004, 0.004))
        pitch = 0.90 + 0.22 * (k % 5) / 4.0
        pan = -0.35 + 0.70 * (k / max(1, count - 1))
        add_stereo(buf, tk, synth_flap_clack(pitch), gain=gain * (0.78 + 0.28 * (k % 3) / 2.0), pan=pan)


def synth_metal_chime(freqs, dur: float = 0.65) -> np.ndarray:
    """Luxury D-minor / Dm9 brushed-metal chime."""
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros_like(t)
    for k, f in enumerate(freqs):
        env = np.exp(-t * (5.2 + k * 1.1)) * (1.0 - np.exp(-t * 340))
        out += (0.40 / len(freqs)) * (np.sin(2 * np.pi * f * t) + 0.22 * np.sin(2 * np.pi * 2.0 * f * t)) * env
    return out.astype(np.float32)


def synth_blade_wipe(dur: float = 0.28, f0: float = 340.0, f1: float = 1780.0) -> np.ndarray:
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    env = np.sin(np.pi * u) ** 1.6
    noise = rng.standard_normal(len(t))
    kern = np.ones(12) / 12.0
    air = np.convolve(noise, kern, mode="same") * 0.44
    ph = 2 * np.pi * np.cumsum(f0 + (f1 - f0) * u) / SR
    return ((air + np.sin(ph) * 0.24) * env).astype(np.float32)


def synth_sub_pulse(freq: float = 73.42, dur: float = 0.24) -> np.ndarray:
    """Tight D2 (73.42 Hz) architectural luxury sub punch."""
    t = np.arange(int(dur * SR)) / SR
    f = freq * (1.0 + 0.55 * np.exp(-t * 40))
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.exp(-t * 13.0) * (1.0 - np.exp(-t * 480))
    return (np.sin(ph) * env).astype(np.float32)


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
    bgm_raw = load_suno_wav("suno_48k.wav")
    cur_rms = np.sqrt(np.mean(bgm_raw ** 2)) + 1e-12
    bgm = bgm_raw * ((10 ** (-16.2 / 20.0)) / cur_rms)
    bgm = np.tanh(bgm * 1.03) * 0.89
    write_wav("style25_ramp_bgm_only.wav", bgm, "BGM ONLY")

    foley = np.zeros_like(bgm)

    # Shot 2 (2.27 - 6.09s): Hero 3-row Solari Split-Flap Board cascade!
    add_stereo(foley, 2.27, synth_sub_pulse(73.42, 0.24), gain=0.20)
    add_flap_cascade(foley, 2.38, count=28, step=0.055, gain=0.17)
    add_flap_cascade(foley, 4.15, count=14, step=0.052, gain=0.14)

    # Shot 3 (6.09 - 8.01s): Legacy chaos -> Solar #E4F222 razor blade wipe at 7.55s!
    add_stereo(foley, 7.55, synth_blade_wipe(0.28, 420, 1950), gain=0.22)
    add_stereo(foley, 7.82, synth_sub_pulse(73.42, 0.20), gain=0.18)

    # Shot 5 (9.92 - 13.75s): Live Ramp Ledger + Split-Flap Treasury Counter + 4 auto-matches
    add_flap_cascade(foley, 10.05, count=14, step=0.046, gain=0.12)
    notes = [587.33, 698.46, 880.0, 1174.66]  # D5, F5, A5, D6
    for i, f in enumerate(notes):
        add_stereo(foley, 11.20 + i * 0.45, synth_flap_clack(1.15), gain=0.11, pan=-0.2 + i * 0.14)
        add_stereo(foley, 11.22 + i * 0.45, synth_metal_chime([f], 0.28), gain=0.12, pan=-0.2 + i * 0.14)

    # Shot 6 (13.75 - 17.56s): Savings Detector -> Causal Click "Auto-Optimize" at 16.15s!
    add_stereo(foley, 16.15, synth_flap_clack(1.25), gain=0.24, pan=0.18)
    add_stereo(foley, 16.16, synth_metal_chime([587.33, 880.0, 1046.5, 1318.5], 0.62), gain=0.21, pan=0.12)

    # Shot 7 (17.56 - 21.38s): Monumental 4-Row Dark Solari Departure Board!
    add_stereo(foley, 17.56, synth_sub_pulse(73.42, 0.25), gain=0.21)
    add_flap_cascade(foley, 17.70, count=34, step=0.052, gain=0.16)

    # Shot 8 (21.38 - 25.20s): Matte-Black Metal Corporate Card Reveal!
    add_stereo(foley, 21.38, synth_blade_wipe(0.32, 300, 1420), gain=0.16)
    add_stereo(foley, 21.42, synth_metal_chime([293.66, 587.33, 880.0, 1318.5], 0.85), gain=0.18)
    add_stereo(foley, 23.60, synth_flap_clack(1.10), gain=0.16, pan=0.2)

    # Shot 9 (25.20 - 29.02s): Month-End Close Race (11.0 DAYS -> 01.2 HRS split-flap!)
    add_stereo(foley, 25.85, synth_blade_wipe(0.24, 480, 1800), gain=0.16)
    add_flap_cascade(foley, 26.20, count=12, step=0.055, gain=0.15)
    add_stereo(foley, 27.10, synth_metal_chime([587.33, 880.0, 1174.66], 0.45), gain=0.16)

    # Shot 10 (29.02 - 31.88s): Dramatic Darkroom Solari Breath Close-Up!
    add_flap_cascade(foley, 29.25, count=22, step=0.072, gain=0.18)

    # Shot 11 (31.88 - 33.80s): 4-Beat Strobe (SPEND / SAVE / EARN / CLOSE)
    for b in range(4):
        tb = 31.88 + b * 0.48
        add_stereo(foley, tb, synth_sub_pulse(73.42, 0.20), gain=0.24)
        add_stereo(foley, tb, synth_flap_clack(1.0 + b * 0.14), gain=0.22, pan=-0.2 + b * 0.13)

    # Shot 12 (33.80 - 36.60s): Dual-Master Card + Split-Flap Savings Lockup
    add_flap_cascade(foley, 33.90, count=20, step=0.050, gain=0.16)
    add_stereo(foley, 35.15, synth_metal_chime([587.33, 698.46, 880.0, 1174.66], 0.72), gain=0.19)

    # Shot 13 (36.60 - 40.00s): Authentic Ramp Finale Chime
    add_stereo(foley, 36.60, synth_metal_chime([293.66, 440.0, 587.33, 659.25, 880.0], 1.35), gain=0.17)

    mix = bgm * 0.92 + foley * 0.90
    fout = int(0.65 * SR)
    mix[-fout:] *= (np.linspace(1.0, 0.0, fout) ** 1.5)[:, None]
    mix_rms = np.sqrt(np.mean(mix ** 2)) + 1e-12
    mix = mix * ((10 ** (-16.3 / 20.0)) / mix_rms)
    mix = np.tanh(mix * 1.02) * 0.89
    write_wav("style25_ramp_master.wav", mix, "MASTER + FOLEY")


if __name__ == "__main__":
    main()
