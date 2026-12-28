#!/usr/bin/env python3
"""
Track B Audio Pipeline for 《가가 가가?》 (GagaGaga) — AAA Sound Engine Upgrade
1. Converts & loudness-normalizes 6 seamless looping BGM/ambient stems via ffmpeg:
   - bgm_investigate.m4a, bgm_chase.m4a, bgm_fever_climax.m4a, bgm_rain_ambient.m4a
   - amb_city_dawn.m4a, amb_harbor_night.m4a (procedural stereo ambience)
2. Synthesizes 28 crisp, commercial-quality 16-bit 44.1kHz mono WAV SFX using
   Python stdlib only (wave, math, struct, random), including re-mastered hero SFX.
"""

import json
import math
import os
import random
import re
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

ROOT = Path("/Users/u_mo_c/Documents/BOKKI Train")
VAULT = ROOT / "Assets" / "FreeMediaVault"
OUT_DIR = ROOT / "GagaGaga" / "App" / "Resources" / "Audio"
FFMPEG = "/opt/homebrew/bin/ffmpeg"

SR = 44100
TWO_PI = 2.0 * math.pi


# ---------------------------------------------------------------------------
# Part 1: Seamless BGM Loops (ffmpeg)
# ---------------------------------------------------------------------------

def measure_lufs(wav_path: str) -> float:
    """Measure integrated LUFS using ffmpeg loudnorm JSON output."""
    cmd = [
        FFMPEG, "-hide_banner", "-i", wav_path,
        "-af", "loudnorm=I=-16:TP=-1.5:LRA=11:print_format=json",
        "-f", "null", "-",
    ]
    res = subprocess.run(cmd, capture_output=True, text=True, check=True)
    m = re.search(r"\{[^{}]*\"input_i\"[^{}]*\}", res.stderr, re.S)
    if not m:
        raise RuntimeError(f"Could not parse loudnorm JSON for {wav_path}\n{res.stderr[-500:]}")
    info = json.loads(m.group(0))
    return float(info["input_i"])


def build_seamless_bgm(
    src: Path,
    dst: Path,
    start_sec: float,
    loop_len: float,
    xfade_sec: float,
    target_lufs: float,
    bitrate: str,
    extra_filter: str = "",
) -> None:
    """
    Create a true phase-continuous seamless loop:
      raw clip = [start_sec .. start_sec + loop_len + xfade_sec]
      head = raw[0 : xfade]
      body = raw[xfade : loop_len]
      tail = raw[loop_len : loop_len + xfade]
      blend = equal_power_crossfade(tail -> head)
      loop = concat(blend, body)  (exact duration == loop_len)
    Then measure LUFS and apply linear gain + gentle true-peak limiter so the
    loop seam remains amplitude-matched with zero clipping.
    """
    raw_len = loop_len + xfade_sec
    with tempfile.TemporaryDirectory(prefix="gagagaga_bgm_") as td:
        raw_wav = os.path.join(td, "raw.wav")
        loop_wav = os.path.join(td, "loop.wav")

        af_pre = f"aresample={SR}"
        if extra_filter:
            af_pre = f"{extra_filter},{af_pre}"

        subprocess.run([
            FFMPEG, "-y", "-hide_banner", "-loglevel", "error",
            "-ss", f"{start_sec:.3f}", "-t", f"{raw_len:.3f}",
            "-i", str(src),
            "-vn", "-ac", "2", "-af", af_pre,
            "-c:a", "pcm_f32le", raw_wav,
        ], check=True)

        # Build seamless loop via equal-power qsin crossfade (tail -> head, then body)
        fc = (
            f"[0:a]atrim=start=0:duration={xfade_sec:.4f},asetpts=PTS-STARTPTS[head];"
            f"[0:a]atrim=start={xfade_sec:.4f}:duration={loop_len - xfade_sec:.4f},asetpts=PTS-STARTPTS[body];"
            f"[0:a]atrim=start={loop_len:.4f}:duration={xfade_sec:.4f},asetpts=PTS-STARTPTS[tail];"
            f"[tail][head]acrossfade=d={xfade_sec:.4f}:c1=qsin:c2=qsin[blend];"
            f"[blend][body]concat=n=2:v=0:a=1[out]"
        )
        subprocess.run([
            FFMPEG, "-y", "-hide_banner", "-loglevel", "error",
            "-i", raw_wav,
            "-filter_complex", fc,
            "-map", "[out]",
            "-c:a", "pcm_f32le", loop_wav,
        ], check=True)

        in_lufs = measure_lufs(loop_wav)
        gain_db = max(-18.0, min(18.0, target_lufs - in_lufs))

        # Encode to AAC M4A with faststart for instant iOS AVAudioPlayer seek/loop
        subprocess.run([
            FFMPEG, "-y", "-hide_banner", "-loglevel", "error",
            "-i", loop_wav,
            "-af", f"volume={gain_db:.2f}dB,alimiter=limit=0.84:attack=5:release=50",
            "-c:a", "aac", "-b:a", bitrate, "-ar", str(SR), "-ac", "2",
            "-movflags", "+faststart",
            str(dst),
        ], check=True)

        size_kb = dst.stat().st_size / 1024.0
        print(f"  [BGM] {dst.name:24s} | dur={loop_len:4.1f}s | in={in_lufs:6.1f} -> {target_lufs:5.1f} LUFS (gain {gain_db:+.1f} dB) | {size_kb:6.1f} KB")


def _write_stereo_wav(path: str, left: list[float], right: list[float], peak_db: float = -3.0) -> None:
    """Write normalized 16-bit stereo WAV for ffmpeg seamless loop processing."""
    n = len(left)
    peak = max(max(abs(x) for x in left), max(abs(x) for x in right), 1e-6)
    gain = (10.0 ** (peak_db / 20.0)) / peak
    buf = bytearray(n * 4)
    for i in range(n):
        li = int(clamp(left[i] * gain, -1.0, 1.0) * 32767.0)
        ri = int(clamp(right[i] * gain, -1.0, 1.0) * 32767.0)
        struct.pack_into("<hh", buf, i * 4, li, ri)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(buf)


