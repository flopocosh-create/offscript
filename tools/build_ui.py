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
	img = Image.new("RGBA", (88, 88), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((2, 2, 85, 85), radius=8, fill=INK)
	draw.rounded_rectangle((6, 6, 81, 81), radius=6, fill=(18, 16, 14, 230))
	draw.rounded_rectangle((6, 6, 81, 81), radius=6, outline=BRASS, width=2)
	# film corners
	for cx, cy in ((10, 10), (70, 10), (10, 70), (70, 70)):
		draw.rectangle((cx, cy, cx + 8, cy + 6), outline=PAPER_DIM)
	return noise(img, 8, seed=44)


def health_pip() -> Image.Image:
	img = Image.new("RGBA", (22, 28), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((1, 1, 20, 26), radius=3, fill=INK)
	draw.rounded_rectangle((3, 3, 18, 24), radius=2, fill=CREAM)
	return img


def hud_plate() -> Image.Image:
	return rounded_panel((128, 72), (10, 9, 8, 210), BRASS, radius=10, border_w=3, inner=PAPER_DIM)


def crosshair() -> Image.Image:
	img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	cx, cy = 32, 32
	draw.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), outline=INK, width=2)
	draw.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=CREAM)
	arms = [(-18, 0, -8, 0), (8, 0, 18, 0), (0, -18, 0, -8), (0, 8, 0, 18)]
	for x1, y1, x2, y2 in arms:
		draw.line((cx + x1, cy + y1, cx + x2, cy + y2), fill=INK, width=4)
		draw.line((cx + x1, cy + y1, cx + x2, cy + y2), fill=CREAM, width=2)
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
	draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=CREAM, outline=INK, width=3)
	px = cx + look
	draw.pieslice((px - r + 3, cy - r + 3, px + r - 3, cy + r - 3), 200, 340, fill=INK)
	draw.ellipse((px - 3, cy - 2, px + 3, cy + 4), fill=INK)


