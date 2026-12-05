#!/usr/bin/env python3
"""
Style 23: Cursor — Kinetic Codeflow & Multi-File Diff Launch Film
Audio Mixer: E minor · 127.4 BPM · 40.60s (2,436 frames @ 60fps)
Outputs:
  - style23_cursor_master.wav (Suno V6 BGM + E-minor mechanical key thocks & UI foley)
  - style23_cursor_bgm_only.wav (Clean level-matched BGM-only master)
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 40.60
N = int(round(DUR * SR))
T_START = 0.677  # Exact active audio onset in suno_48k.wav

rng = np.random.default_rng(202623)


def load_suno_segment(path: str) -> np.ndarray:
    with wave.open(path, "rb") as w:
        sr = w.getframerate()
        assert sr == SR, f"Expected {SR}Hz, got {sr}Hz"
        raw = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        st = raw.reshape(-1, 2)
    i0 = int(round(T_START * SR))
    seg = st[i0 : i0 + N].copy()
    if len(seg) < N:
        seg = np.pad(seg, ((0, N - len(seg)), (0, 0)))
    # Ultra-clean micro fade-in (15ms) and silky fade-out tail (0.65s)
    fin = int(0.015 * SR)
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


def synth_mech_key(pitch_mult: float = 1.0) -> np.ndarray:
    """Crisp custom tactile mechanical keyboard thock (lubed tactile switch)."""
    dur = 0.042
    t = np.arange(int(dur * SR)) / SR
    body = np.sin(2 * np.pi * (210 * pitch_mult) * t) * np.exp(-t * 110)
    click = np.sin(2 * np.pi * (2650 * pitch_mult) * t) * np.exp(-t * 290)
    noise = rng.standard_normal(len(t)) * np.exp(-t * 240)
    return (0.58 * body + 0.28 * click + 0.22 * noise).astype(np.float32)


def synth_ui_click(freq: float = 1850.0) -> np.ndarray:
    dur = 0.036
    t = np.arange(int(dur * SR)) / SR
    thock = np.sin(2 * np.pi * 240 * t) * np.exp(-t * 130)
    tick = np.sin(2 * np.pi * freq * t) * np.exp(-t * 260)
    return (0.55 * thock + 0.45 * tick).astype(np.float32)


def synth_glass_chime(freqs, dur: float = 0.48) -> np.ndarray:
    """Crystalline E-minor / Em9 developer accept chime."""
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros_like(t)
    for k, f in enumerate(freqs):
        env = np.exp(-t * (6.5 + k * 1.4)) * (1.0 - np.exp(-t * 320))
        out += (0.42 / len(freqs)) * (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * 2 * f * t)) * env
    return out.astype(np.float32)


def synth_whoosh(dur: float = 0.24, f0: float = 420.0, f1: float = 1480.0) -> np.ndarray:
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    env = np.sin(np.pi * u) ** 1.7
    noise = rng.standard_normal(len(t))
    # Smooth band-swept air shimmer
    phase = 2 * np.pi * np.cumsum(f0 + (f1 - f0) * u) / SR
    tone = np.sin(phase) * 0.28
    # Simple moving-average filter on noise for silky air
    kern = np.ones(14) / 14.0
    air = np.convolve(noise, kern, mode="same") * 0.45
    return ((tone + air) * env).astype(np.float32)


def synth_sub_hit(freq: float = 82.41, dur: float = 0.22) -> np.ndarray:
    """Clean E2 (82.41 Hz) tight tactile pulse for beat hits."""
    t = np.arange(int(dur * SR)) / SR
    f = freq * (1.0 + 0.65 * np.exp(-t * 42))
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.exp(-t * 14.0) * (1.0 - np.exp(-t * 500))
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
    bgm_raw = load_suno_segment("suno_48k.wav")
    # Calibrate BGM cleanly to ~ -16.2 dB RMS with zero clipping
    cur_rms = np.sqrt(np.mean(bgm_raw ** 2)) + 1e-12
    target_bgm_rms = 10 ** (-16.2 / 20.0)
    bgm = bgm_raw * (target_bgm_rms / cur_rms)
    bgm = np.tanh(bgm * 1.05) * 0.86

    write_wav("style23_cursor_bgm_only.wav", bgm, "BGM ONLY")

    foley = np.zeros_like(bgm)

    # Shot 1 (0.00 - 3.77s): Typing "Build software faster."
    for k in range(20):
        tk = 0.65 + k * 0.088
        add_stereo(foley, tk, synth_mech_key(0.92 + 0.16 * (k % 4) / 3.0), gain=0.14, pan=-0.15 + 0.015 * k)

    # Shot 2 (3.77 - 7.55s): Cursor Tab ghost autocomplete + Tab key snap (5.65s)
    add_stereo(foley, 3.77, synth_whoosh(0.22, 360, 1100), gain=0.14)
    for k in range(6):
        add_stereo(foley, 4.10 + k * 0.10, synth_mech_key(1.0 + 0.05 * k), gain=0.15, pan=-0.1)
    # Ghost appears subtly at 4.85s
    add_stereo(foley, 4.85, synth_glass_chime([659.25, 987.77], 0.30), gain=0.13, pan=0.15)
    # Tab accepted at 5.65s!
    add_stereo(foley, 5.65, synth_ui_click(2200.0), gain=0.24, pan=0.0)
    add_stereo(foley, 5.66, synth_glass_chime([659.25, 783.99, 987.77, 1318.51], 0.52), gain=0.22, pan=0.0)

    # Shot 3 (7.55 - 11.32s): ⌘K inline edit + diff stream + Accept (10.35s)
    add_stereo(foley, 7.55, synth_sub_hit(82.41, 0.24), gain=0.22)
    add_stereo(foley, 7.82, synth_ui_click(1950.0), gain=0.20, pan=-0.1)
    for k in range(12):
        add_stereo(foley, 8.05 + k * 0.078, synth_mech_key(0.95 + 0.08 * (k % 3)), gain=0.12, pan=-0.1)
    # Diff lines streaming
    for k in range(5):
        add_stereo(foley, 9.25 + k * 0.14, synth_ui_click(2450.0 + k * 140), gain=0.09, pan=0.1)
    # Accept ⌘⏎ at 10.35s
    add_stereo(foley, 10.35, synth_ui_click(2100.0), gain=0.26)
    add_stereo(foley, 10.36, synth_glass_chime([659.25, 987.77, 1479.98], 0.48), gain=0.20)

    # Shot 4 (11.32 - 13.20s): Editorial Interstitial
    add_stereo(foley, 11.32, synth_whoosh(0.24, 520, 1400), gain=0.16)
    add_stereo(foley, 11.32, synth_sub_hit(82.41, 0.22), gain=0.18)

    # Shot 5 (13.20 - 15.08s): Agent prompt typing + Run Agent click (14.70s)
    for k in range(10):
        add_stereo(foley, 13.45 + k * 0.09, synth_mech_key(1.0 + 0.06 * (k % 3)), gain=0.12, pan=0.22)
    add_stereo(foley, 14.70, synth_ui_click(2300.0), gain=0.25, pan=0.25)

    # Shot 6 (15.08 - 19.60s): Multi-File 3-Pane Diff Symphony + Accept All (18.45s)
    add_stereo(foley, 15.08, synth_sub_hit(82.41, 0.25), gain=0.24)
    add_stereo(foley, 15.08, synth_whoosh(0.26, 380, 1600), gain=0.16)
    for k in range(6):
        add_stereo(foley, 15.65 + k * 0.34, synth_ui_click(2200 + k * 120), gain=0.10, pan=-0.35 + k * 0.14)
    add_stereo(foley, 18.45, synth_ui_click(2100.0), gain=0.26, pan=0.2)
    add_stereo(foley, 18.46, synth_glass_chime([659.25, 783.99, 987.77, 1174.66, 1318.51], 0.62), gain=0.24)

    # Shot 7 (19.60 - 23.36s): Terminal Test Runner + 4-suite ascending pass chime!
    add_stereo(foley, 19.60, synth_whoosh(0.22, 320, 1080), gain=0.14)
    pass_notes = [659.25, 783.99, 987.77, 1318.51]  # E5, G5, B5, E6
    for idx, freq in enumerate(pass_notes):
        t_pass = 21.15 + idx * 0.34
        add_stereo(foley, t_pass, synth_ui_click(2350.0), gain=0.14, pan=-0.2 + idx * 0.14)
        add_stereo(foley, t_pass, synth_glass_chime([freq, freq * 1.5], 0.32), gain=0.17, pan=-0.2 + idx * 0.14)

    # Shot 8 (23.36 - 26.20s): Codebase Context Graph pulse
    add_stereo(foley, 23.36, synth_whoosh(0.26, 420, 1520), gain=0.15)
    add_stereo(foley, 24.40, synth_glass_chime([493.88, 739.99, 987.77], 0.45), gain=0.14)

    # Shot 9 (26.20 - 29.50s): Parallel Worktree Agents + Merge All Ready (28.45s)
    add_stereo(foley, 26.20, synth_sub_hit(82.41, 0.22), gain=0.18)
    add_stereo(foley, 28.45, synth_ui_click(2150.0), gain=0.26, pan=0.2)
    add_stereo(foley, 28.46, synth_glass_chime([659.25, 987.77, 1318.51], 0.55), gain=0.22)

    # Shot 10 (29.50 - 30.25s): Stark White Polarity Breath Flip
    add_stereo(foley, 29.50, synth_whoosh(0.20, 900, 320), gain=0.15)

    # Shot 11 (30.25 - 32.15s): 4-Beat Developer Verb Strobe (TAB / EDIT / TEST / SHIP)
    for b in range(4):
        tb = 30.25 + b * 0.475
        add_stereo(foley, tb, synth_sub_hit(82.41, 0.20), gain=0.26)
        add_stereo(foley, tb, synth_ui_click(1950 + b * 180), gain=0.22, pan=-0.25 + b * 0.16)

    # Shot 12 (32.15 - 35.00s): Hyper-Velocity 3D Codeflow Cascade
    add_stereo(foley, 32.15, synth_whoosh(0.32, 340, 1900), gain=0.19)
    add_stereo(foley, 33.55, synth_whoosh(0.28, 420, 1650), gain=0.15)

    # Shot 13 (35.00 - 37.80s): Hero 3D Cursor Cube Assembly Climax
    add_stereo(foley, 35.00, synth_sub_hit(82.41, 0.30), gain=0.28)
    add_stereo(foley, 35.02, synth_glass_chime([329.63, 659.25, 987.77, 1479.98], 0.85), gain=0.22)

    # Shot 14 (37.80 - 40.60s): Cursor Brand Finale Lockup
    add_stereo(foley, 37.80, synth_glass_chime([329.63, 493.88, 659.25, 739.99, 987.77], 1.35), gain=0.20)

    # Clean mix: level-match final master to ~ -16.4 dB RMS with crisp headroom
    mix = bgm * 0.96 + foley * 0.95
    fout = int(0.60 * SR)
    mix[-fout:] *= (np.linspace(1.0, 0.0, fout) ** 1.5)[:, None]
    mix_rms = np.sqrt(np.mean(mix ** 2)) + 1e-12
    mix = mix * ((10 ** (-16.4 / 20.0)) / mix_rms)
    mix = np.tanh(mix * 1.02) * 0.89
    write_wav("style23_cursor_master.wav", mix, "MASTER + FOLEY")


if __name__ == "__main__":
    main()
