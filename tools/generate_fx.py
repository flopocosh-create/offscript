#!/usr/bin/env python3
"""Original OFFSCRIPT combat FX textures. No third-party images."""

from __future__ import annotations

import math
import os
import struct
import zlib

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "fx")


def write_png(path: str, rgba: np.ndarray) -> None:
    height, width, _ = rgba.shape
    raw = bytearray()
    pixels = np.clip(rgba, 0, 255).astype(np.uint8)
    for y in range(height):
        raw.append(0)
        raw.extend(pixels[y].tobytes())

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    with open(path, "wb") as handle:
        handle.write(b"\x89PNG\r\n\x1a\n")
        handle.write(chunk(b"IHDR", ihdr))
        handle.write(chunk(b"IDAT", zlib.compress(bytes(raw), 6)))
        handle.write(chunk(b"IEND", b""))
    print(path, width, height)


def grid(size: int) -> tuple[np.ndarray, np.ndarray]:
    ys, xs = np.mgrid[0:size, 0:size]
    x = (xs + 0.5) / size * 2.0 - 1.0
    y = (ys + 0.5) / size * 2.0 - 1.0
    return x, y


def muzzle(size: int = 256) -> np.ndarray:
    x, y = grid(size)
    r = np.sqrt(x * x + y * y)
    ang = np.arctan2(y, x)
    star = 0.18 + 0.82 * np.abs(np.cos(ang * 4.0)) ** 1.6
    core = np.clip(1.0 - r / 0.22, 0.0, 1.0) ** 1.4
    bloom = np.clip(1.0 - r / (0.28 + star * 0.62), 0.0, 1.0) ** 1.15
    spikes = np.clip(1.0 - r / (0.18 + star * 0.78), 0.0, 1.0) ** 0.85
    alpha = np.clip(core * 1.1 + bloom * 0.75 + spikes * 0.55, 0.0, 1.0)
    heat = np.clip(1.0 - r * 1.15, 0.0, 1.0)
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    rgba[..., 0] = 255.0 * np.clip(0.95 + heat * 0.05, 0, 1)
    rgba[..., 1] = 255.0 * np.clip(0.78 + heat * 0.2, 0, 1)
    rgba[..., 2] = 255.0 * np.clip(0.42 + heat * 0.5, 0, 1)
    rgba[..., 3] = alpha * 255.0
    return rgba


def ink_blob(size: int, seed: int, droplets: int, stretch: float = 1.0) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x, y = grid(size)
    field = np.zeros((size, size), dtype=np.float64)
    blobs = 7 + droplets
    for i in range(blobs):
        cx = rng.uniform(-0.35, 0.35) * (0.4 if i == 0 else 1.0)
        cy = rng.uniform(-0.35, 0.35) * (0.4 if i == 0 else 1.0)
        rad = rng.uniform(0.34, 0.58) if i == 0 else rng.uniform(0.07, 0.22)
        dx = (x - cx) / stretch
        dy = y - cy
        d = np.sqrt(dx * dx + dy * dy)
        field += np.clip(1.0 - d / rad, 0.0, 1.0) ** 1.15 * (1.15 if i == 0 else 0.8)
    # Satellite specks.
    for _ in range(droplets * 3):
        cx = rng.uniform(-0.92, 0.92)
        cy = rng.uniform(-0.92, 0.92)
        rad = rng.uniform(0.015, 0.05)
        d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
        field += np.clip(1.0 - d / rad, 0.0, 1.0) ** 1.1 * 0.85
    edge = np.clip(field, 0.0, 1.0)
    noise = rng.random((size, size))
    alpha = np.clip((edge - 0.08) / 0.42, 0.0, 1.0)
    alpha *= 0.88 + noise * 0.12
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    shade = 8.0 + edge * 22.0
    rgba[..., 0] = shade
    rgba[..., 1] = shade
    rgba[..., 2] = shade + 4.0
    rgba[..., 3] = alpha * 255.0
    return rgba


def _dilate(mask: np.ndarray, radius: int) -> np.ndarray:
    out = mask.copy()
    for dy in range(-radius, radius + 1):
        for dx in range(-radius, radius + 1):
            if dx * dx + dy * dy > radius * radius:
                continue
            out = np.maximum(out, np.roll(np.roll(mask, dy, axis=0), dx, axis=1))
    return out