def synth_amb_city_dawn(duration: float = 27.0) -> tuple[list[float], list[float]]:
    """
    Soft distant city hum + gentle stereo dawn wind + sparse warm bell/bird harmonic bed.
    Returns (left, right) stereo float buffers ready for seamless crossfade looping.
    """
    rng = random.Random(202601)
    n = int(SR * duration)
    left = [0.0] * n
    right = [0.0] * n

    # Pink-ish noise state (Paul Kellet fast approximation)
    b0l = b1l = b2l = 0.0
    b0r = b1r = b2r = 0.0

    # Distant city hum + wind filters (updated every 64 samples for speed & silkiness)
    hum_lp_l = Biquad("lp", 155.0, 0.75)
    hum_lp_r = Biquad("lp", 162.0, 0.75)
    wind_bp_l = Biquad("bp", 420.0, 0.9)
    wind_bp_r = Biquad("bp", 460.0, 0.9)
    sub_hp_l = Biquad("hp", 36.0, 0.7)
    sub_hp_r = Biquad("hp", 36.0, 0.7)

    p_drone1 = 0.0
    p_drone2 = 0.0
    for i in range(n):
        t = i / SR
        if (i & 63) == 0:
            # Slow organic stereo wind breeze
            w_l = 320.0 + 240.0 * (0.5 + 0.5 * math.sin(TWO_PI * t * 0.075)) + 70.0 * math.sin(TWO_PI * t * 0.19)
            w_r = 350.0 + 240.0 * (0.5 + 0.5 * math.sin(TWO_PI * t * 0.068 + 1.7)) + 65.0 * math.cos(TWO_PI * t * 0.17)
            wind_bp_l.set_params("bp", w_l, 0.95)
            wind_bp_r.set_params("bp", w_r, 0.95)
            hum_lp_l.set_params("lp", 130.0 + 38.0 * math.sin(TWO_PI * t * 0.09), 0.75)
            hum_lp_r.set_params("lp", 135.0 + 38.0 * math.cos(TWO_PI * t * 0.08), 0.75)

        wl = rng.uniform(-1.0, 1.0)
        wr = rng.uniform(-1.0, 1.0)
        b0l = 0.997 * b0l + wl * 0.029
        b1l = 0.985 * b1l + wl * 0.032
        b2l = 0.950 * b2l + wl * 0.048
        pink_l = (b0l + b1l + b2l + wl * 0.018) * 2.2

        b0r = 0.997 * b0r + wr * 0.029
        b1r = 0.985 * b1r + wr * 0.032
        b2r = 0.950 * b2r + wr * 0.048
        pink_r = (b0r + b1r + b2r + wr * 0.018) * 2.2

        # Soft distant city traffic hum (low-frequency wash + gentle 60/120Hz air-con transformer breath)
        p_drone1 += 58.27 / SR  # Bb1 soft urban bed
        p_drone2 += 87.31 / SR  # F2 fifth
        urban_tone = (
            math.sin(TWO_PI * p_drone1) * 0.09
            + math.sin(TWO_PI * p_drone2) * 0.045
        ) * (0.78 + 0.22 * math.sin(TWO_PI * t * 0.11))

        hum_l = sub_hp_l.process(hum_lp_l.process(pink_l * 1.15))
        hum_r = sub_hp_r.process(hum_lp_r.process(pink_r * 1.15))
        wind_env_l = 0.55 + 0.45 * math.sin(TWO_PI * t * 0.085 + 0.4)
        wind_env_r = 0.55 + 0.45 * math.sin(TWO_PI * t * 0.079 + 2.1)
        wind_l = wind_bp_l.process(pink_l) * wind_env_l * 0.52
        wind_r = wind_bp_r.process(pink_r) * wind_env_r * 0.52

        left[i] = hum_l * 0.85 + urban_tone + wind_l
        right[i] = hum_r * 0.85 + urban_tone * 0.94 + wind_r

    # Sparse warm dawn bell harmonic pads (gentle temple/horizon chimes)
    bells = [
        (2.4, 293.66, 6.2, 0.22, 0.35),   # D4 left-center
        (8.8, 440.00, 5.8, 0.16, 0.72),   # A4 right
        (14.6, 369.99, 6.5, 0.17, 0.45),  # F#4 warm major hue
        (20.8, 587.33, 5.4, 0.11, 0.62),  # D5 airy high dawn chime
    ]
    for start, freq, dur, amp, pan in bells:
        s0 = int(start * SR)
        g_l = math.cos(pan * math.pi * 0.5)
        g_r = math.sin(pan * math.pi * 0.5)
        for j in range(int(dur * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            env = exp_env(t, 0.16, dur * 0.34)
            tone = (
                math.sin(TWO_PI * freq * t) * 0.68
                + math.sin(TWO_PI * freq * 2.002 * t) * 0.20 * math.exp(-t * 1.1)
                + math.sin(TWO_PI * freq * 3.005 * t) * 0.08 * math.exp(-t * 2.1)
            ) * env * amp
            left[idx] += tone * g_l
            right[idx] += tone * g_r

    # Subtle distant dawn bird harmonic chirps (very soft, tucked into misty sky)
    birds = [
        (4.1, 2850.0, 3420.0, 0.09, 0.045, 0.24),
        (4.32, 3100.0, 2680.0, 0.08, 0.036, 0.25),
        (11.3, 3260.0, 3890.0, 0.075, 0.038, 0.78),
        (11.48, 3650.0, 3120.0, 0.085, 0.034, 0.77),
        (17.9, 2540.0, 3180.0, 0.095, 0.040, 0.34),
        (18.14, 2940.0, 3360.0, 0.07, 0.032, 0.35),
        (23.6, 3020.0, 2640.0, 0.08, 0.032, 0.68),
    ]
    for start, f0, f1, dur, amp, pan in birds:
        s0 = int(start * SR)
        g_l = math.cos(pan * math.pi * 0.5)
        g_r = math.sin(pan * math.pi * 0.5)
        phase = 0.0
        for j in range(int(dur * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            p = t / dur
            freq = f0 + (f1 - f0) * (p ** 0.8) + 95.0 * math.sin(TWO_PI * 24.0 * t)
            phase += freq / SR
            env = math.sin(math.pi * p) ** 1.6
            chirp = math.sin(TWO_PI * phase) * env * amp
            left[idx] += chirp * g_l
            right[idx] += chirp * g_r

    # Soft stereo diffuse tail via lightweight cross-delay taps
    d1 = int(SR * 0.17)
    d2 = int(SR * 0.29)
    for i in range(d2, n):
        left[i] += right[i - d1] * 0.14 + left[i - d2] * 0.08
        right[i] += left[i - d1] * 0.14 + right[i - d2] * 0.08
    return left, right


def synth_amb_harbor_night(duration: float = 27.0) -> tuple[list[float], list[float]]:
    """
    Deep ocean waves wash + distant ship foghorn rumble + harbor buoy clink / rigging wind.
    Returns (left, right) stereo float buffers ready for seamless crossfade looping.
    """
    rng = random.Random(202602)
    n = int(SR * duration)
    left = [0.0] * n
    right = [0.0] * n

    b0l = b1l = b2l = 0.0
    b0r = b1r = b2r = 0.0
    wave_lp_l = Biquad("lp", 340.0, 0.72)
    wave_lp_r = Biquad("lp", 360.0, 0.72)
    foam_bp_l = Biquad("bp", 1200.0, 0.75)
    foam_bp_r = Biquad("bp", 1280.0, 0.75)
    wind_bp = Biquad("bp", 510.0, 2.8)
    hp_l = Biquad("hp", 32.0, 0.7)
    hp_r = Biquad("hp", 32.0, 0.7)

    for i in range(n):
        t = i / SR
        # Dual asynchronous wave swell envelopes (realistic harbor lapping)
        sw_l = (0.5 - 0.5 * math.cos(TWO_PI * t * 0.145)) ** 1.35
        sw_r = (0.5 - 0.5 * math.cos(TWO_PI * t * 0.132 + 1.15)) ** 1.35
        # Secondary smaller harbor chop
        chop_l = 0.75 + 0.25 * math.sin(TWO_PI * t * 0.37)
        chop_r = 0.75 + 0.25 * math.cos(TWO_PI * t * 0.33 + 0.8)

        if (i & 63) == 0:
            wave_lp_l.set_params("lp", 150.0 + 620.0 * sw_l, 0.72)
            wave_lp_r.set_params("lp", 160.0 + 640.0 * sw_r, 0.72)
            foam_bp_l.set_params("bp", 900.0 + 1150.0 * sw_l, 0.8)
            foam_bp_r.set_params("bp", 940.0 + 1150.0 * sw_r, 0.8)
            wind_bp.set_params("bp", 430.0 + 190.0 * math.sin(TWO_PI * t * 0.11), 3.0)

        wl = rng.uniform(-1.0, 1.0)
        wr = rng.uniform(-1.0, 1.0)
        b0l = 0.997 * b0l + wl * 0.029
        b1l = 0.985 * b1l + wl * 0.032
        b2l = 0.950 * b2l + wl * 0.048
        pink_l = (b0l + b1l + b2l + wl * 0.018) * 2.5

        b0r = 0.997 * b0r + wr * 0.029
        b1r = 0.985 * b1r + wr * 0.032
        b2r = 0.950 * b2r + wr * 0.048
        pink_r = (b0r + b1r + b2r + wr * 0.018) * 2.5

        wave_body_l = hp_l.process(wave_lp_l.process(pink_l)) * (0.42 + 0.78 * sw_l) * chop_l
        wave_body_r = hp_r.process(wave_lp_r.process(pink_r)) * (0.42 + 0.78 * sw_r) * chop_r
        foam_l = foam_bp_l.process(pink_l) * (sw_l ** 1.8) * 0.34
        foam_r = foam_bp_r.process(pink_r) * (sw_r ** 1.8) * 0.34

        # Subtle eerie harbor rigging/mast wind
        rig = wind_bp.process((wl + wr) * 0.5) * (0.28 + 0.72 * (0.5 + 0.5 * math.sin(TWO_PI * t * 0.095))) * 0.12

        left[i] = wave_body_l + foam_l + rig * 0.85
        right[i] = wave_body_r + foam_r + rig * 1.0

    # Distant cavernous ship foghorn rumble (two brooding swells across the harbor)
    foghorns = [
        (3.8, 3.6, 55.0, 0.30, 0.28),   # A1 distant vessel on left
        (16.6, 3.2, 61.74, 0.22, 0.74), # B1 fainter vessel across bay
    ]
    for start, dur, f0, amp, pan in foghorns:
        s0 = int(start * SR)
        g_l = math.cos(pan * math.pi * 0.5)
        g_r = math.sin(pan * math.pi * 0.5)
        lp = Biquad("lp", 340.0, 1.0)
        p1 = p2 = p3 = 0.0
        for j in range(int(dur * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            env = adsr(t, 0.55, 0.45, 0.82, dur * 0.58, dur * 0.42)
            # Subtle brass horn wobble
            drift = 1.0 + 0.004 * math.sin(TWO_PI * 1.3 * t)
            p1 += (f0 * drift) / SR
            p2 += (f0 * 1.006 * drift) / SR
            p3 += (f0 * 1.498 * drift) / SR  # moody fifth overtone
            raw = (
                saw(p1) * 0.42
                + saw(p2) * 0.38
                + saw(p3) * 0.22
                + math.sin(TWO_PI * p1 * 0.5) * 0.28
            )
            if (j & 63) == 0:
                lp.set_params("lp", 220.0 + 290.0 * env, 0.95)
            horn = soft_clip(lp.process(raw) * 1.35, 1.4) * env * amp
            left[idx] += horn * g_l
            right[idx] += horn * g_r

    # Harbor buoy clink / distant channel bell pings (subtle metallic noir accent)
    buoys = [
        (7.4, 740.0, 0.072, 0.72),
        (7.88, 748.0, 0.044, 0.72),
        (13.2, 698.46, 0.058, 0.24),
        (21.4, 740.0, 0.068, 0.66),
        (21.9, 732.0, 0.036, 0.66),
    ]
    for start, freq, amp, pan in buoys:
        s0 = int(start * SR)
        g_l = math.cos(pan * math.pi * 0.5)
        g_r = math.sin(pan * math.pi * 0.5)
        for j in range(int(1.65 * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            env = exp_env(t, 0.004, 0.42)
            clink = (
                math.sin(TWO_PI * freq * t) * 0.62
                + math.sin(TWO_PI * freq * 2.756 * t) * 0.25 * math.exp(-t * 3.8)
                + math.sin(TWO_PI * freq * 4.10 * t) * 0.14 * math.exp(-t * 8.0)
            ) * env * amp
            left[idx] += clink * g_l
            right[idx] += clink * g_r

    # Wide harbor air reflection taps
    d1 = int(SR * 0.23)
    d2 = int(SR * 0.41)
    for i in range(d2, n):
        left[i] += right[i - d1] * 0.16 + left[i - d2] * 0.09
        right[i] += left[i - d1] * 0.16 + right[i - d2] * 0.09
    return left, right


def build_procedural_ambience(dst: Path, synth_fn, loop_len: float = 24.0, xfade_sec: float = 3.0, target_lufs: float = -23.0, bitrate: str = "64k") -> None:
    """Synthesize stereo ambience to a temp WAV, then run exact seamless loop + LUFS norm."""
    raw_len = loop_len + xfade_sec
    left, right = synth_fn(raw_len)
    with tempfile.TemporaryDirectory(prefix="gagagaga_amb_") as td:
        tmp_src = Path(td) / "amb_raw.wav"
        _write_stereo_wav(str(tmp_src), left, right, peak_db=-3.0)
        build_seamless_bgm(
            src=tmp_src,
            dst=dst,
            start_sec=0.0,
            loop_len=loop_len,
            xfade_sec=xfade_sec,
            target_lufs=target_lufs,
            bitrate=bitrate,
            extra_filter="highpass=f=30,lowpass=f=9500",
        )


def build_all_bgm() -> None:
    print("Building seamless BGM & biome ambience loops...")
    build_seamless_bgm(
        src=VAULT / "BGM_Noir_KevinMacLeod_CCBY4" / "night_on_the_docks_sax.mp3",
        dst=OUT_DIR / "bgm_investigate.m4a",
        start_sec=10.0,
        loop_len=50.0,
        xfade_sec=4.0,
        target_lufs=-18.0,
        bitrate="96k",
        extra_filter="highpass=f=35",
    )
    build_seamless_bgm(
        src=VAULT / "BGM_Noir_KevinMacLeod_CCBY4" / "spy_glass.mp3",
        dst=OUT_DIR / "bgm_chase.m4a",
        start_sec=16.0,
        loop_len=48.0,
        xfade_sec=4.0,
        target_lufs=-16.0,
        bitrate="96k",
        extra_filter="highpass=f=35",
    )
    build_seamless_bgm(
        src=VAULT / "BGM_Noir_KevinMacLeod_CCBY4" / "covert_affair.mp3",
        dst=OUT_DIR / "bgm_fever_climax.m4a",
        start_sec=60.0,
        loop_len=45.0,
        xfade_sec=4.0,
        target_lufs=-15.5,
        bitrate="96k",
        extra_filter="highpass=f=35",
    )
    build_seamless_bgm(
        src=VAULT / "SFX_CC0" / "amb_rain_loop_1.wav",
        dst=OUT_DIR / "bgm_rain_ambient.m4a",
        start_sec=12.0,
        loop_len=30.0,
        xfade_sec=3.0,
        target_lufs=-24.0,
        bitrate="64k",
        extra_filter="highpass=f=110,lowpass=f=7600",
    )
    build_procedural_ambience(
        dst=OUT_DIR / "amb_city_dawn.m4a",
        synth_fn=synth_amb_city_dawn,
        loop_len=24.0,
        xfade_sec=3.0,
        target_lufs=-23.0,
        bitrate="64k",
    )
    build_procedural_ambience(
        dst=OUT_DIR / "amb_harbor_night.m4a",
        synth_fn=synth_amb_harbor_night,
        loop_len=24.0,
        xfade_sec=3.0,
        target_lufs=-23.0,
        bitrate="64k",
    )


# ---------------------------------------------------------------------------
# Part 2: DSP Primitives (stdlib only)
# ---------------------------------------------------------------------------

def clamp(x: float, lo: float = -1.0, hi: float = 1.0) -> float:
    return lo if x < lo else (hi if x > hi else x)


def soft_clip(x: float, drive: float = 1.0) -> float:
    return math.tanh(x * drive) / math.tanh(drive) if drive > 0.0 else x


class Biquad:
    """Standard RBJ biquad filter (lowpass, highpass, bandpass)."""
    __slots__ = ("b0", "b1", "b2", "a1", "a2", "x1", "x2", "y1", "y2")

    def __init__(self, mode: str, freq: float, q: float = 0.707):
        self.x1 = self.x2 = self.y1 = self.y2 = 0.0
        self.b0 = self.b1 = self.b2 = self.a1 = self.a2 = 0.0
        self.set_params(mode, freq, q)

    def set_params(self, mode: str, freq: float, q: float = 0.707) -> None:
        freq = max(20.0, min(SR * 0.45, freq))
        q = max(0.15, min(20.0, q))
        w0 = TWO_PI * freq / SR
        cos_w0 = math.cos(w0)
        alpha = math.sin(w0) / (2.0 * q)
        a0 = 1.0 + alpha
        if mode == "lp":
            b0 = (1.0 - cos_w0) * 0.5
            b1 = 1.0 - cos_w0
            b2 = (1.0 - cos_w0) * 0.5
        elif mode == "hp":
            b0 = (1.0 + cos_w0) * 0.5
            b1 = -(1.0 + cos_w0)
            b2 = (1.0 + cos_w0) * 0.5
        elif mode == "bp":
            b0 = alpha
            b1 = 0.0
            b2 = -alpha
        else:
            raise ValueError(f"Unknown mode: {mode}")
        self.b0 = b0 / a0
        self.b1 = b1 / a0
        self.b2 = b2 / a0
        self.a1 = (-2.0 * cos_w0) / a0
        self.a2 = (1.0 - alpha) / a0

    def process(self, x: float) -> float:
        y = self.b0 * x + self.b1 * self.x1 + self.b2 * self.x2 - self.a1 * self.y1 - self.a2 * self.y2
        self.x2 = self.x1
        self.x1 = x
        self.y2 = self.y1
        self.y1 = y
        return y


def apply_reverb(samples: list[float], wet: float = 0.28, decay: float = 0.52) -> list[float]:
    """Lush compact Schroeder-style room/noir hall reverb (4 parallel combs + 2 allpasses)."""
    n = len(samples)
    comb_delays = [int(SR * d) for d in (0.0297, 0.0371, 0.0411, 0.0437)]
    comb_gains = [decay, decay * 0.96, decay * 0.92, decay * 0.88]
    comb_bufs = [[0.0] * d for d in comb_delays]
    comb_lp = [0.0] * len(comb_delays)
    comb_idx = [0] * len(comb_delays)

    ap_delays = [int(SR * d) for d in (0.0051, 0.0017)]
    ap_bufs = [[0.0] * d for d in ap_delays]
    ap_idx = [0] * len(ap_delays)
    ap_g = 0.55

    out = [0.0] * n
    for i in range(n):
        x = samples[i]
        acc = 0.0
        for c in range(len(comb_delays)):
            idx = comb_idx[c]
            buf = comb_bufs[c]
            delayed = buf[idx]
            # Mild HF damping inside feedback loop for dark cinematic tail
            comb_lp[c] = 0.55 * delayed + 0.45 * comb_lp[c]
            buf[idx] = x + comb_lp[c] * comb_gains[c]
            comb_idx[c] = (idx + 1) % comb_delays[c]
            acc += delayed
        y = acc * 0.25
        for a in range(len(ap_delays)):
            idx = ap_idx[a]
            buf = ap_bufs[a]
            delayed = buf[idx]
            v = y + delayed * ap_g
            buf[idx] = v
            y = delayed - v * ap_g
            ap_idx[a] = (idx + 1) % ap_delays[a]
        out[i] = x * (1.0 - wet) + y * wet
    return out


def adsr(t: float, attack: float, decay: float, sustain: float, release_start: float, release: float) -> float:
    if t < 0.0:
        return 0.0
    if t < attack:
        return t / max(1e-6, attack)
    if t < attack + decay:
        p = (t - attack) / max(1e-6, decay)
        return 1.0 + (sustain - 1.0) * p
    if t < release_start:
        return sustain
    if t < release_start + release:
        p = (t - release_start) / max(1e-6, release)
        return sustain * (1.0 - p)
    return 0.0


def exp_env(t: float, attack: float, tau: float) -> float:
    if t < 0.0:
        return 0.0
    if t < attack:
        return t / max(1e-6, attack)
    return math.exp(-(t - attack) / max(1e-6, tau))


def saw(phase: float) -> float:
    """Band-softened sawtooth using phase in [0, 1)."""
    p = phase % 1.0
    return 2.0 * p - 1.0


def tri(phase: float) -> float:
    p = phase % 1.0
    return 4.0 * p - 1.0 if p < 0.5 else 3.0 - 4.0 * p


def master_polish(
    samples: list[float],
    hp_hz: float = 28.0,
    sub_freq: float = 82.0,
    sub_mix: float = 0.0,
    presence_freq: float = 3400.0,
    presence_mix: float = 0.0,
    drive: float = 1.0,
) -> list[float]:
    """
    Commercial AAA mastering stage:
      - DC/rumble high-pass
      - Optional parallel sub-bass warmth
      - Optional transient/presence clarity boost
      - Gentle harmonic tape/tube soft saturation
    """
    hp = Biquad("hp", hp_hz, 0.707)
    sub_lp = Biquad("lp", sub_freq, 0.9) if sub_mix > 0.0 else None
    pres_bp = Biquad("bp", presence_freq, 1.15) if presence_mix > 0.0 else None
    out = [0.0] * len(samples)
    for i, x in enumerate(samples):
        y = hp.process(x)
        if sub_lp is not None:
            y += sub_lp.process(y) * sub_mix
        if pres_bp is not None:
            y += pres_bp.process(y) * presence_mix
        out[i] = soft_clip(y, drive) if drive > 1.0 else y
    return out


def normalize_and_write(name: str, samples: list[float], peak_db: float = -1.2) -> None:
    if not samples:
        raise ValueError(f"Empty sample buffer for {name}")
    peak = max(abs(s) for s in samples)
    target = 10.0 ** (peak_db / 20.0)
    gain = (target / peak) if peak > 1e-6 else 1.0
    # Fade edges by 2ms to guarantee zero DC clicks
    fade_n = min(len(samples) // 8, int(SR * 0.002))
    out_bytes = bytearray()
    for i, s in enumerate(samples):
        v = s * gain
        if i < fade_n:
            v *= i / max(1, fade_n)
        elif i >= len(samples) - fade_n:
            v *= (len(samples) - 1 - i) / max(1, fade_n)
        vi = int(clamp(v, -1.0, 1.0) * 32767.0)
        out_bytes += struct.pack("<h", vi)

    path = OUT_DIR / name
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(out_bytes)
    dur = len(samples) / SR
    size_kb = path.stat().st_size / 1024.0
    print(f"  [SFX] {name:30s} | dur={dur:4.2f}s | {size_kb:6.1f} KB")


# ---------------------------------------------------------------------------
# Part 3: The 22 Commercial SFX Synthesizers
# ---------------------------------------------------------------------------

def sfx_radio_squelch() -> list[float]:
    rng = random.Random(101)
    n = int(SR * 0.38)
    bp = Biquad("bp", 1750, 2.2)
    hp = Biquad("hp", 520, 0.8)
    out = []
    for i in range(n):
        t = i / SR
        noise = rng.uniform(-1.0, 1.0)
        # PTT key-up roger chirp at start
        chirp = 0.0
        if 0.005 <= t < 0.065:
            f = 1320.0 + 480.0 * ((t - 0.005) / 0.06)
            chirp = math.sin(TWO_PI * f * t) * 0.55 * exp_env(t - 0.005, 0.004, 0.03)
        # Squelch static burst
        burst_env = 0.0
        if 0.02 <= t < 0.31:
            burst_env = adsr(t - 0.02, 0.006, 0.04, 0.72, 0.21, 0.075)
        bp.set_params("bp", 1650 + 350 * math.sin(t * 28.0), 2.1)
        static = hp.process(bp.process(noise)) * burst_env * 1.15
        # End roger double-click
        click = 0.0
        if 0.27 <= t < 0.34:
            click = math.sin(TWO_PI * 980 * t) * exp_env(t - 0.27, 0.002, 0.012) * 0.45
            if t >= 0.305:
                click += rng.uniform(-0.8, 0.8) * exp_env(t - 0.305, 0.001, 0.006) * 0.7
        out.append(soft_clip(static + chirp + click, 1.8))
    return out


def sfx_taxi_dispatch() -> list[float]:
    n = int(SR * 0.58)
    out = [0.0] * n
    # Warm retro Korean taxi radio chime: E5 -> A5 -> C#6 + crisp data blip
    notes = [
        (0.00, 659.25, 0.28, 0.75),
        (0.11, 880.00, 0.32, 0.80),
        (0.22, 1108.73, 0.36, 0.85),
    ]
    for start, freq, dur, amp in notes:
        s0 = int(start * SR)
        for j in range(int(dur * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            env = exp_env(t, 0.005, 0.14)
            tone = (
                math.sin(TWO_PI * freq * t) * 0.65
                + math.sin(TWO_PI * freq * 2.0 * t) * 0.22 * math.exp(-t * 9.0)
                + tri(freq * t) * 0.18
            )
            out[idx] += tone * env * amp
    # Double radio dispatch acknowledgement blip
    for b_start, bf in ((0.39, 1760.0), (0.455, 2217.46)):
        s0 = int(b_start * SR)
        for j in range(int(0.045 * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            out[idx] += math.sin(TWO_PI * bf * t) * exp_env(t, 0.003, 0.018) * 0.42
    lp = Biquad("lp", 4800, 0.7)
    out = [lp.process(x) for x in out]
    return apply_reverb(out, wet=0.18, decay=0.35)


def sfx_siren_pulse() -> list[float]:
    n = int(SR * 0.96)
    lp = Biquad("lp", 2300, 0.9)
    hp = Biquad("hp", 340, 0.7)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        # Tasteful Korean noir wail/hi-lo patrol sweep
        sweep = 0.5 - 0.5 * math.cos(TWO_PI * t * 1.45)
        freq = 560.0 + 340.0 * sweep
        phase += freq / SR
        raw = 0.55 * tri(phase) + 0.30 * math.sin(TWO_PI * phase) + 0.15 * saw(phase)
        # Subtle second harmonic horn sheen
        raw += 0.12 * math.sin(TWO_PI * phase * 2.0)
        env = adsr(t, 0.08, 0.10, 0.85, 0.68, 0.26)
        # Distant noir spatial feel
        y = hp.process(lp.process(raw)) * env
        out.append(soft_clip(y, 1.3))
    return apply_reverb(out, wet=0.32, decay=0.52)


def sfx_cuff_arrest() -> list[float]:
    """RE-MASTERED: Heavy steel double-ratchet arrest lock + punchy chest-thud impact."""
    rng = random.Random(202)
    n = int(SR * 0.48)
    out = [0.0] * n
    # Deep bass arrest thud at t=0.0 (warmer, tighter sub drop)
    p_sub = 0.0
    for i in range(int(0.30 * SR)):
        t = i / SR
        f = 152.0 * math.exp(-t * 17.5) + 42.0
        p_sub += f / SR
        sub = math.sin(TWO_PI * p_sub) + 0.25 * math.sin(TWO_PI * p_sub * 2.0) * math.exp(-t * 22.0)
        out[i] += sub * exp_env(t, 0.0015, 0.098) * 1.12
    # Crisp steel body snap transient right on impact
    snap_bp = Biquad("bp", 4200, 1.8)
    for j in range(int(0.032 * SR)):
        t = j / SR
        out[j] += snap_bp.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.0004, 0.007) * 0.95
    # Metallic double-ratchet cuff clicks (t=0.012 and t=0.112)
    for click_t, pitch_mul in ((0.012, 1.0), (0.112, 1.19)):
        bp = Biquad("bp", 3400 * pitch_mul, 3.2)
        s0 = int(click_t * SR)
        for j in range(int(0.105 * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            metal = (
                math.sin(TWO_PI * 2520 * pitch_mul * t) * 0.44
                + math.sin(TWO_PI * 3980 * pitch_mul * t) * 0.34
                + math.sin(TWO_PI * 5620 * pitch_mul * t) * 0.26
                + math.sin(TWO_PI * 7140 * pitch_mul * t) * 0.14 * math.exp(-t * 36.0)
                + bp.process(rng.uniform(-1.0, 1.0)) * 0.95
            )
            env = exp_env(t, 0.0008, 0.017)
            # Secondary micro-tooth click 13ms later
            tooth = 0.0
            if 0.013 <= t < 0.048:
                tooth = (
                    math.sin(TWO_PI * 4480 * pitch_mul * t) * 0.62
                    + math.sin(TWO_PI * 6310 * pitch_mul * t) * 0.28
                ) * exp_env(t - 0.013, 0.0007, 0.0085)
            out[idx] += (metal * env + tooth) * 0.82
    # Heavy latch clack + residual chain ring tail at t=0.178
    s0 = int(0.178 * SR)
    bp2 = Biquad("bp", 2450, 2.6)
    for j in range(int(0.085 * SR)):
        idx = s0 + j
        if idx >= n:
            break
        t = j / SR
        out[idx] += (
            math.sin(TWO_PI * 2040 * t) * 0.42
            + math.sin(TWO_PI * 4820 * t) * 0.22 * math.exp(-t * 28.0)
            + bp2.process(rng.uniform(-1.0, 1.0)) * 0.68
        ) * exp_env(t, 0.0008, 0.013) * 0.58
    out = apply_reverb([soft_clip(x, 1.65) for x in out], wet=0.20, decay=0.38)
    return master_polish(out, hp_hz=30.0, sub_freq=90.0, sub_mix=0.22, presence_freq=3800.0, presence_mix=0.26, drive=1.28)


def sfx_escape_car() -> list[float]:
    rng = random.Random(303)
    n = int(SR * 1.08)
    screech_bp1 = Biquad("bp", 1550, 9.0)
    screech_bp2 = Biquad("bp", 2150, 8.0)
    eng_lp = Biquad("lp", 520, 1.5)
    out = []
    eng_phase = 0.0
    sub_phase = 0.0
    for i in range(n):
        t = i / SR
        # Engine rev doppler sweep: accelerates up then pulls away
        if t < 0.62:
            rpm = 68.0 + 135.0 * (t / 0.62) ** 1.25
        else:
            rpm = 203.0 - 58.0 * ((t - 0.62) / 0.46)
        eng_phase += rpm / SR
        sub_phase += (rpm * 0.5) / SR
        engine = (
            saw(eng_phase) * 0.45
            + saw(eng_phase * 1.503) * 0.25
            + math.sin(TWO_PI * sub_phase) * 0.45
        )
        eng_lp.set_params("lp", 260 + rpm * 3.8, 1.6)
        engine = eng_lp.process(engine) * adsr(t, 0.04, 0.12, 0.85, 0.68, 0.38)

        # Tire screech bursts
        screech_env = 0.0
        if t < 0.68:
            screech_env = adsr(t, 0.03, 0.08, 0.78, 0.45, 0.22)
        mod = math.sin(TWO_PI * 19.0 * t) * 140.0 + math.sin(TWO_PI * 4.5 * t) * 90.0
        screech_bp1.set_params("bp", 1520 + mod, 9.5)
        screech_bp2.set_params("bp", 2240 - mod * 0.6, 8.5)
        nz = rng.uniform(-1.0, 1.0)
        screech = (screech_bp1.process(nz) * 0.65 + screech_bp2.process(nz) * 0.45) * screech_env * 1.25

        out.append(soft_clip(engine * 0.78 + screech * 0.85, 1.9))
    return apply_reverb(out, wet=0.22, decay=0.40)


def sfx_reveal_stinger_3hit() -> list[float]:
    """
    RE-MASTERED SIGNATURE K-DRAMA TWIST STINGER:
    3 cinematic staccato D-minor cello/brass + timpani slams at
    t=0.00s, t=0.36s, t=0.72s with deeper sub drop, bow bite, and cavernous tail.
    """
    n = int(SR * 2.40)
    out = [0.0] * n
    # D minor voicing progression: i -> bVI/D tension -> climactic i octave slam
    hits = [
        (0.00, [73.42, 110.00, 146.83, 174.61, 220.00], 0.29, 0.88),
        (0.36, [73.42, 116.54, 146.83, 174.61, 233.08, 293.66], 0.29, 0.96),
        (0.72, [73.42, 110.00, 146.83, 174.61, 220.00, 293.66, 349.23], 1.22, 1.16),
    ]
    rng = random.Random(404)
    detunes = (-0.009, -0.0042, 0.0, 0.0044, 0.0092)
    for h_idx, (start, freqs, dur, amp) in enumerate(hits):
        s0 = int(start * SR)
        seg_n = int((dur + 0.16) * SR)
        lp = Biquad("lp", 2050 if h_idx < 2 else 2850, 0.9)
        body_bp = Biquad("bp", 285, 1.15)
        rosin_bp = Biquad("bp", 2650, 1.4)
        phases = [[rng.random() for _ in detunes] for _ in freqs]
        timp_p = 0.0
        sub_p = 0.0
        for j in range(seg_n):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            env = exp_env(t, 0.0065, 0.15 if h_idx < 2 else 0.62)
            chord = 0.0
            for fi, f in enumerate(freqs):
                vib = 1.0 + 0.0032 * math.sin(TWO_PI * 5.4 * t + fi)
                voice = 0.0
                for d_idx, det in enumerate(detunes):
                    phases[fi][d_idx] += (f * (1.0 + det) * vib) / SR
                    voice += saw(phases[fi][d_idx])
                w = 1.0 / (1.0 + fi * 0.20)
                chord += (voice / len(detunes)) * w
            # Crisp bow rosin transient bite on every hit
            bow = rosin_bp.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.0012, 0.020) * 0.52
            if (j & 31) == 0:
                cutoff = (3100 if h_idx == 2 else 2350) * math.exp(-t * (2.5 if h_idx < 2 else 1.08)) + 360
                lp.set_params("lp", cutoff, 0.92)
            strings = lp.process(chord * 0.56 + bow) + body_bp.process(chord) * 0.26
            # Timpani sub impact punch + chest-slam D1 drop on hit 3
            tf = (128.0 if h_idx == 2 else 116.0) * math.exp(-t * 15.0) + 36.71
            timp_p += tf / SR
            timp = math.sin(TWO_PI * timp_p) * exp_env(t, 0.002, 0.20 if h_idx < 2 else 0.38) * (0.80 if h_idx < 2 else 0.95)
            # Dramatic cinematic sub boom tail on final hit
            boom = 0.0
            if h_idx == 2:
                sf = 62.0 * math.exp(-t * 6.0) + 36.71
                sub_p += sf / SR
                boom = math.sin(TWO_PI * sub_p) * exp_env(t, 0.006, 0.45) * 0.42
            out[idx] += (strings * env + timp + boom) * amp

    # High icy D-minor dramatic shimmer over hit 3
    s3 = int(0.72 * SR)
    for j in range(n - s3):
        t = j / SR
        sh = (
            math.sin(TWO_PI * 1174.66 * t) * 0.09
            + math.sin(TWO_PI * 1396.91 * t) * 0.06
        ) * exp_env(t, 0.025, 0.55)
        out[s3 + j] += sh

    out = [soft_clip(x, 1.55) for x in out]
    out = apply_reverb(out, wet=0.40, decay=0.72)
    out = master_polish(out, hp_hz=28.0, sub_freq=78.0, sub_mix=0.28, presence_freq=2900.0, presence_mix=0.22, drive=1.22)
    tail_start = int(1.98 * SR)
    for i in range(tail_start, n):
        out[i] *= max(0.0, 1.0 - (i - tail_start) / max(1, n - tail_start)) ** 1.4
    return out


def sfx_treasure_radar_cold() -> list[float]:
    n = int(SR * 0.36)
    lp = Biquad("lp", 900, 0.8)
    out = []
    for i in range(n):
        t = i / SR
        env = exp_env(t, 0.008, 0.10)
        tone = math.sin(TWO_PI * 308.0 * t) * 0.85 + math.sin(TWO_PI * 616.0 * t) * 0.12
        out.append(lp.process(tone) * env)
    return apply_reverb(out, wet=0.22, decay=0.35)


def sfx_treasure_radar_warm() -> list[float]:
    n = int(SR * 0.44)
    out = []
    for i in range(n):
        t = i / SR
        env = exp_env(t, 0.005, 0.12)
        f = 622.25  # D#5 / Eb5 amber clarity
        tone = (
            math.sin(TWO_PI * f * t) * 0.72
            + math.sin(TWO_PI * f * 2.0 * t) * 0.24 * math.exp(-t * 8.0)
            + math.sin(TWO_PI * f * 3.0 * t) * 0.08 * math.exp(-t * 14.0)
        )
        out.append(tone * env)
    return apply_reverb(out, wet=0.25, decay=0.42)


def sfx_treasure_radar_hot() -> list[float]:
    n = int(SR * 0.50)
    out = [0.0] * n
    for start, freq, amp in ((0.0, 987.77, 0.82), (0.14, 1318.51, 0.96)):
        s0 = int(start * SR)
        for j in range(int(0.28 * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            env = exp_env(t, 0.003, 0.095)
            tone = (
                math.sin(TWO_PI * freq * t) * 0.68
                + math.sin(TWO_PI * freq * 2.0 * t) * 0.28 * math.exp(-t * 10.0)
                + math.sin(TWO_PI * freq * 3.01 * t) * 0.14 * math.exp(-t * 16.0)
            )
            out[idx] += tone * env * amp
    return apply_reverb(out, wet=0.24, decay=0.42)


def sfx_treasure_found() -> list[float]:
    """RE-MASTERED: Warm gleaming Dmaj9 discovery arpeggio chime with golden sub bloom & crystal sparkle."""
    n = int(SR * 1.24)
    out = [0.0] * n
    # Warm gleaming Dmaj9 discovery arpeggio chime
    notes = [
        (0.00, 587.33, 0.68),   # D5
        (0.075, 739.99, 0.74),  # F#5
        (0.15, 880.00, 0.80),   # A5
        (0.225, 1108.73, 0.86), # C#6
        (0.305, 1318.51, 0.90), # E6
        (0.39, 1760.00, 0.96),  # A6 shimmer peak
        (0.47, 2349.32, 0.56),  # D7 crown sparkle
    ]
    for start, freq, amp in notes:
        s0 = int(start * SR)
        dur = min(0.80, (n - s0) / SR)
        for j in range(int(dur * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            env = exp_env(t, 0.003, 0.28)
            bell = (
                math.sin(TWO_PI * freq * t) * 0.60
                + math.sin(TWO_PI * freq * 2.0 * t) * 0.26 * math.exp(-t * 4.8)
                + math.sin(TWO_PI * freq * 2.998 * t) * 0.14 * math.exp(-t * 8.5)
                + math.sin(TWO_PI * freq * 4.02 * t) * 0.07 * math.exp(-t * 13.0)
            )
            # Crisp harp/mallet attack glint
            glint = math.sin(TWO_PI * freq * 3.5 * t) * exp_env(t, 0.0008, 0.012) * 0.14
            out[idx] += (bell * env + glint) * amp
    # Rich low D3 + D2 golden warmth foundation pad + subtle onset thump
    for i in range(n):
        t = i / SR
        pad = (
            math.sin(TWO_PI * 146.83 * t) * 0.34
            + math.sin(TWO_PI * 73.42 * t) * 0.22
            + math.sin(TWO_PI * 220.00 * t) * 0.12
        ) * exp_env(t, 0.032, 0.48)
        onset = math.sin(TWO_PI * (110.0 * math.exp(-t * 22.0) + 73.42) * t) * exp_env(t, 0.003, 0.09) * 0.28
        out[i] += pad + onset
    out = apply_reverb(out, wet=0.36, decay=0.64)
    return master_polish(out, hp_hz=32.0, sub_freq=105.0, sub_mix=0.18, presence_freq=4200.0, presence_mix=0.22, drive=1.18)


def sfx_heartbeat_slowmo() -> list[float]:
    n = int(SR * 1.00)  # Exact 1.0s loopable pulse
    out = [0.0] * n
    lp = Biquad("lp", 155, 1.1)
    beats = [
        (0.06, 78.0, 34.0, 0.065, 1.00),  # LUB
        (0.32, 66.0, 31.0, 0.055, 0.72),  # dub
    ]
    for start, f_hi, f_lo, tau, amp in beats:
        s0 = int(start * SR)
        phase = 0.0
        for j in range(int(0.26 * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            f = f_lo + (f_hi - f_lo) * math.exp(-t * 24.0)
            phase += f / SR
            thump = math.sin(TWO_PI * phase) + 0.35 * math.sin(TWO_PI * phase * 2.0) * math.exp(-t * 28.0)
            out[idx] += thump * exp_env(t, 0.008, tau) * amp
    out = [soft_clip(lp.process(x) * 1.4, 1.4) for x in out]
    return apply_reverb(out, wet=0.14, decay=0.28)


def sfx_ui_tap() -> list[float]:
    rng = random.Random(505)
    n = int(SR * 0.085)
    bp = Biquad("bp", 1250, 2.2)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = 920.0 * math.exp(-t * 48.0) + 290.0
        phase += f / SR
        body = math.sin(TWO_PI * phase) * exp_env(t, 0.001, 0.016) * 0.78
        tick = bp.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.0005, 0.004) * 0.55
        out.append(body + tick)
    return out


def sfx_ui_confirm() -> list[float]:
    n = int(SR * 0.34)
    out = [0.0] * n
    for start, freq, amp in ((0.0, 880.0, 0.72), (0.085, 1174.66, 0.92)):
        s0 = int(start * SR)
        for j in range(int(0.24 * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            tone = (
                math.sin(TWO_PI * freq * t) * 0.70
                + tri(freq * t) * 0.22
                + math.sin(TWO_PI * freq * 2.0 * t) * 0.14 * math.exp(-t * 14.0)
            )
            out[idx] += tone * exp_env(t, 0.003, 0.075) * amp
    return apply_reverb(out, wet=0.18, decay=0.30)


def sfx_ui_alert() -> list[float]:
    n = int(SR * 0.52)
    out = [0.0] * n
    lp = Biquad("lp", 2600, 1.0)
    # Tense amber noir dual warning pulse (A4 + Eb5 muted tritone tension)
    for start in (0.0, 0.22):
        s0 = int(start * SR)
        for j in range(int(0.18 * SR)):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SR
            sig = (
                math.sin(TWO_PI * 440.0 * t) * 0.48
                + math.sin(TWO_PI * 622.25 * t) * 0.38
                + saw(440.0 * t) * 0.14
            )
            out[idx] += lp.process(sig) * adsr(t, 0.006, 0.03, 0.68, 0.11, 0.065)
    return apply_reverb(out, wet=0.18, decay=0.32)


def sfx_bluff_cancel() -> list[float]:
    rng = random.Random(606)
    n = int(SR * 0.36)
    bp = Biquad("bp", 1800, 1.6)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        # Downward whoosh sweep
        f_nz = 2400.0 * math.exp(-t * 7.2) + 280.0
        bp.set_params("bp", f_nz, 1.8)
        whoosh = bp.process(rng.uniform(-1.0, 1.0)) * adsr(t, 0.012, 0.06, 0.55, 0.16, 0.18) * 1.15
        # Descending tonal blip
        fp = 660.0 * math.exp(-t * 8.5) + 140.0
        phase += fp / SR
        drop = math.sin(TWO_PI * phase) * exp_env(t, 0.004, 0.095) * 0.62
        # Crisp snap click at onset
        snap = math.sin(TWO_PI * 1900 * t) * exp_env(t, 0.001, 0.007) * 0.35
        out.append(soft_clip(whoosh + drop + snap, 1.4))
    return out


def sfx_camera_shutter() -> list[float]:
    rng = random.Random(707)
    n = int(SR * 0.24)
    out = [0.0] * n
    # Curtain 1 snap (sharp mechanical click + metallic ping)
    bp1 = Biquad("bp", 3200, 2.2)
    for j in range(int(0.055 * SR)):
        t = j / SR
        sig = (
            bp1.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.0006, 0.0075) * 1.25
            + math.sin(TWO_PI * 2680 * t) * exp_env(t, 0.0005, 0.009) * 0.48
            + math.sin(TWO_PI * 4120 * t) * exp_env(t, 0.0005, 0.006) * 0.32
        )
        out[j] += sig
    # Mirror slap / leaf body thump at 0.018s
    s1 = int(0.018 * SR)
    for j in range(int(0.045 * SR)):
        t = j / SR
        out[s1 + j] += math.sin(TWO_PI * (340 * math.exp(-t * 45) + 120) * t) * exp_env(t, 0.001, 0.012) * 0.65
    # Curtain 2 release click at 0.088s
    s2 = int(0.088 * SR)
    bp2 = Biquad("bp", 2650, 2.6)
    for j in range(int(0.065 * SR)):
        t = j / SR
        sig = (
            bp2.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.0006, 0.008) * 1.0
            + math.sin(TWO_PI * 3350 * t) * exp_env(t, 0.0005, 0.010) * 0.34
        )
        out[s2 + j] += sig
    # Tiny mechanical spring ring
    s3 = int(0.115 * SR)
    for j in range(int(0.07 * SR)):
        t = j / SR
        out[s3 + j] += math.sin(TWO_PI * 5200 * t) * exp_env(t, 0.002, 0.018) * 0.12
    return [soft_clip(x, 1.5) for x in out]


def sfx_nearmiss_whoosh() -> list[float]:
    """RE-MASTERED: Razor-sharp Doppler air-tear pass-by + deep chest-punch sub bloom."""
    rng = random.Random(808)
    n = int(SR * 0.50)
    bp_hi = Biquad("bp", 1300, 2.2)
    bp_air = Biquad("bp", 4200, 1.8)
    bp_lo = Biquad("bp", 420, 1.3)
    out = []
    doppler_p = 0.0
    sub_p = 0.0
    for i in range(n):
        t = i / SR
        dt = t - 0.185
        pass_env = math.exp(-(dt * dt) / (2.0 * (0.078 if dt < 0 else 0.112) ** 2))
        f_air = 720.0 + 3100.0 * math.exp(-((t - 0.145) ** 2) / (2.0 * 0.068 ** 2))
        if t > 0.145:
            f_air = max(220.0, f_air * math.exp(-(t - 0.145) * 4.8))
        if (i & 15) == 0:
            bp_hi.set_params("bp", f_air, 2.15)
            bp_air.set_params("bp", min(7200.0, f_air * 1.9 + 1200.0), 1.9)
            bp_lo.set_params("bp", max(130.0, f_air * 0.36), 1.35)
        nz = rng.uniform(-1.0, 1.0)
        whoosh = (
            bp_hi.process(nz) * 0.88
            + bp_air.process(nz) * 0.42
            + bp_lo.process(nz) * 0.62
        ) * pass_env * 1.55

        # Tight pitched Doppler whirr
        f_tone = 890.0 - 590.0 * (1.0 / (1.0 + math.exp(-20.0 * dt)))
        doppler_p += f_tone / SR
        whine = (math.sin(TWO_PI * doppler_p) * 0.24 + tri(doppler_p) * 0.14) * pass_env

        # Sub-bass air-displacement thump right at pass-by apex (t >= 0.135)
        sub = 0.0
        if t >= 0.135:
            ts = t - 0.135
            sf = 148.0 * math.exp(-ts * 20.0) + 40.0
            sub_p += sf / SR
            sub = (math.sin(TWO_PI * sub_p) + 0.22 * math.sin(TWO_PI * sub_p * 2.0)) * exp_env(ts, 0.003, 0.082) * 1.08

        out.append(soft_clip(whoosh + whine + sub, 1.75))
    out = apply_reverb(out, wet=0.18, decay=0.34)
    return master_polish(out, hp_hz=28.0, sub_freq=86.0, sub_mix=0.26, presence_freq=3800.0, presence_mix=0.25, drive=1.24)


def sfx_cutin_objection() -> list[float]:
    """RE-MASTERED: Ace-Attorney-inspired brass/gavel slam chord with extra whip clarity & sub weight."""
    rng = random.Random(909)
    n = int(SR * 0.88)
    out = [0.0] * n
    # Heroic urgent D-minor-add9 slam voicing: D2, A2, D3, F3, A3, E4, A4, D5
    freqs = [73.42, 110.00, 146.83, 174.61, 220.00, 329.63, 440.00, 587.33]
    detunes = (-0.009, 0.0, 0.009)
    phases = [[rng.random() for _ in detunes] for _ in freqs]
    brass_lp = Biquad("lp", 3900, 1.25)
    brass_pk = Biquad("bp", 1480, 1.05)
    crack_bp = Biquad("bp", 3100, 1.25)
    slam_p = 0.0

    for i in range(n):
        t = i / SR
        env = adsr(t, 0.0045, 0.062, 0.80, 0.30, 0.52)
        sig = 0.0
        scoop = 1.0 - 0.028 * math.exp(-t * 54.0)
        for fi, f in enumerate(freqs):
            w = 1.0 / (1.0 + fi * 0.13)
            voice = 0.0
            for di, d in enumerate(detunes):
                phases[fi][di] += (f * scoop * (1.0 + d)) / SR
                voice += saw(phases[fi][di]) * 0.76 + math.sin(TWO_PI * phases[fi][di]) * 0.24
            sig += (voice / len(detunes)) * w

        if (i & 15) == 0:
            cutoff = 1050.0 + 4200.0 * math.exp(-t * 6.2) + 480.0 * env
            brass_lp.set_params("lp", cutoff, 1.18)
        brass = (brass_lp.process(sig * 0.36) + brass_pk.process(sig * 0.16)) * env

        # Heavy desk/gavel timpani slam at t=0
        sf = 178.0 * math.exp(-t * 24.0) + 42.0
        slam_p += sf / SR
        slam = (math.sin(TWO_PI * slam_p) + 0.24 * math.sin(TWO_PI * slam_p * 2.0) * math.exp(-t * 18.0)) * exp_env(t, 0.0015, 0.16) * 1.15

        # Crisp whip/snare crack on beat 0
        crack = crack_bp.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.0006, 0.024) * 1.08

        out[i] = soft_clip(brass * 1.18 + slam + crack, 1.80)
    out = apply_reverb(out, wet=0.28, decay=0.48)
    out = master_polish(out, hp_hz=28.0, sub_freq=85.0, sub_mix=0.25, presence_freq=3400.0, presence_mix=0.28, drive=1.26)
    tail_start = int(0.67 * SR)
    for i in range(tail_start, n):
        out[i] *= max(0.0, 1.0 - (i - tail_start) / max(1, n - tail_start)) ** 1.3
    return out


def sfx_crit_dig() -> list[float]:
    """Bright sparkling metallic critical-hit chime + crisp shovel strike."""
    rng = random.Random(1010)
    n = int(SR * 0.58)
    out = [0.0] * n
    # Sharp metallic impact crunch at t=0.0
    bp_metal = Biquad("bp", 3400, 2.6)
    thump_p = 0.0
    for j in range(int(0.11 * SR)):
        t = j / SR
        f_th = 190.0 * math.exp(-t * 32.0) + 62.0
        thump_p += f_th / SR
        hit = (
            math.sin(TWO_PI * thump_p) * exp_env(t, 0.001, 0.032) * 0.72
            + bp_metal.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.0005, 0.015) * 0.95
            + math.sin(TWO_PI * 2960.0 * t) * exp_env(t, 0.0005, 0.025) * 0.38
        )
        out[j] += hit

    # Sparkling bright ascending A-major crystal chime burst
    chimes = [
        (0.008, 880.00, 0.62, 0.19),   # A5
        (0.042, 1318.51, 0.72, 0.22),  # E6
        (0.078, 1760.00, 0.85, 0.25),  # A6
        (0.116, 2217.46, 0.90, 0.27),  # C#7
        (0.150, 2637.02, 0.68, 0.23),  # E7 sparkle
    ]
    for start, freq, amp, tau in chimes:
        s0 = int(start * SR)
        for j in range(n - s0):
            t = j / SR
            env = exp_env(t, 0.002, tau)
            bell = (
                math.sin(TWO_PI * freq * t) * 0.66
                + math.sin(TWO_PI * freq * 2.003 * t) * 0.24 * math.exp(-t * 8.0)
                + math.sin(TWO_PI * freq * 3.01 * t) * 0.12 * math.exp(-t * 14.0)
            )
            out[s0 + j] += bell * env * amp
    return apply_reverb([soft_clip(x, 1.35) for x in out], wet=0.30, decay=0.46)


def sfx_combo_up() -> list[float]:
    """Ascending tense harmonic dual-chime for streak / combo escalation."""
    n = int(SR * 0.44)
    out = [0.0] * n
    # Two-step tense fifth/octave chime: (D5+A5) -> (F#5+D6+A6 sheen)
    layers = [
        (0.000, [587.33, 880.00], 0.13, 0.74),
        (0.095, [739.99, 1174.66, 1760.00], 0.20, 0.92),
    ]
    for start, chord, tau, amp in layers:
        s0 = int(start * SR)
        for j in range(n - s0):
            t = j / SR
            env = exp_env(t, 0.003, tau)
            sig = 0.0
            for ci, f in enumerate(chord):
                w = 0.56 if ci == 0 else (0.42 if ci == 1 else 0.24)
                sig += (
                    math.sin(TWO_PI * f * t) * 0.65
                    + tri(f * t) * 0.22
                    + math.sin(TWO_PI * f * 2.0 * t) * 0.16 * math.exp(-t * 12.0)
                ) * w
            out[s0 + j] += sig * env * amp
    return apply_reverb([soft_clip(x, 1.25) for x in out], wet=0.22, decay=0.36)


def sfx_stamp_slam() -> list[float]:
    """Heavy rubber ink stamp thud onto thick dossier paper."""
    rng = random.Random(1111)
    n = int(SR * 0.40)
    out = [0.0] * n
    # Wooden handle body resonance & heavy desk boom
    sub_p = 0.0
    body_lp = Biquad("lp", 360, 1.2)
    paper_bp = Biquad("bp", 1550, 1.3)
    clack_bp = Biquad("bp", 2900, 2.2)

    for i in range(n):
        t = i / SR
        # Deep rubber-on-desk thump
        f_sub = 165.0 * math.exp(-t * 30.0) + 46.0
        sub_p += f_sub / SR
        sub = math.sin(TWO_PI * sub_p) * exp_env(t, 0.0015, 0.088) * 1.15
        # Desk wood thud harmonic
        wood = body_lp.process(math.sin(TWO_PI * 195.0 * t) + rng.uniform(-0.7, 0.7)) * exp_env(t, 0.001, 0.032) * 0.72
        # Thick paper slap transient
        paper = paper_bp.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.0006, 0.018) * 0.95
        # Crisp wooden stamp handle micro-clack
        clack = clack_bp.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.0005, 0.007) * 0.65
        # Tiny ink-pad release suction pop at t=0.145s
        pop = 0.0
        if 0.145 <= t < 0.21:
            tp = t - 0.145
            pop = math.sin(TWO_PI * (320.0 + 480.0 * tp * 14.0) * tp) * exp_env(tp, 0.002, 0.012) * 0.22
        out[i] = soft_clip(sub + wood + paper + clack + pop, 1.85)
    return apply_reverb(out, wet=0.14, decay=0.26)


def sfx_drone_scan() -> list[float]:
    """High-tech sonar sweep pulse for surveillance drone scanning."""
    rng = random.Random(1212)
    n = int(SR * 0.72)
    out = [0.0] * n
    sweep_bp = Biquad("bp", 1200, 3.0)
    lock_p = 0.0
    for i in range(n):
        t = i / SR
        # Rapid tech lock chirp at start (0.00 - 0.11s)
        chirp = 0.0
        if t < 0.12:
            f_ch = 1650.0 + 980.0 * (t / 0.12) ** 1.4
            lock_p += f_ch / SR
            chirp = math.sin(TWO_PI * lock_p) * exp_env(t, 0.004, 0.048) * 0.62

        # Clean active sonar ring ping starting at t=0.06s
        ping = 0.0
        if t >= 0.055:
            tp = t - 0.055
            shimmer = 1.0 + 0.18 * math.sin(TWO_PI * 16.0 * tp)
            ping_env = exp_env(tp, 0.005, 0.24)
            ping = (
                math.sin(TWO_PI * 1318.51 * tp) * 0.68
                + math.sin(TWO_PI * 2637.02 * tp) * 0.24 * math.exp(-tp * 6.5)
                + math.sin(TWO_PI * 1975.53 * tp) * 0.14 * math.exp(-tp * 9.0)
            ) * ping_env * shimmer

        # Sweeping radar carrier air whoosh
        f_sw = 420.0 + 2500.0 * math.sin(math.pi * min(1.0, t / 0.56)) ** 1.6
        sweep_bp.set_params("bp", f_sw, 3.4)
        whoosh = sweep_bp.process(rng.uniform(-1.0, 1.0)) * adsr(t, 0.03, 0.10, 0.55, 0.34, 0.32) * 0.55

        out[i] = soft_clip(chirp + ping + whoosh, 1.3)
    return apply_reverb(out, wet=0.34, decay=0.52)


# ---------------------------------------------------------------------------
# Part 4: 6 New Character Voice Blips & Tactical/Harbor SFX
# ---------------------------------------------------------------------------

def sfx_voice_taesu() -> list[float]:
    """~90ms gruff low-mid detective radio blip with warm formant chest resonance."""
    rng = random.Random(1301)
    n = int(SR * 0.090)
    f1 = Biquad("bp", 420.0, 3.2)
    f2 = Biquad("bp", 1080.0, 3.8)
    radio_hp = Biquad("hp", 280.0, 0.8)
    radio_lp = Biquad("lp", 2850.0, 0.9)
    phase = 0.0
    out = []
    for i in range(n):
        t = i / SR
        # Low-mid slightly falling gruff intonation
        freq = 156.0 - 24.0 * (t / 0.090) + 4.0 * math.sin(TWO_PI * 36.0 * t)
        phase += freq / SR
        src = saw(phase) * 0.62 + math.sin(TWO_PI * phase) * 0.42 + rng.uniform(-0.10, 0.10)
        vocal = f1.process(src) * 0.95 + f2.process(src) * 0.62
        # Subtle walkie-talkie bite + consonant onset click
        click = rng.uniform(-1.0, 1.0) * exp_env(t, 0.0005, 0.004) * 0.35
        env = adsr(t, 0.005, 0.018, 0.72, 0.056, 0.032)
        y = radio_lp.process(radio_hp.process(vocal * env + click))
        out.append(soft_clip(y * 1.9, 1.7))
    return out


def sfx_voice_donggu() -> list[float]:
    """~75ms nimble mid-high wry thief click-chirp blip."""
    rng = random.Random(1302)
    n = int(SR * 0.075)
    f1 = Biquad("bp", 580.0, 3.5)
    f2 = Biquad("bp", 1780.0, 4.2)
    click_bp = Biquad("bp", 2900.0, 2.8)
    phase = 0.0
    out = []
    for i in range(n):
        t = i / SR
        p = t / 0.075
        # Cheeky upward grin chirp settling wryly
        freq = 258.0 + 96.0 * math.sin(math.pi * min(1.0, p * 1.15)) - 20.0 * p
        phase += freq / SR
        src = saw(phase) * 0.46 + tri(phase) * 0.44 + math.sin(TWO_PI * phase * 2.0) * 0.16
        vocal = f1.process(src) * 0.78 + f2.process(src) * 0.82
        click = click_bp.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.0004, 0.0038) * 0.78
        env = adsr(t, 0.003, 0.014, 0.68, 0.044, 0.029)
        out.append(soft_clip((vocal * env + click) * 1.7, 1.5))
    return out


def sfx_voice_q() -> list[float]:
    """~65ms crisp electronic synth-terminal radio pip."""
    n = int(SR * 0.065)
    hp = Biquad("hp", 600.0, 0.75)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        # Clean dual-step data-terminal frequency chirp
        freq = 1180.0 if t < 0.024 else 1660.0
        phase += freq / SR
        mod = math.sin(TWO_PI * 2.0 * phase) * 0.18 * math.exp(-t * 36.0)
        tone = math.sin(TWO_PI * phase + mod) * 0.78 + tri(phase * 1.002) * 0.22
        env = adsr(t, 0.002, 0.010, 0.75, 0.042, 0.021)
        out.append(hp.process(tone * env))
    return out


def sfx_voice_female() -> list[float]:
    """~80ms soft clear alto chime-formant blip."""
    rng = random.Random(1304)
    n = int(SR * 0.080)
    f1 = Biquad("bp", 620.0, 3.0)
    f2 = Biquad("bp", 1560.0, 3.5)
    breath_bp = Biquad("bp", 2400.0, 1.5)
    phase = 0.0
    out = []
    for i in range(n):
        t = i / SR
        p = t / 0.080
        freq = 312.0 + 36.0 * math.sin(math.pi * p * 0.9)
        phase += freq / SR
        src = math.sin(TWO_PI * phase) * 0.56 + tri(phase) * 0.34 + saw(phase) * 0.18
        formant = f1.process(src) * 0.85 + f2.process(src) * 0.62
        chime = math.sin(TWO_PI * freq * 2.0 * t) * 0.22 * math.exp(-t * 18.0)
        breath = breath_bp.process(rng.uniform(-1.0, 1.0)) * exp_env(t, 0.002, 0.011) * 0.18
        env = adsr(t, 0.006, 0.016, 0.66, 0.048, 0.030)
        out.append(soft_clip((formant + chime + breath) * env * 1.5, 1.25))
    return out


def sfx_order_whoosh() -> list[float]:
    """~180ms crisp tactical air-whip dispatch whoosh."""
    rng = random.Random(1305)
    n = int(SR * 0.180)
    bp_hi = Biquad("bp", 1400.0, 2.2)
    bp_lo = Biquad("bp", 480.0, 1.4)
    out = []
    sub_p = 0.0
    for i in range(n):
        t = i / SR
        p = t / 0.180
        # Fast whip sweep peaking around t=0.068s
        f_sw = 380.0 + 2750.0 * math.exp(-((t - 0.068) ** 2) / (2.0 * 0.034 ** 2))
        if (i & 7) == 0:
            bp_hi.set_params("bp", f_sw, 2.1)
            bp_lo.set_params("bp", max(180.0, f_sw * 0.36), 1.4)
        nz = rng.uniform(-1.0, 1.0)
        env = math.sin(math.pi * (p ** 0.72)) ** 1.35
        air = (bp_hi.process(nz) * 0.92 + bp_lo.process(nz) * 0.52) * env * 1.45
        # Taut dispatch snap at apex
        snap = 0.0
        if 0.045 <= t < 0.095:
            ts = t - 0.045
            snap = math.sin(TWO_PI * (1480.0 - 920.0 * ts / 0.05) * ts) * exp_env(ts, 0.002, 0.013) * 0.42
        # Tight low confirmation thump
        sf = 152.0 * math.exp(-t * 30.0) + 58.0
        sub_p += sf / SR
        thump = math.sin(TWO_PI * sub_p) * exp_env(t, 0.003, 0.036) * 0.52
        out.append(soft_clip(air + snap + thump, 1.55))
    return master_polish(out, hp_hz=35.0, presence_freq=3200.0, presence_mix=0.22, drive=1.18)


def sfx_bridge_horn() -> list[float]:
    """~950ms resonant deep harbor drawbridge warning horn + mechanical hydraulic rumble."""
    rng = random.Random(1306)
    n = int(SR * 0.950)
    lp = Biquad("lp", 680.0, 1.15)
    body_bp = Biquad("bp", 240.0, 1.2)
    mech_lp = Biquad("lp", 190.0, 0.95)
    out = []
    # Dual brassy harmonic foghorn voicing: low D2 + brooding slightly detuned Eb2/A2 industrial dissonance
    p1 = p2 = p3 = p_sub = 0.0
    for i in range(n):
        t = i / SR
        env = adsr(t, 0.085, 0.095, 0.88, 0.58, 0.36)
        drift = 1.0 - 0.014 * math.exp(-t * 16.0) + 0.003 * math.sin(TWO_PI * 3.1 * t)
        p1 += (73.42 * drift) / SR       # D2 core
        p2 += (73.86 * drift) / SR       # slightly detuned chorus beat
        p3 += (109.75 * drift) / SR      # dark fifth harmonic brass sheen
        p_sub += (36.71 * drift) / SR    # D1 harbor chest rumble

        raw = (
            saw(p1) * 0.44
            + saw(p2) * 0.40
            + saw(p3) * 0.28
            + math.sin(TWO_PI * p_sub) * 0.48
        )
        if (i & 31) == 0:
            cutoff = 380.0 + 780.0 * env
            lp.set_params("lp", cutoff, 1.22)
        horn = (lp.process(raw) * 1.15 + body_bp.process(raw) * 0.38) * env

        # Mechanical bridge-gear rumble & subtle hydraulic hiss
        mech = mech_lp.process(rng.uniform(-1.0, 1.0)) * adsr(t, 0.04, 0.12, 0.65, 0.62, 0.30) * 0.46
        out.append(soft_clip(horn + mech, 1.65))
    out = apply_reverb(out, wet=0.36, decay=0.64)
    return master_polish(out, hp_hz=26.0, sub_freq=74.0, sub_mix=0.28, presence_freq=1800.0, presence_mix=0.16, drive=1.24)


SFX_SPECS = [
    ("sfx_radio_squelch.wav", sfx_radio_squelch, -2.0),
    ("sfx_taxi_dispatch.wav", sfx_taxi_dispatch, -2.2),
    ("sfx_siren_pulse.wav", sfx_siren_pulse, -3.0),
    ("sfx_cuff_arrest.wav", sfx_cuff_arrest, -1.0),
    ("sfx_escape_car.wav", sfx_escape_car, -1.8),
    ("sfx_reveal_stinger_3hit.wav", sfx_reveal_stinger_3hit, -1.0),
    ("sfx_treasure_radar_cold.wav", sfx_treasure_radar_cold, -4.5),
    ("sfx_treasure_radar_warm.wav", sfx_treasure_radar_warm, -3.2),
    ("sfx_treasure_radar_hot.wav", sfx_treasure_radar_hot, -1.8),
    ("sfx_treasure_found.wav", sfx_treasure_found, -1.0),
    ("sfx_heartbeat_slowmo.wav", sfx_heartbeat_slowmo, -1.2),
    ("sfx_ui_tap.wav", sfx_ui_tap, -3.0),
    ("sfx_ui_confirm.wav", sfx_ui_confirm, -2.4),
    ("sfx_ui_alert.wav", sfx_ui_alert, -2.4),
    ("sfx_bluff_cancel.wav", sfx_bluff_cancel, -2.2),
    ("sfx_camera_shutter.wav", sfx_camera_shutter, -1.5),
    ("sfx_nearmiss_whoosh.wav", sfx_nearmiss_whoosh, -1.0),
    ("sfx_cutin_objection.wav", sfx_cutin_objection, -1.0),
    ("sfx_crit_dig.wav", sfx_crit_dig, -1.2),
    ("sfx_combo_up.wav", sfx_combo_up, -1.8),
    ("sfx_stamp_slam.wav", sfx_stamp_slam, -1.0),
    ("sfx_drone_scan.wav", sfx_drone_scan, -2.2),
    ("sfx_voice_taesu.wav", sfx_voice_taesu, -2.2),
    ("sfx_voice_donggu.wav", sfx_voice_donggu, -2.2),
    ("sfx_voice_q.wav", sfx_voice_q, -2.5),
    ("sfx_voice_female.wav", sfx_voice_female, -2.4),
    ("sfx_order_whoosh.wav", sfx_order_whoosh, -1.5),
    ("sfx_bridge_horn.wav", sfx_bridge_horn, -1.1),
]


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    build_all_bgm()
    print(f"\nSynthesizing {len(SFX_SPECS)} procedural SFX (44.1kHz 16-bit mono PCM)...")
    for name, fn, peak_db in SFX_SPECS:
        normalize_and_write(name, fn(), peak_db=peak_db)
    bgm_files = (
        "bgm_investigate.m4a",
        "bgm_chase.m4a",
        "bgm_fever_climax.m4a",
        "bgm_rain_ambient.m4a",
        "amb_city_dawn.m4a",
        "amb_harbor_night.m4a",
    )
    total_bgm = sum((OUT_DIR / f).stat().st_size for f in bgm_files)
    total_sfx = sum((OUT_DIR / name).stat().st_size for name, _, _ in SFX_SPECS)
    print(f"\nDONE! {len(bgm_files)} BGM/AMB={total_bgm / (1024*1024):.2f} MB | {len(SFX_SPECS)} SFX={total_sfx / 1024:.1f} KB | TOTAL={(total_bgm + total_sfx)/(1024*1024):.2f} MB")


if __name__ == "__main__":
    main()
