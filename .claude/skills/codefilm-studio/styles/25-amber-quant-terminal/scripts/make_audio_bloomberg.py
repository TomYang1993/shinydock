#!/usr/bin/env python3
"""
Style 30: Bloomberg Terminal x TradingView — C-Minor Institutional Trading Floor Foley Mixer
Duration: 41.8333s (2510 frames @ 60fps, exact 22.00 bars @ 126.20 BPM, natural C-minor resolution!)
Outputs:
  - style30_bloomberg_master.wav (Suno V6 BGM + C-minor mechanical keyboard, <GO> slam, tape & breakout foley)
  - style30_bloomberg_bgm_only.wav (clean Suno V6 BGM only, matched RMS ~-17.2 dB)
"""
import wave
import numpy as np

SR = 48000
FPS = 60
TOTAL_FRAMES = 2510
DUR = TOTAL_FRAMES / FPS  # 41.833333s
N_SAMP = int(round(DUR * SR))

T_START = 0.0835
BPM = 126.20
BEAT = 60.0 / BPM      # 0.475436s
BAR  = 4.0 * BEAT      # 1.901743s

# C Minor institutional harmonic palette
C2  = 65.41
G2  = 98.00
C4  = 261.63
D4  = 293.66
EB4 = 311.13
G4  = 392.00
BB4 = 466.16
C5  = 523.25
D5  = 587.33
EB5 = 622.25
G5  = 783.99
C6  = 1046.50

rng = np.random.default_rng(300126)


def load_suno_trim(path: str) -> np.ndarray:
    with wave.open(path, 'rb') as w:
        sr = w.getframerate()
        assert sr == SR
        ch = w.getnchannels()
        raw = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).reshape(-1, ch).astype(np.float32) / 32768.0
    i0 = int(round(T_START * SR))
    seg = raw[i0:i0 + N_SAMP]
    if len(seg) < N_SAMP:
        seg = np.vstack([seg, np.zeros((N_SAMP - len(seg), 2), dtype=np.float32)])
    # Clean 6ms head fade & natural tail polish (41.2 -> 41.80s)
    fi = int(0.006 * SR)
    seg[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)[:, None]
    f0 = int(41.25 * SR)
    f1 = int(41.80 * SR)
    ramp = 0.5 * (1.0 + np.cos(np.linspace(0.0, np.pi, f1 - f0, dtype=np.float32)))
    seg[f0:f1] *= ramp[:, None]
    seg[f1:] = 0.0
    return seg


def add_stereo(buf: np.ndarray, t_sec: float, mono: np.ndarray, gain: float = 1.0, pan: float = 0.0):
    i0 = int(round(t_sec * SR))
    if i0 >= len(buf) or i0 + len(mono) <= 0:
        return
    s0 = max(0, -i0)
    d0 = max(0, i0)
    length = min(len(mono) - s0, len(buf) - d0)
    if length <= 0:
        return
    ang = (pan + 1.0) * 0.25 * np.pi
    gl, gr = np.cos(ang) * gain, np.sin(ang) * gain
    seg = mono[s0:s0 + length]
    buf[d0:d0 + length, 0] += seg * gl
    buf[d0:d0 + length, 1] += seg * gr


def synth_mech_key(pitch: float = 2100.0, heavy: bool = False) -> np.ndarray:
    """Authoritative Bloomberg Starboard mechanical keyboard clack."""
    dur = 0.048 if heavy else 0.028
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    click = np.sin(2 * np.pi * pitch * t) * np.exp(-t / 0.0024) * 0.65
    thock = np.sin(2 * np.pi * (165.0 if heavy else 260.0) * t) * np.exp(-t / (0.014 if heavy else 0.007)) * (0.95 if heavy else 0.55)
    noise = rng.normal(0, 1, n).astype(np.float32) * np.exp(-t / 0.0025) * 0.30
    return (click + thock + noise) * 0.72


