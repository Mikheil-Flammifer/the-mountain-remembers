"""Bake lightweight parchment HUD surfaces. Run with Python, NumPy and Pillow."""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUTPUT = Path(__file__).resolve().parents[1] / "assets/ui"
RNG = np.random.default_rng(1874)


def paper(size):
    width, height = size
    tone = np.zeros((height, width))
    for cell, strength in [(64, 3.0), (18, 1.4), (4, 0.55)]:
        noise = Image.fromarray(RNG.integers(0, 256, (cell, cell), dtype=np.uint8))
        noise = np.asarray(noise.resize(size, Image.Resampling.BICUBIC), dtype=float)
        tone += (noise - 128) * strength / 64
    tone += RNG.normal(0, 0.8, (height, width))
    rgb = np.array([218, 202, 167]) + tone[:, :, None] * np.array([1.0, 1.0, 0.86])
    image = Image.fromarray(np.uint8(np.clip(rgb, 0, 255))).convert("RGBA")
    fibers = Image.new("RGBA", size)
    draw = ImageDraw.Draw(fibers)
    for _ in range(width * height // 55):
        x, y = RNG.integers(0, width), RNG.integers(0, height)
        length = RNG.integers(2, 11)
        draw.line((x, y, x + length, y + RNG.integers(-2, 3)), fill=(104, 80, 43, 12), width=1)
    return Image.alpha_composite(image, fibers)


def finish(image, mask):
    # A narrow worn edge and broad, uneven age staining remain baked in.
    inside = np.asarray(mask, dtype=float) / 255
    soft = np.asarray(mask.filter(ImageFilter.GaussianBlur(13)), dtype=float) / 255
    tight = np.asarray(mask.filter(ImageFilter.GaussianBlur(2.5)), dtype=float) / 255
    stain = (1 - soft) * 23 + (1 - tight) * 22
    rgb = np.asarray(image.convert("RGB"), dtype=float)
    rgb -= stain[:, :, None] * np.array([0.7, 0.9, 1.0])
    result = Image.fromarray(np.uint8(np.clip(rgb, 0, 255))).convert("RGBA")
    result.putalpha(Image.fromarray(np.uint8(inside * 255)))
    return result


def sheet():
    size = (1020, 294)
    image = paper(size)
    mask = Image.new("L", size)
    draw = ImageDraw.Draw(mask)
    points = []
    corners = [(8, 12), (1008, 9), (1010, 279), (10, 284)]
    for start, end in zip(corners, corners[1:] + corners[:1]):
        length = int(np.linalg.norm(np.array(end) - start))
        for step in range(0, length, 13):
            t = step / length
            x = start[0] + (end[0] - start[0]) * t
            y = start[1] + (end[1] - start[1]) * t
            points.append((x + RNG.uniform(-2.5, 2.5), y + RNG.uniform(-2.5, 2.5)))
    draw.polygon(points, fill=255)
    finish(image, mask).save(OUTPUT / "vitals_paper.webp", lossless=True)


def well():
    size = (288, 288)
    image = paper(size)
    mask = Image.new("L", size)
    draw = ImageDraw.Draw(mask)
    points = []
    for angle in np.linspace(0, np.pi * 2, 260, endpoint=False):
        radius = 139 + RNG.uniform(-1.1, 1.1)
        points.append((144 + np.cos(angle) * radius, 144 + np.sin(angle) * radius))
    draw.polygon(points, fill=255)
    image = finish(image, mask)
    draw = ImageDraw.Draw(image)
    draw.ellipse((14, 14, 274, 274), outline=(107, 83, 52, 190), width=3)
    draw.ellipse((24, 24, 264, 264), outline=(139, 111, 72, 145), width=2)
    image.save(OUTPUT / "equipment_paper.webp", lossless=True)


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    sheet()
    well()
