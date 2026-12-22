"""Bake original, deterministic material swatches for the west gate houses."""
from pathlib import Path

from PIL import Image, ImageDraw
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

OUT = Path(__file__).resolve().parents[1] / "assets/environments/harvest"
rng = np.random.default_rng(1719)
y, x = np.mgrid[:1024, :1024]


def grain(height, width):
    a = gaussian_filter(rng.normal(size=x.shape), (height, width))
    return a / a.std()


def stonework():
    # Uneven courses with chipped corners, warm upper facets and cool seams.
    wall = Image.new("RGB", (768, 512), "#716253")
    draw = ImageDraw.Draw(wall)
    bottom = -12
    while bottom < 512:
        top = bottom
        bottom += int(rng.uniform(18, 38))
        right = -int(rng.uniform(8, 81))
        while right < 768:
            left = right
            right += int(rng.uniform(22, 77))
            w, h = right - left, bottom - top
            base = np.array(rng.choice([(188, 163, 128), (167, 148, 124), (199, 173, 131),
                                       (144, 137, 121), (177, 146, 111), (185, 169, 144)]))
            def facet(points, light):
                pts = [(left + u*w, top + v*h) for u, v in points]
                draw.polygon(pts, tuple(np.minimum(base + light, 255)))
            a, b = rng.uniform(.08, .32, 2)
            outline = [(a,.05), (.84,.03), (.97,b), (.98,.73), (.85,.93),
                       (.19,.98), (.03,.81), (.02,.29)]
            facet(outline, -34)
            facet(outline[:3] + [(.91,.68), (.60,.86), (.14,.82), (.02,.29)], 0)
            facet([outline[0], outline[1], (.66,.16), (.28,.12), (.04,.38)], 29)
            facet([(.26,.7), (.75,.61), (.9,.44), (.89,.68), (.52,.81)], -12)
    return np.asarray(wall)


def rug():
    v, u = np.mgrid[:512, :256]
    a = np.full((512, 256, 3), (137, 47, 56))
    rim = np.minimum(np.minimum(u, 255-u), np.minimum(v, 511-v))
    d = abs(u-128) + abs((v+12) % 179-89)
    a[(rim < 32) | (d < 73)] = (28, 81, 80)
    a[(d < 52) & (rim > 34)] = (184, 85, 52)
    a[(rim % 23 < 4) & (rim < 32) | (abs(d-63) < 3)] = (226, 168, 83)
    cross = (abs(u % 32-16) < 3) | (abs(v % 32-16) < 3)
    a[(cross & (rim > 8) & (rim < 23)) | (d < 23)] = (249, 211, 145)
    a[(abs(u-128) < 7) & (d < 16)] = (112, 39, 56)
    return a


def bake():
    # Top row: stone and chestnut. Lower row: sod, rug, wicker, neutral clay.
    fine = grain(.45, .85)
    streaks = grain(1.5, 6)
    coarse = grain(8, 14)
    warp = grain(4, 10)
    hue = np.ones((1024, 1024, 3))
    stone = stonework()
    for c in range(3):
        coords = [y + 2.1*coarse + .63*streaks, x + 1.9*warp + .4*fine]
        hue[:512, :768, c] = map_coordinates(stone[:, :, c], coords, order=1,
                                              mode="reflect")[:512, :768]
    wood = x + 2.5*grain(32, 8)
    for cx, cy in [(827, 115), (981, 393), (883, 291)]:
        r = np.hypot((x-cx)*2, (y-cy)*.66)
        wood += 8*np.sin(r*.49) * np.exp(-r/19)
    rings = 17*np.sin(wood*.68) + 21*grain(32, 1) + 8*grain(4, .4)
    hue[:512, 768:] = np.array([149, 100, 64]) + rings[:512, 768:, None]
    hue[512:, :512] = np.array([135, 121, 88]) + (3*coarse + 5*streaks)[512:, :512, None]
    hue[512:, 512:768] = rug()
    weave = 29*np.cos(y*.74) + 25*np.sin(x*.4)*np.sign(np.sin(y*.37))
    hue[512:768, 768:] = np.array([188, 136, 74]) + weave[512:768, 768:, None]
    hue[768:, 768:] = 237
    hue += (6*streaks + 6*fine + 8*coarse)[:, :, None]
    hue[512:, :512] = hue[512:, :512]*.42 + np.array([135, 121, 88])*.58
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(hue.clip(0, 255).astype("uint8")).save(OUT/"yard.webp", quality=94)


if __name__ == "__main__":
    bake()
