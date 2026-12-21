#!/usr/bin/env python3
"""Generate original OFFSCRIPT UI chrome. No third-party art packs."""

from __future__ import annotations

import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "ui")
PORTRAITS = os.path.join(OUT, "portraits")
ICONS = os.path.join(OUT, "abilities")
FONT_TITLE = os.path.join(ROOT, "assets", "fonts", "Rye-Regular.ttf")
FONT_BODY = os.path.join(ROOT, "assets", "fonts", "SpecialElite-Regular.ttf")

INK = (12, 11, 10, 255)
INK_SOFT = (28, 24, 20, 255)
PAPER = (232, 224, 204, 255)
PAPER_DIM = (204, 194, 170, 255)
CREAM = (244, 236, 216, 255)
BRASS = (196, 154, 74, 255)
RED = (156, 32, 24, 255)
RED_DEEP = (92, 16, 14, 255)
REEL = (62, 78, 92, 255)


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
	return ImageFont.truetype(path, size)


def noise(img: Image.Image, amount: int = 18, seed: int = 1) -> Image.Image:
	rng = random.Random(seed)
	px = img.load()
	w, h = img.size
	for y in range(h):
		for x in range(w):
			r, g, b, a = px[x, y]
			if a == 0:
				continue
			n = rng.randint(-amount, amount)
			px[x, y] = (
				max(0, min(255, r + n)),
				max(0, min(255, g + n)),
				max(0, min(255, b + n)),
				a,
			)
	return img


def save(img: Image.Image, path: str) -> None:
	os.makedirs(os.path.dirname(path), exist_ok=True)
	img.save(path, "PNG")
	print("wrote", path)


