#!/usr/bin/env python3
"""Original Pleasantville surface textures. No third-party images."""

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


def noise(x, y, salt):
    n = math.sin(x * 12.9898 + y * 78.233 + salt) * 43758.5453
    return n - math.floor(n)


def brick(width=512, height=512):
    rgb = bytearray(width * height * 3)
    rng = random.Random(53)
    for y in range(height):
        row = y // 28
        local = y % 28
        offset = 32 if row % 2 else 0
        for x in range(width):
            cell = (x + offset) // 64
            edge_x = (x + offset) % 64
            mortar = local < 3 or edge_x < 3
            if mortar:
                value = (186, 176, 160)
            else:
                tone = 118 + (cell * 13 + row * 7) % 36
                tone += (noise(x * 0.08, y * 0.08, 2.1) - 0.5) * 18
                value = (clamp_byte(tone + 38), clamp_byte(tone + 8), clamp_byte(tone - 6))
            i = (y * width + x) * 3
            rgb[i : i + 3] = bytes(value if mortar else value)
            if not mortar:
                rgb[i] = clamp_byte(value[0] + rng.uniform(-4, 4))
                rgb[i + 1] = clamp_byte(value[1] + rng.uniform(-3, 3))
                rgb[i + 2] = clamp_byte(value[2] + rng.uniform(-3, 3))
    return rgb


def grass(width=512, height=512):
    rgb = bytearray(width * height * 3)
    rng = random.Random(61)
    for y in range(height):
        for x in range(width):
            n = noise(x * 0.11, y * 0.11, 4.4)
            blade = math.sin(x * 0.7 + y * 0.15) * 8
            g = 92 + n * 48 + blade
            r = 46 + n * 22
            b = 38 + n * 14
            if rng.random() < 0.01:
                r += 18
                g += 10
            i = (y * width + x) * 3
            rgb[i] = clamp_byte(r)
            rgb[i + 1] = clamp_byte(g)
            rgb[i + 2] = clamp_byte(b)
    return rgb


def plaster(width=512, height=512):
    rgb = bytearray(width * height * 3)
    for y in range(height):
        for x in range(width):
            n = noise(x * 0.05, y * 0.05, 1.3)
            speck = noise(x * 0.4, y * 0.4, 8.8)
            value = 214 + (n - 0.5) * 18 + (speck - 0.5) * 8
            i = (y * width + x) * 3
            rgb[i] = clamp_byte(value + 6)
            rgb[i + 1] = clamp_byte(value + 2)
            rgb[i + 2] = clamp_byte(value - 8)
    return rgb


def roof_tile(width=512, height=512):
    rgb = bytearray(width * height * 3)
    for y in range(height):
        row = y // 18
        local = y % 18
        offset = 14 if row % 2 else 0
        for x in range(width):
            cell = (x + offset) // 28
            edge = (x + offset) % 28
            if local < 2 or edge < 2:
                value = (62, 38, 32)
            else:
                tone = 108 + (cell % 5) * 8 + (row % 3) * 4
                tone += (noise(x * 0.2, y * 0.2, 5.5) - 0.5) * 12
                if local < 5:
                    tone += 16
                value = (clamp_byte(tone + 28), clamp_byte(tone - 8), clamp_byte(tone - 18))
            i = (y * width + x) * 3
            rgb[i : i + 3] = bytes(value)
    return rgb


def main():
    os.makedirs(ROOT, exist_ok=True)
    write_png(os.path.join(ROOT, "brick.png"), 512, 512, brick())
    write_png(os.path.join(ROOT, "grass.png"), 512, 512, grass())
    write_png(os.path.join(ROOT, "plaster.png"), 512, 512, plaster())
    write_png(os.path.join(ROOT, "roof_tile.png"), 512, 512, roof_tile())


if __name__ == "__main__":
    main()
