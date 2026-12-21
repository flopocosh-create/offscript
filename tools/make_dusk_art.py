#!/usr/bin/env python3
"""Painted dusk sky, moon, and leaf cards for the Pleasantville street."""

import math
import os
import struct
import zlib

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")


def write_png(path, width, height, rgba):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    rows = []
    stride = width * 4
    for y in range(height):
        rows.append(b"\x00" + rgba[y * stride : (y + 1) * stride])
    raw = b"".join(rows)
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    with open(path, "wb") as handle:
        handle.write(b"\x89PNG\r\n\x1a\n")
        handle.write(chunk(b"IHDR", ihdr))
        handle.write(chunk(b"IDAT", zlib.compress(raw, 6)))
        handle.write(chunk(b"IEND", b""))
    print(path, width, height)


def clamp_byte(value):
    return max(0, min(255, int(value)))


def hash2(x, y, salt):
    n = math.sin(x * 127.1 + y * 311.7 + salt * 74.7) * 43758.5453
    return n - math.floor(n)


def smooth(t):
    return t * t * (3.0 - 2.0 * t)


def value_noise(x, y, salt):
    x0 = math.floor(x)
    y0 = math.floor(y)
    fx = smooth(x - x0)
    fy = smooth(y - y0)
    n00 = hash2(x0, y0, salt)
    n10 = hash2(x0 + 1.0, y0, salt)
    n01 = hash2(x0, y0 + 1.0, salt)
    n11 = hash2(x0 + 1.0, y0 + 1.0, salt)
    return (n00 * (1.0 - fx) + n10 * fx) * (1.0 - fy) + (n01 * (1.0 - fx) + n11 * fx) * fy


def fbm(x, y, salt, octaves=5):
    total = 0.0
    amp = 0.5
    freq = 1.0
    for i in range(octaves):
        total += value_noise(x * freq, y * freq, salt + i * 3.1) * amp
        freq *= 2.07
        amp *= 0.52
    return total


def mix(a, b, t):
    return a + (b - a) * t


def dusk_sky(width=2048, height=1024):
    rgba = bytearray(width * height * 4)
    for y in range(height):
        v = y / (height - 1)
        for x in range(width):
            u = x / width
            # Deep indigo overhead, violet mid-sky, rose and peach at the horizon.
            if v < 0.38:
                t = v / 0.38
                r, g, b = mix(28, 72, t), mix(24, 48, t), mix(62, 98, t)
            elif v < 0.52:
                t = (v - 0.38) / 0.14
                r, g, b = mix(72, 168, t), mix(48, 92, t), mix(98, 118, t)
            else:
                t = min(1.0, (v - 0.52) / 0.28)
                r, g, b = mix(168, 92, t), mix(92, 62, t), mix(118, 78, t)
            # Low sun glow on one horizon, cooler shadow opposite.
            sun = math.exp(-((u - 0.22) ** 2) / 0.035) * math.exp(-((v - 0.50) ** 2) / 0.012)
            r += sun * 70
            g += sun * 36
            b += sun * 8
            shade = math.exp(-((u - 0.72) ** 2) / 0.05) * math.exp(-((v - 0.46) ** 2) / 0.02)
            r -= shade * 18
            b += shade * 10
            # Sculpted cloud banks with lit crowns and rose undersides.
            bank = 0.0
            under = 0.0
            for cx, cy, rx, ry, salt in (
                (0.12, 0.36, 0.16, 0.055, 1.0),
                (0.34, 0.31, 0.20, 0.07, 2.0),
                (0.58, 0.37, 0.18, 0.06, 3.0),
                (0.80, 0.33, 0.17, 0.065, 4.0),
                (0.22, 0.44, 0.14, 0.04, 5.0),
                (0.70, 0.45, 0.15, 0.042, 6.0),
                (0.48, 0.26, 0.12, 0.04, 7.0),
                (0.92, 0.40, 0.12, 0.045, 8.0),
            ):
                du = abs(u - cx)
                du = min(du, 1.0 - du)
                warp = (fbm(u * 8.0, v * 8.0, salt, 3) - 0.5) * 0.035
                ell = (du / rx) ** 2 + ((v - cy + warp) / ry) ** 2
                puff = max(0.0, 1.0 - ell)
                puff = puff * puff * (0.65 + 0.35 * fbm(u * 10.0, v * 12.0, salt + 3.0, 3))
                bank = max(bank, puff)
                if v > cy:
                    under = max(under, puff * 0.85)
            crown = min(1.0, bank * 1.35)
            r = mix(r, 228, crown)
            g = mix(g, 176, crown)
            b = mix(b, 168, crown * 0.85)
            r = mix(r, 196, under * 0.55)
            g = mix(g, 118, under * 0.55)
            b = mix(b, 132, under * 0.4)
            i = (y * width + x) * 4
            rgba[i] = clamp_byte(r)
            rgba[i + 1] = clamp_byte(g)
            rgba[i + 2] = clamp_byte(b)
            rgba[i + 3] = 255
    return rgba


