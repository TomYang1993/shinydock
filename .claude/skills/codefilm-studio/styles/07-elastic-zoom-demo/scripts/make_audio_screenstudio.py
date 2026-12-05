#!/usr/bin/env python3
"""
Style 26: Screen Studio — 3D Elastic Auto-Zoom & macOS Product Demo Launch Film
Audio Mixer: G major · 123.1 BPM · 38.80s (2,328 frames @ 60fps)
Outputs:
  - style26_screenstudio_master.wav (Suno V6 BGM + G-major glossy macOS zoom whooshes & clicks)
  - style26_screenstudio_bgm_only.wav (Clean level-matched BGM-only master)
"""
import math
import wave
import numpy as np

SR = 48000
DUR = 38.80
N = int(round(DUR * SR))
T_START = 0.570  # Exact active onset in suno_48k.wav

rng = np.random.default_rng(202626)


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
    fout = int(0.70 * SR)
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


def synth_mac_click(freq: float = 2150.0) -> np.ndarray:
    """Crisp tactile macOS trackpad click."""
    dur = 0.030
    t = np.arange(int(dur * SR)) / SR
    thock = np.sin(2 * np.pi * 230 * t) * np.exp(-t * 145)
    tick = np.sin(2 * np.pi * freq * t) * np.exp(-t * 310)
    return (0.52 * thock + 0.48 * tick).astype(np.float32)


def synth_elastic_zoom(dur: float = 0.30, up: bool = True) -> np.ndarray:
    """Signature glossy spring-zoom camera air glide (up=zoom in, down=zoom out)."""
    t = np.arange(int(dur * SR)) / SR
    u = t / dur
    env = np.sin(np.pi * u) ** 1.65
    f0, f1 = (320.0, 1380.0) if up else (1280.0, 340.0)
    ph = 2 * np.pi * np.cumsum(f0 + (f1 - f0) * (u ** 0.85)) / SR
    noise = rng.standard_normal(len(t))
    kern = np.ones(16) / 16.0
    air = np.convolve(noise, kern, mode="same") * 0.40
    return ((air + np.sin(ph) * 0.28) * env).astype(np.float32)


def synth_marimba_chime(freqs, dur: float = 0.56) -> np.ndarray:
    """Bright glossy G-major kalimba/bell pop chime."""
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros_like(t)
    for k, f in enumerate(freqs):
        env = np.exp(-t * (6.2 + k * 1.1)) * (1.0 - np.exp(-t * 340))
        out += (0.42 / len(freqs)) * (np.sin(2 * np.pi * f * t) + 0.22 * np.sin(2 * np.pi * 2.0 * f * t)) * env
    return out.astype(np.float32)