def ink_splat(size: int = 256) -> np.ndarray:
    rng = np.random.default_rng(31)
    x, y = grid(size)
    field = np.zeros((size, size), dtype=np.float64)
    # Cartoon blot with fingers, plus satellite drops. Thick cream edge reads on a black suit.
    lobes = [
        (0.0, 0.02, 0.46),
        (-0.22, 0.12, 0.26),
        (0.24, -0.06, 0.24),
        (0.06, -0.24, 0.2),
        (-0.14, -0.2, 0.18),
        (0.16, 0.2, 0.17),
    ]
    for cx, cy, rad in lobes:
        d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
        field += np.clip(1.0 - d / rad, 0.0, 1.0) ** 1.05
    for i in range(8):
        ang = (i / 8.0) * math.tau + 0.3
        length = 0.34 + (i % 3) * 0.05
        cx, cy = math.cos(ang) * length, math.sin(ang) * length
        rad = 0.07 + (i % 2) * 0.02
        d = np.sqrt((x - cx) ** 2 + ((y - cy) * 1.35) ** 2)
        field += np.clip(1.0 - d / rad, 0.0, 1.0) ** 1.05 * 0.95
    for _ in range(16):
        ang = rng.uniform(0.0, math.tau)
        dist = rng.uniform(0.58, 0.88)
        cx, cy = math.cos(ang) * dist, math.sin(ang) * dist
        rad = rng.uniform(0.028, 0.06)
        d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
        field += np.clip(1.0 - d / rad, 0.0, 1.0) ** 1.05
    mask = (field > 0.28).astype(np.float64)
    outline = np.clip(_dilate(mask, 14) - mask, 0.0, 1.0)
    # Keep the outline inside the frame.
    outline[0:2, :] = 0
    outline[-2:, :] = 0
    outline[:, 0:2] = 0
    outline[:, -2:] = 0
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    rgba[..., 0] = mask * 12.0 + outline * 232.0
    rgba[..., 1] = mask * 11.0 + outline * 214.0
    rgba[..., 2] = mask * 14.0 + outline * 168.0
    rgba[..., 3] = np.clip(mask + outline, 0.0, 1.0) * 255.0
    return rgba


def ink_rim(size: int = 256) -> np.ndarray:
    blob = ink_blob(size, 12, 12, 1.05)
    alpha = blob[..., 3] / 255.0
    # Pale rim so the blot reads on a dark suit without becoming a covering square.
    rim = np.clip(alpha * 1.4, 0.0, 1.0) - np.clip((alpha - 0.35) / 0.5, 0.0, 1.0)
    rim = np.clip(rim, 0.0, 1.0)
    rgba = blob.copy()
    rgba[..., 0] = np.clip(blob[..., 0] + rim * 170.0, 0, 255)
    rgba[..., 1] = np.clip(blob[..., 1] + rim * 150.0, 0, 255)
    rgba[..., 2] = np.clip(blob[..., 2] + rim * 110.0, 0, 255)
    rgba[..., 3] = np.clip(np.maximum(blob[..., 3], rim * 210.0), 0, 255)
    return rgba


def ink_drop(size: int = 128) -> np.ndarray:
    x, y = grid(size)
    r = np.sqrt(x * x * 1.15 + (y + 0.08) ** 2)
    body = np.clip(1.0 - r / 0.55, 0.0, 1.0) ** 1.2
    tip = np.clip(1.0 - np.sqrt(x * x * 2.4 + (y - 0.28) ** 2) / 0.28, 0.0, 1.0)
    alpha = np.clip(body + tip * 0.7, 0.0, 1.0)
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    rgba[..., 0] = 12
    rgba[..., 1] = 12
    rgba[..., 2] = 16
    rgba[..., 3] = alpha * 240.0
    return rgba


def impact(size: int = 256) -> np.ndarray:
    rng = np.random.default_rng(9)
    x, y = grid(size)
    r = np.sqrt(x * x + y * y)
    dust = np.clip(1.0 - r / 0.78, 0.0, 1.0) ** 1.6
    chips = np.zeros((size, size), dtype=np.float64)
    for _ in range(18):
        ang = rng.uniform(0, math.tau)
        dist = rng.uniform(0.1, 0.7)
        cx, cy = math.cos(ang) * dist, math.sin(ang) * dist
        rad = rng.uniform(0.03, 0.08)
        chips += np.clip(1.0 - np.sqrt((x - cx) ** 2 + (y - cy) ** 2) / rad, 0.0, 1.0)
    alpha = np.clip(dust * 0.7 + chips * 0.55, 0.0, 1.0)
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    rgba[..., 0] = 92 + dust * 40
    rgba[..., 1] = 86 + dust * 36
    rgba[..., 2] = 74 + dust * 28
    rgba[..., 3] = alpha * 220.0
    return rgba


def hit_spark(size: int = 128) -> np.ndarray:
    x, y = grid(size)
    r = np.sqrt(x * x + y * y)
    ang = np.arctan2(y, x)
    star = 0.22 + 0.78 * np.abs(np.cos(ang * 3.0)) ** 1.8
    core = np.clip(1.0 - r / 0.18, 0.0, 1.0) ** 1.2
    rays = np.clip(1.0 - r / (0.12 + star * 0.55), 0.0, 1.0) ** 1.05
    alpha = np.clip(core * 1.15 + rays * 0.7, 0.0, 1.0)
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    rgba[..., 0] = 255.0
    rgba[..., 1] = 236.0
    rgba[..., 2] = 188.0
    rgba[..., 3] = alpha * 255.0
    return rgba


