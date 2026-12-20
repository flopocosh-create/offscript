#!/usr/bin/env python3
"""Original OFFSCRIPT textures. No third-party images."""

import math
import os
import random
import struct
import zlib

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")


def write_png(path, width, height, rgb):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    rows = []
    stride = width * 3
    for y in range(height):
        rows.append(b"\x00" + rgb[y * stride : (y + 1) * stride])
    raw = b"".join(rows)
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    with open(path, "wb") as handle:
        handle.write(b"\x89PNG\r\n\x1a\n")
        handle.write(chunk(b"IHDR", ihdr))
        handle.write(chunk(b"IDAT", zlib.compress(raw, 6)))
        handle.write(chunk(b"IEND", b""))
    print(path, width, height)


def clamp_byte(value):
    return max(0, min(255, int(value)))


def noise(rng, x, y, salt):
    n = math.sin(x * 12.9898 + y * 78.233 + salt) * 43758.5453
    return n - math.floor(n)


def clapboard(width=512, height=512):
    rng = random.Random(11)
    rgb = bytearray(width * height * 3)
    for y in range(height):
        board = y // 28
        seam = y % 28
        shade = 168 + (board % 3) * 8
        if seam < 2:
            shade = 72
        elif seam < 4:
            shade = 210
        for x in range(width):
            grain = (noise(rng, x * 0.07, y * 0.02, 1.7) - 0.5) * 28
            knot = 0
            if noise(rng, board * 3.1, x * 0.01, 4.2) > 0.965 and 8 < seam < 20:
                knot = -36
            value = shade + grain + knot + rng.uniform(-4, 4)
            i = (y * width + x) * 3
            rgb[i] = clamp_byte(value + 8)
            rgb[i + 1] = clamp_byte(value + 2)
            rgb[i + 2] = clamp_byte(value - 6)
    return rgb


def shingles(width=512, height=512):
    rng = random.Random(19)
    rgb = bytearray(width * height * 3)
    for y in range(height):
        row = y // 22
        local = y % 22
        offset = 18 if row % 2 else 0
        for x in range(width):
            cell = (x + offset) // 36
            edge = (x + offset) % 36
            value = 58 + (cell % 4) * 7 + (row % 3) * 5
            if local < 3 or edge < 2:
                value = 28
            elif local < 5:
                value += 22
            value += (noise(rng, x * 0.2, y * 0.2, 2.2) - 0.5) * 16
            i = (y * width + x) * 3
            rgb[i] = clamp_byte(value + 4)
            rgb[i + 1] = clamp_byte(value + 2)
            rgb[i + 2] = clamp_byte(value)
    return rgb


def asphalt(width=512, height=512):
    rng = random.Random(23)
    rgb = bytearray(width * height * 3)
    for y in range(height):
        for x in range(width):
            value = 78 + (noise(rng, x * 0.35, y * 0.35, 0.4) - 0.5) * 26
            if rng.random() < 0.012:
                value -= 22
            # faint cracks
            if abs(math.sin(x * 0.045 + y * 0.01)) > 0.992:
                value -= 18
            i = (y * width + x) * 3
            rgb[i] = clamp_byte(value + 2)
            rgb[i + 1] = clamp_byte(value)
            rgb[i + 2] = clamp_byte(value - 4)
    return rgb


def sidewalk(width=512, height=512):
    rgb = bytearray(width * height * 3)
    rng = random.Random(29)
    for y in range(height):
        for x in range(width):
            value = 168 + (noise(rng, x * 0.08, y * 0.08, 3.0) - 0.5) * 18
            if x % 128 < 3 or y % 128 < 3:
                value = 96
            i = (y * width + x) * 3
            rgb[i] = clamp_byte(value + 6)
            rgb[i + 1] = clamp_byte(value + 2)
            rgb[i + 2] = clamp_byte(value - 8)
    return rgb


def pinstripe(width=256, height=256):
    rgb = bytearray(width * height * 3)
    for y in range(height):
        for x in range(width):
            stripe = x % 10
            value = 46 if stripe < 2 else 92
            if stripe == 2:
                value = 150
            i = (y * width + x) * 3
            rgb[i] = value
            rgb[i + 1] = value
            rgb[i + 2] = value + 2
    return rgb


def wood(width=256, height=256):
    rng = random.Random(31)
    rgb = bytearray(width * height * 3)
    for y in range(height):
        for x in range(width):
            grain = math.sin(x * 0.18 + math.sin(y * 0.04) * 2.0) * 18
            value = 118 + grain + (noise(rng, x * 0.05, y * 0.2, 1.1) - 0.5) * 14
            i = (y * width + x) * 3
            rgb[i] = clamp_byte(value + 16)
            rgb[i + 1] = clamp_byte(value)
            rgb[i + 2] = clamp_byte(value - 18)
    return rgb


def paper(width=512, height=512):
    rng = random.Random(7)
    rgb = bytearray(width * height * 3)
    for y in range(height):
        for x in range(width):
            value = 226 + (noise(rng, x * 0.04, y * 0.04, 0.8) - 0.5) * 16
            if rng.random() < 0.002:
                value -= 30
            i = (y * width + x) * 3
            rgb[i] = clamp_byte(value)
            rgb[i + 1] = clamp_byte(value - 4)
            rgb[i + 2] = clamp_byte(value - 14)
    return rgb


def sky(width=1024, height=512):
    rng = random.Random(41)
    rgb = bytearray(width * height * 3)
    for y in range(height):
        v = y / (height - 1)
        # Ink zenith, ivory horizon, no flat gray wash.
        if v < 0.55:
            t = v / 0.55
            base = 28 + t * 92
        else:
            t = (v - 0.55) / 0.45
            base = 120 + t * 78
        for x in range(width):
            cloud = math.sin(x * 0.01 + math.sin(y * 0.02) * 2.0) * 0.5
            cloud += math.sin(x * 0.023 - y * 0.015) * 0.35
            shade = base
            if 0.22 < v < 0.68:
                shade += cloud * 16
            if v > 0.82:
                shade -= 10
            i = (y * width + x) * 3
            rgb[i] = clamp_byte(shade + 6)
            rgb[i + 1] = clamp_byte(shade + 2)
            rgb[i + 2] = clamp_byte(shade - 4)
    return rgb


def ink(width=256, height=256):
    rng = random.Random(3)
    rgb = bytearray(width * height * 3)
    for y in range(height):
        for x in range(width):
            value = 18 + rng.random() * 16
            i = (y * width + x) * 3
            rgb[i] = clamp_byte(value)
            rgb[i + 1] = clamp_byte(value)
            rgb[i + 2] = clamp_byte(value + 2)
    return rgb


def main():
    os.makedirs(ROOT, exist_ok=True)
    write_png(os.path.join(ROOT, "clapboard.png"), 512, 512, clapboard())
    write_png(os.path.join(ROOT, "shingles.png"), 512, 512, shingles())
    write_png(os.path.join(ROOT, "asphalt.png"), 512, 512, asphalt())
    write_png(os.path.join(ROOT, "sidewalk.png"), 512, 512, sidewalk())
    write_png(os.path.join(ROOT, "pinstripe.png"), 256, 256, pinstripe())
    write_png(os.path.join(ROOT, "wood.png"), 256, 256, wood())
    write_png(os.path.join(ROOT, "paper.png"), 512, 512, paper())
    write_png(os.path.join(ROOT, "sky.png"), 1024, 512, sky())
    write_png(os.path.join(ROOT, "ink.png"), 256, 256, ink())


if __name__ == "__main__":
    main()
