"""Measured eastern nave slopes, aisle returns and narrow arcade windows."""

from itertools import pairwise

import numpy as np

EAST_END = -23.55
CROSSING = -8.35
EAVE = 23.38
RIDGE = 28.68
HALF_ROOF = 7.08
WINDOWS = (-21.10, -18.55, -15.95, -13.35, -10.75)
EAST_TILE = (1332, 2308, 247, 138)


def ridge_z(x):
    return -2.48 + 0.078 * (x - EAST_END)


def build_east_roofs(face):
    for side in (-1, 1):
        outward = [0, 0, side]
        build_east_side(face, side)

        def point(x, height, offset, side=side):
            return (x - 0.034 * offset * side, height, ridge_z(x) + side * offset)

        lip = HALF_ROOF + 0.16
        face(
            [
                point(EAST_END, EAVE + 0.12, lip),
                point(CROSSING, EAVE + 0.12, lip),
                point(CROSSING, RIDGE - 0.34, 0),
                point(EAST_END, RIDGE, 0),
            ],
            [0, 1, side],
            "east_roof",
            aligned=True,
        )
        # Run the old slope beneath the crossing and the drum. The small
        # drop keeps its upper course clear of the main tile surface.
        lap_start, lap_end = CROSSING - 0.12, -5.00
        face(
            [
                point(lap_start, EAVE - 0.03, lip),
                point(lap_end, EAVE - 0.03, lip),
                point(lap_end, RIDGE - 0.50, 0),
                point(lap_start, RIDGE - 0.50, 0),
            ],
            [0, 1, side],
            "east_roof",
            aligned=True,
        )
        # The eave and return cover the torn orange edge of the scan.
        face(
            [
                point(EAST_END, EAVE - 0.26, lip),
                point(CROSSING, EAVE - 0.26, lip),
                point(CROSSING, EAVE + 0.12, lip),
                point(EAST_END, EAVE + 0.12, lip),
            ],
            outward,
            "east_wall",
            aligned=True,
        )
        face(
            [
                point(EAST_END, EAVE - 0.26, HALF_ROOF),
                point(CROSSING, EAVE - 0.26, HALF_ROOF),
                point(CROSSING, EAVE - 0.26, lip),
                point(EAST_END, EAVE - 0.26, lip),
            ],
            [0, -1, 0],
            "east_wall",
            aligned=True,
        )
        # Two low roof slopes meet the outer wall above their shallow courses.
        aisle_edge = 13.45 if side > 0 else 12.42
        aisle_start = -23.50
        aisle_end = -13.12
        valley_start = 17.55
        valley_end = 17.67
        outer_y = 13.91 if side > 0 else 14.12
        face(
            [
                point(aisle_start, outer_y, aisle_edge),
                point(aisle_end, outer_y, aisle_edge),
                point(aisle_end, valley_end, HALF_ROOF),
                point(aisle_start, valley_start, HALF_ROOF),
            ],
            [0, 1, side],
            "east_roof",
            aligned=True,
        )
        face(
            [
                point(aisle_start, outer_y - 0.25, aisle_edge),
                point(aisle_end, outer_y - 0.25, aisle_edge),
                point(aisle_end, outer_y, aisle_edge),
                point(aisle_start, outer_y, aisle_edge),
            ],
            outward,
            "east_aisle_eave",
            aligned=True,
        )


def build_east_side(face, side):
    sill, spring, radius = 17.88, 20.18, 0.43
    base = 16.48
    recess = 0.32
    outward = [0, 0, side]

    def point(x, y, inset=0.0):
        return (
            x - 0.034 * HALF_ROOF * side,
            y,
            ridge_z(x) + side * (HALF_ROOF - inset),
        )

    def rectangle(left, right, bottom, top, inset=0.0):
        face(
            [
                point(left, bottom, inset),
                point(right, bottom, inset),
                point(right, top, inset),
                point(left, top, inset),
            ],
            outward,
            "east_wall",
            aligned=True,
        )

    last = EAST_END
    for center in WINDOWS:
        left, right = center - radius, center + radius
        rectangle(last, left, base, EAVE)
        rectangle(left, right, base, sill)
        rectangle(left, right, sill, spring, recess)
        for x, sign in ((left, 1), (right, -1)):
            face(
                [
                    point(x, sill),
                    point(x, sill, recess),
                    point(x, spring, recess),
                    point(x, spring),
                ],
                [sign, 0, 0],
                "east_wall",
                aligned=True,
            )
        face(
            [
                point(left, sill),
                point(right, sill),
                point(right, sill, recess),
                point(left, sill, recess),
            ],
            [0, 1, 0],
            "east_wall",
            aligned=True,
        )
        arc = [
            (center - radius * np.cos(t), spring + radius * np.sin(t))
            for t in np.linspace(0, np.pi, 5)
        ]
        for (x0, y0), (x1, y1) in pairwise(arc):
            face(
                [point(x0, y0), point(x1, y1), point(x1, EAVE), point(x0, EAVE)],
                outward,
                "east_wall",
                aligned=True,
            )
            face(
                [
                    point(x0, y0),
                    point(x0, y0, recess),
                    point(x1, y1, recess),
                    point(x1, y1),
                ],
                [2 * center - x1 - x0, -1, 0],
                "east_wall",
                aligned=True,
            )
            face(
                [
                    point(x0, y0, recess),
                    point(x1, y1, recess),
                    point(center, spring, recess),
                ],
                outward,
                "east_wall",
                aligned=True,
            )
        last = right
    rectangle(last, CROSSING, base, EAVE)


