"""Low-poly mouldings fitted to the carvings in the cathedral elevations."""

from itertools import pairwise

import numpy as np
from svetitskhoveli_arcades import ARC_BASE, ARC_BAYS, ARC_SPRING, NAVE_WIDTH
from svetitskhoveli_east_roofs import EAST_BAYS_Z, east_wall_x

# Reserved atlas patch shared by the projecting stone on every elevation.
CARVING_TILE = (2240, 1734, 204, 106)


def build_stonework(face, distant):
    def east(u, y, depth):
        return (east_wall_x(u) - depth, y, u)

    def west(u, y, depth):
        return (36.28 + depth, y, u)

    east_arches = (
        (EAST_BAYS_Z[0], 1.57, 13.62, 2.19),
        (EAST_BAYS_Z[1], 1.57, 13.62, 2.19),
    )
    edges = 8 if distant else 12
    for center, radius, spring, sill in east_arches:
        trim(
            face,
            east,
            arch(center, radius, spring, sill, edges),
            width=0.225,
            depth=0.29,
            aligned=True,
        )
    trim(
        face,
        west,
        arch(0, 2.76, 4.30, 1.19, 12),
        width=0.10,
        depth=0.27,
        material=0,
        aligned=False,
    )
    if distant:
        return

    trim(
        face,
        west,
        arch(0, 3.02, 4.30, 1.19, 12),
        width=0.105,
        depth=0.18,
        material=0,
        aligned=False,
    )

    # The rectangular rose limestone surround follows the surviving incision
    # around the slender centre window. The aperture itself stays clear.
    center = -2.68
    for radius, bottom, top, depth in (
        (1.22, 7.26, 12.52, 0.24),
        (1.43, 7.01, 12.74, 0.15),
    ):
        trim(
            face,
            east,
            [
                (center - radius, bottom, 1, 1),
                (center - radius, top, 1, -1),
                (center + radius, top, -1, -1),
                (center + radius, bottom, -1, 1),
                (center - radius, bottom, 1, 1),
            ],
            width=0.105,
            depth=depth,
            material=1,
            aligned=True,
        )

    # Fan, embracing hood and lower stem. The taper adds thickness in raking
    # light while the original pigment and finer incision remain in the atlas.
    center, height = -2.51, 18.81
    trim(
        face,
        east,
        arch(center, 2.68, height, 0, 14, legs=False),
        width=0.16,
        depth=0.30,
        aligned=True,
    )
    for angle in np.linspace(0.18, 2.96, 9):
        cu, sy = np.cos(angle), np.sin(angle)
        trim(
            face,
            east,
            [
                (center + radius * cu, height + radius * sy, -sy, cu)
                for radius in (0.51, 2.47)
            ],
            width=(0.065, 0.14),
            depth=0.23,
            aligned=True,
        )
    angle = np.linspace(0, 2 * np.pi, 13)
    trim(
        face,
        east,
        [
            (center + 0.40 * np.cos(a), height + 0.40 * np.sin(a), np.cos(a), np.sin(a))
            for a in angle
        ],
        width=0.12,
        depth=0.26,
        aligned=True,
    )
    trim(
        face,
        east,
        [(center, height - 0.97, 1, 0), (center, height - 0.43, 1, 0)],
        width=(0.08, 0.14),
        depth=0.21,
        aligned=True,
    )

    for sign in (-1, 1):

        def arcade(u, y, depth, sign=sign):
            return (u, y, sign * (NAVE_WIDTH + depth))

        # The arch edge already has a recessed vault. Give the bevel at its
        # outer arris a separate highlight that follows the wind-cut stone.
        for center, radius in ARC_BAYS:
            trim(
                face,
                arcade,
                arch(center, radius + 0.12, ARC_SPRING, ARC_BASE + 0.12, 8),
                width=0.09,
                depth=0.155,
                aligned=False,
            )


def arch(center, radius, spring, sill, edges, *, legs=True):
    curve = [
        (center + radius * np.cos(a), spring + radius * np.sin(a), np.cos(a), np.sin(a))
        for a in np.linspace(0, np.pi, edges + 1)
    ]
    if legs:
        curve = [(center + radius, sill, 1, 0), *curve, (center - radius, sill, -1, 0)]
    return curve


def trim(face, place, path, *, width, depth, aligned, material=0):
    # Three visible facets per segment. An embedded foot avoids open backs
    # and a pressed narrow crown reads clearly without extra edge loops.
    widths = (width, width) if np.isscalar(width) else width
    profile = ((-1, -0.045), (-0.55, depth), (0.55, depth), (1, -0.045))
    origin = np.asarray(place(0, 0, 0))
    outward = np.asarray(place(0, 0, 1)) - origin
    sections = []
    for index, (u, y, nu, ny) in enumerate(path):
        span = np.interp(index / (len(path) - 1), (0, 1), widths)
        sections.append(
            [
                place(u + cross * nu * span, y + cross * ny * span, dz)
                for cross, dz in profile
            ]
        )
    left, top, _, _ = CARVING_TILE
    for segment, (previous, following) in enumerate(pairwise(np.asarray(sections))):
        # Cycle different patches of grain between carved courses.
        u0 = left + 12 + (segment * 29) % 121
        u1 = u0 + min(np.linalg.norm(following[1] - previous[1]) * 19, 55)
        for facet, ((a, b), (c, d)) in enumerate(
            zip(pairwise(previous), pairwise(following), strict=True)
        ):
            v0 = top + 11 + material * 48 + 11 * facet
            face(
                [a, c, d, b],
                outward,
                "carving",
                aligned=aligned,
                texels=((u0, v0), (u1, v0), (u1, v0 + 11), (u0, v0 + 11)),
            )
    if np.allclose(sections[0], sections[-1]):
        return
    for index, neighbour in ((0, 1), (-1, -2)):
        section = sections[index]
        face(
            section,
            np.asarray(section[1]) - sections[neighbour][1],
            "carving",
            aligned=aligned,
            texels=[
                (left + u, top + v + material * 48)
                for u, v in ((13, 16), (20, 22), (36, 22), (43, 16))
            ],
        )


def paint_carving_stone(atlas, stone):
    left, top, width, height = CARVING_TILE
    y, x = np.mgrid[-5 : height + 5, -5 : width + 5]
    sample = np.asarray(stone, dtype=float)
    pigment = np.clip(
        sample[(y * 2 + x // 9) % stone.height, x % stone.width] - 128, -21, 21
    )
    hue = np.where((y < 53)[..., None], [160, 142, 112], [163, 128, 104])
    variation = 3.5 * np.sin(x * 0.14 + y * 0.16) + 2.2 * np.sin(x * 0.395 - 0.13 * y)
    rgb = hue + variation[..., None] * [1, 0.93, 0.83] + pigment * 0.42
    atlas[top - 5 : top + height + 5, left - 5 : left + width + 5] = np.clip(
        rgb, 0, 255
    )
