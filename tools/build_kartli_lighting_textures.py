"""Bake the seamless Kartli cloud panorama and cathedral indirect-light texture.

Run from the Godot project root with Pillow and NumPy. The sky shader draws
the sun separately so it can follow the actual directional light.
"""
from pathlib import Path

import numpy as np
from PIL import Image


SKY = Path("world/lighting")
INTERIOR = Path("assets/environments/svetitskhoveli_interior")


def save_rgb(values, name, quality=91):
    image = Image.fromarray(np.uint8(np.clip(np.rint(values), 0.0, 255.0)))
    image.save(name, quality=quality, method=4)


def smoothstep(low, high, value):
    fraction = np.clip((value - low) / (high - low), 0, 1)
    return fraction * fraction * (3 - 2 * fraction)


def horizontal_noise(rng, width, height, columns, rows):
    sample = rng.integers(0, 255, (rows, columns), dtype=np.uint8)
    wrapped = Image.fromarray(np.tile(sample, (1, 3)))
    enlarged = wrapped.resize((width * 3, height), Image.Resampling.BICUBIC)
    return np.asarray(enlarged.crop((width, 0, width * 2, height)), dtype=np.float32) / 255


def build_sky():
    width, height = 2048, 1024
    rng = np.random.default_rng(1701)
    row = np.arange(height, dtype=np.float32) / (height - 1)
    altitude = np.cos(row * np.pi)[:, None]
    blue = np.array([93, 135, 173])
    horizon = np.array([207, 209, 196])
    sand = np.array([125, 119, 91])
    upper = smoothstep(-.04, .97, altitude) ** .63
    lower = smoothstep(0, .88, -altitude)
    base = horizon + (blue - horizon) * upper[..., None] + (sand - horizon) * lower[..., None]

    broad = horizontal_noise(rng, width, height, 16, 34)
    folds = horizontal_noise(rng, width, height, 39, 57)
    wisps = horizontal_noise(rng, width, height, 106, 146)
    shaping = 0.63 * broad + 0.26 * folds + 0.11 * wisps
    band = smoothstep(.025, .22, altitude) * (1 - smoothstep(.64, .91, altitude))
    bank = smoothstep(.535, .76, shaping) * band
    # The top edge of the painted banks is warmer than their lightly shaded base.
    rim = smoothstep(-.08, .13, np.roll(shaping, 4, axis=0) - np.roll(shaping, -4, axis=0))
    cloud = np.array([180, 193, 200]) + (np.array([249, 238, 217]) - [180, 193, 200]) * rim[..., None]
    sky = base + (cloud - base) * bank[..., None] * .92
    sky += rng.uniform(-.62, .62, (height, width, 1))
    save_rgb(sky, SKY / "kartli_clouds.webp", quality=93)


