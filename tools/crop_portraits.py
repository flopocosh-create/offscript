#!/usr/bin/env python3
"""Crop illustrated hero faces from the studio sheets into portrait textures.

Portraits are cropped and resampled from the supplied sheets. Faces are not
redrawn. Patch's medical cross is removed and replaced with the OFFSCRIPT reel mark.
"""

from __future__ import annotations

import os

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "ui", "portraits")
DEFAULT_SHEETS = "/cursor/stores/bc-457d7853-a34c-479d-8c52-2d94aed08313/media/references"

INK = (12, 11, 10, 255)
BRASS = (196, 154, 74, 255)
CREAM = (244, 236, 216, 255)

# sheet filename, crop box (left, top, right, bottom)
CROPS = {
	"Racket": ("racket-quality.jpg", (28, 0, 312, 292)),
	"Brute": ("brute.jpg", (252, 2, 532, 292)),
	"Boiler": ("boiler-quality.jpg", (88, 22, 336, 286)),
	"Smudge": ("smudge.jpg", (248, 6, 528, 292)),
	"Hush": ("hush.jpg", (78, 68, 418, 402)),
	"Jinx": ("jinx.jpg", (100, 214, 368, 528)),
	"Patch": ("patch-quality.jpg", (6, 0, 292, 302)),
	"Hex": ("patch-hex-static-a.jpg", (154, 248, 270, 396)),
	"Static": ("patch-hex-static-a.jpg", (118, 468, 258, 642)),
}

# Hero-select roster card. The face crop stays on the circular HUD portrait.
# This bust is the front figure on the Patch quality sheet, framed like the other cards.
PATCH_ROSTER_CROP = ("patch-quality.jpg", (300, 0, 460, 216))


def sheet_dir() -> str:
	override = os.environ.get("OFFSCRIPT_SHEETS")
	if override:
		return override
	return DEFAULT_SHEETS


def _is_medical_red(r: int, g: int, b: int) -> bool:
	return r > 95 and r > g + 28 and r > b + 28 and g < 150


def erase_patch_cross(img: Image.Image) -> Image.Image:
	"""Paint out red crosses in the cap band, then stamp the studio reel mark."""
	rgba = img.convert("RGBA")
	px = rgba.load()
	w, h = rgba.size
	limit = int(h * 0.24)
	mask = Image.new("L", (w, h), 0)
	mp = mask.load()
	cross_pts = []
	for y in range(limit):
		for x in range(w):
			r, g, b, _a = px[x, y]
			if _is_medical_red(r, g, b):
				mp[x, y] = 255
				cross_pts.append((x, y))
	if not cross_pts:
		return rgba
	mask = mask.filter(ImageFilter.MaxFilter(9))
	mp = mask.load()
	filled = rgba.copy()
	fp = filled.load()
	for y in range(limit):
		for x in range(w):
			if mp[x, y] == 0:
				continue
			samples = []
			for rad in range(3, 18):
				for oy in range(-rad, rad + 1):
					for ox in range(-rad, rad + 1):
						nx, ny = x + ox, y + oy
						if nx < 0 or ny < 0 or nx >= w or ny >= h:
							continue
						if mp[nx, ny] != 0:
							continue
						samples.append(px[nx, ny])
				if len(samples) >= 8:
					break
			if samples:
				fp[x, y] = (
					sum(c[0] for c in samples) // len(samples),
					sum(c[1] for c in samples) // len(samples),
					sum(c[2] for c in samples) // len(samples),
					255,
				)
	cx = sum(p[0] for p in cross_pts) // len(cross_pts)
	cy = sum(p[1] for p in cross_pts) // len(cross_pts)
	# Cover the whole former cross, including a faint outline the red mask can miss.
	cloth = _cap_cloth(filled, cx, cy, limit)
	cover = ImageDraw.Draw(filled)
	radius = max(16, int(min(w, h) * 0.09))
	cover.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill=cloth)
	stamp_insignia(cover, cx, cy, scale=max(1.15, w / 200))
	return filled


def _cap_cloth(img: Image.Image, cx: int, cy: int, limit: int) -> tuple:
	px = img.load()
	w, h = img.size
	samples = []
	for y in range(max(0, cy - 28), min(limit, cy + 28)):
		for x in range(max(0, cx - 36), min(w, cx + 36)):
			r, g, b, _a = px[x, y]
			if r > 180 and g > 160 and b > 140 and abs(r - g) < 36 and not _is_medical_red(r, g, b):
				samples.append((r, g, b, 255))
	if not samples:
		return (232, 216, 196, 255)
	return (
		sum(c[0] for c in samples) // len(samples),
		sum(c[1] for c in samples) // len(samples),
		sum(c[2] for c in samples) // len(samples),
		255,
	)


def stamp_insignia(draw: ImageDraw.ImageDraw, cx: int, cy: int, scale: float = 1.0) -> None:
	"""Original OFFSCRIPT reel: brass disc, four sprocket holes, hub, and stitch."""
	r = max(8, int(13 * scale))
	draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=BRASS, outline=INK, width=max(2, int(2 * scale)))
	inner = max(3, r - 4)
	draw.ellipse((cx - inner, cy - inner, cx + inner, cy + inner), outline=INK, width=1)
	hole = max(2, int(2.4 * scale))
	span = max(4, int(6 * scale))
	for dx, dy in ((-span, 0), (span, 0), (0, -span), (0, span)):
		draw.ellipse((cx + dx - hole, cy + dy - hole, cx + dx + hole, cy + dy + hole), fill=INK)
	hub = max(2, int(2.5 * scale))
	draw.ellipse((cx - hub, cy - hub, cx + hub, cy + hub), fill=CREAM, outline=INK)
	draw.arc(
		(cx - int(8 * scale), cy + int(6 * scale), cx + int(10 * scale), cy + int(16 * scale)),
		200,
		340,
		fill=INK,
		width=max(2, int(2 * scale)),
	)


