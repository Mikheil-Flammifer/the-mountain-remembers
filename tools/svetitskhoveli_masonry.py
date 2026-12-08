"""Bake the porch's limestone and clay finish into the older scan projections."""

import numpy as np
from scipy.ndimage import gaussian_filter, grey_opening
from style_svetitskhoveli import (
    SIZE,
    VIEWS,
    crop,
    face_norm,
    pad_nearest,
    project,
    raster,
    smoothstep,
)
from svetitskhoveli_relief import relief_tone
from svetitskhoveli_west_end import CLAY, LIMESTONE, ashlar


def unify_masonry(atlas, projections, reference, rng):
    position, uv, triangles = crop(*reference[:3])
    normals = face_norm(position, triangles)
    for spec, projection in zip(VIEWS, projections, strict=True):
        name, _, _, axis_depth, sign, us, uo, vs, vo, _ = spec
        if name != projection["projection"]:
            raise ValueError(
                f"Unexpected texture projection: {projection['projection']}"
            )
        box = projection["slot"]
        x0, y0, x1, y1 = box
        surface = atlas[y0:y1, x0:x1]
        _, depth, owner = raster(
            project(position, spec, SIZE, box),
            uv,
            triangles,
            reference[3],
            x1 - x0,
            y1 - y0,
        )
        y, x = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        u = ((x + 0.5) / SIZE - uo) / us
        height = depth * sign if name == "top" else ((y + 0.5) / SIZE - vo) / vs
        occupied = owner >= 0
        normal = pad_nearest(normals[np.maximum(owner, 0)], occupied)
        if name == "top":
            height = pad_nearest(height, occupied)
        # Give the roof its own colour at each view. Surface slope keeps the
        # yellow carved ledges and lower plinth from picking up the clay tint.
        up = np.maximum(0, normal[..., 1])
        clay_mask = smoothstep(0.32, 0.59, up) * smoothstep(5.4, 8.4, height)
        # Continuous roof fields survive this erosion and regrowth. Small
        # sloped window lips and ragged corners stay limestone.
        clay_mask = gaussian_filter(grey_opening(clay_mask, size=(7, 7)), 0.8)

        luma = surface @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
        broad = gaussian_filter(luma, 7.0)
        edge = luma - broad
        grain = np.clip(luma - gaussian_filter(luma, 1.2), -12, 12)
        # Compress baked exposure differences while leaving deep openings and
        # the carved surrounds readable under the game's directional light.
        tone = np.interp(
            luma,
            [0, 40, 70, 100, 130, 160, 205, 255],
            [-123, -88, -49, -25, -8, 0, 5, 9],
        )
        relief = 0.68 * np.clip(edge, -30, 27) + 0.42 * grain
        value = tone + relief - relief_tone(depth, occupied)
        stone = np.array(LIMESTONE) + value[..., None] * [1.0, 0.93, 0.81]
        # Stone courses are painted strongest on broad stretches of wall.
        # Chiselled edges, recesses and bands already carry scan detail.
        if name != "top":
            face_on = smoothstep(0.74, 0.95, normal[..., axis_depth] * sign)
            solid = smoothstep(94, 148, luma) * (1 - smoothstep(5, 15, np.abs(edge)))
            joint, arris, tint, _, _ = ashlar(u, height, grain / 12, rng)
            stone += ((-17 * joint + 5 * arris + 0.82 * tint) * solid * face_on)[
                ..., None
            ]
        age = np.clip((3.2 - height) / 3, 0, 1) * smoothstep(49, 128, luma)
        stone += age[..., None] * [-9, -6, -4]
        # Tone down sun-bleached scan flecks along the foundation.
        footing = (1 - smoothstep(1.22, 2.0, height)) * smoothstep(151, 201, luma)
        stone -= footing[..., None] * [21, 20, 16]

        # Carry the recorded tilework through to the porch's clay palette.
        tile_detail = 0.64 * np.clip(edge, -27, 25) + 0.24 * grain
        tile = np.array(CLAY) + (0.43 * tone + tile_detail)[..., None] * [1, 0.87, 0.78]
        surface[:] = stone * (1 - clay_mask[..., None]) + tile * clay_mask[..., None]