def synth_cushion_sub(freq: float = 98.00, dur: float = 0.22) -> np.ndarray:
    """Punchy warm G2 (98.00 Hz) elastic sub pulse."""
    t = np.arange(int(dur * SR)) / SR
    f = freq * (1.0 + 0.48 * np.exp(-t * 38))
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.exp(-t * 13.5) * (1.0 - np.exp(-t * 460))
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
    cur_rms = np.sqrt(np.mean(bgm_raw ** 2)) + 1e-12
    bgm = bgm_raw * ((10 ** (-16.2 / 20.0)) / cur_rms)
    bgm = np.tanh(bgm * 1.04) * 0.88
    write_wav("style26_screenstudio_bgm_only.wav", bgm, "BGM ONLY")

    foley = np.zeros_like(bgm)

    # Shot 1 (0.00s): Glossy icon pop
    add_stereo(foley, 0.15, synth_marimba_chime([392.00, 587.33, 783.99], 0.55), gain=0.15)

    # Shot 2 (2.45 - 5.35s): Raw -> Screen Studio elastic inset transformation at 4.15s!
    add_stereo(foley, 4.15, synth_elastic_zoom(0.32, up=True), gain=0.22)
    add_stereo(foley, 4.20, synth_marimba_chime([392.00, 493.88, 587.33, 783.99], 0.52), gain=0.19)

    # Shot 3 (5.35 - 8.30s): Auto-Zoom Macro Punch-In #1 + Click Deploy at 6.75s!
    add_stereo(foley, 6.20, synth_elastic_zoom(0.30, up=True), gain=0.20, pan=0.15)
    add_stereo(foley, 6.75, synth_mac_click(2250.0), gain=0.24, pan=0.15)
    add_stereo(foley, 6.77, synth_marimba_chime([587.33, 783.99, 987.77], 0.45), gain=0.18, pan=0.15)

    # Shot 4 (8.30 - 11.75s): Follow-Cursor Whip-Pan + Toggle ON at 10.20s + Zoom Out at 11.00s!
    add_stereo(foley, 8.35, synth_cushion_sub(98.00, 0.22), gain=0.20)
    add_stereo(foley, 9.10, synth_elastic_zoom(0.26, up=True), gain=0.17, pan=-0.12)
    add_stereo(foley, 10.20, synth_mac_click(2350.0), gain=0.24, pan=0.10)
    add_stereo(foley, 10.22, synth_marimba_chime([659.25, 783.99, 1174.66], 0.40), gain=0.16)
    add_stereo(foley, 11.00, synth_elastic_zoom(0.30, up=False), gain=0.18)

    # Shot 5 (11.75 - 15.00s): Wallpaper Swatch Clicks (12.45s, 13.25s, 14.05s)
    for idx, ts in enumerate([12.45, 13.25, 14.05]):
        add_stereo(foley, ts, synth_mac_click(2000.0 + idx * 180), gain=0.21, pan=0.28)
        add_stereo(foley, ts + 0.01, synth_marimba_chime([587.33 + idx * 98, 783.99 + idx * 110], 0.28), gain=0.13, pan=0.28)

    # Shot 6 (15.00s): Breath Dip Interstitial
    add_stereo(foley, 15.00, synth_elastic_zoom(0.28, up=False), gain=0.14)

    # Shot 7 (16.50 - 20.00s): Purple Zoom-Block Timeline Scrubs
    add_stereo(foley, 16.55, synth_cushion_sub(98.00, 0.22), gain=0.18)
    add_stereo(foley, 17.55, synth_elastic_zoom(0.28, up=True), gain=0.19)
    add_stereo(foley, 19.10, synth_elastic_zoom(0.28, up=False), gain=0.17)

    # Shot 8 (20.00 - 23.00s): 16:9 -> 9:16 Vertical Reframe click at 21.15s!
    add_stereo(foley, 21.15, synth_mac_click(2200.0), gain=0.24)
    add_stereo(foley, 21.18, synth_elastic_zoom(0.30, up=True), gain=0.20)
    add_stereo(foley, 21.20, synth_marimba_chime([587.33, 783.99, 987.77, 1174.66], 0.50), gain=0.18)

    # Shot 9 (23.00 - 27.20s): Webcam PiP Shrink + Auto-Captions
    add_stereo(foley, 24.40, synth_elastic_zoom(0.28, up=True), gain=0.15)
    add_stereo(foley, 26.20, synth_elastic_zoom(0.28, up=False), gain=0.14)

    # Shot 10 (27.20 - 31.80s): Export & Copy Link click (28.45s) + Done chime (30.45s)
    add_stereo(foley, 28.45, synth_mac_click(2100.0), gain=0.24)
    add_stereo(foley, 30.45, synth_marimba_chime([392.00, 493.88, 587.33, 783.99, 1174.66], 0.72), gain=0.21)

    # Shot 11 (31.80 - 33.75s): 4-Beat Strobe (RECORD / ZOOM / POLISH / SHARE)
    for b in range(4):
        tb = 31.80 + b * 0.4875
        add_stereo(foley, tb, synth_cushion_sub(98.00, 0.20), gain=0.24)
        add_stereo(foley, tb, synth_mac_click(1950 + b * 170), gain=0.20, pan=-0.2 + b * 0.13)

    # Shot 12 (33.75 - 36.20s): 3D Multi-Format Showcase Fan
    add_stereo(foley, 33.75, synth_elastic_zoom(0.34, up=True), gain=0.20)

    # Shot 13 (36.20 - 38.80s): Screen Studio Finale Lockup Chime
    add_stereo(foley, 36.20, synth_marimba_chime([392.00, 493.88, 587.33, 739.99, 987.77], 1.30), gain=0.18)

    mix = bgm * 0.93 + foley * 0.90
    fout = int(0.70 * SR)
    mix[-fout:] *= (np.linspace(1.0, 0.0, fout) ** 1.5)[:, None]
    mix_rms = np.sqrt(np.mean(mix ** 2)) + 1e-12
    mix = mix * ((10 ** (-16.3 / 20.0)) / mix_rms)
    mix = np.tanh(mix * 1.02) * 0.89
    write_wav("style26_screenstudio_master.wav", mix, "MASTER + FOLEY")


if __name__ == "__main__":
    main()