def high_res(img: Image.Image) -> Image.Image:
	w, h = img.size
	long_side = max(w, h)
	if long_side >= 1024:
		return img
	scale = 1024 / long_side
	return img.resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.Resampling.LANCZOS)


def crop_hero(hero: str, sheets: str) -> Image.Image:
	filename, box = CROPS[hero]
	path = os.path.join(sheets, filename)
	if not os.path.exists(path):
		raise FileNotFoundError(path)
	bust = Image.open(path).convert("RGBA").crop(box)
	if hero == "Patch":
		bust = erase_patch_cross(bust)
	return high_res(bust)


def _band_cloth(img: Image.Image, cx: int, cy: int) -> tuple:
	px = img.load()
	w, h = img.size
	samples = []
	for y in range(max(0, cy - 16), min(h, cy + 16)):
		for x in range(max(0, cx - 18), min(w, cx + 18)):
			r, g, b, _a = px[x, y]
			if r < 70 and g < 70 and b < 70 and not _is_medical_red(r, g, b):
				samples.append((r, g, b, 255))
	if not samples:
		return (28, 24, 24, 255)
	return (
		sum(c[0] for c in samples) // len(samples),
		sum(c[1] for c in samples) // len(samples),
		sum(c[2] for c in samples) // len(samples),
		255,
	)


def _paint_red_region(rgba: Image.Image, box: tuple, stamp: bool, stamp_scale: float, cloth_mode: str = "cap") -> Image.Image:
	"""Paint medical red inside a region and optionally stamp the studio reel."""
	px = rgba.load()
	w, h = rgba.size
	x0, y0, x1, y1 = box
	x0 = max(0, x0)
	y0 = max(0, y0)
	x1 = min(w, x1)
	y1 = min(h, y1)
	mask = Image.new("L", (w, h), 0)
	mp = mask.load()
	cross_pts = []
	for y in range(y0, y1):
		for x in range(x0, x1):
			r, g, b, _a = px[x, y]
			if _is_medical_red(r, g, b):
				mp[x, y] = 255
				cross_pts.append((x, y))
	if not cross_pts:
		return rgba
	mask = mask.filter(ImageFilter.MaxFilter(7))
	mp = mask.load()
	filled = rgba.copy()
	fp = filled.load()
	for y in range(y0, y1):
		for x in range(x0, x1):
			if mp[x, y] == 0:
				continue
			samples = []
			for rad in range(2, 14):
				for oy in range(-rad, rad + 1):
					for ox in range(-rad, rad + 1):
						nx, ny = x + ox, y + oy
						if nx < 0 or ny < 0 or nx >= w or ny >= h:
							continue
						if mp[nx, ny] != 0:
							continue
						samples.append(px[nx, ny])
				if len(samples) >= 8:
					break
			if samples:
				fp[x, y] = (
					sum(c[0] for c in samples) // len(samples),
					sum(c[1] for c in samples) // len(samples),
					sum(c[2] for c in samples) // len(samples),
					255,
				)
	cx = sum(p[0] for p in cross_pts) // len(cross_pts)
	cy = sum(p[1] for p in cross_pts) // len(cross_pts)
	cloth = _band_cloth(filled, cx, cy) if cloth_mode == "band" else _cap_cloth(filled, cx, cy, h)
	cover = ImageDraw.Draw(filled)
	radius = max(7, int(min(w, h) * (0.055 if cloth_mode == "band" else 0.09)))
	cover.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill=cloth)
	if stamp:
		stamp_insignia(cover, cx, cy, scale=stamp_scale)
	return filled


def erase_patch_roster_crosses(img: Image.Image) -> Image.Image:
	"""Remove the cap and armband crosses on the front bust, then stamp the reel."""
	rgba = img.convert("RGBA")
	w, h = rgba.size
	# Cap band only, so the lips stay untouched.
	rgba = _paint_red_region(rgba, (0, 0, w, int(h * 0.22)), True, max(0.85, w / 180))
	# Armbands sit on the outer edges, below the face.
	band_top = int(h * 0.62)
	band_bot = int(h * 0.92)
	side = int(w * 0.28)
	rgba = _paint_red_region(rgba, (0, band_top, side, band_bot), True, max(0.55, w / 280), "band")
	rgba = _paint_red_region(rgba, (w - side, band_top, w, band_bot), True, max(0.55, w / 280), "band")
	return rgba


def crop_patch_roster(sheets: str) -> Image.Image:
	filename, box = PATCH_ROSTER_CROP
	path = os.path.join(sheets, filename)
	if not os.path.exists(path):
		raise FileNotFoundError(path)
	bust = Image.open(path).convert("RGBA").crop(box)
	bust = erase_patch_roster_crosses(bust)
	return high_res(bust)


def main() -> None:
	sheets = sheet_dir()
	os.makedirs(OUT, exist_ok=True)
	for hero in CROPS:
		portrait = crop_hero(hero, sheets)
		path = os.path.join(OUT, "%s.png" % hero.lower())
		portrait.save(path, "PNG")
		print("wrote", path, portrait.size)
	roster = crop_patch_roster(sheets)
	roster_path = os.path.join(OUT, "patch_roster.png")
	roster.save(roster_path, "PNG")
	print("wrote", roster_path, roster.size)
	print("PORTRAITS_OK")


if __name__ == "__main__":
	main()