def moon_face(size=512):
    rgba = bytearray(size * size * 4)
    cx = cy = (size - 1) * 0.5
    radius = size * 0.46
    for y in range(size):
        for x in range(size):
            dx = (x - cx) / radius
            dy = (y - cy) / radius
            dist = math.sqrt(dx * dx + dy * dy)
            i = (y * size + x) * 4
            if dist > 1.02:
                continue
            edge = max(0.0, min(1.0, (1.02 - dist) / 0.04))
            shade = 0.9 + 0.1 * (1.0 - dist)
            # Soft craters.
            crater = fbm(x * 0.03, y * 0.03, 2.2, 3)
            shade -= max(0.0, crater - 0.55) * 0.18
            r = 236 * shade
            g = 214 * shade
            b = 168 * shade
            # Pie eyes, small nose, and a wide grin, drawn in ink.
            def eye(ex, ey):
                return (dx - ex) ** 2 / 0.028 + (dy - ey) ** 2 / 0.04

            ink = False
            if eye(-0.26, -0.16) < 1.0 or eye(0.26, -0.16) < 1.0:
                ink = True
            if (dx) ** 2 / 0.008 + (dy + 0.02) ** 2 / 0.006 < 1.0:
                ink = True
            # Smile: corners sit higher than the middle of the mouth.
            grin = abs(dy - (0.26 - dx * dx * 0.42))
            if grin < 0.038 and abs(dx) < 0.38 and dy > 0.12:
                ink = True
            if ink:
                r, g, b = 28, 18, 16
            rgba[i] = clamp_byte(r)
            rgba[i + 1] = clamp_byte(g)
            rgba[i + 2] = clamp_byte(b)
            rgba[i + 3] = clamp_byte(edge * 255)
    return rgba


def leaf_card(width=256, height=256):
    rgba = bytearray(width * height * 4)
    # Several pointed leaves on one card so a bush reads as foliage, not a disc.
    leaves = (
        (0.50, 0.58, 0.20, 0.38, 0.15),
        (0.32, 0.46, 0.16, 0.30, -0.55),
        (0.68, 0.44, 0.15, 0.28, 0.6),
        (0.42, 0.30, 0.13, 0.24, -0.2),
        (0.60, 0.28, 0.12, 0.22, 0.35),
        (0.50, 0.74, 0.14, 0.22, 3.0),
        (0.28, 0.66, 0.11, 0.20, -1.1),
        (0.74, 0.64, 0.11, 0.20, 1.2),
    )
    for y in range(height):
        for x in range(width):
            nx = x / (width - 1)
            ny = y / (height - 1)
            best = 0.0
            tone = 0.0
            for cx, cy, rx, ry, ang in leaves:
                ca, sa = math.cos(ang), math.sin(ang)
                lx = (nx - cx) * ca + (ny - cy) * sa
                ly = -(nx - cx) * sa + (ny - cy) * ca
                # Pointed leaf: narrow at the tip, fuller at the base.
                taper = 1.0 - max(0.0, -ly / ry) * 0.55
                inside = (lx / (rx * taper)) ** 2 + (ly / ry) ** 2
                cover = max(0.0, 1.0 - inside)
                if cover > best:
                    best = cover
                    vein = abs(lx) / max(rx, 0.001)
                    tone = 0.62 + cover * 0.28 - vein * 0.16 + fbm(x * 0.05, y * 0.05, 6.0, 3) * 0.12
            edge = fbm(x * 0.07, y * 0.07, 11.0, 3)
            alpha = 0.0 if best < 0.12 + edge * 0.06 else min(1.0, best * 2.4)
            i = (y * width + x) * 4
            rgba[i] = clamp_byte(48 + tone * 70)
            rgba[i + 1] = clamp_byte(72 + tone * 78)
            rgba[i + 2] = clamp_byte(32 + tone * 28)
            rgba[i + 3] = clamp_byte(alpha * 255)
    return rgba


def main():
    os.makedirs(ROOT, exist_ok=True)
    write_png(os.path.join(ROOT, "dusk_sky.png"), 2048, 1024, dusk_sky())
    write_png(os.path.join(ROOT, "moon_face.png"), 512, 512, moon_face())
    write_png(os.path.join(ROOT, "leaf_card.png"), 256, 256, leaf_card())


if __name__ == "__main__":
    main()
