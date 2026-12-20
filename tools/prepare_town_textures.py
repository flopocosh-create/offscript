#!/usr/bin/env python3
"""Tint inspected HoaKit colour maps into the Pleasantville palette.

HoaKit Standard is CC0. This script writes game textures only. It does not
redistribute the pack.
"""

import os
import struct
import zlib

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
SRC = "/tmp/offscript-packs/hoakit/HoaKit_Seamless_Textures"


def read_png(path):
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    pos = 8
    width = height = None
    bit_depth = color_type = None
    raw = b""
    while pos < len(data):
        length = struct.unpack(">I", data[pos : pos + 4])[0]
        tag = data[pos + 4 : pos + 8]
        chunk = data[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if tag == b"IHDR":
            width, height, bit_depth, color_type = struct.unpack(">IIBB", chunk[:10])
        elif tag == b"IDAT":
            raw += chunk
        elif tag == b"IEND":
            break
    if bit_depth != 8 or color_type not in (2, 6):
        raise RuntimeError("%s unsupported png %s %s" % (path, bit_depth, color_type))
    decoded = zlib.decompress(raw)
    bpp = 3 if color_type == 2 else 4
    stride = width * bpp
    rows = []
    prev = bytearray(stride)
    offset = 0
    for _y in range(height):
        filt = decoded[offset]
        row = bytearray(decoded[offset + 1 : offset + 1 + stride])
        offset += 1 + stride
        if filt == 1:
            for i in range(stride):
                left = row[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + left) & 255
        elif filt == 2:
            for i in range(stride):
                row[i] = (row[i] + prev[i]) & 255
        elif filt == 3:
            for i in range(stride):
                left = row[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + ((left + prev[i]) // 2)) & 255
        elif filt == 4:
            for i in range(stride):
                a = row[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                row[i] = (row[i] + pr) & 255
        elif filt != 0:
            raise RuntimeError("bad filter")
        rows.append(row)
        prev = row
    rgb = bytearray(width * height * 3)
    for y, row in enumerate(rows):
        for x in range(width):
            src = x * bpp
            dst = (y * width + x) * 3
            rgb[dst : dst + 3] = row[src : src + 3]
    return width, height, rgb


def read_png_rgba(path):
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    pos = 8
    width = height = None
    bit_depth = color_type = None
    raw = b""
    while pos < len(data):
        length = struct.unpack(">I", data[pos : pos + 4])[0]
        tag = data[pos + 4 : pos + 8]
        chunk = data[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if tag == b"IHDR":
            width, height, bit_depth, color_type = struct.unpack(">IIBB", chunk[:10])
        elif tag == b"IDAT":
            raw += chunk
        elif tag == b"IEND":
            break
    if bit_depth != 8 or color_type not in (2, 6):
        raise RuntimeError("%s unsupported png %s %s" % (path, bit_depth, color_type))
    decoded = zlib.decompress(raw)
    bpp = 3 if color_type == 2 else 4
    stride = width * bpp
    rows = []
    prev = bytearray(stride)
    offset = 0
    for _y in range(height):
        filt = decoded[offset]
        row = bytearray(decoded[offset + 1 : offset + 1 + stride])
        offset += 1 + stride
        if filt == 1:
            for i in range(stride):
                left = row[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + left) & 255
        elif filt == 2:
            for i in range(stride):
                row[i] = (row[i] + prev[i]) & 255
        elif filt == 3:
            for i in range(stride):
                left = row[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + ((left + prev[i]) // 2)) & 255
        elif filt == 4:
            for i in range(stride):
                a = row[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                row[i] = (row[i] + pr) & 255
        elif filt != 0:
            raise RuntimeError("bad filter")
        rows.append(row)
        prev = row
    rgba = bytearray(width * height * 4)
    for y, row in enumerate(rows):
        for x in range(width):
            src = x * bpp
            dst = (y * width + x) * 4
            rgba[dst : dst + 3] = row[src : src + 3]
            rgba[dst + 3] = row[src + 3] if bpp == 4 else 255
    return width, height, rgba


def write_png_rgba(path, width, height, rgba):
    def chunk(tag, payload):
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", zlib.crc32(tag + payload) & 0xFFFFFFFF)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(rgba[y * stride : (y + 1) * stride])
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    with open(path, "wb") as handle:
        handle.write(b"\x89PNG\r\n\x1a\n")
        handle.write(chunk(b"IHDR", ihdr))
        handle.write(chunk(b"IDAT", zlib.compress(bytes(raw), 6)))
        handle.write(chunk(b"IEND", b""))
    print("WROTE", path)


def write_png(path, width, height, rgb):
    def chunk(tag, payload):
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", zlib.crc32(tag + payload) & 0xFFFFFFFF)

    raw = bytearray()
    stride = width * 3
    for y in range(height):
        raw.append(0)
        raw.extend(rgb[y * stride : (y + 1) * stride])
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    with open(path, "wb") as handle:
        handle.write(b"\x89PNG\r\n\x1a\n")
        handle.write(chunk(b"IHDR", ihdr))
        handle.write(chunk(b"IDAT", zlib.compress(bytes(raw), 6)))
        handle.write(chunk(b"IEND", b""))
    print("WROTE", path)


def tint(rgb, target, amount=0.72):
    out = bytearray(len(rgb))
    tr, tg, tb = target
    for i in range(0, len(rgb), 3):
        r, g, b = rgb[i], rgb[i + 1], rgb[i + 2]
        luma = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
        # Keep the painted value pattern, pull hue toward the town swatch.
        nr = int(r * (1.0 - amount) + tr * luma * 255.0 * amount + tr * 40 * amount)
        ng = int(g * (1.0 - amount) + tg * luma * 255.0 * amount + tg * 40 * amount)
        nb = int(b * (1.0 - amount) + tb * luma * 255.0 * amount + tb * 40 * amount)
        out[i] = max(0, min(255, nr))
        out[i + 1] = max(0, min(255, ng))
        out[i + 2] = max(0, min(255, nb))
    return out


def asphalt(path):
    """Quiet charcoal road. The cracked concrete map read as stretched scanlines in play."""
    width = height = 512
    rgb = bytearray(width * height * 3)
    for y in range(height):
        for x in range(width):
            grain = ((x * 17 + y * 29) % 13) / 13.0
            speck = ((x * 7 + y * 3) % 19) / 19.0
            shade = 0.9 + grain * 0.08 + speck * 0.04
            i = (y * width + x) * 3
            rgb[i] = max(0, min(255, int(58 * shade)))
            rgb[i + 1] = max(0, min(255, int(56 * shade)))
            rgb[i + 2] = max(0, min(255, int(54 * shade)))
    write_png(path, width, height, rgb)


def clapboard(path, color, boards=18):
    width = height = 512
    rgb = bytearray(width * height * 3)
    board_h = height // boards
    for y in range(height):
        board = y // board_h
        seam = (y % board_h) < 2 or (y % board_h) > board_h - 3
        shade = 0.9 + 0.08 * ((board * 17) % 5) / 5.0
        for x in range(width):
            grain = 0.96 + 0.04 * (((x * 13 + y * 7) % 11) / 11.0)
            i = (y * width + x) * 3
            for c in range(3):
                value = color[c] * shade * grain
                if seam:
                    value *= 0.62
                rgb[i + c] = max(0, min(255, int(value)))
    write_png(path, width, height, rgb)


def convert(src_rel, dest_name, target, amount):
    path = os.path.join(SRC, src_rel)
    width, height, rgb = read_png(path)
    write_png(os.path.join(ROOT, dest_name), width, height, tint(rgb, target, amount))


def main():
    os.makedirs(ROOT, exist_ok=True)
    # Palette from the Pleasantville sheet: cream, dusty rose, muted blue, mustard, olive, charcoal.
    clapboard(os.path.join(ROOT, "clapboard_cream.png"), (232, 214, 186))
    clapboard(os.path.join(ROOT, "clapboard_rose.png"), (196, 142, 138))
    clapboard(os.path.join(ROOT, "clapboard_blue.png"), (132, 156, 172))
    clapboard(os.path.join(ROOT, "clapboard_mustard.png"), (196, 164, 96))
    convert("bricks/1024/bricks_red_running_01_1024.png", "brick.png", (0.62, 0.38, 0.32), 0.35)
    convert("bricks/1024/bricks_english_bond_brown_01_1024.png", "brick_factory.png", (0.48, 0.32, 0.28), 0.4)
    convert("roof/1024/roof_slate_shingles_01_1024.png", "roof_slate.png", (0.46, 0.44, 0.52), 0.22)
    convert("roof/1024/roof_wood_shakes_01_1024.png", "roof_shake.png", (0.42, 0.28, 0.22), 0.4)
    convert("wood_planks/1024/planks_oak_01_1024.png", "wood.png", (0.55, 0.38, 0.24), 0.35)
    convert("grass/1024/grass_moss_01_1024.png", "grass.png", (0.4, 0.44, 0.26), 0.62)
    convert("concrete/1024/concrete_smooth_01_1024.png", "sidewalk.png", (0.7, 0.64, 0.54), 0.55)
    asphalt(os.path.join(ROOT, "asphalt.png"))
    convert("concrete/1024/concrete_smooth_01_1024.png", "plaster.png", (0.78, 0.72, 0.62), 0.5)
    convert("metal/1024/metal_plates_riveted_01_1024.png", "metal.png", (0.38, 0.36, 0.34), 0.4)
    convert("dirt/1024/dirt_brown_01_1024.png", "dirt.png", (0.46, 0.36, 0.24), 0.3)
    convert("stone/1024/stone_cobble_grey_01_1024.png", "stone.png", (0.6, 0.54, 0.46), 0.42)
    brighten(os.path.join(ROOT, "roof_slate.png"), 1.55)
    retint_autumn_leaves()


def brighten(path, amount):
    width, height, rgb = read_png(path)
    out = bytearray(len(rgb))
    for i, value in enumerate(rgb):
        out[i] = max(0, min(255, int(value * amount)))
    write_png(path, width, height, out)


def retint_autumn_leaves():
    """Quaternius twisted-tree colour maps are saturated red. Pull them toward the town olive."""
    models = os.path.join(os.path.dirname(__file__), "..", "assets", "models")
    names = [
        "bush_Leaves_TwistedTree_C.png",
        "tree_bare_Leaves_TwistedTree_C.png",
    ]
    for name in names:
        path = os.path.abspath(os.path.join(models, name))
        if not os.path.exists(path):
            print("MISSING", path)
            continue
        width, height, rgba = read_png_rgba(path)
        for i in range(0, len(rgba), 4):
            r, g, b, a = rgba[i], rgba[i + 1], rgba[i + 2], rgba[i + 3]
            if a < 8:
                continue
            luma = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
            rgba[i] = max(0, min(255, int(92 + luma * 62)))
            rgba[i + 1] = max(0, min(255, int(118 + luma * 58)))
            rgba[i + 2] = max(0, min(255, int(48 + luma * 28)))
        write_png_rgba(path, width, height, rgba)


if __name__ == "__main__":
    main()
