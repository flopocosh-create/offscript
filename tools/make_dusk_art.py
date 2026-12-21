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
            # Street cameras see the panorama equator, so the violet dusk has to sit there.
            # Peach stays on the horizon line under it.
            if v < 0.34:
                t = v / 0.34
                r, g, b = mix(48, 78, t), mix(42, 62, t), mix(92, 118, t)
            elif v < 0.50:
                t = (v - 0.34) / 0.16
                r, g, b = mix(78, 118, t), mix(62, 78, t), mix(118, 132, t)
            elif v < 0.60:
                t = (v - 0.50) / 0.10
                r, g, b = mix(118, 196, t), mix(78, 128, t), mix(132, 118, t)
            else:
                t = min(1.0, (v - 0.60) / 0.22)
                r, g, b = mix(196, 92, t), mix(128, 64, t), mix(118, 78, t)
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
            r = mix(r, 214, crown)
            g = mix(g, 168, crown)
            b = mix(b, 176, crown)
            r = mix(r, 168, under * 0.4)
            g = mix(g, 112, under * 0.4)
            b = mix(b, 128, under * 0.35)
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


def mascot_face(size=512):
    """Painted sheet face: cream oval, pie eyes, small nose, wide grin."""
    rgba = bytearray(size * size * 4)
    cx = cy = (size - 1) * 0.5
    for y in range(size):
        for x in range(size):
            dx = (x - cx) / (size * 0.46)
            dy = (y - cy) / (size * 0.44)
            dist = math.sqrt(dx * dx + dy * dy)
            i = (y * size + x) * 4
            if dist > 1.02:
                continue
            edge = max(0.0, min(1.0, (1.02 - dist) / 0.035))
            shade = 0.94 + 0.06 * (1.0 - dist)
            r, g, b = 232 * shade, 214 * shade, 186 * shade
            # Soft cheek warmth.
            cheek = math.exp(-((dx + 0.42) ** 2) / 0.03) + math.exp(-((dx - 0.42) ** 2) / 0.03)
            cheek *= math.exp(-((dy - 0.08) ** 2) / 0.025)
            r = mix(r, 214, cheek * 0.35)
            g = mix(g, 168, cheek * 0.28)

            def eye_white(ex):
                return (dx - ex) ** 2 / 0.055 + (dy + 0.16) ** 2 / 0.07

            def pie(ex):
                ang = math.atan2(-(dy + 0.16), dx - ex)
                rad = math.sqrt((dx - ex) ** 2 / 0.055 + (dy + 0.16) ** 2 / 0.07)
                return rad < 1.0 and 0.15 < ang < 1.45

            ink = False
            cream_eye = eye_white(-0.28) < 1.0 or eye_white(0.28) < 1.0
            if cream_eye:
                r, g, b = 246, 238, 220
            pupil = (dx + 0.28) ** 2 / 0.012 + (dy + 0.14) ** 2 / 0.016 < 1.0
            pupil = pupil or (dx - 0.28) ** 2 / 0.012 + (dy + 0.14) ** 2 / 0.016 < 1.0
            if pie(-0.28) or pie(0.28) or pupil:
                ink = True
            if dx * dx / 0.012 + (dy - 0.02) ** 2 / 0.01 < 1.0:
                ink = True
            grin = abs(dy - (0.30 - dx * dx * 0.62))
            if grin < 0.07 and abs(dx) < 0.50 and dy > 0.06:
                ink = True
            # Teeth sit inside the grin.
            tooth = abs(dy - 0.24) < 0.045 and abs(dx) < 0.26 and grin < 0.11
            if tooth:
                r, g, b = 244, 232, 210
                ink = False
            if ink:
                r, g, b = 26, 16, 14
            rgba[i] = clamp_byte(r)
            rgba[i + 1] = clamp_byte(g)
            rgba[i + 2] = clamp_byte(b)
            rgba[i + 3] = clamp_byte(edge * 255)
    return rgba


def clapboard(color, boards=16, size=512):
    """Painted siding: warm boards, ink seams, slight board-to-board drift."""
    rgb = bytearray(size * size * 4)
    board_h = size / boards
    for y in range(size):
        board = int(y / board_h)
        local = y - board * board_h
        seam = local < 2.2 or local > board_h - 2.4
        drift = 0.92 + 0.08 * ((board * 17) % 5) / 5.0
        for x in range(size):
            grain = 0.97 + 0.03 * fbm(x * 0.04, y * 0.08, 4.0, 3)
            shade = drift * grain
            if seam:
                shade *= 0.42
            # Soft board crown so siding catches light instead of reading as flat stripes.
            crown = 1.0 - abs((local / board_h) - 0.45) * 0.18
            shade *= crown
            i = (y * size + x) * 4
            rgb[i] = clamp_byte(color[0] * shade)
            rgb[i + 1] = clamp_byte(color[1] * shade)
            rgb[i + 2] = clamp_byte(color[2] * shade)
            rgb[i + 3] = 255
    return rgb