def without_east_roofs(position, triangles):
    points = position[triangles]
    x, y, z = points.mean(axis=1).T
    run = (x > EAST_END + 0.34) & (x < CROSSING - 0.18)
    offset = np.abs(z - ridge_z(x))
    upper = (offset < HALF_ROOF + 0.44) & (y > 16.45)
    v1, v2 = points[:, 1] - points[:, 0], points[:, 2] - points[:, 0]
    normal = np.cross(v1, v2)
    slope = normal[:, 1] > 0.37 * np.linalg.norm(normal, axis=1)
    lower = (x < -13.36) & (offset >= HALF_ROOF - 0.2) & (y > 13.48) & slope
    return triangles[~(run & (upper | lower))]


def paint_east_wall(atlas, ashlar):
    left, top, width, height = EAST_TILE
    yy, xx = np.mgrid[-5 : height + 5, -5 : width + 5]
    x = -23.55 + (xx + 0.5) / 16
    y = 23.75 - (yy + 0.5) / 18
    rng = np.random.default_rng(1658)
    grain = rng.normal(0, 1.3, x.shape)
    joints, rim, tone, _, _ = ashlar(x, y, grain, rng)
    tone += -16 * joints + 5 * rim + grain
    tone += 12 * np.exp(-(((y - 23.37) / 0.095) ** 2))
    tone -= 13 * np.exp(-(((y - 23.13) / 0.075) ** 2))
    for center in WINDOWS:
        dx = x - center
        arch = np.hypot(dx, np.maximum(0, y - 20.18)) - 0.43
        opening = np.maximum(arch, 17.88 - y)
        tone -= 108 * np.clip(-opening * 23, 0, 1)
        tone += 10 * np.exp(-(((arch - 0.07) / 0.06) ** 2)) - 9 * np.exp(
            -(((arch - 0.19) / 0.07) ** 2)
        )
    rgb = np.array([167, 146, 118]) + tone[..., None] * [1, 0.94, 0.84]
    atlas[top - 5 : top + height + 5, left - 5 : left + width + 5] = np.clip(
        rgb, 0, 255
    )


# z tip and return, followed by the (left eave, ridge, right eave) profiles.
TRANSEPTS = (
    (
        -14.00,
        -4.45,
        ((-7.74, 22.94), (-0.48, 28.96), (6.75, 23.35)),
        ((-7.50, 23.12), (-0.71, 28.98), (6.78, 23.45)),
    ),
    (
        12.22,
        3.64,
        ((-8.55, 23.15), (-1.15, 28.42), (5.64, 23.20)),
        ((-8.45, 23.32), (-0.91, 28.91), (5.72, 23.20)),
    ),
)


def build_transept_roofs(face):
    for end, start, at_end, at_start in TRANSEPTS:
        direction = float(np.sign(end - start))
        for index in range(2):
            left, right = at_end[index : index + 2]
            first, last = at_start[index : index + 2]
            bounds = [
                (left[0], left[1], end),
                (right[0], right[1], end),
                (last[0], last[1], start),
                (first[0], first[1], start),
            ]
            face(bounds, [0, 1, 0], "transept_roof", aligned=True)
            lap_end = start - 1.30 * direction
            face(
                [
                    (first[0], first[1] - 0.12, start + 0.12 * direction),
                    (last[0], last[1] - 0.12, start + 0.12 * direction),
                    (last[0], last[1] - 0.12, lap_end),
                    (first[0], first[1] - 0.12, lap_end),
                ],
                [0, 1, 0],
                "transept_roof",
                aligned=True,
            )
            # A slim clay return closes the rake against the retained carving.
            face(
                [
                    bounds[0],
                    bounds[1],
                    (right[0], right[1] - 0.26, end),
                    (left[0], left[1] - 0.26, end),
                ],
                [0, 0, direction],
                "transept_roof",
                aligned=True,
            )
            # Connect the cleaned rake to the uneven crown of the original
            # gable. Use the same stone projection as that face.
            face(
                [
                    (left[0], left[1] - 0.24, end),
                    (right[0], right[1] - 0.24, end),
                    (right[0], right[1] - 1.24, end),
                    (left[0], left[1] - 1.24, end),
                ],
                [0, 0, direction],
                "transept_closure",
                aligned=True,
            )


