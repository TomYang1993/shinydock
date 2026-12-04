#!/usr/bin/env python3
"""
Raycast — Liquid Glass Edition (24.00s · 48 kHz Stereo · 118 BPM)
Crisp Silicon Valley macOS Tactile Mechanical Keycaps + Crystalline Optical Synth Groove
Strict 1D/2D NumPy shapes (Zero OOM risk)
"""
import os
import wave
import numpy as np

SR = 48000
DUR = 24.00
N = int(round(SR * DUR))
OUT_WAV = "./audio_24s.wav"

rng = np.random.default_rng(20261128)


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


def mech_key_thock(pitch_mul: float = 1.0) -> np.ndarray:
    """Satisfying lubed Mac / custom mechanical keycap thock."""
    n = int(round(0.065 * SR))
    t = np.arange(n, dtype=np.float64) / SR
    body = np.sin(2.0 * np.pi * (155.0 * pitch_mul) * t * np.exp(-t * 16.0)) * np.exp(-t / 0.015)
    click = np.sin(2.0 * np.pi * (2450.0 * pitch_mul) * t) * np.exp(-t / 0.0045)
    noise = np.diff(rng.standard_normal(n), prepend=0.0) * np.exp(-t / 0.006) * 0.22
    return (0.62 * body + 0.34 * click + noise).astype(np.float32)


def liquid_morph_whoosh(f0: float, f1: float, dur_s: float = 0.34) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    p = t / dur_s
    freq = f0 * ((f1 / f0) ** (p ** 0.72))
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    env = (1.0 - np.exp(-t / 0.008)) * np.exp(-t / (dur_s * 0.30))
    return ((0.76 * np.sin(ph) + 0.24 * np.sin(2.0 * ph)) * env).astype(np.float32)


def crystal_pluck(hz: float, dur_s: float = 0.75) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    att = 1.0 - np.exp(-t / 0.003)
    y = (
        0.60 * np.sin(2.0 * np.pi * hz * t) * att * np.exp(-t / 0.26)
        + 0.28 * np.sin(2.0 * np.pi * (hz * 2.0) * t) * att * np.exp(-t / 0.11)
        + 0.12 * np.sin(2.0 * np.pi * (hz * 3.0) * t) * att * np.exp(-t / 0.05)
    )
    return y.astype(np.float32)


def lush_synth_pad(midis, dur_s: float) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    att = 1.0 - np.exp(-t / 0.14)
    rel = np.clip((dur_s - t) / 0.32, 0.0, 1.0)
    env = att * rel
    y = np.zeros(n, dtype=np.float64)
    for idx, m in enumerate(midis):
        hz = midi_to_hz(m)
        det = 1.0 + (idx - 1.5) * 0.0014
        ph = 2.0 * np.pi * hz * det * t
        y += 0.58 * np.sin(ph) + 0.16 * np.sin(2.0 * ph) * np.exp(-t / 1.1) + 0.06 * np.sin(3.0 * ph) * np.exp(-t / 0.45)
    return (y / max(len(midis), 1) * env).astype(np.float32)


def tight_kick(dur_s: float = 0.22) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    freq = 48.0 + 92.0 * np.exp(-t / 0.024)
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    env = (1.0 - np.exp(-t / 0.002)) * np.exp(-t / 0.068)
    return (np.sin(ph) * env).astype(np.float32)


def crisp_hat(dur_s: float = 0.042) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    hp = np.diff(rng.standard_normal(n), prepend=0.0)
    env = np.exp(-t / 0.014)
    return (hp * env * 0.26).astype(np.float32)


def fluted_whoosh(dur_s: float = 1.25) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    env = np.sin(np.pi * (t / dur_s)) ** 1.6
    w = rng.standard_normal(n)
    air = np.zeros(n, dtype=np.float64)
    prev = 0.0
    for i in range(n):
        prev = prev + 0.16 * (w[i] - prev)
        air[i] = prev
    shimmer = sum(np.sin(2.0 * np.pi * midi_to_hz(m) * t) for m in [74, 79, 81, 86, 91]) / 5.0
    return ((0.44 * air + 0.56 * shimmer) * env).astype(np.float32)


