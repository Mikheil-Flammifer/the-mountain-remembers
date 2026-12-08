"""Paint clean joints and reinforce the exterior ornament recorded by the scan."""

import numpy as np
from scipy.ndimage import gaussian_filter
from style_svetitskhoveli import pad_nearest, smoothstep


def relief_tone(depth, occupied):
    # Opposite neighbours cancel a flat wall's slope. A positive difference
    # marks sheltered masonry between two protrusions in the scanned profile.
    field = gaussian_filter(pad_nearest(depth, occupied), 1.25)
    shelter = np.zeros_like(field)
    for reach, weight in ((4, 11.0), (10, 10.0), (20, 6.0)):
        contact = np.zeros_like(field)
        for axis in (0, 1):
            forward = np.roll(field, reach, axis)
            backward = np.roll(field, -reach, axis)
            supported = (
                occupied
                & np.roll(occupied, reach, axis)
                & np.roll(occupied, -reach, axis)
            )
            span = np.minimum(forward, backward) - field
            contact = np.maximum(
                contact,
                weight * smoothstep(0.027, 0.20 + reach * 0.012, span) * supported,
            )
        shelter = np.maximum(shelter, contact)
    return gaussian_filter(pad_nearest(shelter, occupied), 0.8)


def finish_east_gable(atlas):
    # The stone fan and central window are visible in both the scan and the
    # east elevation photograph. These masks follow their positions in the atlas.
    box = (800, 1427, 948, 1716)
    x0, y0, x1, y1 = box
    y, x = np.mgrid[y0:y1, x0:x1].astype(np.float32) + 0.5
    u, v = x - 874.0, 1491.5 - y
    radius = np.hypot(u, v)
    angle = np.arctan2(v, u)
    rays = np.cos((angle - 0.065) * 18)
    fan = smoothstep(13, 19, radius) * (1 - smoothstep(40, 51, radius))
    fan *= smoothstep(0.08, 0.24, angle) * (1 - smoothstep(2.81, 3.10, angle))
    ribs = np.clip(rays, 0, 1) ** 2
    channels = np.clip(-rays, 0, 1) ** 2
    crown = (7.5 * ribs - 7.5 * channels) * fan
    crown += 7.5 * np.exp(-(((radius - 47.0) / 1.65) ** 2)) * smoothstep(1, 9, v)
    crown -= 5.5 * np.exp(-(((radius - 49.5) / 1.6) ** 2)) * smoothstep(1, 9, v)
    # A little rose limestone separates the central window's cut stone from
    # the ochre wall. Keep the inset mullions and aperture from the scan.
    outer = (1 - smoothstep(22, 28, np.abs(x - 871))) * smoothstep(1585, 1593, y)
    outer *= 1 - smoothstep(1690, 1700, y)
    inner = smoothstep(10, 14, np.abs(x - 871)) + 1 - smoothstep(1600, 1615, y)
    inner += smoothstep(1681, 1689, y)
    pink_stone = outer * np.clip(inner, 0, 1)
    surface = atlas[y0:y1, x0:x1]
    surface += crown[..., None] * [1.0, 0.94, 0.8]
    surface += pink_stone[..., None] * [13, -3, -6]


def paint_north_door(atlas):
    # Recover the two ashlar bands around the existing doorway. The arc is
    # fitted to the scan's spring points rather than replacing the relief.
    x0, y0, x1, y1 = 1705, 768, 1796, 879
    y, x = np.mgrid[y0:y1, x0:x1].astype(np.float32) + 0.5
    u = x - 1750.5
    rise = np.maximum(0, 821 - y) * 0.80
    edge = np.hypot(u, rise) - 33.0
    arch = 10.0 * np.exp(-(((edge - 0.6) / 1.45) ** 2))
    arch -= 9.0 * np.exp(-(((edge + 1.1) / 1.85) ** 2))
    arch += 7.0 * np.exp(-(((edge - 5.5) / 1.9) ** 2))
    joint = np.arctan2(rise, u) * (13.0 / np.pi)
    groove = np.exp(-(((joint - np.rint(joint)) / 0.070) ** 2))
    arch -= 12 * groove * ((edge > 1) & (edge < 6)) * smoothstep(2, 5, rise)
    arch *= 1 - smoothstep(870, 879, y)
    atlas[y0:y1, x0:x1] += arch[..., None] * [1, 0.94, 0.8]

    # Place dark oak in the visible aperture so the jambs keep their shape.
    x0, y0, x1, y1 = 1734, 815, 1767, 882
    y, x = np.mgrid[y0:y1, x0:x1].astype(np.float32) + 0.5
    edge_left = 1736.4 + np.clip((y - 819) * 0.036, 0, 2)
    coverage = smoothstep(0.0, 1.45, x - edge_left)
    coverage *= smoothstep(0.0, 1.25, 1764.4 - x) * smoothstep(816, 821, y)
    board = (x - 1736.0) / 4.6
    seams = np.exp(-(((board - np.rint(board)) / 0.09) ** 2))
    grain = np.sin(x * 5.7 + 0.54 * np.sin(y / 8.7)) * 2
    pigment = 3.3 * np.sin(np.floor(board) * 2.13) + grain
    falloff = 10 * smoothstep(822, 848, y) - 7 * smoothstep(859, 879, y)
    wood = np.array([80, 61, 42]) + (pigment + falloff - 16 * seams)[..., None]
    # Forged strap hinges and a small pull ring sit on the leaves.
    strap = np.maximum(
        1 - smoothstep(0.95, 1.65, np.abs(y - 835.5)),
        1 - smoothstep(0.95, 1.65, np.abs(y - 860.5)),
    )
    strap *= smoothstep(4.2, 5.6, np.abs(x - 1750.5))
    ring = np.exp(-(((np.hypot(x - 1752.8, y - 848.0) - 1.2) / 0.43) ** 2))
    metal = np.array([50, 46, 40]) + (ring * 30 + grain)[..., None]
    hardware = np.maximum(strap, ring)[..., None]
    wood = wood * (1 - hardware) + metal * hardware
    panel = atlas[y0:y1, x0:x1]
    panel += (wood - panel) * coverage[..., None]
