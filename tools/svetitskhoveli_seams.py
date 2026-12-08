"""Close the scan's ground and roof cuts in cathedral-local metres."""

from itertools import pairwise

import numpy as np
from svetitskhoveli_dome import CENTER

# Surveyed along the first intact masonry course. Keep the south doorway and
# the recessed north door clear. Each course is tucked under the visible scan.
FOUNDATIONS = (
    (
        1,
        (
            (-23.45, 10.94),
            (-18.76, 11.24),
            (-18.65, 12.00),
            (-6.30, 12.47),
            (-6.13, 12.42),
            (-5.90, 11.29),
            (-5.22, 11.01),
            (-4.20, 10.99),
            (-0.80, 11.16),
            (2.95, 11.66),
            (5.59, 11.65),
            (6.42, 11.41),
        ),
    ),
    (1, ((7.87, 11.63), (8.94, 11.96), (10.78, 12.12))),
    (
        -1,
        (
            (-22.48, -14.59),
            (-17.82, -14.63),
            (-17.30, -14.40),
            (-8.51, -14.23),
            (-5.00, -13.89),
            (-2.00, -13.54),
            (3.45, -13.31),
            (5.55, -13.09),
            (6.94, -12.68),
        ),
    ),
    (-1, ((8.89, -12.53), (10.57, -12.83), (11.16, -12.93))),
)


def build_foundations(face):
    for sign, run in FOUNDATIONS:
        top = 2.44 if sign > 0 else 2.10
        profile = (
            (0.94, 0.04),
            (1.45, 0.04),
            (1.56, -0.025),
            (top, -0.055),
            (top + 0.025, -0.29),
        )
        # This texture occupies the existing plinth tile; replay four metres
        # of masonry per span, with the visible joints carried round returns.
        for a, b in pairwise(np.asarray(run)):
            length = np.linalg.norm(b - a)
            count = int(np.ceil(length / 4.0))
            sections = np.linspace(a, b, count + 1)
            for start, end in pairwise(sections):
                width = np.linalg.norm(end - start) * 41
                for (lo, foot), (hi, rim) in pairwise(profile):
                    face(
                        [
                            (start[0], lo, start[1] + sign * foot),
                            (end[0], lo, end[1] + sign * foot),
                            (end[0], hi, end[1] + sign * rim),
                            (start[0], hi, start[1] + sign * rim),
                        ],
                        [0, 0.16, sign],
                        "plinth",
                        aligned=True,
                        texels=(
                            (2253, 1621 + (2.50 - lo) * 46),
                            (2253 + width, 1621 + (2.50 - lo) * 46),
                            (2253 + width, 1621 + (2.50 - hi) * 46),
                            (2253, 1621 + (2.50 - hi) * 46),
                        ),
                    )
        # Cap the ends of each run behind the adjoining wall or doorway jamb.
        for x, z, end in ((*run[0], -1), (*run[-1], 1)):
            face(
                [
                    (x, 0.94, z),
                    (x, 0.94, z - sign * 0.48),
                    (x, top, z - sign * 0.48),
                    (x, top, z - sign * 0.055),
                ],
                [end, 0, 0],
                "plinth",
                aligned=True,
                texels=((2253, 1693), (2274, 1693), (2274, 1639), (2253, 1639)),
            )


def without_ground_spikes(positions, triangles):
    points = positions[triangles]
    x, y, z = points.mean(axis=1).T
    # The hanging sheet on the southwest return has vertices joined to the
    # wall. Measure excess from the wall for every corner, not just the centre.
    contour = np.array(FOUNDATIONS[0][1])
    sides = np.interp(points[:, :, 0], contour[:, 0], contour[:, 1])
    reach = points[:, :, 2] - sides
    low = (y < 2.82) & (points[:, :, 1].max(axis=1) < 4.20)
    beyond_south = (x > -8.25) & (x < 6.15) & (z > 10.4)
    tear = (
        beyond_south & low & ((reach.max(axis=1) > 0.49) | (reach.mean(axis=1) > 0.23))
    )
    return triangles[~tear]