def rounded_panel(size, fill, border, radius=18, border_w=4, inner=None) -> Image.Image:
	img = Image.new("RGBA", size, (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((1, 1, size[0] - 2, size[1] - 2), radius=radius, fill=border)
	inset = border_w
	draw.rounded_rectangle(
		(inset, inset, size[0] - 1 - inset, size[1] - 1 - inset),
		radius=max(4, radius - 4),
		fill=fill,
	)
	if inner:
		draw.rounded_rectangle(
			(inset + 5, inset + 5, size[0] - 6 - inset, size[1] - 6 - inset),
			radius=max(2, radius - 8),
			outline=inner,
			width=1,
		)
	return noise(img, 10, seed=size[0] * 13 + size[1])


def button_plate(fill, border, accent, hover=False) -> Image.Image:
	w, h = 96, 48
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((1, 1, w - 2, h - 2), radius=6, fill=border)
	draw.rounded_rectangle((4, 4, w - 5, h - 5), radius=4, fill=fill)
	draw.rectangle((4, 4, 10, h - 5), fill=accent)
	if hover:
		draw.line((14, h - 8, w - 10, h - 8), fill=accent, width=2)
	return noise(img, 8, seed=21 if hover else 7)


def film_strip(width=1600, height=36) -> Image.Image:
	img = Image.new("RGBA", (width, height), (8, 8, 8, 230))
	draw = ImageDraw.Draw(img)
	hole_w, hole_h, gap = 14, 16, 22
	y = (height - hole_h) // 2
	x = 10
	while x < width - hole_w:
		draw.rounded_rectangle((x, y, x + hole_w, y + hole_h), radius=2, fill=PAPER)
		x += gap
	draw.line((0, 1, width, 1), fill=BRASS, width=1)
	draw.line((0, height - 2, width, height - 2), fill=BRASS, width=1)
	return img


def slider_track() -> Image.Image:
	img = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((0, 4, 63, 12), radius=3, fill=INK)
	draw.rounded_rectangle((2, 6, 61, 10), radius=2, fill=PAPER_DIM)
	return img


def slider_fill() -> Image.Image:
	img = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((0, 4, 63, 12), radius=3, fill=INK)
	draw.rounded_rectangle((2, 6, 61, 10), radius=2, fill=RED)
	return img


def slider_grab() -> Image.Image:
	img = Image.new("RGBA", (22, 28), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((3, 1, 19, 26), radius=3, fill=INK)
	draw.rounded_rectangle((5, 3, 17, 24), radius=2, fill=CREAM)
	draw.rectangle((9, 7, 12, 20), fill=RED)
	return img


def check_box(on: bool) -> Image.Image:
	img = Image.new("RGBA", (28, 28), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((1, 1, 26, 26), radius=3, fill=INK)
	draw.rounded_rectangle((4, 4, 23, 23), radius=2, fill=CREAM if not on else PAPER)
	if on:
		draw.line((7, 14, 12, 20), fill=RED, width=3)
		draw.line((12, 20, 21, 8), fill=RED, width=3)
	return img


def ability_slot() -> Image.Image:
	img = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.ellipse((2, 2, 93, 93), fill=INK)
	draw.ellipse((6, 6, 89, 89), fill=BRASS)
	draw.ellipse((14, 14, 81, 81), fill=(16, 12, 10, 235))
	draw.ellipse((18, 18, 77, 77), outline=(244, 220, 150, 160), width=1)
	return noise(img, 6, seed=44)


def health_pip() -> Image.Image:
	img = Image.new("RGBA", (22, 28), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((1, 1, 20, 26), radius=3, fill=INK)
	draw.rounded_rectangle((3, 3, 18, 24), radius=2, fill=CREAM)
	return img


def hud_plate() -> Image.Image:
	return rounded_panel((128, 72), (10, 9, 8, 210), BRASS, radius=10, border_w=3, inner=PAPER_DIM)


def crosshair() -> Image.Image:
	img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	cx, cy = 64, 64
	draw.ellipse((cx - 16, cy - 16, cx + 16, cy + 16), outline=INK, width=3)
	draw.ellipse((cx - 15, cy - 15, cx + 15, cy + 15), outline=BRASS, width=2)
	arms = [(-30, 0, -18, 0), (18, 0, 30, 0), (0, -30, 0, -18), (0, 18, 0, 30)]
	for x1, y1, x2, y2 in arms:
		draw.line((cx + x1, cy + y1, cx + x2, cy + y2), fill=INK, width=4)
		draw.line((cx + x1, cy + y1, cx + x2, cy + y2), fill=CREAM, width=2)
	draw.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=RED)
	return img


def key_chip() -> Image.Image:
	img = Image.new("RGBA", (36, 28), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((1, 1, 34, 26), radius=4, fill=INK)
	draw.rounded_rectangle((3, 3, 32, 22), radius=3, fill=PAPER)
	draw.line((4, 22, 31, 22), fill=PAPER_DIM, width=2)
	return img


def objective_banner() -> Image.Image:
	img = Image.new("RGBA", (520, 64), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.polygon([(18, 4), (502, 4), (516, 32), (502, 60), (18, 60), (4, 32)], fill=INK)
	draw.polygon([(22, 8), (498, 8), (510, 32), (498, 56), (22, 56), (10, 32)], fill=(16, 14, 12, 235))
	draw.line((40, 12, 480, 12), fill=BRASS, width=1)
	draw.line((40, 52, 480, 52), fill=BRASS, width=1)
	return img


def score_header() -> Image.Image:
	img = Image.new("RGBA", (960, 56), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rectangle((0, 0, 959, 55), fill=INK)
	draw.rectangle((0, 0, 8, 55), fill=RED)
	draw.rectangle((951, 0, 959, 55), fill=REEL)
	draw.line((16, 50, 944, 50), fill=BRASS, width=2)
	return img


def vignette() -> Image.Image:
	w, h = 640, 360
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	px = img.load()
	for y in range(h):
		for x in range(w):
			nx = abs(x / (w - 1) - 0.5) * 2.0
			ny = abs(y / (h - 1) - 0.5) * 2.0
			d = max(nx ** 1.6, ny ** 1.6)
			a = int(max(0.0, min(1.0, (d - 0.55) / 0.45)) * 150)
			px[x, y] = (8, 6, 5, a)
	return img.filter(ImageFilter.GaussianBlur(8))


def pie_eye(draw: ImageDraw.ImageDraw, cx, cy, r, look=0) -> None:
	draw.ellipse((cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2), fill=INK)
	draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=CREAM)
	px = cx + look
	draw.pieslice((px - r + 4, cy - r + 4, px + r - 4, cy + r - 4), 205, 335, fill=INK)
	draw.ellipse((px - 4, cy - 3, px + 4, cy + 5), fill=INK)
	draw.ellipse((px + 3, cy - 6, px + 7, cy - 2), fill=CREAM)


def scanlines(img: Image.Image, step: int = 3, alpha: int = 38) -> Image.Image:
	overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
	draw = ImageDraw.Draw(overlay)
	for y in range(0, img.size[1], step):
		draw.line((0, y, img.size[0], y), fill=(8, 6, 5, alpha))
	return Image.alpha_composite(img, overlay)


def crt_frame(size: int = 384) -> tuple[Image.Image, ImageDraw.ImageDraw]:
	img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((2, 2, size - 3, size - 3), radius=18, fill=(28, 18, 12, 255))
	draw.rounded_rectangle((8, 8, size - 9, size - 9), radius=14, fill=BRASS)
	draw.rounded_rectangle((16, 16, size - 17, size - 17), radius=10, fill=(42, 28, 16, 255))
	draw.rounded_rectangle((24, 24, size - 25, size - 70), radius=8, fill=(236, 226, 204, 255))
	# corner studs
	for x, y in ((18, 18), (size - 30, 18), (18, size - 30), (size - 30, size - 30)):
		draw.ellipse((x, y, x + 12, y + 12), fill=BRASS, outline=INK)
	return img, draw



def offscript_insignia(draw: ImageDraw.ImageDraw, cx: int, cy: int, scale: float = 1.0) -> None:
	"""Original studio mark: a film reel with a stitch, not a medical cross."""
	r = int(16 * scale)
	draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=BRASS, outline=INK, width=max(2, int(2 * scale)))
	draw.ellipse((cx - r + 5, cy - r + 5, cx + r - 5, cy + r - 5), outline=INK, width=max(1, int(scale)))
	hole = max(2, int(3 * scale))
	for dx, dy in ((-7, 0), (7, 0), (0, -7), (0, 7)):
		hx = cx + int(dx * scale)
		hy = cy + int(dy * scale)
		draw.ellipse((hx - hole, hy - hole, hx + hole, hy + hole), fill=INK)
	draw.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=CREAM, outline=INK)
	draw.arc((cx - int(10 * scale), cy + int(8 * scale), cx + int(12 * scale), cy + int(20 * scale)), 200, 340, fill=INK, width=max(2, int(2 * scale)))



# Hero portraits are cropped from studio sheets by tools/crop_portraits.py.
# This file does not draw faces.


ABILITIES = {
	"Sidestep": "sidestep",
	"Cooked Books": "cooked_books",
	"Getaway": "getaway",
	"Business Expense": "business_expense",
	"Shoulder": "shoulder",
	"Barricade": "barricade",
	"Brace": "brace",
	"Final Notice": "final_notice",
	"Vent": "vent",
	"Overpressure": "overpressure",
	"Stoke": "stoke",
	"Meltdown": "meltdown",
	"Smear": "smear",
	"Blot": "blot",
	"Slip": "slip",
	"Blackout": "blackout",
	"Fade": "fade",
	"Mark": "mark",
	"Vanish": "vanish",
	"Dead Air": "dead_air",
	"Hex Hop": "hex_hop",
	"Jinxed": "jinxed",
	"Swap Step": "swap_step",
	"Curtain Call": "curtain_call",
	"Mend": "mend",
	"Triage": "triage",
	"Rush": "rush",
	"Second Take": "second_take",
	"Glyph": "glyph",
	"Bind": "bind",
	"Rewrite": "rewrite",
	"Red Pen": "red_pen",
	"Ping": "ping",
	"Jam": "jam",
	"Hop Channel": "hop_channel",
	"Sign Off": "sign_off",
}


def ability_icon(name: str) -> Image.Image:
	img = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.ellipse((2, 2, 93, 93), fill=INK)
	draw.ellipse((6, 6, 89, 89), fill=BRASS)
	draw.ellipse((12, 12, 83, 83), fill=(28, 20, 14, 255))
	draw.ellipse((16, 16, 79, 79), fill=PAPER)
	draw.ellipse((18, 18, 77, 77), outline=BRASS, width=1)
	slug = ABILITIES.get(name, "")
	ink = INK
	if slug == "sidestep":
		draw.ellipse((28, 52, 44, 68), outline=ink, width=3)
		draw.ellipse((52, 36, 68, 52), outline=ink, width=3)
		draw.line((36, 50, 58, 34), fill=RED, width=3)
	elif slug == "cooked_books":
		draw.rectangle((30, 28, 66, 70), outline=ink, width=3)
		draw.line((36, 40, 60, 40), fill=ink, width=2)
		draw.line((36, 50, 60, 50), fill=ink, width=2)
		draw.polygon([(58, 24), (70, 36), (62, 40)], fill=RED)
	elif slug == "getaway":
		draw.rounded_rectangle((24, 42, 72, 60), radius=6, fill=ink)
		draw.ellipse((30, 54, 42, 66), fill=PAPER, outline=ink, width=2)
		draw.ellipse((54, 54, 66, 66), fill=PAPER, outline=ink, width=2)
		draw.polygon([(40, 42), (50, 30), (64, 42)], fill=ink)
	elif slug == "business_expense":
		draw.rectangle((32, 26, 64, 72), outline=ink, width=3)
		draw.line((38, 38, 58, 38), fill=ink, width=2)
		draw.line((38, 48, 58, 48), fill=ink, width=2)
		draw.ellipse((40, 54, 56, 68), outline=RED, width=3)
	elif slug == "shoulder":
		draw.ellipse((28, 30, 68, 70), outline=ink, width=4)
		draw.polygon([(48, 34), (70, 48), (48, 62)], fill=RED)
	elif slug == "barricade":
		for x in (28, 42, 56):
			draw.rectangle((x, 28, x + 8, 70), fill=ink)
		draw.rectangle((24, 40, 72, 48), fill=RED)
	elif slug == "brace":
		draw.polygon([(48, 24), (70, 36), (64, 68), (48, 76), (32, 68), (26, 36)], outline=ink)
		draw.line((48, 34, 48, 66), fill=RED, width=3)
	elif slug == "final_notice":
		draw.rectangle((28, 30, 68, 68), outline=ink, width=3)
		draw.line((36, 42, 60, 42), fill=ink, width=3)
		draw.line((36, 54, 54, 54), fill=ink, width=3)
		draw.ellipse((50, 50, 70, 70), outline=RED, width=3)
	elif slug == "vent":
		draw.arc((28, 28, 68, 68), 200, 340, fill=ink, width=4)
		draw.arc((34, 40, 62, 72), 200, 340, fill=ink, width=3)
		draw.line((48, 24, 48, 40), fill=RED, width=3)
	elif slug == "overpressure":
		draw.ellipse((26, 26, 70, 70), outline=ink, width=4)
		draw.line((48, 48, 64, 34), fill=RED, width=4)
		draw.ellipse((44, 44, 52, 52), fill=ink)
	elif slug == "stoke":
		draw.polygon([(30, 62), (48, 28), (66, 62)], outline=ink)
		draw.rectangle((44, 48, 52, 72), fill=ink)
		draw.polygon([(40, 40), (48, 28), (56, 40)], fill=RED)
	elif slug == "meltdown":
		draw.rounded_rectangle((30, 28, 66, 70), radius=8, outline=ink, width=3)
		draw.polygon([(40, 58), (48, 36), (56, 58)], fill=RED)
		draw.ellipse((42, 56, 54, 70), fill=RED)
	elif slug == "smear":
		draw.arc((24, 30, 72, 70), 200, 20, fill=ink, width=6)
		draw.ellipse((58, 48, 72, 62), fill=ink)
	elif slug == "blot":
		draw.ellipse((30, 30, 66, 66), fill=ink)
		draw.ellipse((40, 38, 50, 48), fill=PAPER)
	elif slug == "slip":
		draw.arc((26, 36, 70, 70), 200, 340, fill=ink, width=4)
		draw.line((30, 58, 66, 42), fill=RED, width=3)
	elif slug == "blackout":
		draw.ellipse((26, 26, 70, 70), fill=ink)
		draw.ellipse((40, 40, 56, 56), fill=PAPER)
	elif slug == "fade":
		draw.ellipse((30, 28, 66, 70), outline=ink, width=3)
		draw.ellipse((36, 34, 60, 64), outline=(12, 11, 10, 90), width=2)
	elif slug == "mark":
		draw.ellipse((28, 28, 68, 68), outline=ink, width=3)
		draw.line((48, 22, 48, 74), fill=RED, width=2)
		draw.line((22, 48, 74, 48), fill=RED, width=2)
	elif slug == "vanish":
		draw.polygon([(48, 26), (68, 40), (62, 70), (34, 70), (28, 40)], outline=ink)
		draw.line((34, 34, 62, 66), fill=RED, width=3)
	elif slug == "dead_air":
		draw.polygon([(30, 40), (44, 40), (58, 28), (58, 68), (44, 56), (30, 56)], fill=ink)
		draw.line((64, 36, 74, 60), fill=RED, width=3)
		draw.line((74, 36, 64, 60), fill=RED, width=3)
	elif slug == "hex_hop":
		draw.arc((26, 40, 70, 78), 200, 340, fill=ink, width=4)
		draw.polygon([(48, 24), (58, 42), (38, 42)], fill=RED)
	elif slug == "jinxed":
		draw.polygon([(48, 24), (54, 42), (74, 42), (58, 54), (64, 72), (48, 60), (32, 72), (38, 54), (22, 42), (42, 42)], outline=ink)
	elif slug == "swap_step":
		draw.polygon([(28, 40), (48, 40), (48, 30), (68, 48), (48, 66), (48, 56), (28, 56)], fill=ink)
		draw.polygon([(68, 58), (52, 58), (52, 66), (36, 52), (52, 38), (52, 46), (68, 46)], fill=RED)
	elif slug == "curtain_call":
		draw.polygon([(26, 28), (48, 40), (48, 72), (26, 64)], fill=ink)
		draw.polygon([(70, 28), (48, 40), (48, 72), (70, 64)], fill=RED)
	elif slug == "mend":
		draw.line((30, 66, 66, 30), fill=ink, width=4)
		draw.ellipse((58, 24, 72, 38), outline=ink, width=3)
		draw.arc((28, 48, 52, 74), 20, 200, fill=RED, width=3)
	elif slug == "triage":
		offscript_insignia(draw, 48, 46, scale=1.15)
	elif slug == "rush":
		draw.polygon([(26, 48), (50, 28), (50, 40), (72, 40), (48, 68), (48, 56), (26, 56)], fill=ink)
	elif slug == "second_take":
		draw.polygon([(28, 40), (68, 40), (64, 72), (32, 72)], outline=ink)
		draw.polygon([(28, 40), (36, 26), (76, 26), (68, 40)], fill=ink)
		draw.line((40, 32, 62, 32), fill=PAPER, width=2)
		offscript_insignia(draw, 48, 56, scale=0.7)
	elif slug == "glyph":
		draw.ellipse((28, 28, 68, 68), outline=ink, width=3)
		draw.polygon([(48, 32), (60, 48), (48, 64), (36, 48)], outline=RED)
	elif slug == "bind":
		draw.arc((26, 30, 70, 70), 20, 200, fill=ink, width=4)
		draw.arc((30, 26, 66, 66), 200, 20, fill=RED, width=4)
	elif slug == "rewrite":
		draw.polygon([(30, 66), (58, 28), (68, 36), (40, 74)], fill=ink)
		draw.line((28, 70, 70, 70), fill=RED, width=3)
	elif slug == "red_pen":
		draw.polygon([(28, 68), (60, 26), (70, 34), (38, 76)], fill=RED)
		draw.polygon([(28, 68), (34, 74), (38, 76)], fill=ink)
	elif slug == "ping":
		draw.ellipse((40, 40, 56, 56), fill=ink)
		draw.arc((28, 28, 68, 68), 200, 340, fill=ink, width=3)
		draw.arc((20, 20, 76, 76), 200, 340, fill=RED, width=2)
	elif slug == "jam":
		for i, y in enumerate((30, 42, 54, 66)):
			draw.rectangle((26, y, 70 - i * 6, y + 6), fill=ink if i % 2 == 0 else RED)
	elif slug == "hop_channel":
		draw.rounded_rectangle((26, 30, 70, 66), radius=6, outline=ink, width=3)
		draw.polygon([(40, 40), (58, 48), (40, 56)], fill=RED)
	elif slug == "sign_off":
		colors = [RED, BRASS, PAPER_DIM, REEL, INK]
		for i, col in enumerate(colors):
			draw.rectangle((24 + i * 10, 28, 34 + i * 10, 68), fill=col)
	else:
		draw.ellipse((34, 34, 62, 62), outline=ink, width=3)
	return noise(img, 5, seed=sum(ord(c) for c in name))


def health_tube() -> Image.Image:
	img = Image.new("RGBA", (220, 28), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((0, 2, 219, 25), radius=8, fill=INK)
	draw.rounded_rectangle((4, 6, 215, 21), radius=6, fill=(28, 24, 20, 255))
	for x in range(12, 210, 16):
		draw.line((x, 6, x, 21), fill=(48, 42, 34, 255), width=1)
	return img


def health_fill() -> Image.Image:
	img = Image.new("RGBA", (220, 28), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((4, 6, 215, 21), radius=6, fill=CREAM)
	draw.rectangle((4, 6, 215, 10), fill=(255, 250, 236, 180))
	return img


def ammo_round(live: bool = True) -> Image.Image:
	img = Image.new("RGBA", (14, 28), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	if live:
		draw.rounded_rectangle((2, 2, 11, 25), radius=4, fill=BRASS, outline=INK)
		draw.rectangle((3, 8, 10, 12), fill=RED)
	else:
		draw.rounded_rectangle((2, 2, 11, 25), radius=4, fill=(40, 36, 30, 255), outline=INK)
	return img


def ult_reel(progress: bool) -> Image.Image:
	img = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.ellipse((4, 4, 91, 91), fill=INK)
	draw.ellipse((12, 12, 83, 83), fill=(22, 18, 16, 255) if not progress else RED)
	draw.ellipse((34, 34, 61, 61), fill=INK)
	for ang in range(0, 360, 45):
		rad = math.radians(ang)
		x = 48 + int(math.cos(rad) * 24)
		y = 48 + int(math.sin(rad) * 24)
		draw.ellipse((x - 5, y - 5, x + 5, y + 5), fill=BRASS if progress else PAPER_DIM)
	draw.ellipse((42, 42, 53, 53), fill=CREAM if progress else PAPER_DIM)
	return img


def scan_overlay() -> Image.Image:
	img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	for y in range(0, 64, 3):
		draw.line((0, y, 63, y), fill=(10, 8, 6, 50))
	return img


def channel_bug() -> Image.Image:
	img = Image.new("RGBA", (220, 48), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((0, 0, 219, 47), radius=6, fill=(10, 9, 8, 210))
	draw.rectangle((0, 0, 8, 47), fill=RED)
	draw.ellipse((16, 12, 36, 32), outline=BRASS, width=2)
	draw.ellipse((22, 18, 30, 26), fill=RED)
	try:
		f = font(FONT_BODY, 16)
		draw.text((44, 12), "CH.03  OFFSCRIPT", font=f, fill=CREAM)
	except OSError:
		draw.text((44, 14), "CH.03", fill=CREAM)
	return img


def curtain(side: str, width: int = 220, height: int = 900) -> Image.Image:
	img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
	px = img.load()
	for y in range(height):
		for x in range(width):
			t = x / (width - 1)
			if side == "right":
				t = 1.0 - t
			fold = 0.55 + 0.45 * math.sin((x * 0.085) + math.sin(y * 0.01) * 1.4)
			edge = max(0.0, 1.0 - t * 1.15)
			a = int(min(255, edge * 230))
			r = int(78 + fold * 70)
			g = int(10 + fold * 12)
			b = int(12 + fold * 10)
			px[x, y] = (r, g, b, a)
	return img.filter(ImageFilter.GaussianBlur(0.6))


def title_card() -> Image.Image:
	img = Image.new("RGBA", (420, 560), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((6, 6, 413, 553), radius=10, fill=(48, 32, 18, 255))
	draw.rounded_rectangle((12, 12, 407, 547), radius=8, fill=BRASS)
	draw.rounded_rectangle((20, 20, 399, 539), radius=6, fill=(244, 234, 210, 255))
	draw.rectangle((20, 20, 399, 28), fill=RED)
	return noise(img, 7, seed=19)


def film_reel() -> Image.Image:
	img = Image.new("RGBA", (180, 180), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.ellipse((6, 6, 173, 173), fill=(22, 16, 12, 255), outline=BRASS, width=6)
	draw.ellipse((28, 28, 151, 151), outline=BRASS, width=3)
	draw.ellipse((72, 72, 107, 107), fill=BRASS, outline=INK, width=2)
	for ang in range(0, 360, 60):
		rad = math.radians(ang)
		x = 90 + int(math.cos(rad) * 42)
		y = 90 + int(math.sin(rad) * 42)
		draw.ellipse((x - 14, y - 14, x + 14, y + 14), fill=(12, 10, 8, 255), outline=BRASS, width=2)
	return img


def portrait_ring() -> Image.Image:
	img = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.ellipse((2, 2, 157, 157), fill=INK)
	draw.ellipse((8, 8, 151, 151), fill=BRASS)
	draw.ellipse((18, 18, 141, 141), fill=(0, 0, 0, 0))
	draw.ellipse((14, 14, 145, 145), outline=(244, 220, 150, 255), width=2)
	return img


def ammo_dial() -> Image.Image:
	img = Image.new("RGBA", (168, 168), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.ellipse((4, 4, 163, 163), fill=(16, 12, 10, 230))
	draw.ellipse((4, 4, 163, 163), outline=BRASS, width=6)
	draw.ellipse((16, 16, 151, 151), outline=(90, 64, 28, 255), width=2)
	draw.arc((22, 22, 145, 145), 200, 340, fill=RED, width=5)
	return img


def ornate_frame(selected: bool = False) -> Image.Image:
	img = Image.new("RGBA", (180, 200), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	edge = RED if selected else BRASS
	draw.rounded_rectangle((2, 2, 177, 197), radius=10, fill=(24, 16, 12, 255))
	draw.rounded_rectangle((8, 8, 171, 191), radius=8, outline=edge, width=5)
	draw.rounded_rectangle((16, 16, 163, 183), radius=6, outline=(244, 220, 150, 180), width=1)
	for x, y in ((10, 10), (158, 10), (10, 178), (158, 178)):
		draw.ellipse((x, y, x + 12, y + 12), fill=edge, outline=INK)
	return img


def cinema_bar() -> Image.Image:
	img = Image.new("RGBA", (64, 28), (8, 6, 5, 235))
	draw = ImageDraw.Draw(img)
	draw.line((0, 2, 63, 2), fill=BRASS, width=2)
	draw.line((0, 25, 63, 25), fill=BRASS, width=1)
	return img


def logo_rule() -> Image.Image:
	img = Image.new("RGBA", (420, 18), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.line((0, 9, 170, 9), fill=BRASS, width=2)
	draw.polygon([(200, 2), (210, 9), (200, 16), (190, 9)], fill=RED)
	draw.line((230, 9, 420, 9), fill=BRASS, width=2)
	return img


def main() -> None:
	os.makedirs(PORTRAITS, exist_ok=True)
	os.makedirs(ICONS, exist_ok=True)
	save(rounded_panel((96, 96), PAPER, INK, 16, 5, BRASS), os.path.join(OUT, "panel_paper.png"))
	save(rounded_panel((96, 96), (12, 11, 10, 230), BRASS, 12, 4, PAPER_DIM), os.path.join(OUT, "panel_ink.png"))
	save(button_plate((16, 14, 12, 210), INK, BRASS, False), os.path.join(OUT, "button_idle.png"))
	save(button_plate(PAPER, INK, RED, True), os.path.join(OUT, "button_hover.png"))
	save(button_plate(RED_DEEP, INK, BRASS, False), os.path.join(OUT, "button_play.png"))
	save(button_plate(PAPER, INK, RED, True), os.path.join(OUT, "button_play_hover.png"))
	save(slider_track(), os.path.join(OUT, "slider_track.png"))
	save(slider_fill(), os.path.join(OUT, "slider_fill.png"))
	save(slider_grab(), os.path.join(OUT, "slider_grab.png"))
	save(check_box(False), os.path.join(OUT, "check_off.png"))
	save(check_box(True), os.path.join(OUT, "check_on.png"))
	save(ability_slot(), os.path.join(OUT, "ability_slot.png"))
	save(health_pip(), os.path.join(OUT, "health_pip.png"))
	save(hud_plate(), os.path.join(OUT, "hud_plate.png"))
	save(crosshair(), os.path.join(OUT, "crosshair.png"))
	save(key_chip(), os.path.join(OUT, "key_chip.png"))
	save(objective_banner(), os.path.join(OUT, "objective_banner.png"))
	save(score_header(), os.path.join(OUT, "score_header.png"))
	save(film_strip(), os.path.join(OUT, "film_strip.png"))
	save(vignette(), os.path.join(OUT, "vignette.png"))
	save(logo_rule(), os.path.join(OUT, "logo_rule.png"))
	save(health_tube(), os.path.join(OUT, "health_tube.png"))
	save(health_fill(), os.path.join(OUT, "health_fill.png"))
	save(ammo_round(True), os.path.join(OUT, "ammo_live.png"))
	save(ammo_round(False), os.path.join(OUT, "ammo_spent.png"))
	save(ult_reel(False), os.path.join(OUT, "ult_under.png"))
	save(ult_reel(True), os.path.join(OUT, "ult_progress.png"))
	save(scan_overlay(), os.path.join(OUT, "scan_overlay.png"))
	save(channel_bug(), os.path.join(OUT, "channel_bug.png"))
	save(curtain("left"), os.path.join(OUT, "curtain_left.png"))
	save(curtain("right"), os.path.join(OUT, "curtain_right.png"))
	save(title_card(), os.path.join(OUT, "title_card.png"))
	save(film_reel(), os.path.join(OUT, "film_reel.png"))
	save(portrait_ring(), os.path.join(OUT, "portrait_ring.png"))
	save(ammo_dial(), os.path.join(OUT, "ammo_dial.png"))
	save(ornate_frame(False), os.path.join(OUT, "ornate_frame.png"))
	save(ornate_frame(True), os.path.join(OUT, "ornate_frame_hot.png"))
	save(cinema_bar(), os.path.join(OUT, "cinema_bar.png"))
	for ability, slug in ABILITIES.items():
		save(ability_icon(ability), os.path.join(ICONS, "%s.png" % slug))
	print("UI_ASSETS_OK")
	print("Portraits are cropped by tools/crop_portraits.py and are not redrawn here.")


if __name__ == "__main__":
	main()
