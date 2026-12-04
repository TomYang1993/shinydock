#!/usr/bin/env python3
"""
WWDC Liquid Glass v2 — 24.00s Optical Material Keynote Score & Tactile Glass Foley
48 kHz Stereo · 112 BPM · Fmaj9 -> G6/9 -> Em7 -> Am9 · Strict 1D/2D NumPy shapes (Zero OOM risk)
"""
import os
import wave
import numpy as np

SR = 48000
DUR = 24.00
N = int(round(SR * DUR))
OUT_WAV = "./audio_24s.wav"

rng = np.random.default_rng(20260609)


def midi_to_hz(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def add_stereo(buf: np.ndarray, start_s: float, sig: np.ndarray, pan: float = 0.0, gain: float = 1.0):
    i0 = int(round(start_s * SR))
    if i0 >= N:
        return
    if sig.ndim == 1:
        ang = (np.clip(pan, -1.0, 1.0) + 1.0) * (np.pi * 0.25)
        l_g, r_g = np.cos(ang) * gain, np.sin(ang) * gain
        L = len(sig)
        if i0 < 0:
            sig = sig[-i0:]
            i0 = 0
            L = len(sig)
        end = min(N, i0 + L)
        k = end - i0
        if k > 0:
            buf[i0:end, 0] += sig[:k] * l_g
            buf[i0:end, 1] += sig[:k] * r_g
    else:
        L = sig.shape[0]
        if i0 < 0:
            sig = sig[-i0:, :]
            i0 = 0
            L = sig.shape[0]
        end = min(N, i0 + L)
        k = end - i0
        if k > 0:
            buf[i0:end, :] += sig[:k, :] * gain


def glass_marimba_note(hz: float, dur_s: float = 1.15) -> np.ndarray:
    """Crystalline optical glass bell-marimba with pure inharmonic shimmer."""
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    att = 1.0 - np.exp(-t / 0.004)
    env1 = att * np.exp(-t / 0.34)
    env2 = att * np.exp(-t / 0.14)
    env3 = att * np.exp(-t / 0.055)
    y = (
        0.65 * np.sin(2.0 * np.pi * hz * t) * env1
        + 0.26 * np.sin(2.0 * np.pi * (hz * 2.0) * t) * env2
        + 0.14 * np.sin(2.0 * np.pi * (hz * 3.98) * t) * env3
        + 0.06 * np.sin(2.0 * np.pi * (hz * 5.42) * t) * np.exp(-t / 0.025)
    )
    return y.astype(np.float32)


def warm_rhodes_chord(midis, dur_s: float) -> np.ndarray:
    """Luminous Apple Keynote warm felt-Rhodes & glass harmonica pad."""
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    att = 1.0 - np.exp(-t / 0.16)
    rel = np.clip((dur_s - t) / 0.35, 0.0, 1.0)
    env = att * rel
    y = np.zeros(n, dtype=np.float64)
    for idx, m in enumerate(midis):
        hz = midi_to_hz(m)
        det = 1.0 + (idx - 1.5) * 0.0012
        vib = 1.0 + 0.0016 * np.sin(2.0 * np.pi * (3.6 + idx * 0.2) * t)
        ph = 2.0 * np.pi * hz * det * np.cumsum(vib) / SR
        y += (
            0.55 * np.sin(ph)
            + 0.18 * np.sin(2.0 * ph) * np.exp(-t / 1.4)
            + 0.07 * np.sin(3.0 * ph) * np.exp(-t / 0.55)
        )
    y = y / max(len(midis), 1) * env
    return y.astype(np.float32)


def water_droplet_bloom(f0: float, f1: float, dur_s: float = 0.22) -> np.ndarray:
    """Viscoelastic liquid droplet chirp (classic Apple optical liquid cue)."""
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    p = t / dur_s
    freq = f0 * ((f1 / f0) ** (p ** 0.72))
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    env = (1.0 - np.exp(-t / 0.006)) * np.exp(-t / (dur_s * 0.28))
    y = (0.78 * np.sin(ph) + 0.22 * np.sin(2.0 * ph)) * env
    return y.astype(np.float32)


def haptic_glass_click(freq: float = 1650.0) -> np.ndarray:
    """Crisp Apple Taptic Engine + crystalline glass micro-click."""
    n = int(round(0.055 * SR))
    t = np.arange(n, dtype=np.float64) / SR
    thump = np.sin(2.0 * np.pi * 190.0 * t * np.exp(-t * 18.0)) * np.exp(-t / 0.012)
    ping = np.sin(2.0 * np.pi * freq * t) * np.exp(-t / 0.009)
    return (0.55 * thump + 0.45 * ping).astype(np.float32)


def fluted_prism_whoosh(dur_s: float = 1.25) -> np.ndarray:
    """Shimmering crystalline glass curtain sweep (Act 3 -> Act 4)."""
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    env = np.sin(np.pi * (t / dur_s)) ** 1.6
    # Filtered airy shimmer + ascending glass harmonic cluster
    white = rng.standard_normal(n)
    # Simple 1-pole smooth low-pass air
    air = np.zeros(n, dtype=np.float64)
    a = 0.14
    prev = 0.0
    for i in range(n):
        prev = prev + a * (white[i] - prev)
        air[i] = prev
    shimmer = np.zeros(n, dtype=np.float64)
    for m in [76, 81, 83, 88, 93]:
        hz = midi_to_hz(m)
        shimmer += np.sin(2.0 * np.pi * hz * t + 0.4 * np.sin(2.0 * np.pi * 4.2 * t))
    shimmer /= 5.0
    y = (0.42 * air + 0.58 * shimmer) * env
    return y.astype(np.float32)


def darkroom_press_resonance(dur_s: float = 1.35) -> np.ndarray:
    """Velvety deep sub-thump + luminous glass halo swell (Act 4 touch press)."""
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    sub_env = (1.0 - np.exp(-t / 0.015)) * np.exp(-t / 0.42)
    sub = np.sin(2.0 * np.pi * (62.0 - 16.0 * (t / dur_s)) * t) * sub_env
    halo_env = (1.0 - np.exp(-t / 0.09)) * np.exp(-t / 0.65)
    halo = (
        0.5 * np.sin(2.0 * np.pi * midi_to_hz(69) * t)
        + 0.3 * np.sin(2.0 * np.pi * midi_to_hz(76) * t)
        + 0.2 * np.sin(2.0 * np.pi * midi_to_hz(83) * t)
    ) * halo_env
    return (0.72 * sub + 0.36 * halo).astype(np.float32)


def soft_kick(dur_s: float = 0.24) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    freq = 46.0 + 78.0 * np.exp(-t / 0.028)
    ph = 2.0 * np.pi * np.cumsum(freq) / SR
    env = (1.0 - np.exp(-t / 0.003)) * np.exp(-t / 0.075)
    return (np.sin(ph) * env).astype(np.float32)


def soft_shaker(dur_s: float = 0.055) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)
    # High-pass difference for crisp silky shaker
    hp = np.diff(noise, prepend=0.0)
    env = np.sin(np.pi * t / dur_s) ** 1.4 * np.exp(-t / 0.022)
    return (hp * env * 0.28).astype(np.float32)


