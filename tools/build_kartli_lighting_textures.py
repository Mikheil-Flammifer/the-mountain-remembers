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


def ellipsoid(x, z, cx, cz, rx, rz, angle=0.0):
    dx, dz = x - cx, z - cz
    c, s = np.cos(angle), np.sin(angle)
    return np.exp(-2.2 * (((c * dx + s * dz) / rx) ** 2 + ((c * dz - s * dx) / rz) ** 2))


def build_cathedral_lightmap():
    # Match the shader's local-space footprint: x from -12.4 to 12.4 and
    # z from -25.2 to 24.2. The same texture lights the floor and lower walls.
    z, x = np.mgrid[-25.2:24.2:768j, -12.4:12.4:384j]
    daylight = np.zeros_like(x)
    wax = np.zeros_like(x)
    contact = np.zeros_like(x)
    for (cx, cz, rx, rz, angle, strength) in [
        (-1.0, -18.8, 1.25, 4.0, .22, .65),
        (-2.7, -14.2, 1.58, 5.4, .38, .42),
        (1.55, .5, 3.8, 5.8, -.38, .49),
        (-2.4, 7.5, 2.45, 6.2, .32, .38),
        (5.7, 15.8, 2.8, 4.0, .48, .25),
    ]:
        daylight += strength * ellipsoid(x, z, cx, cz, rx, rz, angle)
    for cx, cz in [(-4.27, 15.62), (4.4, -10.75), (8.13, 5.2)]:
        wax += ellipsoid(x, z, cx, cz, 2.55, 2.7) * .72
        contact += ellipsoid(x, z, cx, cz, .48, .48) * .51
    for cz in [-8, 4, 14]:
        for cx in [-6, 6]:
            contact += ellipsoid(x, z, cx, cz, 1.56, 1.56) * .74
    # The plinth grounds the painted shrine in the south nave.
    contact += .60 * np.exp(-((x-4.65)/1.78)**4 - ((z-8.4)/1.78)**4)
    edge = np.clip((abs(x) - 10.7) / 1.45, 0, 1)
    contact = np.maximum(contact, .4 * edge)
    # R is daylight, G is wax bounce, B is contact occlusion. Keep them data
    # channels rather than applying an sRGB conversion in the room shader.
    data = np.stack([daylight, wax, contact], axis=2) * 255
    save_rgb(data, INTERIOR / "indirect_lightmap.webp", quality=97)


if __name__ == "__main__":
    build_sky()
    build_cathedral_lightmap()
