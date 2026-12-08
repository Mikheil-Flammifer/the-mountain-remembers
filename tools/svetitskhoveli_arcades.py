"""Source-fitted upper nave walls and recessed arches at the west roof junction.

The archived scan gives the eave, ridge and bay positions in game metres.
These profiles are shared across the three existing detail levels.
"""

from itertools import pairwise

import numpy as np

NAVE_START = 6.78
NAVE_END = 22.48
NAVE_WIDTH = 5.95
NAVE_EAVE = 23.02
NAVE_RIDGE = 27.78
ARC_BASE = 16.2
ARC_SPRING = 19.04
ARC_BAYS = ((8.88, 1.68), (13.37, 1.74), (18.08, 1.82))


def build_arcades(face):
    for sign in (-1, 1):
        build_arcade_side(face, sign)


def build_arcade_side(face, sign):
    wall = sign * NAVE_WIDTH
    back = sign * (NAVE_WIDTH - 0.94)
    outside = [0, 0, sign]

    def strip(left, right, bottom, top, z=wall, panel="nave_wall"):
        face(
            [
                (left, bottom, z),
                (right, bottom, z),
                (right, top, z),
                (left, top, z),
            ],
            outside,
            panel,
        )

    last = NAVE_START
    for center, radius in ARC_BAYS:
        left, right = center - radius, center + radius
        strip(last, left, ARC_BASE, NAVE_EAVE)
        # Recessed lower wall and the two return jambs. The arch ceiling and
        # its backing follow the same curve so there are no irregular openings.
        strip(left, right, ARC_BASE, ARC_SPRING, back, "nave_recess")
        for x, facing in ((left, 1), (right, -1)):
            face(
                [
                    (x, ARC_BASE, wall),
                    (x, ARC_BASE, back),
                    (x, ARC_SPRING, back),
                    (x, ARC_SPRING, wall),
                ],
                [facing, 0, 0],
                "nave_recess",
            )

        arc = [
            (center - np.cos(a) * radius, ARC_SPRING + np.sin(a) * radius)
            for a in np.linspace(0, np.pi, 9)
        ]
        for (x0, y0), (x1, y1) in pairwise(arc):
            face(
                [
                    (x0, y0, wall),
                    (x1, y1, wall),
                    (x1, NAVE_EAVE, wall),
                    (x0, NAVE_EAVE, wall),
                ],
                outside,
                "nave_wall",
            )
            face(
                [(x0, y0, wall), (x0, y0, back), (x1, y1, back), (x1, y1, wall)],
                [2 * center - x0 - x1, -1, 0],
                "nave_recess",
            )
            face(
                [(x0, y0, back), (x1, y1, back), (center, ARC_SPRING, back)],
                outside,
                "nave_recess",
            )
        last = right
    strip(last, NAVE_END, ARC_BASE, NAVE_EAVE)

    # A real stone fascia ties the nave roof to the west gable all the
    # way across the original ragged edge.
    edge = sign * (NAVE_WIDTH + 0.18)
    strip(NAVE_START, NAVE_END + 0.15, NAVE_EAVE - 0.22, NAVE_EAVE + 0.13, edge)
    face(
        [
            (NAVE_START, NAVE_EAVE - 0.22, wall),
            (NAVE_END, NAVE_EAVE - 0.22, wall),
            (NAVE_END, NAVE_EAVE - 0.22, edge),
            (NAVE_START, NAVE_EAVE - 0.22, edge),
        ],
        [0, -1, 0],
        "nave_wall",
    )


def retained_scan_triangles(position, triangles):
    """Keep the rest of the scan and remove the replaced upper nave surfaces."""
    points = position[triangles]
    center = points.mean(axis=1)
    scan_x = center[:, 0]
    distance_to_axis = np.abs(center[:, 2] - 0.044 * (scan_x - 16.0))
    replaces_nave = (scan_x >= NAVE_START + 0.32) & (center[:, 1] > 16.65)
    replaces_nave &= distance_to_axis < 7.10
    return triangles[~replaces_nave]


def paint_arcade(rgb, u, y, name):
    for center, radius in ARC_BAYS:
        offset = u - center
        rise = np.maximum(0, y - ARC_SPRING)
        edge = np.hypot(offset, rise) - radius
        if name == "nave_wall":
            ring = 13.0 * np.exp(-(((edge - 0.14) / 0.068) ** 2))
            ring -= 11.0 * np.exp(-(((edge - 0.035) / 0.070) ** 2))
            wedge = np.arctan2(rise, offset) * (11.0 / np.pi)
            joint = np.exp(-(((wedge - np.rint(wedge)) / 0.052) ** 2))
            ring -= 13 * joint * ((edge > 0.035) & (edge < 0.23)) * (rise > 0.06)
            rgb += ring[..., None]
        else:
            # Slate-dark slit window on the stone at the back of each bay.
            opening = np.hypot(offset, np.maximum(0, y - 19.18)) - 0.235
            opening = np.maximum(opening, 17.17 - y)
            mask = np.clip(-opening * 34, 0, 1)
            rgb -= mask[..., None] * [67, 59, 49]
    if name == "nave_recess":
        rgb *= (0.69 + 0.13 * np.clip((20.92 - y) / 4, 0, 1))[..., None]
    else:
        lip = 17 * np.exp(-(((y - 22.99) / 0.09) ** 2))
        lip -= 15 * np.exp(-(((y - 22.77) / 0.09) ** 2))
        rgb += lip[..., None]