def synth_chrono_tick(pitch: float = 3400.0) -> np.ndarray:
    """Razor-sharp market-open quartz chronometer tick."""
    n = int(0.015 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    return np.sin(2 * np.pi * pitch * t) * np.exp(-t / 0.0016) * 0.65


def synth_terminal_ping(freq: float, dur: float = 0.16) -> np.ndarray:
    """Clean institutional order-fill / alert harmonic ping."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    sig = np.sin(2 * np.pi * freq * t) * 0.8 + np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t / 0.03) * 0.20
    env = (1.0 - np.exp(-t / 0.002)) * np.exp(-t / (dur * 0.30))
    return sig * env * 0.55


def synth_sub_impact(freq: float = C2, dur: float = 0.32) -> np.ndarray:
    """Deep authoritative C2 market-open / <GO> slam / breakout sub impact."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = freq * (1.0 + 1.15 * np.exp(-t / 0.022))
    phase = 2 * np.pi * np.cumsum(f) / SR
    env = (1.0 - np.exp(-t / 0.003)) * np.exp(-t / 0.11)
    return (np.sin(phase) * 0.85 + np.sin(2 * phase) * 0.15) * env


def synth_data_sweep(dur: float = 0.28, upward: bool = True) -> np.ndarray:
    """Sleek precision air/data sweep for multi-pane expansion & axis rescale."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    u = t / dur
    env = np.maximum(0.0, np.sin(np.pi * u)) ** 1.5
    f = (260 + 980 * u) if upward else (1120 - 820 * u)
    phase = 2 * np.pi * np.cumsum(f) / SR
    air = rng.normal(0, 1, n).astype(np.float32)
    air = np.convolve(air, np.ones(10, dtype=np.float32) / 10.0, mode='same')
    return (np.sin(phase) * 0.20 + air * 0.24) * env


def main():
    bgm_raw = load_suno_trim('./suno_48k.wav')
    cur_rms = float(np.sqrt(np.mean(bgm_raw ** 2) + 1e-12))
    target_rms = 10 ** (-17.4 / 20.0)
    bgm = bgm_raw * (target_rms / cur_rms)

    sfx = np.zeros((N_SAMP, 2), dtype=np.float32)

    # Shot 1 (0.00 - 3.80s, Bars 0-2): Pre-Market Countdown 09:29:57 -> 09:30:00 + Command Line Typing
    for b in range(6):
        add_stereo(sfx, b * BEAT, synth_chrono_tick(3200 + b * 120), 0.14, 0.0)
    for k in range(14):
        add_stereo(sfx, 1.35 + k * 0.11, synth_mech_key(1950 + (k % 5) * 140), 0.11, -0.25 + (k / 14.0) * 0.5)

    # Shot 2 (3.80 - 7.61s, Bars 2-4): Physical Bloomberg Keyboard — Yellow <EQUITY> + Green <GO> SLAM!
    add_stereo(sfx, BAR * 2.0, synth_data_sweep(0.24, True), 0.16, 0.0)
    add_stereo(sfx, BAR * 2.45, synth_mech_key(2200, True), 0.24, -0.20)  # Yellow EQUITY key
    add_stereo(sfx, BAR * 2.75, synth_mech_key(2050, False), 0.18, 0.0)   # G key
    add_stereo(sfx, BAR * 2.90, synth_mech_key(2150, False), 0.18, 0.05)  # P key
    # ICONIC GREEN <GO> KEY SLAM right at Bar 3.35!
    add_stereo(sfx, BAR * 3.35, synth_mech_key(1650, True), 0.34, 0.25)
    add_stereo(sfx, BAR * 3.35, synth_sub_impact(C2, 0.34), 0.26, 0.0)
    add_stereo(sfx, BAR * 3.37, synth_terminal_ping(C5, 0.24), 0.14, 0.25)

    # Shot 3 (7.61 - 15.21s, Bars 4-8): Live TradingView Supercharts Candlestick Feed + EMA/Volume Profile
    add_stereo(sfx, BAR * 4.0, synth_sub_impact(C2, 0.26), 0.22, 0.0)
    add_stereo(sfx, BAR * 4.02, synth_data_sweep(0.28, True), 0.18, 0.0)
    for k in range(14):
        t_c = BAR * 4.2 + k * BEAT
        add_stereo(sfx, t_c, synth_chrono_tick(2900 + (k % 4) * 180), 0.08, -0.3 + (k / 14.0) * 0.6)
        if k % 4 == 0:
            add_stereo(sfx, t_c, synth_terminal_ping([C5, EB5, G5, C6][(k // 4) % 4], 0.16), 0.09, 0.15)

    # Shot 4 (15.21 - 19.02s, Bars 8-10): Tension Coil Under $148.00 Resistance + Bid Wall Stacking
    add_stereo(sfx, BAR * 8.0, synth_data_sweep(0.24, False), 0.14, 0.0)
    for k in range(8):
        add_stereo(sfx, BAR * 8.15 + k * (BEAT * 0.9), synth_chrono_tick(3400 + k * 140), 0.12, 0.0)

    # Shot 5 (19.02 - 22.82s, Bars 10-12): MASSIVE AXIS-RESCALE-SHOCK BREAKOUT!!
    add_stereo(sfx, BAR * 10.0, synth_sub_impact(C2, 0.40), 0.32, 0.0)
    add_stereo(sfx, BAR * 10.02, synth_data_sweep(0.36, True), 0.26, 0.0)
    add_stereo(sfx, BAR * 10.12, synth_terminal_ping(G5, 0.24), 0.16, -0.15)
    add_stereo(sfx, BAR * 10.28, synth_terminal_ping(C6, 0.34), 0.18, 0.15)

    # Shot 6 (22.82 - 28.53s, Bars 12-15): Level 2 Order-Book Depth Wall + Institutional Tape Fills
    add_stereo(sfx, BAR * 12.0, synth_data_sweep(0.26, True), 0.16, 0.0)
    fill_notes = [C5, EB5, G5, BB4, C5, G5, C6, G5]
    for k, fn in enumerate(fill_notes):
        t_f = BAR * 12.2 + k * 0.62
        add_stereo(sfx, t_f, synth_terminal_ping(fn, 0.13), 0.10, -0.35 + (k % 2) * 0.70)
        add_stereo(sfx, t_f, synth_mech_key(2400, False), 0.08, -0.35 + (k % 2) * 0.70)

    # Shot 7 (28.53 - 32.33s, Bars 15-17): S&P 500 Sector Treemap Heatmap
    add_stereo(sfx, BAR * 15.0, synth_sub_impact(C2, 0.26), 0.22, 0.0)
    for k in range(6):
        add_stereo(sfx, BAR * 15.2 + k * BEAT, synth_terminal_ping([C5, D5, EB5, G5, C6, G5][k], 0.15), 0.10, -0.3 + k * 0.12)

    # Shot 8 (32.33 - 38.03s, Bars 17-20): 4-Quadrant Institutional Desk Expansion (NVDA/BTC/US10Y/SPX)
    add_stereo(sfx, BAR * 17.0, synth_data_sweep(0.32, False), 0.20, 0.0)
    for q in range(4):
        add_stereo(sfx, BAR * 17.15 + q * 0.20, synth_mech_key(2000 + q * 180, False), 0.15, -0.35 + q * 0.23)
    add_stereo(sfx, BAR * 18.5, synth_terminal_ping(C6, 0.26), 0.12, 0.0)

    # Shot 9 (38.03 - 41.83s, Bars 20-22): TERMINAL · POWER OF <GO> Finale on Natural C-Minor Chord
    add_stereo(sfx, BAR * 20.0, synth_sub_impact(C2, 0.42), 0.26, 0.0)
    add_stereo(sfx, BAR * 20.02, synth_mech_key(1750, True), 0.24, 0.0)
    add_stereo(sfx, BAR * 20.10, synth_terminal_ping(G5, 0.45), 0.13, -0.1)
    add_stereo(sfx, BAR * 20.22, synth_terminal_ping(C6, 0.55), 0.14, 0.1)

    master = bgm + sfx
    pk_m = float(np.max(np.abs(master)))
    if pk_m > 0.91:
        master = np.tanh(master * (0.91 / pk_m) * 1.12) / np.tanh(1.12) * 0.91

    bgm_only = bgm.copy()
    pk_b = float(np.max(np.abs(bgm_only)))
    if pk_b > 0.91:
        bgm_only *= (0.91 / pk_b)

    def save_wav(path: str, arr: np.ndarray):
        pcm = np.clip(arr * 32767.0, -32768, 32767).astype(np.int16)
        with wave.open(path, 'wb') as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        rms_db = 20.0 * np.log10(float(np.sqrt(np.mean(arr ** 2) + 1e-12)))
        pk_db = 20.0 * np.log10(float(np.max(np.abs(arr)) + 1e-12))
        print(f"Saved {path}: dur={len(arr)/SR:.3f}s | RMS={rms_db:.2f} dB | Peak={pk_db:.2f} dBFS")

    save_wav('./style30_bloomberg_master.wav', master)
    save_wav('./style30_bloomberg_bgm_only.wav', bgm_only)


if __name__ == '__main__':
    main()