def painted_street(size=1024):
    """Irregular dusk cobbles: dusty stone, ink joints, no brick courses."""
    rgba = bytearray(size * size * 4)
    cells = 14
    for y in range(size):
        for x in range(size):
            gx = x / size * cells
            gy = y / size * cells
            warp_x = (fbm(x * 0.018, y * 0.018, 2.4, 4) - 0.5) * 0.55
            warp_y = (fbm(x * 0.018, y * 0.018, 6.1, 4) - 0.5) * 0.55
            cx = math.floor(gx + warp_x)
            cy = math.floor(gy + warp_y)
            fx = gx + warp_x - cx
            fy = gy + warp_y - cy
            # Distance to the nearest jittered cell edge.
            edge = min(fx, 1.0 - fx, fy, 1.0 - fy)
            edge += (fbm(x * 0.08, y * 0.08, 9.0, 2) - 0.5) * 0.04
            tone = hash2(cx, cy, 3.0)
            grain = fbm(x * 0.06, y * 0.06, 8.0, 3)
            r = 118 + tone * 36 + grain * 14
            g = 96 + tone * 28 + grain * 10
            b = 88 + tone * 22 + grain * 8
            if edge < 0.035:
                r, g, b = 28, 22, 24
            elif edge < 0.07:
                r *= 0.62
                g *= 0.6
                b *= 0.62
            i = (y * size + x) * 4
            rgba[i] = clamp_byte(r)
            rgba[i + 1] = clamp_byte(g)
            rgba[i + 2] = clamp_byte(b)
            rgba[i + 3] = 255
    return rgba


def fountain_stone(size=512):
    """Weathered ivory-grey stone for the fountain and curbs."""
    rgba = bytearray(size * size * 4)
    for y in range(size):
        for x in range(size):
            grain = fbm(x * 0.04, y * 0.04, 5.0, 4)
            pit = fbm(x * 0.12, y * 0.12, 11.0, 3)
            shade = 0.82 + grain * 0.16 - max(0.0, pit - 0.62) * 0.25
            i = (y * size + x) * 4
            rgba[i] = clamp_byte(176 * shade)
            rgba[i + 1] = clamp_byte(162 * shade)
            rgba[i + 2] = clamp_byte(146 * shade)
            rgba[i + 3] = 255
    return rgba


def night_sky(width=2048, height=1024):
    """Night panorama: ink zenith, fogged horizon, sparse stars."""
    rgba = bytearray(width * height * 4)
    for y in range(height):
        v = y / (height - 1)
        for x in range(width):
            u = x / width
            if v < 0.42:
                t = v / 0.42
                r, g, b = mix(8, 16, t), mix(10, 16, t), mix(22, 32, t)
            elif v < 0.58:
                t = (v - 0.42) / 0.16
                r, g, b = mix(16, 38, t), mix(16, 28, t), mix(32, 40, t)
            else:
                t = min(1.0, (v - 0.58) / 0.3)
                r, g, b = mix(38, 18, t), mix(28, 14, t), mix(40, 20, t)
            # Fog bank along the street horizon.
            fog = math.exp(-((v - 0.56) ** 2) / 0.012)
            r = mix(r, 52, fog * 0.45)
            g = mix(g, 42, fog * 0.4)
            b = mix(b, 48, fog * 0.35)
            star = hash2(math.floor(u * 420.0), math.floor(v * 220.0), 4.0)
            if v < 0.46 and star > 0.992:
                spark = (star - 0.992) / 0.008
                r += 180 * spark
                g += 170 * spark
                b += 150 * spark
            i = (y * width + x) * 4
            rgba[i] = clamp_byte(r)
            rgba[i + 1] = clamp_byte(g)
            rgba[i + 2] = clamp_byte(b)
            rgba[i + 3] = 255
    return rgba


