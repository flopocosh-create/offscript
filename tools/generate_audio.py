#!/usr/bin/env python3
"""Generate original OFFSCRIPT sound effects and music. No third-party samples."""

import math
import os
import random
import struct
import wave

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
RATE = 22050


def clamp(x):
    return max(-1.0, min(1.0, x))


def write_wav(name, samples):
    os.makedirs(ROOT, exist_ok=True)
    path = os.path.join(ROOT, name)
    with wave.open(path, "w") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        frames = b"".join(struct.pack("<h", int(clamp(s) * 32767)) for s in samples)
        wav.writeframes(frames)
    print(path, len(samples))


def env(i, n, attack=0.01, release=0.2):
    t = i / RATE
    dur = n / RATE
    a = min(1.0, t / max(attack, 1e-4))
    r = 1.0
    if t > dur - release:
        r = max(0.0, (dur - t) / max(release, 1e-4))
    return a * r


def noise():
    return random.uniform(-1.0, 1.0)


def tone(freq, t, kind="sine"):
    phase = 2.0 * math.pi * freq * t
    if kind == "square":
        return 1.0 if math.sin(phase) >= 0 else -1.0
    if kind == "saw":
        return 2.0 * ((freq * t) % 1.0) - 1.0
    if kind == "tri":
        return 2.0 * abs(2.0 * ((freq * t) % 1.0) - 1.0) - 1.0
    return math.sin(phase)


def gunshot():
    n = int(RATE * 0.22)
    out = []
    for i in range(n):
        t = i / RATE
        crack = noise() * math.exp(-t * 38.0)
        body = tone(140.0 - t * 180.0, t) * math.exp(-t * 16.0)
        snap = tone(980.0, t, "square") * math.exp(-t * 55.0) * 0.25
        out.append((crack * 0.72 + body * 0.55 + snap) * 0.9)
    return out


def ricochet():
    n = int(RATE * 0.28)
    out = []
    for i in range(n):
        t = i / RATE
        f = 1400.0 + math.sin(t * 40.0) * 500.0 - t * 1800.0
        ping = tone(max(220.0, f), t) * math.exp(-t * 9.0)
        grit = noise() * math.exp(-t * 18.0) * 0.25
        out.append((ping * 0.55 + grit) * env(i, n, 0.002, 0.08))
    return out


def reload_sound():
    n = int(RATE * 0.7)
    out = [0.0] * n
    clicks = [0.02, 0.18, 0.42, 0.58]
    for c in clicks:
        start = int(c * RATE)
        for i in range(int(0.05 * RATE)):
            if start + i >= n:
                break
            t = i / RATE
            out[start + i] += (noise() * 0.45 + tone(420.0 + i, t, "square") * 0.2) * math.exp(-t * 40.0)
    return out


def hit(head=False):
    n = int(RATE * (0.16 if head else 0.12))
    out = []
    base = 760.0 if head else 240.0
    for i in range(n):
        t = i / RATE
        slap = noise() * math.exp(-t * (28.0 if head else 22.0))
        ink = tone(base * (1.0 - t), t, "tri") * math.exp(-t * 14.0)
        out.append((slap * 0.4 + ink * 0.7) * (0.95 if head else 0.75))
    return out


def elim():
    n = int(RATE * 0.45)
    out = []
    for i in range(n):
        t = i / RATE
        a = tone(196.0, t, "tri") * math.exp(-t * 4.0)
        b = tone(146.8, t) * math.exp(-t * 3.2)
        out.append((a * 0.45 + b * 0.4 + noise() * 0.08 * math.exp(-t * 8.0)))
    return out


def footstep():
    n = int(RATE * 0.09)
    out = []
    for i in range(n):
        t = i / RATE
        out.append((noise() * 0.35 + tone(90.0, t) * 0.4) * math.exp(-t * 32.0))
    return out


def dash():
    n = int(RATE * 0.22)
    out = []
    for i in range(n):
        t = i / RATE
        whoosh = noise() * math.exp(-t * 8.0) * (0.3 + t)
        out.append(whoosh * 0.55)
    return out


def ui():
    n = int(RATE * 0.08)
    out = []
    for i in range(n):
        t = i / RATE
        out.append(tone(620.0, t, "square") * math.exp(-t * 28.0) * 0.25)
    return out


def pickup():
    n = int(RATE * 0.28)
    out = []
    for i in range(n):
        t = i / RATE
        out.append((tone(440.0 + t * 400.0, t) + tone(660.0 + t * 200.0, t) * 0.4) * math.exp(-t * 6.0) * 0.35)
    return out


def ult():
    n = int(RATE * 0.9)
    out = []
    for i in range(n):
        t = i / RATE
        horn = tone(110.0, t, "saw") * 0.2 + tone(164.8, t, "tri") * 0.25
        swell = min(1.0, t * 4.0) * math.exp(-max(0.0, t - 0.45) * 3.0)
        out.append((horn + noise() * 0.05) * swell)
    return out


def jump():
    n = int(RATE * 0.12)
    out = []
    for i in range(n):
        t = i / RATE
        out.append((tone(180.0 + t * 220.0, t, "tri") * 0.35 + noise() * 0.08) * math.exp(-t * 16.0))
    return out


