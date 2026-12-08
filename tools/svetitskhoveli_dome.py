"""Scan-fitted central drum, conical roof and finial.

The 16 bays are visible in the cylindrical projection of the archived scan.
Profiles and height coordinates below are in cathedral-local metres.
"""

from itertools import pairwise

import numpy as np

CENTER = (-0.73, -1.30)
BAYS = 16
DRUM_RADIUS = 6.20
PHASE = np.deg2rad(6.25)
TOWER_BASE = 25.05
DRUM_BOTTOM = 29.40
DRUM_TOP = 35.33
STONE_RINGS = (
    (TOWER_BASE, 6.25),
    (27.18, 6.26),
    (29.02, 6.24),
    (29.13, 6.38),
    (29.29, 6.34),
    (29.40, DRUM_RADIUS),
)
CORNICE_RINGS = (
    (35.33, DRUM_RADIUS),
    (35.61, 6.29),
    (36.54, 6.27),
    (36.79, 6.39),
    (37.08, 6.44),
    (37.34, 6.65),
    (37.56, 6.61),
)
ROOF_RINGS = (
    (37.56, 6.61),
    (38.15, 6.32),
    (41.0, 4.69),
    (45.2, 2.32),
    (48.45, 0.49),
    (49.16, 0.125),
)
# Tile samples for the shared cathedral atlas, with space for mip gutters.
DRUM_TILE = (1030, 2308, 126, 141)
ROOF_TILE = (1177, 2308, 106, 141)
FINIAL_TILE = (1300, 2310, 15, 15)


def radial(angle, radius, height):
    limit = max(0.0, (height - 37.56) / (49.16 - 37.56))
    return (
        CENTER[0] + 0.31 * limit + radius * np.cos(angle),
        height,
        CENTER[1] + radius * np.sin(angle),
    )


def tile_coordinates(tile, u, v):
    left, top, width, height = tile
    return left + width * u, top + height * (1 - v)


def build_dome(face, distant=False):
    for bay in range(BAYS):
        center = PHASE + bay * 2 * np.pi / BAYS
        left, right = center - np.pi / BAYS, center + np.pi / BAYS
        outward = np.array([np.cos(center), 0.0, np.sin(center)])
        half = DRUM_RADIUS * np.sin(np.pi / BAYS)
        # Return an in-plane position across a single side of the drum.
        origin = np.asarray(radial(center, DRUM_RADIUS * np.cos(np.pi / BAYS), 0))
        tangent = np.array([-np.sin(center), 0.0, np.cos(center)])

        def panel(x, y, inset=0.0, origin=origin, tangent=tangent, outward=outward):
            return origin + tangent * x - inset * outward + [0.0, y, 0.0]

        def drum_face(points, normal, half=half):
            world = [panel(*point) for point in points]
            texels = [
                tile_coordinates(
                    DRUM_TILE,
                    0.5 + point[0] / (2 * half),
                    (point[1] - TOWER_BASE) / (37.56 - TOWER_BASE),
                )
                for point in points
            ]
            face(world, normal, "dome", aligned=True, texels=texels)

        if distant:
            # At far-LOD distance the 38 cm reveal is represented by its baked shadow.
            drum_face(
                [
                    (-half, DRUM_BOTTOM, 0),
                    (half, DRUM_BOTTOM, 0),
                    (half, DRUM_TOP, 0),
                    (-half, DRUM_TOP, 0),
                ],
                outward,
            )
        else:
            build_drum_bay(drum_face, outward, tangent, half)
        for profile, is_roof in (
            (STONE_RINGS, False),
            (CORNICE_RINGS, False),
            (ROOF_RINGS, True),
        ):
            tile = ROOF_TILE if is_roof else DRUM_TILE
            low, high = (37.56, 49.16) if is_roof else (TOWER_BASE, 37.56)
            for (h0, r0), (h1, r1) in pairwise(profile):
                points = [
                    radial(left, r0, h0),
                    radial(right, r0, h0),
                    radial(right, r1, h1),
                    radial(left, r1, h1),
                ]
                texels = [
                    tile_coordinates(tile, u, (y - low) / (high - low))
                    for u, y in ((0, h0), (1, h0), (1, h1), (0, h1))
                ]
                face(points, outward, "dome", aligned=True, texels=texels)
    # The small metal cross stays inside the original landmark culling bounds.
    for low, high, width in ((49.14, 50.02, 0.10), (49.66, 49.75, 0.63)):
        build_finial_bar(face, low, high, width)


