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
    write_png(os.path.join(ROOT, "ink_splash.png"), ink_blob(512, 3, 10, 1.15))
    write_png(os.path.join(ROOT, "ink_hit.png"), ink_blob(256, 8, 14, 1.0))
    write_png(os.path.join(ROOT, "ink_drop.png"), ink_drop())
    write_png(os.path.join(ROOT, "impact.png"), impact())
    write_png(os.path.join(ROOT, "elim.png"), ink_blob(512, 21, 18, 1.25))


if __name__ == "__main__":
    main()
