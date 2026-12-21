#!/usr/bin/env python3
"""Generate original OFFSCRIPT sound effects and music. No third-party samples."""

from __future__ import annotations

import math
import os
import wave

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
RATE = 44100


def write_wav(name: str, samples: np.ndarray, stereo: bool = False) -> None:
    os.makedirs(ROOT, exist_ok=True)
    path = os.path.join(ROOT, name)
    data = np.asarray(samples, dtype=np.float64)
    if stereo:
        if data.ndim != 2 or data.shape[1] != 2:
            raise ValueError(name)
        peak = np.max(np.abs(data)) + 1e-9
        if peak > 0.98:
            data = data * (0.98 / peak)
        pcm = np.clip(data, -1.0, 1.0)
        frames = (pcm * 32767.0).astype(np.int16).reshape(-1)
        channels = 2
    else:
        data = data.reshape(-1)
        peak = np.max(np.abs(data)) + 1e-9
        if peak > 0.98:
            data = data * (0.98 / peak)
        pcm = np.clip(data, -1.0, 1.0)
        frames = (pcm * 32767.0).astype(np.int16)
        channels = 1
    with wave.open(path, "w") as wav:
        wav.setnchannels(channels)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(frames.tobytes())
    print(path, frames.size // channels, "ch", channels)


def time(n: int) -> np.ndarray:
    return np.arange(n, dtype=np.float64) / RATE


def env_exp(n: int, decay: float) -> np.ndarray:
    return np.exp(-time(n) * decay)


def fade(samples: np.ndarray, attack: float = 0.001, release: float = 0.02) -> np.ndarray:
    out = samples.copy()
    n = out.shape[0]
    a = min(n, max(1, int(attack * RATE)))
    r = min(n, max(1, int(release * RATE)))
    ramp_a = np.linspace(0.0, 1.0, a)
    ramp_r = np.linspace(1.0, 0.0, r)
    if out.ndim == 1:
        out[:a] *= ramp_a
        out[-r:] *= ramp_r
    else:
        out[:a] *= ramp_a[:, None]
        out[-r:] *= ramp_r[:, None]
    return out


def noise(n: int, rng: np.random.Generator) -> np.ndarray:
    return rng.uniform(-1.0, 1.0, n)


def sine(freq: np.ndarray | float, n: int, phase: float = 0.0) -> np.ndarray:
    t = time(n)
    if np.isscalar(freq):
        return np.sin(2.0 * math.pi * float(freq) * t + phase)
    return np.sin(2.0 * math.pi * np.cumsum(freq) / RATE + phase)


def square(freq: float, n: int) -> np.ndarray:
    return np.sign(sine(freq, n) + 1e-12)


def tri(freq: float, n: int) -> np.ndarray:
    t = time(n)
    return 2.0 * np.abs(2.0 * ((freq * t) % 1.0) - 1.0) - 1.0


def lowpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    rc = 1.0 / (2.0 * math.pi * max(cutoff, 20.0))
    dt = 1.0 / RATE
    a = dt / (rc + dt)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def highpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    return x - lowpass(x, cutoff)


def bandpass(x: np.ndarray, low: float, high: float) -> np.ndarray:
    return highpass(lowpass(x, high), low)


def saturate(x: np.ndarray, drive: float = 1.35) -> np.ndarray:
    return np.tanh(x * drive)


def mix_at(dst: np.ndarray, src: np.ndarray, start: int, gain: float = 1.0) -> None:
    if start >= dst.shape[0]:
        return
    end = min(dst.shape[0], start + src.shape[0])
    dst[start:end] += src[: end - start] * gain


def to_stereo(mono: np.ndarray, pan: float = 0.0, delay: int = 0) -> np.ndarray:
    left = mono * math.sqrt(0.5 * (1.0 - pan))
    right = mono * math.sqrt(0.5 * (1.0 + pan))
    if delay > 0:
        delayed = np.zeros_like(right)
        delayed[delay:] = right[:-delay]
        right = delayed
    return np.stack([left, right], axis=1)


def gun_layer(rng: np.random.Generator, n: int, crack_hz: float, body_hz: float, body_drop: float,
              crack_decay: float, body_decay: float, mech_hz: float, tail_decay: float,
              crack_gain: float, body_gain: float, mech_gain: float, tail_gain: float) -> np.ndarray:
    t = time(n)
    nse = noise(n, rng)
    crack = highpass(nse, crack_hz) * np.exp(-t * crack_decay)
    snap = highpass(nse, crack_hz * 1.8) * np.exp(-t * crack_decay * 1.6)
    body_freq = np.maximum(40.0, body_hz - t * body_drop)
    body = sine(body_freq, n) * np.exp(-t * body_decay)
    thump = sine(np.maximum(35.0, body_hz * 0.45 - t * 40.0), n) * np.exp(-t * body_decay * 0.7)
    mech = sine(mech_hz, n) * np.exp(-t * 70.0)
    bolt = bandpass(nse, 900.0, 4200.0) * np.exp(-t * 48.0)
    tail = lowpass(nse, 900.0) * np.exp(-t * tail_decay)
    mix = (
        crack * crack_gain
        + snap * crack_gain * 0.45
        + body * body_gain
        + thump * body_gain * 0.55
        + mech * mech_gain
        + bolt * mech_gain * 0.8
        + tail * tail_gain
    )
    return fade(saturate(mix, 1.55), 0.0004, 0.03)


def cartoon_pop(n: int, freq: float, decay: float) -> np.ndarray:
    t = time(n)
    return sine(np.maximum(50.0, freq - t * freq * 1.6), n) * np.exp(-t * decay)


def gun_tommy() -> np.ndarray:
    rng = np.random.default_rng(101)
    n = int(RATE * 0.20)
    t = time(n)
    base = gun_layer(rng, n, 1800, 168, 240, 62, 18, 2100, 14, 0.88, 0.5, 0.22, 0.12)
    pop = cartoon_pop(n, 240.0, 40.0) * 0.22
    brass = sine(1240.0, n) * np.exp(-t * 42.0) * 0.12
    ratchet = bandpass(noise(n, rng), 1800, 5200) * np.exp(-t * 55.0) * 0.16
    return fade(saturate(base + pop + brass + ratchet, 1.65), 0.0004, 0.03)


def gun_scatter() -> np.ndarray:
    rng = np.random.default_rng(202)
    n = int(RATE * 0.38)
    t = time(n)
    base = gun_layer(rng, n, 900, 92, 80, 28, 9, 740, 7, 0.7, 0.85, 0.22, 0.28)
    pellets = highpass(noise(n, rng), 1400) * np.exp(-t * 16.0) * 0.22
    pump = np.zeros(n)
    click_n = int(0.045 * RATE)
    click = bandpass(noise(click_n, rng), 400, 2800) * env_exp(click_n, 38)
    mix_at(pump, click, int(0.11 * RATE), 0.35)
    boom = cartoon_pop(n, 86.0, 14.0) * 0.32
    return fade(saturate(base + pellets + pump + boom, 1.5), 0.0005, 0.05)


def gun_needle() -> np.ndarray:
    rng = np.random.default_rng(303)
    n = int(RATE * 0.26)
    t = time(n)
    # Keep the crack up top. The old report sat too far in the bass.
    base = gun_layer(rng, n, 3200, 240, 420, 92, 22, 3600, 16, 1.05, 0.22, 0.18, 0.06)
    snap = highpass(noise(n, rng), 2800) * np.exp(-t * 70.0) * 0.34
    whistle = sine(2400.0 - t * 1400.0, n) * np.exp(-t * 18.0) * 0.1
    crack = cartoon_pop(n, 620.0, 58.0) * 0.12
    return fade(saturate((base + snap + whistle + crack) * 1.35, 1.7), 0.0003, 0.035)


def gun_sprayer() -> np.ndarray:
    rng = np.random.default_rng(404)
    n = int(RATE * 0.18)
    t = time(n)
    # Wetter midrange than the tommy, without the scatter's long boom.
    base = gun_layer(rng, n, 1400, 120, 160, 64, 20, 860, 16, 0.4, 0.34, 0.16, 0.1)
    chug = sine(70.0, n) * np.exp(-t * 24.0) * 0.2
    wet = bandpass(noise(n, rng), 280, 1500) * np.exp(-t * 18.0) * 0.28
    spit = cartoon_pop(n, 155.0, 34.0) * 0.22
    drip = sine(640.0 - t * 220.0, n) * np.exp(-t * 20.0) * 0.1
    return fade(saturate(base + chug + wet + spit + drip, 1.45), 0.0004, 0.028)


def gunshot() -> np.ndarray:
    return gun_tommy()


def ricochet() -> np.ndarray:
    rng = np.random.default_rng(17)
    n = int(RATE * 0.32)
    t = time(n)
    freq = 1680.0 + np.sin(t * 38.0) * 420.0 - t * 2100.0
    ping = sine(np.maximum(240.0, freq), n) * np.exp(-t * 8.5)
    ping2 = sine(np.maximum(180.0, freq * 1.49), n) * np.exp(-t * 11.0) * 0.35
    grit = bandpass(noise(n, rng), 1200, 6000) * np.exp(-t * 16.0) * 0.22
    boing = sine(np.maximum(180.0, 920.0 - t * 1400.0), n) * np.exp(-t * 7.0) * 0.18
    return fade(saturate(ping * 0.55 + ping2 + grit + boing, 1.25), 0.001, 0.05)


def impact() -> np.ndarray:
    rng = np.random.default_rng(19)
    n = int(RATE * 0.18)
    t = time(n)
    chip = highpass(noise(n, rng), 1500) * np.exp(-t * 34.0)
    dust = lowpass(noise(n, rng), 700) * np.exp(-t * 18.0)
    knock = sine(140.0 - t * 80.0, n) * np.exp(-t * 22.0)
    ink = lowpass(noise(n, rng), 480) * np.exp(-t * 14.0)
    splat = cartoon_pop(n, 150.0, 20.0)
    return fade(saturate(chip * 0.28 + dust * 0.22 + knock * 0.34 + ink * 0.42 + splat * 0.3, 1.3), 0.0006, 0.035)


def reload_sound() -> np.ndarray:
    rng = np.random.default_rng(23)
    n = int(RATE * 0.82)
    out = np.zeros(n)
    events = [
        (0.02, 0.05, 520, 0.55),
        (0.16, 0.07, 280, 0.7),
        (0.38, 0.06, 640, 0.62),
        (0.58, 0.08, 190, 0.8),
        (0.70, 0.05, 880, 0.4),
    ]
    for at, dur, freq, gain in events:
        m = int(dur * RATE)
        t = time(m)
        click = bandpass(noise(m, rng), 350, 5000) * np.exp(-t * 36.0)
        metal = sine(freq, m) * np.exp(-t * 28.0) * 0.35
        body = sine(freq * 0.35, m) * np.exp(-t * 18.0) * 0.25
        clack = cartoon_pop(m, freq * 0.6, 32.0) * 0.35
        mix_at(out, saturate(click * 0.75 + metal + body + clack, 1.25), int(at * RATE), gain)
    mag = int(0.14 * RATE)
    slide = lowpass(noise(mag, rng), 900) * np.linspace(0.2, 0.9, mag) * np.linspace(1.0, 0.1, mag)
    mix_at(out, slide, int(0.44 * RATE), 0.34)
    drop_n = int(0.08 * RATE)
    drop = cartoon_pop(drop_n, 140.0, 18.0) * 0.4 + lowpass(noise(drop_n, rng), 500) * env_exp(drop_n, 20) * 0.2
    mix_at(out, drop, int(0.2 * RATE), 0.55)
    seat = int(0.07 * RATE)
    mix_at(out, bandpass(noise(seat, rng), 500, 3200) * env_exp(seat, 34) + cartoon_pop(seat, 240.0, 28.0) * 0.4, int(0.62 * RATE), 0.7)
    return fade(out, 0.002, 0.04)


def hit(head: bool = False) -> np.ndarray:
    rng = np.random.default_rng(31 if head else 29)
    n = int(RATE * (0.18 if head else 0.14))
    t = time(n)
    slap = bandpass(noise(n, rng), 400, 3500) * np.exp(-t * (30.0 if head else 24.0))
    ink = lowpass(noise(n, rng), 520) * np.exp(-t * 13.0)
    wet = sine((820.0 if head else 260.0) * (1.0 - t * 0.6), n) * np.exp(-t * 12.0)
    drip = sine(1400.0 if head else 520.0, n) * np.exp(-t * 36.0) * 0.22
    pop = cartoon_pop(n, 340.0 if head else 180.0, 24.0) * (0.32 if head else 0.26)
    gain = 0.98 if head else 0.86
    return fade(saturate((slap * 0.42 + ink * 0.5 + wet * 0.55 + drip + pop) * gain, 1.35), 0.0005, 0.03)


def hitmark() -> np.ndarray:
    n = int(RATE * 0.07)
    t = time(n)
    tick = sine(1240.0, n) * np.exp(-t * 55.0)
    tick2 = sine(1860.0, n) * np.exp(-t * 70.0) * 0.35
    paper = highpass(np.random.default_rng(41).uniform(-1, 1, n), 2500) * np.exp(-t * 80.0) * 0.12
    xyl = sine(1568.0, n) * np.exp(-t * 42.0) * 0.16
    return fade((tick * 0.3 + tick2 + paper + xyl), 0.0004, 0.015)


def headshot_mark() -> np.ndarray:
    n = int(RATE * 0.14)
    t = time(n)
    ding = sine(1680.0, n) * np.exp(-t * 18.0)
    ding2 = sine(2520.0, n) * np.exp(-t * 22.0) * 0.4
    body = sine(420.0, n) * np.exp(-t * 16.0) * 0.18
    xyl = sine(2093.0, n) * np.exp(-t * 16.0) * 0.22
    return fade(saturate(ding * 0.32 + ding2 + body + xyl, 1.2), 0.0004, 0.03)


def elim() -> np.ndarray:
    rng = np.random.default_rng(47)
    n = int(RATE * 0.55)
    t = time(n)
    a = tri(196.0, n) * np.exp(-t * 3.6)
    b = sine(146.8, n) * np.exp(-t * 2.8)
    blot = lowpass(noise(n, rng), 600) * np.exp(-t * 7.0)
    sting = sine(392.0, n) * np.exp(-t * 9.0) * 0.18
    fall = sine(np.maximum(80.0, 330.0 - t * 280.0), n) * np.exp(-t * 3.4) * 0.22
    wah = sine(np.maximum(90.0, 220.0 - t * 90.0), n) * np.exp(-t * 2.6) * 0.16
    return fade(saturate(a * 0.34 + b * 0.3 + blot * 0.24 + sting + fall + wah, 1.25), 0.004, 0.08)


def footstep(seed: int, bright: float) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(RATE * 0.11)
    t = time(n)
    heel = sine(78.0 + bright * 18.0, n) * np.exp(-t * 28.0)
    grit = bandpass(noise(n, rng), 600.0, 1800.0 + bright * 2200.0) * np.exp(-t * 34.0)
    slap = highpass(noise(n, rng), 2200.0) * np.exp(-t * 50.0) * (0.12 + bright * 0.1)
    return fade(saturate(heel * 0.48 + grit * 0.42 + slap, 1.15), 0.0008, 0.02)


def dash() -> np.ndarray:
    rng = np.random.default_rng(53)
    n = int(RATE * 0.26)
    t = time(n)
    whoosh = bandpass(noise(n, rng), 250, 2400) * np.sin(np.clip(t / 0.26, 0, 1) * math.pi) ** 1.2
    cloth = lowpass(noise(n, rng), 800) * np.exp(-t * 7.0)
    return fade(whoosh * 0.5 + cloth * 0.18, 0.01, 0.05)


def ui() -> np.ndarray:
    rng = np.random.default_rng(59)
    n = int(RATE * 0.09)
    t = time(n)
    stamp = bandpass(noise(n, rng), 800, 4200) * np.exp(-t * 40.0)
    paper = sine(740.0, n) * np.exp(-t * 32.0)
    body = sine(220.0, n) * np.exp(-t * 26.0)
    return fade(stamp * 0.22 + paper * 0.18 + body * 0.12, 0.0006, 0.02)


def ui_hover() -> np.ndarray:
    n = int(RATE * 0.05)
    t = time(n)
    return fade(sine(980.0, n) * np.exp(-t * 48.0) * 0.08 + sine(1470.0, n) * np.exp(-t * 60.0) * 0.04, 0.0004, 0.012)


def ui_confirm() -> np.ndarray:
    n = int(RATE * 0.16)
    t = time(n)
    a = sine(523.25, n) * np.exp(-t * 12.0)
    delayed = np.maximum(t - 0.04, 0.0)
    b = sine(784.0, n) * np.exp(-delayed * 14.0) * (t > 0.04)
    return fade((a * 0.16 + b * 0.14), 0.002, 0.04)


def pickup() -> np.ndarray:
    n = int(RATE * 0.3)
    t = time(n)
    a = sine(440.0 + t * 420.0, n)
    b = sine(660.0 + t * 180.0, n) * 0.4
    return fade((a + b) * np.exp(-t * 6.0) * 0.32, 0.004, 0.06)


def ult() -> np.ndarray:
    rng = np.random.default_rng(61)
    n = int(RATE * 0.95)
    t = time(n)
    horn = tri(110.0, n) * 0.22 + sine(164.8, n) * 0.2 + sine(220.0, n) * 0.08
    swell = np.minimum(1.0, t * 4.0) * np.exp(-np.maximum(0.0, t - 0.48) * 3.0)
    air = lowpass(noise(n, rng), 500) * 0.06
    brass = square(110.0, n) * 0.04
    return fade(saturate((horn + brass + air) * swell, 1.15), 0.02, 0.12)


def jump() -> np.ndarray:
    rng = np.random.default_rng(67)
    n = int(RATE * 0.14)
    t = time(n)
    cloth = bandpass(noise(n, rng), 300, 1800) * np.exp(-t * 14.0)
    lift = sine(180.0 + t * 240.0, n) * np.exp(-t * 16.0)
    return fade(cloth * 0.22 + lift * 0.28, 0.002, 0.03)


def land() -> np.ndarray:
    rng = np.random.default_rng(71)
    n = int(RATE * 0.16)
    t = time(n)
    thud = sine(68.0, n) * np.exp(-t * 20.0)
    grit = bandpass(noise(n, rng), 200, 1400) * np.exp(-t * 22.0)
    return fade(saturate(thud * 0.55 + grit * 0.38, 1.2), 0.0008, 0.03)


def empty() -> np.ndarray:
    rng = np.random.default_rng(73)
    n = int(RATE * 0.1)
    t = time(n)
    click = bandpass(noise(n, rng), 700, 3500) * np.exp(-t * 42.0)
    pin = sine(190.0, n) * np.exp(-t * 36.0)
    return fade(click * 0.28 + pin * 0.18, 0.0005, 0.02)


def melee() -> np.ndarray:
    rng = np.random.default_rng(79)
    n = int(RATE * 0.18)
    t = time(n)
    whoosh = bandpass(noise(n, rng), 200, 1600) * np.sin(np.clip(t / 0.18, 0, 1) * math.pi)
    slap = lowpass(noise(n, rng), 700) * np.exp(-t * 18.0)
    bonk = cartoon_pop(n, 150.0, 22.0) * 0.35
    return fade(saturate(whoosh * 0.55 + slap * 0.5 + bonk, 1.25), 0.004, 0.04)


def midi(root: float, degree: float) -> float:
    return root * (2.0 ** (degree / 12.0))


def jazz_tone(freq: float, length: int, kind: str, rng: np.random.Generator) -> np.ndarray:
    t = time(length)
    if kind == "bass":
        body = sine(freq, length) * 0.7 + sine(freq * 2.0, length) * 0.18 + tri(freq, length) * 0.08
        return body * np.exp(-t * 2.1) * np.minimum(1.0, t * 40.0)
    if kind == "piano":
        partials = (
            sine(freq, length) * 0.55
            + sine(freq * 2.01, length) * 0.22
            + sine(freq * 3.0, length) * 0.08
            + sine(freq * 4.02, length) * 0.04
        )
        knock = highpass(noise(length, rng), 1800) * np.exp(-t * 50.0) * 0.08
        return (partials + knock) * np.exp(-t * 3.4) * np.minimum(1.0, t * 80.0)
    # muted horn / clarinet-ish lead
    vib = 1.0 + 0.012 * np.sin(t * 22.0)
    horn = (
        sine(freq * vib, length) * 0.55
        + sine(freq * 2.0 * vib, length) * 0.18
        + sine(freq * 3.0 * vib, length) * 0.08
        + tri(freq * vib, length) * 0.06
    )
    swell = np.minimum(1.0, t * 14.0) * np.exp(-t * 1.6)
    return horn * swell


def ride(n: int, rng: np.random.Generator) -> np.ndarray:
    t = time(n)
    metal = highpass(noise(n, rng), 5000) * np.exp(-t * 18.0)
    ping = sine(6200.0, n) * np.exp(-t * 22.0) * 0.15
    return (metal * 0.35 + ping) * 0.22


def brush(n: int, rng: np.random.Generator) -> np.ndarray:
    t = time(n)
    return bandpass(noise(n, rng), 800, 4200) * np.exp(-t * 16.0) * 0.16


def music(seconds: float, seed: int, mood: str = "match") -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(RATE * seconds)
    left = np.zeros(n)
    right = np.zeros(n)
    bpm = 128.0 if mood == "match" else 92.0
    beat = 60.0 / bpm
    swing = 0.62
    root = 110.0 if mood == "match" else 98.0
    # Original changes, not a quoted standard.
    if mood == "match":
        chords = [
            [0, 3, 7, 10],
            [5, 9, 12, 15],
            [7, 11, 14, 17],
            [4, 8, 11, 14],
            [-2, 2, 5, 9],
            [4, 7, 10, 14],
            [0, 3, 7, 10],
            [4, 8, 11, 14],
        ]
        melody = [7, 10, 12, 10, 7, 5, 3, 4, 7, 8, 10, 7, 5, 3, 2, 0]
    else:
        chords = [
            [0, 3, 7, 10],
            [5, 8, 12, 15],
            [3, 7, 10, 14],
            [-1, 2, 5, 9],
            [0, 4, 7, 11],
            [5, 9, 12, 16],
            [0, 3, 7, 10],
            [7, 10, 14, 17],
        ]
        melody = [3, 5, 7, 5, 3, 2, 0, 2, 3, 7, 5, 3, 2, 0, -2, 0]
    step = 0
    t = 0.0
    while t < seconds:
        chord = chords[(step // 4) % len(chords)]
        beat_in_bar = step % 4
        start = int(t * RATE)
        # Walking bass on every quarter.
        bass_deg = chord[0] if beat_in_bar < 3 else chord[0] + (1 if step % 8 < 4 else -1)
        if beat_in_bar == 1:
            bass_deg = chord[1]
        elif beat_in_bar == 2:
            bass_deg = chord[2]
        bass = jazz_tone(midi(root * 0.5, bass_deg), int(beat * 0.95 * RATE), "bass", rng) * 0.34
        mix_at(left, bass, start, 1.0)
        mix_at(right, bass, start, 0.92)
        # Piano shells on 2 and 4, with a swung anticipation.
        if beat_in_bar in (1, 3) or (beat_in_bar == 0 and step % 8 == 0):
            length = int(beat * 0.7 * RATE)
            chord_buf = np.zeros(length)
            for i, deg in enumerate(chord[1:]):
                chord_buf += jazz_tone(midi(root, deg), length, "piano", rng) * (0.11 - i * 0.015)
            mix_at(left, chord_buf, start, 0.9)
            mix_at(right, chord_buf, start + 18, 1.0)
        # Ride on swung eighths.
        eighth = beat * 0.5
        ride_n = int(0.09 * RATE)
        mix_at(left, ride(ride_n, rng), start, 0.7)
        mix_at(right, ride(ride_n, rng), start, 0.85)
        swing_at = start + int(eighth * swing * 2.0 * RATE * 0.5)
        mix_at(left, ride(ride_n, rng), swing_at, 0.45)
        mix_at(right, ride(ride_n, rng), swing_at, 0.55)
        if beat_in_bar in (1, 3):
            br_n = int(0.08 * RATE)
            mix_at(left, brush(br_n, rng), start, 0.8)
            mix_at(right, brush(br_n, rng), start, 0.7)
        # Horn line every other bar, held across a swung pair.
        if step % 2 == 0:
            deg = melody[(step // 2) % len(melody)]
            horn_len = int(beat * (1.6 if mood == "menu" else 1.15) * RATE)
            horn = jazz_tone(midi(root * 2.0, deg), horn_len, "horn", rng) * (0.09 if mood == "match" else 0.11)
            mix_at(left, horn, start, 0.75)
            mix_at(right, horn, start, 1.0)
        t += beat
        step += 1
    crackle = rng.uniform(-1, 1, n) * 0.012
    hiss = rng.uniform(-1, 1, n) * 0.01
    wobble = 1.0 + 0.012 * np.sin(time(n) * 0.55)
    left = np.tanh((left + crackle) * wobble) * 0.9 + hiss
    right = np.tanh((right + crackle * 0.8) * wobble) * 0.9 + hiss * 0.9
    stereo = np.stack([left, right], axis=1)
    fade_n = int(0.05 * RATE)
    ramp = np.linspace(0.0, 1.0, fade_n)[:, None]
    stereo[:fade_n] *= ramp
    stereo[-fade_n:] *= ramp[::-1]
    return stereo


def bird_chirp(rng: np.random.Generator, dur: float, f0: float) -> np.ndarray:
    n = int(RATE * dur)
    t = time(n)
    freq = f0 + np.sin(t * 42.0) * 180.0 + t * 400.0
    tone = sine(freq, n) * np.sin(np.clip(t / dur, 0, 1) * math.pi)
    return tone * rng.uniform(0.04, 0.08)


def fountain(n: int, rng: np.random.Generator) -> np.ndarray:
    water = bandpass(noise(n, rng), 400, 2800) * 0.035
    drops = np.zeros(n)
    t = 0.0
    while t < n / RATE:
        if rng.random() < 0.18:
            m = int(0.05 * RATE)
            ping = sine(rng.uniform(900, 1800), m) * env_exp(m, 28) * rng.uniform(0.02, 0.05)
            mix_at(drops, ping, int(t * RATE))
        t += 0.07
    return water + drops


def ambience_pleasantville(seconds: float = 16.0) -> np.ndarray:
    rng = np.random.default_rng(44)
    n = int(RATE * seconds)
    t = time(n)
    wind_l = lowpass(noise(n, rng), 380) * 0.07
    wind_r = lowpass(noise(n, np.random.default_rng(45)), 420) * 0.07
    wires = np.sin(2.0 * math.pi * 186.0 * t + np.sin(t * 0.65) * 2.4) * 0.01
    wires += np.sin(2.0 * math.pi * 279.0 * t + np.sin(t * 0.41) * 1.6) * 0.006
    hum = np.sin(2.0 * math.pi * 58.0 * t) * 0.012
    fountain_bed = fountain(n, rng)
    insects = bandpass(noise(n, np.random.default_rng(46)), 3200, 7000) * 0.008 * (0.6 + 0.4 * np.sin(t * 7.0))
    left = wind_l + wires + hum + fountain_bed * 0.85 + insects
    right = wind_r + wires * 0.92 + hum + fountain_bed + insects * 0.9
    # Distant birds, staggered so the loop stays a neighborhood, not a forest.
    cursor = 0.6
    while cursor < seconds - 0.4:
        chirp = bird_chirp(rng, rng.uniform(0.12, 0.22), rng.uniform(1400, 2400))
        pan = rng.uniform(-0.7, 0.7)
        stereo = to_stereo(chirp, pan)
        start = int(cursor * RATE)
        end = min(n, start + stereo.shape[0])
        left[start:end] += stereo[: end - start, 0]
        right[start:end] += stereo[: end - start, 1]
        cursor += rng.uniform(1.4, 2.8)
    # Far church bell, once per loop, quiet enough to sit under gunfire.
    bell_n = int(2.4 * RATE)
    bt = time(bell_n)
    bell = (
        sine(392.0, bell_n) * np.exp(-bt * 1.4)
        + sine(784.0, bell_n) * np.exp(-bt * 1.8) * 0.35
        + sine(988.0, bell_n) * np.exp(-bt * 2.2) * 0.12
    ) * 0.045
    mix_at(left, bell, int(5.2 * RATE), 0.85)
    mix_at(right, bell, int(5.2 * RATE), 1.0)
    stereo = np.stack([left, right], axis=1)
    fade_n = int(0.08 * RATE)
    ramp = np.linspace(0.0, 1.0, fade_n)[:, None]
    head = stereo[:fade_n].copy()
    tail = stereo[-fade_n:].copy()
    stereo[:fade_n] = tail * (1.0 - ramp) + head * ramp
    stereo[-fade_n:] = stereo[:fade_n]
    return stereo * 0.92


def ambience_range(seconds: float = 12.0) -> np.ndarray:
    rng = np.random.default_rng(88)
    n = int(RATE * seconds)
    t = time(n)
    wind = lowpass(noise(n, rng), 300) * 0.05
    room = np.sin(2.0 * math.pi * 72.0 * t) * 0.01
    distant = bandpass(noise(n, np.random.default_rng(89)), 200, 900) * 0.02
    left = wind + room + distant
    right = lowpass(noise(n, np.random.default_rng(90)), 310) * 0.05 + room + distant * 0.9
    stereo = np.stack([left, right], axis=1)
    fade_n = int(0.06 * RATE)
    ramp = np.linspace(0.0, 1.0, fade_n)[:, None]
    stereo[:fade_n] = stereo[-fade_n:] * (1.0 - ramp) + stereo[:fade_n] * ramp
    stereo[-fade_n:] = stereo[:fade_n]
    return stereo * 2.4


def main() -> None:
    write_wav("gunshot.wav", to_stereo(gunshot(), 0.0, 2), True)
    write_wav("gun_tommy.wav", to_stereo(gun_tommy(), 0.0, 2), True)
    write_wav("gun_scatter.wav", to_stereo(gun_scatter(), 0.0, 3), True)
    write_wav("gun_needle.wav", to_stereo(gun_needle(), 0.0, 2), True)
    write_wav("gun_sprayer.wav", to_stereo(gun_sprayer(), 0.0, 2), True)
    write_wav("ricochet.wav", to_stereo(ricochet(), 0.12, 4), True)
    write_wav("impact.wav", to_stereo(impact(), -0.05, 2), True)
    write_wav("reload.wav", to_stereo(reload_sound(), 0.0, 3), True)
    write_wav("hit.wav", to_stereo(hit(False), 0.0, 2), True)
    write_wav("headshot.wav", to_stereo(hit(True), 0.0, 2), True)
    write_wav("hitmark.wav", hitmark(), False)
    write_wav("headshot_mark.wav", headshot_mark(), False)
    write_wav("elim.wav", to_stereo(elim(), 0.0, 4), True)
    write_wav("footstep.wav", to_stereo(footstep(11, 0.4), 0.0, 1), True)
    write_wav("footstep_a.wav", to_stereo(footstep(12, 0.2), -0.08, 1), True)
    write_wav("footstep_b.wav", to_stereo(footstep(13, 0.55), 0.06, 1), True)
    write_wav("footstep_c.wav", to_stereo(footstep(14, 0.85), 0.1, 1), True)
    write_wav("dash.wav", to_stereo(dash(), 0.0, 3), True)
    write_wav("ui.wav", ui(), False)
    write_wav("ui_hover.wav", ui_hover(), False)
    write_wav("ui_confirm.wav", ui_confirm(), False)
    write_wav("pickup.wav", pickup(), False)
    write_wav("ult.wav", to_stereo(ult(), 0.0, 5), True)
    write_wav("empty.wav", empty(), False)
    write_wav("jump.wav", to_stereo(jump(), 0.0, 2), True)
    write_wav("land.wav", to_stereo(land(), 0.0, 2), True)
    write_wav("melee.wav", to_stereo(melee(), 0.0, 2), True)
    write_wav("music_menu.wav", music(16.0, 11, "menu"), True)
    write_wav("music_match.wav", music(16.0, 29, "match"), True)
    write_wav("ambience.wav", ambience_pleasantville(), True)
    write_wav("ambience_range.wav", ambience_range(), True)


if __name__ == "__main__":
    main()