def build_drum_bay(face, outward, tangent, half):
    radius, spring, sill = 0.34, 33.72, 29.85
    inset = 0.38

    def rectangle(left, right, bottom, top, depth=0.0):
        face(
            [
                (left, bottom, depth),
                (right, bottom, depth),
                (right, top, depth),
                (left, top, depth),
            ],
            outward,
        )

    rectangle(-half, -radius, DRUM_BOTTOM, DRUM_TOP)
    rectangle(radius, half, DRUM_BOTTOM, DRUM_TOP)
    rectangle(-radius, radius, DRUM_BOTTOM, sill)
    rectangle(-radius, radius, sill, spring, inset)
    for x, normal in ((-radius, tangent), (radius, -tangent)):
        face(
            [(x, sill, 0), (x, sill, inset), (x, spring, inset), (x, spring, 0)], normal
        )
    face(
        [
            (-radius, sill, 0),
            (radius, sill, 0),
            (radius, sill, inset),
            (-radius, sill, inset),
        ],
        [0, 1, 0],
    )

    curve = [
        (-radius * np.cos(angle), spring + radius * np.sin(angle))
        for angle in np.linspace(0, np.pi, 5)
    ]
    for (x0, y0), (x1, y1) in pairwise(curve):
        face([(x0, y0, 0), (x1, y1, 0), (x1, DRUM_TOP, 0), (x0, DRUM_TOP, 0)], outward)
        face(
            [(x0, y0, 0), (x0, y0, inset), (x1, y1, inset), (x1, y1, 0)],
            -tangent * (x0 + x1) + [0, -1, 0],
        )
        face([(x0, y0, inset), (x1, y1, inset), (0, spring, inset)], outward)


def build_finial_bar(face, bottom, top, width):
    x, _, z = radial(0, 0, 49.16)
    corners = [
        (x - width / 2, z - 0.052),
        (x + width / 2, z - 0.052),
        (x + width / 2, z + 0.052),
        (x - width / 2, z + 0.052),
    ]
    texels = [
        tile_coordinates(FINIAL_TILE, u, v) for u, v in ((0, 0), (1, 0), (1, 1), (0, 1))
    ]
    for (ax, az), (bx, bz) in pairwise(corners + corners[:1]):
        face(
            [(ax, bottom, az), (bx, bottom, bz), (bx, top, bz), (ax, top, az)],
            [(ax + bx) / 2 - x, 0, (az + bz) / 2 - z],
            "dome",
            aligned=True,
            texels=texels,
        )
    face(
        [(xx, top, zz) for xx, zz in corners],
        [0, 1, 0],
        "dome",
        aligned=True,
        texels=texels,
    )


def without_dome(position, triangles):
    points = position[triangles]
    center = points.mean(axis=1)
    radius = np.hypot(center[:, 0] - CENTER[0], center[:, 2] - CENTER[1])
    return triangles[~((center[:, 1] > 27.4) & (radius < 7.15))]


def paint_dome(atlas, ashlar):
    # Unfolded drum bay. The joints and colours match the lower masonry.
    rng = np.random.default_rng(1657)
    for tile in (DRUM_TILE, ROOF_TILE, FINIAL_TILE):
        left, top, width, height = tile
        y, x = np.mgrid[-5 : height + 5, -5 : width + 5].astype(float)
        u = np.clip((x + 0.5) / width, 0, 1)
        v = 1 - np.clip((y + 0.5) / height, 0, 1)
        if tile == DRUM_TILE:
            h = TOWER_BASE + v * (37.56 - TOWER_BASE)
            stone_x = (u - 0.5) * 2.42
            grain = rng.normal(0, 0.7, size=x.shape)
            joint, arris, pigment, _, _ = ashlar(stone_x, h, grain, rng)
            finish = -12 * joint + 4 * arris + pigment + grain
            finish += 8 * np.exp(-(((np.abs(stone_x) - 0.53) / 0.08) ** 2))
            for line in (29.04, 29.30, 35.52, 36.69, 37.34):
                finish += 11 * np.exp(-(((h - line - 0.07) / 0.092) ** 2))
                finish -= 14 * np.exp(-(((h - line + 0.09) / 0.088) ** 2))
            aperture = np.hypot(stone_x, np.maximum(0, h - 33.72)) - 0.34
            deep = np.clip(-aperture * 35, 0, 1) * np.clip((h - 29.85) * 19, 0, 1)
            finish -= 86 * deep
            rgb = np.array([165, 144, 114]) + finish[..., None] * [1, 0.91, 0.77]
        elif tile == ROOF_TILE:
            # Lead-coloured standing seams and soft streaks from the cornice.
            seam = np.exp(-(((u - 0.028) / 0.019) ** 2))
            seam += np.exp(-(((u - 0.52) / 0.024) ** 2))
            groove = np.exp(-(((u - 0.061) / 0.019) ** 2))
            groove += np.exp(-(((u - 0.565) / 0.022) ** 2))
            stain = np.sin(34 * u + 2.2 * v) + 0.33 * np.sin(77 * u)
            finish = 12 * seam - 12 * groove + 5 * stain + 6 * v
            rgb = np.array([115, 108, 100]) + finish[..., None] * [1, 0.96, 0.89]
        else:
            rgb = np.broadcast_to([169, 135, 74], (*u.shape, 3))
        atlas[top - 5 : top + height + 5, left - 5 : left + width + 5] = np.clip(
            rgb, 0, 255
        )