def wet_cobble(size=1024):
    """Irregular wet setts. Each stone is a rounded lump, not a brick course."""
    rgba = bytearray(size * size * 4)
    cells = 22
    cell = size / cells
    centers = []
    for row in range(cells):
        line = []
        for col in range(cells):
            jx = (hash2(col, row, 1.7) - 0.5) * 0.62
            jy = (hash2(col, row, 4.2) - 0.5) * 0.62
            line.append(((col + 0.5 + jx) * cell, (row + 0.5 + jy) * cell))
        centers.append(line)
    for y in range(size):
        row = int(y / cell) % cells
        for x in range(size):
            col = int(x / cell) % cells
            best = 1e9
            second = 1e9
            owner = (0, 0)
            for oy in (-1, 0, 1):
                for ox in (-1, 0, 1):
                    cx, cy = centers[(row + oy) % cells][(col + ox) % cells]
                    dx = x - cx
                    dy = y - cy
                    if dx > size * 0.5:
                        dx -= size
                    elif dx < -size * 0.5:
                        dx += size
                    if dy > size * 0.5:
                        dy -= size
                    elif dy < -size * 0.5:
                        dy += size
                    dist = dx * dx + dy * dy
                    if dist < best:
                        second = best
                        best = dist
                        owner = ((col + ox) % cells, (row + oy) % cells)
                    elif dist < second:
                        second = dist
            gap = math.sqrt(second) - math.sqrt(best)
            tone = hash2(owner[0], owner[1], 3.0)
            grain = fbm(x * 0.07, y * 0.07, 8.0, 3)
            wet = 0.45 + 0.55 * fbm(x * 0.01, y * 0.01, 1.4, 3)
            # Crown of each sett catches a pale wet highlight.
            crown = max(0.0, 1.0 - math.sqrt(best) / (cell * 0.55))
            r = (78 + tone * 36 + grain * 14) * (0.78 + 0.22 * wet) + crown * 28
            g = (70 + tone * 30 + grain * 12) * (0.78 + 0.22 * wet) + crown * 24
            b = (68 + tone * 26 + grain * 10) * (0.82 + 0.18 * wet) + crown * 26
            if gap < 1.6:
                r, g, b = 22, 18, 20
            elif gap < 3.2:
                r *= 0.55
                g *= 0.52
                b *= 0.56
            i = (y * size + x) * 4
            rgba[i] = clamp_byte(r)
            rgba[i + 1] = clamp_byte(g)
            rgba[i + 2] = clamp_byte(b)
            rgba[i + 3] = 255
    return rgba


def night_wall(size=512):
    """Dark painted stone, uneven and wet, without a brick course."""
    rgba = bytearray(size * size * 4)
    for y in range(size):
        for x in range(size):
            grain = fbm(x * 0.035, y * 0.035, 3.0, 4)
            blot = fbm(x * 0.012, y * 0.018, 7.4, 3)
            shade = 0.78 + grain * 0.22
            r = (78 + blot * 22) * shade
            g = (68 + blot * 16) * shade
            b = (70 + blot * 18) * shade
            i = (y * size + x) * 4
            rgba[i] = clamp_byte(r)
            rgba[i + 1] = clamp_byte(g)
            rgba[i + 2] = clamp_byte(b)
            rgba[i + 3] = 255
    return rgba


def main():
    os.makedirs(ROOT, exist_ok=True)
    write_png(os.path.join(ROOT, "dusk_sky.png"), 2048, 1024, dusk_sky())
    write_png(os.path.join(ROOT, "moon_face.png"), 512, 512, moon_face())
    write_png(os.path.join(ROOT, "leaf_card.png"), 256, 256, leaf_card())
    write_png(os.path.join(ROOT, "mascot_face.png"), 512, 512, mascot_face())
    write_png(os.path.join(ROOT, "clapboard_cream.png"), 512, 512, clapboard((232, 214, 184)))
    write_png(os.path.join(ROOT, "clapboard_rose.png"), 512, 512, clapboard((214, 164, 142)))
    write_png(os.path.join(ROOT, "clapboard_blue.png"), 512, 512, clapboard((138, 162, 176)))
    write_png(os.path.join(ROOT, "painted_street.png"), 1024, 1024, painted_street())
    write_png(os.path.join(ROOT, "fountain_stone.png"), 512, 512, fountain_stone())
    write_png(os.path.join(ROOT, "night_sky.png"), 2048, 1024, night_sky())
    write_png(os.path.join(ROOT, "wet_cobble.png"), 1024, 1024, wet_cobble())
    write_png(os.path.join(ROOT, "night_wall.png"), 512, 512, night_wall())


if __name__ == "__main__":
    main()