def deploy_success_chime() -> np.ndarray:
    """Bright crystalline macOS confirmation triad."""
    n = int(round(1.1 * SR))
    buf = np.zeros(n, dtype=np.float64)
    for idx, m in enumerate([76, 81, 88]):
        st = int(idx * 0.045 * SR)
        note = crystal_pluck(midi_to_hz(m), 0.95)
        k = min(n - st, len(note))
        buf[st:st + k] += note[:k] * 0.55
    return buf.astype(np.float32)


def studio_reverb(mix: np.ndarray) -> np.ndarray:
    out = mix.copy()
    for d_s, gl, gr in [(0.029, 0.18, 0.13), (0.063, 0.13, 0.17), (0.114, 0.10, 0.08), (0.179, 0.07, 0.09)]:
        d = int(round(d_s * SR))
        if d < N:
            out[d:, 0] += mix[:-d, 1] * gl
            out[d:, 1] += mix[:-d, 0] * gr
    return out


def main():
    mix = np.zeros((N, 2), dtype=np.float64)
    beat = 60.0 / 118.0  # crisp upbeat 118 BPM (0.50847s)

    # 1. Modern Silicon Valley Progression (Dmaj9 -> Bm9 -> Gmaj9 -> Asus4/A -> Dmaj9)
    chords = [
        (0.00, 4.75, [50, 57, 61, 64, 66], 0.34),  # Act 1: Dmaj9
        (4.60, 6.15, [47, 54, 57, 61, 66], 0.38),  # Act 2: Bm9 (focused product flow)
        (10.60, 5.15, [43, 55, 59, 62, 66], 0.40), # Act 3: Gmaj9 (open colorful extensions)
        (15.60, 4.75, [45, 52, 57, 62, 64], 0.38), # Act 4: Midnight Dark A9sus4 tension
        (20.20, 3.80, [50, 57, 61, 66, 69], 0.42), # Act 5: Pure Studio Alabaster Dmaj9 resolve
    ]
    for st, dur, notes, g in chords:
        pad = lush_synth_pad(notes, dur)
        add_stereo(mix, st, pad, pan=-0.15, gain=g * 0.62)
        add_stereo(mix, st + 0.012, pad, pan=0.15, gain=g * 0.62)

    # 2. Clean Sub-Bass Pulse
    bass_notes = [(0.0, 4.6, 38), (4.6, 6.0, 35), (10.6, 5.0, 31), (15.6, 4.6, 33), (20.2, 3.6, 38)]
    for st, dur, m in bass_notes:
        n = int(round(dur * SR))
        t = np.arange(n, dtype=np.float64) / SR
        env = (1.0 - np.exp(-t / 0.08)) * np.clip((dur - t) / 0.22, 0.0, 1.0)
        sig = (0.85 * np.sin(2.0 * np.pi * midi_to_hz(m) * t) + 0.15 * np.sin(2.0 * np.pi * midi_to_hz(m + 12) * t)) * env
        add_stereo(mix, st, sig.astype(np.float32), pan=0.0, gain=0.22)

    # 3. Crystalline Arpeggio Groove (synced to 118 BPM 8th notes)
    arp_blocks = [
        (2.15, 4.55, [74, 78, 81, 85, 81, 78], 0.18),
        (4.65, 10.45, [73, 74, 78, 81, 83, 81, 78, 74], 0.20),
        (10.70, 14.85, [74, 78, 79, 83, 86, 83, 79, 78], 0.22),
        (16.10, 19.65, [76, 81, 83, 86, 88, 83], 0.18),
        (20.45, 22.90, [74, 78, 81, 85, 88, 90], 0.18),
    ]
    step = beat * 0.5
    for st, en, notes, g in arp_blocks:
        cur = st
        idx = 0
        while cur < en:
            pan = np.sin(idx * 0.9) * 0.46
            add_stereo(mix, cur, crystal_pluck(midi_to_hz(notes[idx % len(notes)]), 0.65), pan=pan, gain=g)
            cur += step
            idx += 1

    # 4. Crisp Electronic Minimalist Percussion (Act 2 & Act 3 & Act 4 build)
    tb = 4.60
    bi = 0
    while tb < 19.6:
        if 14.95 <= tb <= 15.85:
            tb += beat
            bi += 1
            continue
        if bi % 2 == 0:
            add_stereo(mix, tb, tight_kick(), pan=0.0, gain=0.36)
        add_stereo(mix, tb + beat * 0.5, crisp_hat(), pan=0.28 if (bi % 2 == 0) else -0.28, gain=0.14)
        tb += beat
        bi += 1

    # 5. Frame-Synced Raycast Tactile Foley
    # Act 1: ⌘ + Space double mechanical keycap press (1.36s) -> Liquid stretch into Command Bar (1.88s)
    add_stereo(mix, 1.35, mech_key_thock(0.92), pan=-0.22, gain=0.58)
    add_stereo(mix, 1.38, mech_key_thock(0.76), pan=0.20, gain=0.62)
    add_stereo(mix, 1.88, liquid_morph_whoosh(420.0, 1240.0, 0.36), pan=0.0, gain=0.38)

    # Act 2: Typing "4800 USD to CNY" (4.72..5.40s) + Result unfold pop (5.25s)
    for k in range(15):
        add_stereo(mix, 4.72 + k / 22.0, mech_key_thock(0.96 + (k % 3) * 0.06), pan=-0.18 + (k / 15.0) * 0.36, gain=0.28)
    add_stereo(mix, 5.26, liquid_morph_whoosh(520.0, 1180.0, 0.24), pan=0.0, gain=0.30)

    # Typing "Ask AI: summarize WWDC Liquid Glass" (7.45..8.50s) + Quick AI swell (7.68s)
    for k in range(24):
        add_stereo(mix, 7.45 + k / 32.0, mech_key_thock(1.02 + (k % 4) * 0.05), pan=-0.22 + (k / 24.0) * 0.44, gain=0.24)
    add_stereo(mix, 7.68, liquid_morph_whoosh(460.0, 1480.0, 0.34), pan=0.0, gain=0.34)

    # Act 3: Three Liquid Glass cards entering (10.65, 10.78, 10.92s)
    add_stereo(mix, 10.65, liquid_morph_whoosh(480.0, 980.0, 0.22), pan=-0.42, gain=0.26)
    add_stereo(mix, 10.78, liquid_morph_whoosh(540.0, 1100.0, 0.22), pan=0.0, gain=0.26)
    add_stereo(mix, 10.92, liquid_morph_whoosh(600.0, 1240.0, 0.22), pan=0.42, gain=0.26)

    # Act 3 -> Act 4: Fluted Prism Glass Curtain Whoosh (14.90 -> 16.15s)
    add_stereo(mix, 14.90, fluted_whoosh(1.25), pan=0.0, gain=0.38)

    # Act 4: Typing deploy command (15.85..16.60s) + Crimson Enter key thock (16.90s) + Deployed Success Chime (18.38s)
    for k in range(20):
        add_stereo(mix, 15.85 + k / 34.0, mech_key_thock(0.95 + (k % 3) * 0.05), pan=-0.2 + (k / 20.0) * 0.4, gain=0.24)
    add_stereo(mix, 16.90, mech_key_thock(0.70), pan=0.0, gain=0.68)
    add_stereo(mix, 16.91, tight_kick(0.32), pan=0.0, gain=0.52)
    add_stereo(mix, 18.38, deploy_success_chime(), pan=0.0, gain=0.44)

    # Act 5: Swirling droplets coalesce into Raycast icon (20.30, 20.62s) + Finale crystalline chord (20.95s)
    add_stereo(mix, 20.30, liquid_morph_whoosh(500.0, 1380.0, 0.30), pan=-0.24, gain=0.30)
    add_stereo(mix, 20.62, liquid_morph_whoosh(620.0, 1620.0, 0.32), pan=0.24, gain=0.30)
    add_stereo(mix, 20.95, deploy_success_chime(), pan=0.0, gain=0.32)

    # 6. Studio Hall Reverb + Clean Broadcast Mastering
    mix = studio_reverb(mix)
    t_all = np.arange(N, dtype=np.float64) / SR
    fade_in = np.clip(t_all / 0.03, 0.0, 1.0)
    fade_out = np.clip((DUR - 0.02 - t_all) / 1.0, 0.0, 1.0) ** 1.4
    mix *= (fade_in * fade_out)[:, None]

    rms = np.sqrt(np.mean(mix ** 2) + 1e-12)
    mix *= (10.0 ** (-14.2 / 20.0)) / rms
    mix = np.tanh(mix * 1.12) / np.tanh(1.12) * 0.891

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