def without_transept_roofs(position, triangles):
    vertices = position[triangles]
    x, y, z = vertices.mean(axis=1).T
    normal = np.cross(vertices[:, 1] - vertices[:, 0], vertices[:, 2] - vertices[:, 0])
    slope = normal[:, 1] > 0.42 * np.linalg.norm(normal, axis=1)
    replace = np.zeros(len(triangles), dtype=bool)
    for end, start, at_end, at_start in TRANSEPTS:
        progress = (z - start) / (end - start)
        depth = np.clip(progress, 0, 1)
        end_profile = np.asarray(at_end)
        start_profile = np.asarray(at_start)
        section = start_profile + depth[:, None, None] * (end_profile - start_profile)
        left, ridge, right = section.transpose(1, 2, 0)
        height = np.where(
            x < ridge[0],
            left[1] + (ridge[1] - left[1]) * (x - left[0]) / (ridge[0] - left[0]),
            right[1] + (ridge[1] - right[1]) * (right[0] - x) / (right[0] - ridge[0]),
        )
        within = (progress > 0.025) & (progress < 0.99)
        within &= (x > left[0] + 0.11) & (x < right[0] - 0.11)
        replace |= within & (np.abs(y - height) < 0.94) & slope
    return triangles[~replace]


# The carved façade uses the scan's existing east-facing projection in the
# atlas, including its fan relief and rose window surround.
EAST_WALL_X = -23.34
EAST_BAYS_Z = (-7.45, 2.68)


def east_wall_x(z):
    return EAST_WALL_X - 0.052 * (z + 2.48)


def build_east_gable(face):
    wall_left, wall_right = ridge_z(EAST_END) - HALF_ROOF, ridge_z(EAST_END) + HALF_ROOF
    low, shoulder = 1.13, 17.55
    outward = [-1, 0, 0]

    def point(z, y, inset=0.0):
        return (east_wall_x(z) + inset, y, z)

    def wall(left, right, bottom, top, inset=0.0):
        face(
            [
                point(left, bottom, inset),
                point(right, bottom, inset),
                point(right, top, inset),
                point(left, top, inset),
            ],
            outward,
            "east_front",
            aligned=True,
        )

    for edge, wing, eave in ((wall_left, -14.75, 14.10), (wall_right, 10.96, 13.91)):
        face(
            [
                point(wing, low),
                point(edge, low),
                point(edge, shoulder),
                point(wing, eave),
            ],
            outward,
            "east_front",
            aligned=True,
        )

    # Continue the sanctuary walls around the corners until they meet the scan.
    # The new side roofs cover the top edge of both stone returns.
    for z, end_x, end_z, top, sign in (
        (-14.75, -20.36, -14.39, 14.12, -1),
        (10.96, -21.55, 11.16, 13.91, 1),
    ):
        face(
            [point(z, low), (end_x, low, end_z), (end_x, top, end_z), point(z, top)],
            [0, 0, sign],
            "east_return",
            aligned=True,
        )

    radius, spring, sill, recess = 1.50, 13.62, 2.07, 0.68
    cursor = wall_left
    for center in EAST_BAYS_Z:
        left, right = center - radius, center + radius
        wall(cursor, left, low, shoulder)
        wall(left, right, low, sill)
        wall(left, right, sill, spring, recess)
        for z, direction in ((left, 1), (right, -1)):
            face(
                [
                    point(z, sill),
                    point(z, sill, recess),
                    point(z, spring, recess),
                    point(z, spring),
                ],
                [0, 0, direction],
                "east_front",
                aligned=True,
            )
        face(
            [
                point(left, sill),
                point(right, sill),
                point(right, sill, recess),
                point(left, sill, recess),
            ],
            [0, 1, 0],
            "east_front",
            aligned=True,
        )
        arc = [
            (center - radius * np.cos(t), spring + radius * np.sin(t))
            for t in np.linspace(0, np.pi, 9)
        ]
        for (z0, y0), (z1, y1) in pairwise(arc):
            face(
                [
                    point(z0, y0),
                    point(z1, y1),
                    point(z1, shoulder),
                    point(z0, shoulder),
                ],
                outward,
                "east_front",
                aligned=True,
            )
            face(
                [
                    point(z0, y0),
                    point(z0, y0, recess),
                    point(z1, y1, recess),
                    point(z1, y1),
                ],
                [0, -1, 2 * center - z0 - z1],
                "east_front",
                aligned=True,
            )
            face(
                [
                    point(z0, y0, recess),
                    point(z1, y1, recess),
                    point(center, spring, recess),
                ],
                outward,
                "east_front",
                aligned=True,
            )
        cursor = right
    wall(cursor, wall_right, low, shoulder)
    wall(wall_left, wall_right, shoulder, EAVE + 0.05)
    face(
        [
            point(wall_left, EAVE + 0.05),
            point(wall_right, EAVE + 0.05),
            point(ridge_z(EAST_END), RIDGE - 0.06),
        ],
        outward,
        "east_front",
        aligned=True,
    )


def without_east_gable(position, triangles):
    points = position[triangles]
    x, y, z = points.mean(axis=1).T
    v1, v2 = points[:, 1] - points[:, 0], points[:, 2] - points[:, 0]
    normal = np.cross(v1, v2)
    head_on = normal[:, 0] < -0.37 * np.linalg.norm(normal, axis=1)
    replaced = (x < east_wall_x(z) + 0.66) | (head_on & (x < east_wall_x(z) + 1.11))
    replaced &= (z > -15.02) & (z < 11.28) & (y > 1.02)
    return triangles[~replaced]
