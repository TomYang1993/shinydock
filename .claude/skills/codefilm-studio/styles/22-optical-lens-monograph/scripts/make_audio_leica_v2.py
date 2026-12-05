#!/usr/bin/env python3
"""
Style 6 v2: Leica Wetzlar Optical Monograph — Dual Audio Master
Masters BOTH user-uploaded Suno Pro V6 tracks (Track A: rec2_raw.wav 92.1 BPM,
Track B: rec1_raw.wav 96.4 BPM — both G minor, both hitting Section B/C right
at 16.28s!) cleanly to 23.00s, plus ultra-refined Leica M mechanical foley
(brass shutter-dial detents in Act 2 and the unmistakable whisper-crisp Leica M
cloth focal-plane shutter click at 16.18s!).
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 23.0
N = int(SR * DUR)

def load_wav_stereo(path):
    with wave.open(path, "rb") as w:
        assert w.getframerate() == SR
        assert w.getnchannels() == 2
        raw = w.readframes(w.getnframes())
    return np.frombuffer(raw, dtype=np.int16).reshape(-1, 2).astype(np.float64) / 32768.0

def save_wav_stereo(path, data):
    peak = np.max(np.abs(data))
    if peak > 0.94:
        data = data * (0.94 / peak)
    pcm = np.clip(data * 32767.0, -32768, 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    rms_db = 20 * np.log10(np.sqrt(np.mean(data ** 2)) + 1e-12)
    pk_db = 20 * np.log10(np.max(np.abs(data)) + 1e-12)
    print(f"Wrote {path} ({DUR:.2f}s) | RMS={rms_db:.2f} dB, Peak={pk_db:.2f} dB")

def biquad_lp(x, fc):
    alpha = math.exp(-2.0 * math.pi * fc / SR)
    y = np.zeros_like(x)
    prev = 0.0
    for i in range(len(x)):
        prev = (1.0 - alpha) * x[i] + alpha * prev
        y[i] = prev
    return y

def add_stereo(buf, t_sec, sig, gain=1.0, pan=0.0):
    i0 = int(round(t_sec * SR))
    if i0 >= N or i0 + len(sig) <= 0:
        return
    s0 = max(0, -i0)
    d0 = max(0, i0)
    ln = min(len(sig) - s0, N - d0)
    if ln <= 0:
        return
    gL = gain * math.cos((pan + 1.0) * math.pi * 0.25)
    gR = gain * math.sin((pan + 1.0) * math.pi * 0.25)
    chunk = sig[s0:s0 + ln]
    buf[d0:d0 + ln, 0] += chunk * gL
    buf[d0:d0 + ln, 1] += chunk * gR

def make_brass_detent(rng, pitch=1.0):
    # Delicate milled Leica M brass shutter-speed dial click (14ms)
    n = int(0.016 * SR)
    t = np.arange(n) / SR
    click = np.sin(2 * np.pi * 3100 * pitch * t) * np.exp(-t / 0.0012) * 0.55
    brass = np.sin(2 * np.pi * 1175 * pitch * t) * np.exp(-t / 0.0032) * 0.35
    snap = biquad_lp(rng.normal(0, 0.35, n), 5400.0) * np.exp(-t / 0.0010)
    return click + brass + snap

def make_leica_cloth_shutter(rng):
    # Iconic whisper-crisp Leica M rubberized cloth focal-plane shutter ("tsk-clack", 58ms)
    n = int(0.068 * SR)
    t = np.arange(n) / SR
    # Curtain 1 release (0ms)
    c1 = (np.sin(2 * np.pi * 240 * t) * 0.55 + np.sin(2 * np.pi * 2150 * t) * 0.35 + rng.normal(0, 0.45, n)) * np.exp(-t / 0.0032)
    # Curtain 2 settle (22ms later — classic 1/500s + brake whisper)
    t2 = np.maximum(0.0, t - 0.022)
    m2 = (t >= 0.022).astype(np.float64)
    c2 = m2 * (np.sin(2 * np.pi * 190 * t2) * 0.65 + np.sin(2 * np.pi * 1680 * t2) * 0.28 + rng.normal(0, 0.35, n)) * np.exp(-t2 / 0.0042)
    return biquad_lp(c1 + c2, 5800.0)

def make_glass_chime(freq=783.99):
    # Ultra-delicate G5 optical crystal glass harmonic shimmer when lenses align
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * freq * t) * 0.5 + np.sin(2 * np.pi * freq * 2.0 * t) * 0.18) * np.exp(-t / 0.14) * (1.0 - np.exp(-t / 0.008))
    return sig * 0.25

def process_track(src_path, t_start, out_path, rng):
    raw = load_wav_stereo(src_path)
    i0 = int(round(t_start * SR))
    bgm = np.zeros((N, 2), dtype=np.float64)
    avail = min(N, len(raw) - i0)
    bgm[:avail] = raw[i0:i0 + avail]

    # Normalize active body (1s..19s) cleanly to -16.0 dBFS RMS
    ref_rms = math.sqrt(float(np.mean(bgm[int(1.0*SR):int(19.0*SR)] ** 2)))
    target_rms = 10.0 ** (-16.0 / 20.0)
    bgm *= (target_rms / max(ref_rms, 1e-9))

    t = np.arange(N) / SR
    env = np.clip(t / 0.02, 0.0, 1.0) * np.clip((DUR - t) / 1.25, 0.0, 1.0)
    bgm *= env[:, None]

    # Subtle Leica mechanical craft foley
    foley = np.zeros((N, 2), dtype=np.float64)
    # Act 2: Brass shutter-speed dial clicks (2000 -> 1000 -> 500 -> 250 -> 125)
    for i, bt in enumerate([4.97, 5.62, 6.28, 6.94, 7.59]):
        add_stereo(foley, bt, make_brass_detent(rng, 0.96 + 0.025 * i), gain=0.22, pan=-0.10 + 0.05 * i)
    # Act 3: Subtle crystal glass alignment harmonic as aspherical elements float into place
    add_stereo(foley, 8.24, make_glass_chime(783.99), gain=0.16, pan=0.0)
    add_stereo(foley, 11.45, make_brass_detent(rng, 0.88), gain=0.16, pan=0.0)
    # Act 4 (16.18s): ICONIC LEICA M CLOTH SHUTTER RELEASE!
    add_stereo(foley, 16.18, make_leica_cloth_shutter(rng), gain=0.52, pan=0.0)

    master = np.tanh((bgm + foley) * 1.04) / 1.04
    save_wav_stereo(out_path, master)

def main():
    rng = np.random.default_rng(50)
    # rec2 (05-28-33, audible 1.430s) = Track A (92.1 BPM)
    process_track("./rec2_raw.wav", 1.425,
                  "./leica_v2_trackA_master.wav", rng)
    # rec1 (05-29-26, audible 1.394s) = Track B (96.4 BPM)
    process_track("./rec1_raw.wav", 1.390,
                  "./leica_v2_trackB_master.wav", rng)

if __name__ == "__main__":
    main()