def smoke(size: int = 128) -> np.ndarray:
    rng = np.random.default_rng(17)
    x, y = grid(size)
    r = np.sqrt(x * x * 0.85 + y * y)
    body = np.clip(1.0 - r / 0.78, 0.0, 1.0) ** 1.35
    puff = body * (0.72 + rng.random((size, size)) * 0.28)
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    rgba[..., 0] = 78
    rgba[..., 1] = 74
    rgba[..., 2] = 68
    rgba[..., 3] = puff * 170.0
    return rgba


def casing(size: int = 64) -> np.ndarray:
    x, y = grid(size)
    body = (np.abs(x) < 0.3) & (np.abs(y) < 0.74)
    cap = (np.abs(x) < 0.38) & (y > 0.46) & (y < 0.8)
    rim = (np.abs(np.abs(x) - 0.3) < 0.06) & (np.abs(y) < 0.74)
    alpha = np.where(body | cap | rim, 1.0, 0.0)
    edge = np.clip(1.0 - np.abs(x) / 0.3, 0.0, 1.0)
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    rgba[..., 0] = 214 + edge * 28
    rgba[..., 1] = 168 + edge * 24
    rgba[..., 2] = 64
    rgba[..., 3] = alpha * 255.0
    rgba[rim, 0] = 92
    rgba[rim, 1] = 64
    rgba[rim, 2] = 28
    return rgba


def mag(size: int = 64) -> np.ndarray:
    x, y = grid(size)
    body = (np.abs(x) < 0.36) & (np.abs(y) < 0.72)
    lip = (np.abs(x) < 0.44) & (y > 0.5) & (y < 0.76)
    rim = body & ((np.abs(x) > 0.26) | (np.abs(y) > 0.6))
    alpha = np.where(body | lip, 1.0, 0.0)
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    rgba[..., 0] = 168
    rgba[..., 1] = 132
    rgba[..., 2] = 62
    rgba[..., 3] = alpha * 255.0
    rgba[rim, 0] = 48
    rgba[rim, 1] = 40
    rgba[rim, 2] = 28
    rgba[lip, 0] = 206
    rgba[lip, 1] = 168
    rgba[lip, 2] = 78
    return rgba


def hit_ring(size: int = 128) -> np.ndarray:
    x, y = grid(size)
    r = np.sqrt(x * x + y * y)
    ring = np.clip(1.0 - np.abs(r - 0.62) / 0.12, 0.0, 1.0) ** 1.2
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    rgba[..., 0] = 255
    rgba[..., 1] = 228
    rgba[..., 2] = 164
    rgba[..., 3] = ring * 220.0
    return rgba


def flash_core(size: int = 128) -> np.ndarray:
    x, y = grid(size)
    r = np.sqrt(x * x + y * y)
    alpha = np.clip(1.0 - r / 0.72, 0.0, 1.0) ** 1.8
    rgba = np.zeros((size, size, 4), dtype=np.float64)
    rgba[..., 0] = 255
    rgba[..., 1] = 236
    rgba[..., 2] = 180
    rgba[..., 3] = alpha * 255.0
    return rgba


def main() -> None:
    os.makedirs(ROOT, exist_ok=True)
    write_png(os.path.join(ROOT, "muzzle.png"), muzzle())
    write_png(os.path.join(ROOT, "muzzle_core.png"), flash_core())
    write_png(os.path.join(ROOT, "hit_spark.png"), hit_spark())
    write_png(os.path.join(ROOT, "hit_ring.png"), hit_ring())
    write_png(os.path.join(ROOT, "smoke.png"), smoke())
    write_png(os.path.join(ROOT, "casing.png"), casing())
    write_png(os.path.join(ROOT, "mag.png"), mag())
    write_png(os.path.join(ROOT, "ink_splash.png"), ink_blob(512, 3, 10, 1.15))
    write_png(os.path.join(ROOT, "ink_hit.png"), ink_blob(256, 8, 14, 1.0))
    write_png(os.path.join(ROOT, "ink_rim.png"), ink_rim())
    write_png(os.path.join(ROOT, "ink_splat.png"), ink_splat())
    write_png(os.path.join(ROOT, "ink_drop.png"), ink_drop())
    write_png(os.path.join(ROOT, "impact.png"), impact())
    write_png(os.path.join(ROOT, "elim.png"), ink_blob(512, 21, 18, 1.25))


if __name__ == "__main__":
    main()