def stereo_reverb_tail(mix: np.ndarray) -> np.ndarray:
    """Clean lightweight studio algorithmic hall reflection (zero heavy allocation)."""
    out = mix.copy()
    taps = [
        (0.031, 0.20, 0.14),
        (0.067, 0.15, 0.19),
        (0.119, 0.12, 0.10),
        (0.183, 0.09, 0.12),
        (0.271, 0.06, 0.07),
    ]
    for delay_s, gl, gr in taps:
        d = int(round(delay_s * SR))
        if d < N:
            out[d:, 0] += mix[:-d, 1] * gl
            out[d:, 1] += mix[:-d, 0] * gr
    return out


def main():
    mix = np.zeros((N, 2), dtype=np.float64)
    beat = 60.0 / 112.0  # 0.535714s per beat

    # 1. Warm Luminous Keynote Pad Progression across 5 Acts (Fmaj9 -> G6/9 -> Em7 -> Am9 -> Fmaj9)
    chords = [
        (0.00, 4.65, [53, 60, 64, 67, 72], 0.34),  # Act 1: Warm sunlit Fmaj9
        (4.50, 5.15, [55, 62, 67, 69, 74], 0.38),  # Act 2: Tahoe Aurora G6/9
        (9.50, 5.15, [52, 59, 64, 67, 74], 0.38),  # Act 3: Sunlit Widgets Em9
        (14.50, 4.85, [45, 57, 64, 67, 71], 0.36), # Act 4: Darkroom Studio Am9
        (19.20, 4.80, [53, 60, 64, 67, 76], 0.42), # Act 5: Alabaster Finale Fmaj9#11 lift
    ]
    for st, dur, notes, g in chords:
        pad = warm_rhodes_chord(notes, dur)
        add_stereo(mix, st, pad, pan=-0.12, gain=g * 0.65)
        add_stereo(mix, st + 0.014, pad, pan=0.14, gain=g * 0.65)

    # 2. Gentle Deep Sub-Bass Anchor (clean sine foundation, zero mud)
    bass_prog = [
        (0.0, 4.5, 41), (4.5, 5.0, 43), (9.5, 5.0, 40), (14.5, 4.7, 33), (19.2, 4.5, 41)
    ]
    for st, dur, m in bass_prog:
        n = int(round(dur * SR))
        t = np.arange(n, dtype=np.float64) / SR
        env = (1.0 - np.exp(-t / 0.12)) * np.clip((dur - t) / 0.25, 0.0, 1.0)
        sub = (np.sin(2.0 * np.pi * midi_to_hz(m) * t) * 0.85 + np.sin(2.0 * np.pi * midi_to_hz(m + 12) * t) * 0.15) * env
        add_stereo(mix, st, sub.astype(np.float32), pan=0.0, gain=0.22)

    # 3. Crystalline Glass Marimba Arpeggio Pulse (Act 1 -> Act 3 & Finale shimmer)
    arp_scales = [
        (0.30, 4.20, [72, 76, 79, 84, 79, 76], 0.16),
        (4.65, 9.25, [74, 79, 81, 86, 83, 79, 76, 81], 0.21),
        (9.65, 13.85, [76, 79, 83, 86, 91, 86, 83, 79], 0.22),
        (19.50, 22.80, [72, 76, 79, 84, 88, 91], 0.19),
    ]
    step_s = beat * 0.5  # 8th-note crystalline pulse
    for st, en, notes, g in arp_scales:
        cur = st
        idx = 0
        while cur < en:
            hz = midi_to_hz(notes[idx % len(notes)])
            pan = np.sin(idx * 0.85) * 0.48
            add_stereo(mix, cur, glass_marimba_note(hz, 0.95), pan=pan, gain=g)
            cur += step_s
            idx += 1

    # 4. Restrained Apple Keynote Groove (Soft pulse kick + airy shaker during Act 2 & Act 3)
    t_beat = 4.50
    b_idx = 0
    while t_beat < 14.0:
        if b_idx % 2 == 0:
            add_stereo(mix, t_beat, soft_kick(), pan=0.0, gain=0.34)
        add_stereo(mix, t_beat + beat * 0.5, soft_shaker(), pan=0.32 if (b_idx % 2 == 0) else -0.32, gain=0.14)
        t_beat += beat
        b_idx += 1

    # 5. Frame-Synced Physical Liquid Glass Foley
    # Act 1: Lens rises (0.20s) + morphs into < + O capsule (1.95s)
    add_stereo(mix, 0.20, water_droplet_bloom(420.0, 960.0, 0.28), pan=0.0, gain=0.30)
    add_stereo(mix, 1.98, water_droplet_bloom(520.0, 1280.0, 0.32), pan=0.08, gain=0.34)

    # Act 2: Tab Bar enters (4.55s), Search button detaches (5.12s), Tab switches (5.38s, 6.68s, 7.98s)
    add_stereo(mix, 4.55, water_droplet_bloom(480.0, 1120.0, 0.24), pan=-0.10, gain=0.28)
    add_stereo(mix, 5.12, water_droplet_bloom(660.0, 1480.0, 0.22), pan=0.42, gain=0.28)
    add_stereo(mix, 5.38, haptic_glass_click(1550.0), pan=-0.22, gain=0.32)
    add_stereo(mix, 6.68, haptic_glass_click(1750.0), pan=0.06, gain=0.32)
    add_stereo(mix, 7.98, haptic_glass_click(1950.0), pan=0.28, gain=0.32)

    # Act 3: Calendar + Weather glass widgets bloom + 5 dock icon chimes
    add_stereo(mix, 9.62, water_droplet_bloom(500.0, 1040.0, 0.26), pan=-0.32, gain=0.26)
    add_stereo(mix, 9.80, water_droplet_bloom(580.0, 1180.0, 0.26), pan=0.32, gain=0.26)
    for i, m in enumerate([84, 86, 88, 91, 96]):
        add_stereo(mix, 10.12 + i * 0.14, glass_marimba_note(midi_to_hz(m), 0.72), pan=-0.45 + i * 0.225, gain=0.22)

    # Act 3 -> Act 4: Fluted Prism Glass Curtain Whoosh (13.85s -> 15.10s)
    add_stereo(mix, 13.85, fluted_prism_whoosh(1.25), pan=0.0, gain=0.36)

    # Act 4: Darkroom Tactile Touch-Press Resonance Blooms (15.80s & 17.40s) + Slider subtle ticks
    add_stereo(mix, 15.72, darkroom_press_resonance(1.30), pan=0.0, gain=0.46)
    add_stereo(mix, 17.32, darkroom_press_resonance(1.40), pan=0.0, gain=0.50)

    # Act 5: Droplets coalesce into Iridescent Crystal Emblem (19.35s) + Finale bell bloom (20.10s)
    add_stereo(mix, 19.32, water_droplet_bloom(460.0, 1320.0, 0.34), pan=-0.25, gain=0.32)
    add_stereo(mix, 19.65, water_droplet_bloom(560.0, 1540.0, 0.36), pan=0.25, gain=0.32)
    add_stereo(mix, 20.10, glass_marimba_note(midi_to_hz(84), 2.8), pan=0.0, gain=0.26)
    add_stereo(mix, 20.14, glass_marimba_note(midi_to_hz(88), 2.8), pan=-0.25, gain=0.22)
    add_stereo(mix, 20.18, glass_marimba_note(midi_to_hz(91), 2.8), pan=0.25, gain=0.22)

    # 6. Studio Hall Reverb + Clean Fade + Broadcast Mastering (-14.0 dBFS RMS / -1.0 dBTP)
    mix = stereo_reverb_tail(mix)

    # Smooth fade-in (0.04s) & graceful fade-out (22.90s -> 23.98s)
    t_all = np.arange(N, dtype=np.float64) / SR
    fade_in = np.clip(t_all / 0.04, 0.0, 1.0)
    fade_out = np.clip((DUR - 0.02 - t_all) / 1.05, 0.0, 1.0) ** 1.4
    env_all = (fade_in * fade_out)[:, None]  # strictly 2D (N, 1)
    mix *= env_all

    # Normalize & soft-limit to clean -1.0 dBTP peak
    rms = np.sqrt(np.mean(mix ** 2) + 1e-12)
    target_rms = 10.0 ** (-14.5 / 20.0)
    mix *= (target_rms / rms)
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
