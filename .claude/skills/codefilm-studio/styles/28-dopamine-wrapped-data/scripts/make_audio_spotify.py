#!/usr/bin/env python3
"""
Style 20 (Spotify Wrapped 2026 — High-Saturation Dopamine Data Film)
C-Minor Nu-Disco Pop Foley & User-Recording BGM Mixer (38.80s @ 48kHz Stereo)
"""
import os, wave
import numpy as np

SR = 48000
DUR = 38.80
N = int(round(DUR * SR))
T_START = 0.544  # Exact active start from user_rec_48k.wav analysis

DIR = "./style20_spotify"
REC_WAV = os.path.join(DIR, "user_rec_48k.wav")
OUT_MASTER = os.path.join(DIR, "style20_spotify_master.wav")
OUT_BGM = os.path.join(DIR, "style20_spotify_bgm_only.wav")

def load_stereo(path):
    with wave.open(path, "rb") as w:
        assert w.getframerate() == SR and w.getnchannels() == 2
        raw = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16)
    return raw.reshape(-1, 2).astype(np.float64) / 32768.0

def save_stereo(path, arr):
    clipped = np.clip(arr, -0.985, 0.985)
    pcm = (clipped * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    rms = 20 * np.log10(np.sqrt(np.mean(clipped**2)) + 1e-12)
    pk = 20 * np.log10(np.max(np.abs(clipped)) + 1e-12)
    print(f"Wrote {path} ({len(arr)/SR:.2f}s) | RMS={rms:.2f} dB, Peak={pk:.2f} dB")

def add_stereo(buf, t_sec, sig, gain=1.0, pan=0.0):
    i0 = int(round(t_sec * SR))
    if i0 >= len(buf) or i0 + len(sig) <= 0:
        return
    s0 = max(0, -i0)
    d0 = max(0, i0)
    ln = min(len(sig) - s0, len(buf) - d0)
    if ln <= 0:
        return
    gL = gain * np.cos((pan + 1.0) * np.pi / 4.0)
    gR = gain * np.sin((pan + 1.0) * np.pi / 4.0)
    buf[d0:d0+ln, 0] += sig[s0:s0+ln] * gL
    buf[d0:d0+ln, 1] += sig[s0:s0+ln] * gR

def sub_hit(freq=65.41, dur=0.38):  # C2 = 65.41 Hz!
    t = np.arange(int(dur * SR)) / SR
    f = freq * (1.0 + 1.6 * np.exp(-t * 32.0))
    phase = 2 * np.pi * np.cumsum(f) / SR
    env = (1.0 - np.exp(-t * 240.0)) * np.exp(-t * 7.5)
    return np.sin(phase) * env * 0.90

def disco_riser(dur=0.55, f0=260.0, f1=1800.0):
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    env = (u ** 1.6) * (1.0 - np.exp(-(1.0 - u) * 28.0))
    rng = np.random.default_rng(7)
    air = np.convolve(rng.standard_normal(len(t)), np.ones(10)/10, mode="same") * 0.40
    sweep = np.sin(2 * np.pi * (f0 * t + 0.5 * (f1 - f0) * t * u)) * 0.35
    return (air + sweep) * env

def slot_tick(freq=1350.0, dur=0.022):
    t = np.arange(int(dur * SR)) / SR
    env = np.exp(-t * 210.0)
    return (np.sin(2 * np.pi * freq * t) + 0.4 * np.sin(2 * np.pi * freq * 1.5 * t)) * env * 0.55

def synth_pop_chord(freqs, dur=0.58):
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros_like(t)
    for i, f in enumerate(freqs):
        d = i * 0.022
        tt = np.maximum(0.0, t - d)
        mask = t >= d
        env = (1.0 - np.exp(-tt * 160.0)) * np.exp(-tt * 7.2) * mask
        out += (np.sin(2 * np.pi * f * tt) + 0.30 * np.sin(2 * np.pi * f * 2.0 * tt)) * env
    return out / max(1, len(freqs)) * 0.85

def vinyl_drop(dur=0.22):
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    f = 920.0 * np.exp(-u * 2.8) + 180.0
    phase = 2 * np.pi * np.cumsum(f) / SR
    env = np.sin(np.pi * u) ** 0.8
    return np.sin(phase) * env * 0.45

def main():
    raw = load_stereo(REC_WAV)
    i0 = int(round(T_START * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0+avail]

    fi = int(0.015 * SR)
    bgm[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    fo = int(0.35 * SR)
    bgm[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]

    # Normalize main body (1.0s..36.0s) to -15.6 dBFS preserving crisp tail fade
    body_rms = np.sqrt(np.mean(bgm[int(1.0*SR):int(36.0*SR)]**2))
    target_rms = 10 ** (-15.6 / 20.0)
    bgm *= (target_rms / max(body_rms, 1e-9))

    save_stereo(OUT_BGM, bgm)

    # C-minor pentatonic accents: C5=523.25, Eb5=622.25, F5=698.46, G5=783.99, Bb5=932.33, C6=1046.50
    fx = np.zeros((N, 2), dtype=np.float64)

    # Shot 1: Intro Ribbon Ignition Hit
    add_stereo(fx, 0.48, sub_hit(65.41, 0.42), gain=0.22, pan=0.0)

    # Shot 3: 48,920 MINUTES slot-counter rapid ticks!
    for k in range(14):
        add_stereo(fx, 4.10 + k * 0.14, slot_tick(1100 + k * 90), gain=0.09, pan=-0.25 + (k % 2) * 0.5)
    add_stereo(fx, 6.20, synth_pop_chord([523.25, 622.25, 783.99, 1046.50], 0.48), gain=0.13, pan=0.0)

    # Shot 4 (7.00s): TOP 0.5% Starburst Pop!
    add_stereo(fx, 7.00, sub_hit(65.41, 0.40), gain=0.20, pan=0.0)

    # Shot 6 (11.50s): Top 5 Genres bouncy pill drops!
    for k, freq in enumerate([523.25, 622.25, 698.46, 783.99, 1046.50]):
        add_stereo(fx, 11.75 + k * 0.24, synth_pop_chord([freq, freq * 1.5], 0.22), gain=0.10, pan=-0.4 + k * 0.2)

    # Pre-Drop Riser into 15.80s Main Dance Floor Drop!
    add_stereo(fx, 15.20, disco_riser(0.58, 300, 1900), gain=0.15, pan=0.0)
    add_stereo(fx, 15.80, sub_hit(65.41, 0.48), gain=0.25, pan=0.0)

    # Shot 8 (17.20s): Top Song Vinyl drop!
    add_stereo(fx, 17.20, vinyl_drop(0.24), gain=0.14, pan=-0.2)

    # Shot 9 (20.50s Peak -15.2 dB): Top 5 Artists Collage Pop!
    add_stereo(fx, 20.50, sub_hit(65.41, 0.44), gain=0.22, pan=0.0)
    add_stereo(fx, 20.52, synth_pop_chord([523.25, 622.25, 783.99, 932.33], 0.52), gain=0.12, pan=0.0)

    # Shot 12 (28.60s): 4-Beat Hyper Strobe hits leading into 30.50s Super-Climax!
    for idx, ts in enumerate([28.60, 29.06, 29.53, 29.99]):
        add_stereo(fx, ts, slot_tick(1250 + idx * 260, 0.032), gain=0.15, pan=(-0.35 if idx % 2 == 0 else 0.35))

    # Shot 13 (30.50s): Multi-Column Shareable Wrapped Wall Drop!
    add_stereo(fx, 30.50, sub_hit(65.41, 0.48), gain=0.26, pan=0.0)

    # Shot 14/15 (35.50s BIGGEST HIT -14.3 dB): Hero 2026 Wrapped Card & Green Ribbon Finale!
    add_stereo(fx, 35.48, sub_hit(65.41, 0.52), gain=0.26, pan=0.0)
    add_stereo(fx, 35.50, synth_pop_chord([523.25, 622.25, 783.99, 1046.50, 1244.51], 0.78), gain=0.15, pan=0.0)

    master = bgm * 0.94 + fx
    peak = np.max(np.abs(master))
    if peak > 0.78:
        master = np.tanh(master / 0.88) * 0.86

    save_stereo(OUT_MASTER, master)

if __name__ == "__main__":
    main()