def land():
    n = int(RATE * 0.14)
    out = []
    for i in range(n):
        t = i / RATE
        out.append((noise() * 0.4 + tone(70.0, t) * 0.45) * math.exp(-t * 22.0))
    return out


def hitmark():
    n = int(RATE * 0.06)
    out = []
    for i in range(n):
        t = i / RATE
        out.append(tone(880.0, t, "square") * math.exp(-t * 50.0) * 0.18)
    return out


def empty():
    n = int(RATE * 0.08)
    out = []
    for i in range(n):
        t = i / RATE
        out.append(tone(180.0, t, "square") * math.exp(-t * 40.0) * 0.2)
    return out


def music(seconds, seed, mood="match"):
    rng = random.Random(seed)
    n = int(RATE * seconds)
    out = [0.0] * n
    # Walking bass and a crooked salon piano, deliberately a little worn.
    scale = [0, 3, 5, 7, 10, 12, 15]
    root = 98.0 if mood == "match" else 110.0
    bpm = 112.0 if mood == "match" else 92.0
    beat = 60.0 / bpm
    t = 0.0
    step = 0
    while t < seconds:
        start = int(t * RATE)
        degree = scale[step % len(scale)]
        if step % 8 == 7:
            degree = scale[(step + 2) % len(scale)]
        freq = root * (2.0 ** (degree / 12.0))
        length = int(beat * 0.92 * RATE)
        for i in range(length):
            if start + i >= n:
                break
            tt = i / RATE
            bass = tone(freq * 0.5, tt, "tri") * math.exp(-tt * 2.4) * 0.28
            # worn piano: slight detune and a soft knock
            piano = (
                tone(freq * 2.0, tt) * 0.16
                + tone(freq * 2.01, tt) * 0.08
                + tone(freq * 3.0, tt, "tri") * 0.04
            ) * math.exp(-tt * 3.6)
            out[start + i] += bass + piano
        # brushed snare-ish noise on offbeats
        if step % 2 == 1:
            sn = start + int(beat * 0.5 * RATE)
            for i in range(int(0.06 * RATE)):
                if 0 <= sn + i < n:
                    out[sn + i] += rng.uniform(-1, 1) * math.exp(-i / RATE * 40.0) * 0.08
        # occasional sour clarinet stab
        if step % 16 == 4:
            cf = freq * 3.0 * (1.01 if mood == "match" else 1.0)
            for i in range(int(beat * 1.4 * RATE)):
                if start + i >= n:
                    break
                tt = i / RATE
                vib = 1.0 + 0.01 * math.sin(tt * 28.0)
                out[start + i] += tone(cf * vib, tt, "square") * math.exp(-tt * 2.2) * 0.045
        t += beat
        step += 1
    # tape wear
    for i in range(n):
        wobble = 1.0 + 0.015 * math.sin(i / RATE * 0.7)
        hiss = rng.uniform(-1, 1) * 0.015
        out[i] = math.tanh(out[i] * wobble) * 0.85 + hiss
    # fade edges so the loop does not click
    fade = int(0.04 * RATE)
    for i in range(fade):
        g = i / fade
        out[i] *= g
        out[-1 - i] *= g
    return out


def ambience(seconds=12.0):
    rng = random.Random(44)
    n = int(RATE * seconds)
    out = [0.0] * n
    for i in range(n):
        t = i / RATE
        wind = rng.uniform(-1, 1) * 0.035
        hum = math.sin(t * 2.0 * math.pi * 55.0) * 0.02
        wire = math.sin(t * 2.0 * math.pi * 180.0 + math.sin(t * 0.7) * 2.0) * 0.008
        out[i] = wind + hum + wire
        if rng.random() < 0.00035:
            for k in range(int(0.18 * RATE)):
                if i + k < n:
                    out[i + k] += math.sin(k / RATE * 2.0 * math.pi * rng.uniform(900, 1600)) * math.exp(-k / RATE * 9.0) * 0.05
    fade = int(0.05 * RATE)
    for i in range(fade):
        g = i / fade
        out[i] *= g
        out[-1 - i] *= g
    return out


def main():
    random.seed(1932)
    write_wav("gunshot.wav", gunshot())
    write_wav("ricochet.wav", ricochet())
    write_wav("reload.wav", reload_sound())
    write_wav("hit.wav", hit(False))
    write_wav("headshot.wav", hit(True))
    write_wav("elim.wav", elim())
    write_wav("footstep.wav", footstep())
    write_wav("dash.wav", dash())
    write_wav("ui.wav", ui())
    write_wav("pickup.wav", pickup())
    write_wav("ult.wav", ult())
    write_wav("empty.wav", empty())
    write_wav("jump.wav", jump())
    write_wav("land.wav", land())
    write_wav("hitmark.wav", hitmark())
    write_wav("music_menu.wav", music(16.0, 11, "menu"))
    write_wav("music_match.wav", music(16.0, 29, "match"))
    write_wav("ambience.wav", ambience())


if __name__ == "__main__":
    main()