def cathedral_slice(x, y, z):
    """Hand-placed falloffs in metres, matching the interior builder's local axes."""
    day = np.zeros_like(x)
    wax = np.zeros_like(x)
    shade = np.zeros_like(x)

    def pool(cx, cy, cz, rx, ry, rz):
        distance = ((x-cx)/rx)**2 + ((y-cy)/ry)**2 + ((z-cz)/rz)**2
        return np.maximum(1 - distance, 0)**2

    def foot(cx, cz, width, depth, reach):
        dx = np.maximum(abs(x-cx) - width/2, 0)
        dz = np.maximum(abs(z-cz) - depth/2, 0)
        return np.exp(-(dx*dx + dz*dz + y*y) / reach**2)

    # Diffuse sky below the drum and light spilling from the east and west windows.
    day += .36 * pool(0, 19, -2, 13, 28, 19)
    day += .38 * pool(0, 24, -2, 11, 14, 11)
    day += .55 * pool(0, 5.6, -24, 6, 8, 7)
    day += .35 * pool(0, 13.8, -20.8, 8, 9, 8)
    day += .19 * pool(0, 6.5, -14, 9, 10, 6)
    day += .85 * pool(0, 8, 23.75, 5, 10, 6)
    day += .36 * pool(0, 0, 18, 3.8, 5, 7)
    for side in (-1, 1):
        for cz in (-18, -11, 7, 16, 21, *([-2] if side < 0 else [-3.7, -.3])):
            day += .88 * pool(side*11.75, 8.45, cz, 4, 6, 3.4)
            day += .29 * pool(side*9.8, 4, cz, 5, 9, 3.2)
            day += .36 * pool(side*8.1, 0, cz-1, 4.5, 3.7, 2.4)
        for cz in (-13, 9, 17):
            day += .82 * pool(side*6.13, 11.4, cz, 5, 6, 4)
            day += .24 * pool(side*3, 5, cz, 6, 10, 4.7)
        day += .72 * pool(side*11.65, 14, -2, 6, 6, 5)
        wax += .62 * pool(side*9.06, 1.85, -21.52, 3.6, 4.6, 4)
        wax += .54 * pool(side*9.06, 3.2, -23.7, 3, 4.1, 3)
        wax += .20 * pool(side*6, 3, 4, 3, 4.8, 4)
        shade += foot(side*9.06, -21.7, 1.32, .96, .46)
        for cz in (-8, 4, 14):
            shade += foot(side*6, cz, 2.05, 2.05, .73)
            shade += .32 * foot(side*6, cz, 2.05, 2.05, 1.8)

    for cx, cz in [(-4.27, 15.62), (4.4, -10.75), (8.13, 5.2)]:
        wax += .65 * pool(cx, 1.36, cz, 2.8, 3.2, 2.8)
        shade += foot(cx, cz, .32, .32, .34)
    wax += .42 * pool(0, 1.8, -19.03, 4, 4, 4)
    wax += .28 * pool(-2.35, 4.98, -12.4, 4.8, 5, 4.8)
    wax += .40 * pool(4.65, 2, 8.4, 4.7, 5, 5)
    wax += .52 * pool(8, 2, 11.35, 3, 4, 3)
    wax += .26 * pool(0, 7.4, 17.2, 6, 7, 6)
    wax += .20 * pool(0, 9, -1.5, 7, 7, 7)

    # Screen tapers and oil lamps, the pre-altar cross, desk and reserved seat.
    for side in (-1, 1):
        wax += .54 * pool(side*2.08, 1.28, -13.83, 2.32, 2.43, 2.72)
    wax += .54 * pool(-3.34, .35, -11.191, 1.45, 1.52, 1.25)
    wax += .36 * pool(0, 1.18, -13.8, 2.15, 2.13, 2.2)
    wax += .49 * pool(4.65, 1.26, 10.38, 1.45, 1.93, 1.6)
    for base in [(-4.42, -12.72, .87, .76, .49), (3.18, -12.48, .69, .56, .41),
                 (-4.07, -8, 1.48, 1.48, .64), (4.65, 10.31, .38, .33, .38)]:
        shade += foot(*base)

    # Contact at the shrine, throne, chapel, well, font, sanctuary and perimeter.
    for base in [(4.65, 8.4, 3, 3, .7), (3.87, 5.56, 2.24, 2.14, .53),
                 (10.01, 11.35, 3.72, 4.44, .74), (9.06, -17.2, 1.2, 1.2, .52),
                 (3.38, 21.88, 1.32, 1.32, .56), (0, -19.6, 2.2, 1.45, .58)]:
        shade += foot(*base)
    edge = np.minimum(11.75 - abs(x), np.minimum(z + 24, 23.75 - z))
    shade += .81 * np.exp(-(np.maximum(0, edge)**2 + y*y) / .60**2)
    gallery = smoothstep(6, 9, abs(x)) * smoothstep(np.where(x < 0, 9.56, 13.76), 16, z)
    shade += .60 * gallery * (1 - smoothstep(4.8, 5.4, y))
    return np.stack([day, wax, shade], axis=2)


def build_cathedral_lightmap():
    # 8 by 4 slices. Quadratic height spacing keeps the finest detail at floor level.
    # Match baked_stone_light.gdshader and keep all three data channels independent.
    z, x = np.mgrid[-25.2:24.2:256j, -12.4:12.4:128j]
    atlas = np.empty((1024, 1024, 3), dtype=np.uint8)
    for index in range(32):
        row, col = divmod(index, 8)
        data = cathedral_slice(x, index**2 / 31, z)
        atlas[row*256:(row+1)*256, col*128:(col+1)*128] = np.rint(np.clip(data, 0, 1)*255)
    Image.fromarray(atlas).save(INTERIOR / "indirect_lightmap.webp", lossless=True)


if __name__ == "__main__":
    build_sky()
    build_cathedral_lightmap()