def recess_south_footing(positions):
    # Stretched vertices still attached to the wall can poke through the new
    # course. Tuck them behind the masonry and blend into the intact wall above.
    result = positions.copy()
    x, y, z = result.T
    contour = np.array(FOUNDATIONS[0][1])
    foot = np.interp(x, contour[:, 0], contour[:, 1])
    depth = np.interp(y, (1.8, 2.4, 2.55, 2.65), (0.13, 0.12, 0.05, 0))
    repair = (x > -6.1) & (x < 5.55) & (y < 2.65) & (z > 10.0)
    z[repair] = np.minimum(z[repair], (foot - depth)[repair])
    return result


def without_crossing_scraps(positions, triangles):
    points = positions[triangles]
    x, y, z = points.transpose(2, 0, 1)
    radii = np.hypot(x - CENTER[0], z - CENTER[1])
    under_drum = (radii.mean(axis=1) < 7.42) & (radii.max(axis=1) < 8.03)
    high = (y.min(axis=1) > 23.85) & (y.mean(axis=1) > 24.75)
    return triangles[~(under_drum & high)]


# From sections of the lower scanned roof. Where the cross-aisle pitch
# breaks, the west lean-to slopes down toward the outside of the church.
WEST_VALLEYS = (
    (
        1,
        5.39,
        7.43,
        (
            (5.28, 20.40, 20.25),
            (6.50, 19.73, 19.49),
            (8.44, 18.66, 18.54),
            (10.46, 17.62, 17.44),
            (10.46, 17.05, 16.32),
            (16.2, 17.03, 16.25),
            (22.44, 16.97, 16.18),
        ),
    ),
    (
        -1,
        5.59,
        7.91,
        (
            (5.85, 20.67, 20.53),
            (8.04, 19.52, 19.39),
            (10.4, 18.32, 18.23),
            (12.65, 17.18, 17.09),
            (12.65, 17.39, 16.54),
            (16.85, 17.13, 16.23),
            (22.44, 16.78, 15.95),
        ),
    ),
)


def build_lower_roof_seams(face):
    # Fit thin overlaps beneath the remaining courses so the new tiles show
    # only in the gap. Preserve the step between the two west aisle roofs.
    for sign, inner, outer, stations in WEST_VALLEYS:
        for (x0, top0, bottom0), (x1, top1, bottom1) in pairwise(stations):
            quad = (
                (x0, top0, sign * inner),
                (x1, top1, sign * inner),
                (x1, bottom1, sign * outer),
                (x0, bottom0, sign * outer),
            )
            outward = [0, 1, 0] if x0 != x1 else [np.sign(top0 - top1), 0, 0]
            roof_overlap(face, quad, offset=5.28, outward=outward)

    east_valleys = (
        (
            (-15.30, 17.34, 4.38),
            (-7.85, 19.93, 3.96),
            (-7.85, 18.94, 7.05),
            (-15.30, 15.92, 7.05),
        ),
        (
            (-14.42, 17.96, -8.02),
            (-7.22, 19.64, -7.11),
            (-7.22, 18.95, -9.17),
            (-14.42, 15.96, -10.42),
        ),
    )
    for quad in east_valleys:
        roof_overlap(face, quad, offset=quad[0][0], outward=[0, 1, 0])


def roof_overlap(face, quad, *, offset, outward):
    # Variable pitches produce a non-planar quad. Give each triangle a
    # correct lighting normal and keep the atlas coordinates continuous.
    for indices in ((0, 1, 2), (0, 2, 3)):
        points = [quad[index] for index in indices]
        texels = [
            (2027 + (x - offset) * 20, 2118 + (abs(z) - 5.0) * 20) for x, _, z in points
        ]
        face(points, outward, "roof", aligned=True, texels=texels)