def portrait(hero: str) -> Image.Image:
	img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.rounded_rectangle((4, 4, 251, 251), radius=16, fill=INK)
	draw.rounded_rectangle((10, 10, 245, 245), radius=12, fill=PAPER)
	# paper grain already applied later
	cx, cy = 128, 128
	look = 4

	def head(fill=CREAM, outline=INK, box=(58, 62, 198, 214)):
		draw.ellipse(box, fill=fill, outline=outline, width=5)

	def body(fill=INK_SOFT):
		draw.pieslice((48, 168, 208, 280), 200, 340, fill=fill, outline=INK)

	if hero == "Racket":
		body((22, 22, 28, 255))
		head()
		# fedora
		draw.ellipse((54, 58, 202, 92), fill=INK)
		draw.rectangle((78, 28, 178, 72), fill=INK)
		draw.rectangle((78, 58, 178, 70), fill=RED)
		pie_eye(draw, 102, 118, 16, look)
		pie_eye(draw, 154, 118, 16, look)
		draw.arc((96, 138, 164, 178), 20, 160, fill=INK, width=4)
		draw.polygon([(168, 156), (188, 150), (176, 168)], fill=CREAM, outline=INK)
	elif hero == "Brute":
		body((48, 28, 22, 255))
		head(box=(50, 70, 206, 220))
		draw.ellipse((46, 48, 210, 86), fill=(36, 28, 22, 255))
		draw.rectangle((70, 36, 186, 62), fill=(36, 28, 22, 255))
		pie_eye(draw, 100, 124, 14, 2)
		pie_eye(draw, 156, 124, 14, 2)
		draw.line((92, 156, 164, 156), fill=INK, width=5)
		draw.rectangle((86, 188, 170, 204), fill=INK_SOFT)
	elif hero == "Boiler":
		body((70, 32, 22, 255))
		draw.rounded_rectangle((62, 58, 194, 210), radius=28, fill=(168, 92, 48, 255), outline=INK, width=5)
		draw.rectangle((78, 78, 178, 96), fill=INK)
		for i in range(4):
			draw.rectangle((84, 108 + i * 16, 172, 116 + i * 16), fill=INK)
		draw.ellipse((92, 70, 112, 90), fill=CREAM, outline=INK, width=3)
		draw.ellipse((144, 70, 164, 90), fill=CREAM, outline=INK, width=3)
		draw.ellipse((98, 76, 108, 86), fill=INK)
		draw.ellipse((150, 76, 160, 86), fill=INK)
		draw.polygon([(118, 48), (128, 22), (138, 48)], fill=BRASS, outline=INK)
	elif hero == "Smudge":
		body((18, 16, 16, 255))
		draw.ellipse((54, 64, 202, 214), fill=(24, 22, 20, 255), outline=INK, width=5)
		draw.ellipse((70, 86, 118, 150), fill=(40, 36, 34, 255))
		pie_eye(draw, 104, 120, 15, look)
		pie_eye(draw, 154, 120, 15, look)
		draw.arc((104, 150, 158, 180), 10, 170, fill=PAPER, width=3)
		draw.ellipse((46, 150, 78, 188), fill=(24, 22, 20, 255))
	elif hero == "Hush":
		body((16, 16, 18, 255))
		head(fill=(228, 224, 214, 255))
		draw.polygon([(70, 78), (128, 28), (186, 78)], fill=INK)
		pie_eye(draw, 104, 122, 14, 0)
		pie_eye(draw, 152, 122, 14, 0)
		draw.line((112, 164, 144, 164), fill=INK, width=3)
		draw.rectangle((118, 176, 138, 182), fill=RED)
	elif hero == "Jinx":
		body((28, 22, 40, 255))
		head()
		draw.ellipse((60, 42, 196, 84), fill=(48, 28, 36, 255))
		draw.polygon([(70, 70), (52, 28), (96, 62)], fill=(48, 28, 36, 255), outline=INK)
		pie_eye(draw, 102, 120, 16, look)
		pie_eye(draw, 154, 118, 16, look + 2)
		draw.arc((98, 140, 168, 186), 15, 165, fill=INK, width=4)
		draw.ellipse((168, 148, 180, 160), fill=BRASS, outline=INK)
	elif hero == "Patch":
		body((210, 206, 196, 255))
		head()
		draw.rectangle((78, 48, 178, 78), fill=CREAM, outline=INK, width=3)
		draw.rectangle((118, 40, 138, 86), fill=RED)
		draw.rectangle((98, 54, 158, 70), fill=RED)
		pie_eye(draw, 104, 122, 15, look)
		pie_eye(draw, 152, 122, 15, look)
		draw.arc((108, 148, 150, 176), 20, 160, fill=INK, width=3)
		draw.line((168, 150, 188, 170), fill=INK, width=3)
		draw.line((188, 150, 168, 170), fill=INK, width=3)
	elif hero == "Hex":
		body((32, 24, 28, 255))
		head()
		draw.arc((84, 104, 124, 140), 200, 340, fill=INK, width=3)
		draw.arc((136, 104, 176, 140), 200, 340, fill=INK, width=3)
		draw.line((124, 122, 136, 122), fill=INK, width=3)
		pie_eye(draw, 104, 122, 13, look)
		pie_eye(draw, 156, 122, 13, look)
		draw.line((100, 160, 156, 160), fill=INK, width=3)
		draw.polygon([(176, 168), (214, 132), (222, 140), (184, 176)], fill=RED, outline=INK)
	elif hero == "Static":
		body((20, 24, 32, 255))
		draw.rounded_rectangle((58, 58, 198, 206), radius=18, fill=(36, 40, 48, 255), outline=INK, width=5)
		rng = random.Random(9)
		for _ in range(80):
			x = rng.randint(70, 186)
			y = rng.randint(70, 190)
			c = rng.randint(80, 200)
			draw.point((x, y), fill=(c, c, c, 255))
		draw.rectangle((78, 108, 118, 128), fill=CREAM, outline=INK)
		draw.rectangle((138, 108, 178, 128), fill=CREAM, outline=INK)
		draw.rectangle((90, 114, 108, 124), fill=INK)
		draw.rectangle((150, 114, 168, 124), fill=INK)
		draw.rectangle((96, 154, 160, 164), fill=BRASS)
		draw.polygon([(128, 28), (136, 58), (120, 58)], fill=BRASS, outline=INK)
	else:
		head()
		pie_eye(draw, 104, 120, 15)
		pie_eye(draw, 152, 120, 15)

	# caption bar
	draw.rectangle((10, 214, 245, 245), fill=INK)
	try:
		f = font(FONT_TITLE, 18)
		bbox = draw.textbbox((0, 0), hero.upper(), font=f)
		tw = bbox[2] - bbox[0]
		draw.text(((256 - tw) / 2, 218), hero.upper(), font=f, fill=CREAM)
	except OSError:
		draw.text((70, 220), hero.upper(), fill=CREAM)
	return noise(img, 9, seed=sum(ord(c) for c in hero))


def logo_rule() -> Image.Image:
	img = Image.new("RGBA", (420, 18), (0, 0, 0, 0))
	draw = ImageDraw.Draw(img)
	draw.line((0, 9, 170, 9), fill=BRASS, width=2)
	draw.polygon([(200, 2), (210, 9), (200, 16), (190, 9)], fill=RED)
	draw.line((230, 9, 420, 9), fill=BRASS, width=2)
	return img


def main() -> None:
	os.makedirs(PORTRAITS, exist_ok=True)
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
	for hero in ["Racket", "Brute", "Boiler", "Smudge", "Hush", "Jinx", "Patch", "Hex", "Static"]:
		save(portrait(hero), os.path.join(PORTRAITS, "%s.png" % hero.lower()))
	print("UI_ASSETS_OK")


if __name__ == "__main__":
	main()
