"""Author the east end in the existing glTF surfaces and unused limestone atlas space.

The cut plane and eave heights come from the earlier game repair. Gable, blind
arcade, niches and the fan-shaped pillar relief interpret the eastern elevation.
The art and glTF use the same metre-to-texel projection.
"""

import json
from pathlib import Path

import numpy as np
from PIL import Image

ASSET = Path("assets/environments/svetitskhoveli")
SIZE = 2464
# Full bleed panels in previously empty UV space below the original elevations.
ORIGIN = {"front": (313, 2455), "side": (675, 2455), "roof": (1300, 2150)}
DENSITY = 21
CUT = 22.0
FRONT = 35.5


def uv_coordinates(points, panel):
    x, y, z = points.T
    if panel == "front":
        u, v = -z, -y
    elif panel == "side":
        u, v = x - CUT, -y
    else:
        u, v = x - CUT, z
    return (np.column_stack((u, v)) * DENSITY + ORIGIN[panel]) / SIZE


def east_mesh():
    vertices, normals, uv, triangles = [], [], [], []

    def face(points, direction, panel):
        points = np.asarray(points, dtype=float)
        normal = np.cross(points[1] - points[0], points[2] - points[0])
        normal /= np.linalg.norm(normal)
        if np.dot(normal, direction) < 0:
            points = points[::-1]
            normal = -normal
        start = len(vertices)
        vertices.extend(points)
        normals.extend([normal] * len(points))
        uv.extend(uv_coordinates(points, panel))
        triangles.extend(
            (start, start + i, start + i + 1) for i in range(1, len(points) - 1)
        )

    # Five vertical bays. The pair beside the centre fold into deep niches.
    # Each niche narrows to its head, just below the painted blind arch.
    bays = [-12.6, -7.95, -6.25, -4.55, 4.55, 6.25, 7.95, 12.4]

    def height(z):
        return 17.55 - max(abs(z) - 4.5, 0) * 0.56

    def point(z, y, base=False):
        inset = 1.35 if base and abs(z) == 6.25 else 0
        return [FRONT - inset, y, z]

    for left, right in zip(bays, bays[1:]):
        # Split all bays at spring height so neighbours meet along entire edges.
        corners = [
            point(left, 0.9, True),
            point(right, 0.9, True),
            point(right, 10, True),
            point(left, 10, True),
        ]
        face(corners, [1, 0, 0], "front")
        # Four corners can be non-coplanar here, so give each triangle its normal.
        a, b = corners[3], corners[2]
        c, d = point(right, height(right)), point(left, height(left))
        face([a, b, c], [1, 0, 0], "front")
        face([a, c, d], [1, 0, 0], "front")

    def gable(points):
        face([[FRONT, y, z] for z, y in points], [1, 0, 0], "front")

    gable([(-4.55, height(-4.55)), (4.55, height(4.55)), (4.55, 22.35), (-4.55, 22.35)])
    gable([(-5.02, 22.35), (5.02, 22.35), (-0.1, 27.5)])
    # Seal the eave overhangs as well as the three roof planes.
    outline = [
        (-12.6, 0.9),
        (-12.6, height(-12.6)),
        (-4.55, height(-4.55)),
        (-4.55, 22.35),
        (-5.02, 22.35),
        (-0.1, 27.5),
        (5.02, 22.35),
        (4.55, 22.35),
        (4.55, height(4.55)),
        (12.4, height(12.4)),
        (12.4, 0.9),
    ]
    for (z0, y0), (z1, y1) in zip(outline, outline[1:]):
        roof = abs(z1 - z0) > 0.01 and abs(y1 - y0) > 0.01
        normal = [0, z1 - z0, y0 - y1]
        face(
            [[CUT, y0, z0], [FRONT, y0, z0], [FRONT, y1, z1], [CUT, y1, z1]],
            normal,
            "roof" if roof else "side",
        )
    # A recessed closure at the crop intercept hides small mismatches with the
    # irregular scan boundary. The original stitching triangles remain intact.
    for left, right in zip(bays, bays[1:]):
        face(
            [
                [CUT, 0.9, left],
                [CUT, 0.9, right],
                [CUT, height(right), right],
                [CUT, height(left), left],
            ],
            [-1, 0, 0],
            "front",
        )
    face(
        [
            [CUT, 17.45, -4.55],
            [CUT, 17.45, 4.55],
            [CUT, 22.35, 4.55],
            [CUT, 22.35, -4.55],
        ],
        [-1, 0, 0],
        "front",
    )
    face(
        [[CUT, 22.35, -5.02], [CUT, 22.35, 5.02], [CUT, 27.5, -0.1]],
        [-1, 0, 0],
        "front",
    )
    # Share corners across coplanar faces without welding material seams.
    attributes = np.column_stack((vertices, normals, uv)).astype(np.float32)
    unique, remap = np.unique(attributes, axis=0, return_inverse=True)
    return unique[:, :3], unique[:, 3:6], unique[:, 6:], remap[np.asarray(triangles)]


def replace_east_end():
    path = ASSET / "historical_lods.gltf"
    model = json.loads(path.read_text())
    binary = ASSET / model["buffers"][0]["uri"]
    original = binary.read_bytes()
    output = bytearray()
    repair = east_mesh()
    for mesh in model["meshes"]:
        primitive = mesh["primitives"][0]
        ids = [
            primitive["attributes"][k] for k in ("POSITION", "NORMAL", "TEXCOORD_0")
        ] + [primitive["indices"]]
        arrays = []
        for idx in ids:
            accessor = model["accessors"][idx]
            view = model["bufferViews"][accessor["bufferView"]]
            dtype = {5126: "<f4", 5123: "<u2"}[accessor["componentType"]]
            arrays.append(
                np.frombuffer(
                    original[
                        view["byteOffset"] : view["byteOffset"] + view["byteLength"]
                    ],
                    dtype=dtype,
                ).reshape(accessor["count"], -1)
            )
        indices = arrays[3].reshape(-1, 3)
        keep = (arrays[0][indices, 0] < CUT).any(axis=1)
        if np.count_nonzero(~keep) not in (83, len(repair[3])):
            raise ValueError("Unexpected east repair topology in " + mesh["name"])
        used, remap = np.unique(indices[keep], return_inverse=True)
        new = [np.concatenate((a[used], b)) for a, b in zip(arrays[:3], repair[:3])]
        new.append(
            np.concatenate((remap.reshape(-1, 3), repair[3] + len(used))).reshape(-1, 1)
        )
        for idx, a, old in zip(ids, new, arrays):
            a = a.astype(old.dtype)
            view = model["bufferViews"][model["accessors"][idx]["bufferView"]]
            output.extend(bytes(-len(output) % 4))
            view.update(byteOffset=len(output), byteLength=a.nbytes)
            output.extend(a.tobytes())
            acc = model["accessors"][idx]
            acc["count"] = len(a)
            if "min" in acc:
                acc.update(min=a.min(axis=0).tolist(), max=a.max(axis=0).tolist())
    metrics = {
        "lods": [],
        "atlas": [SIZE, SIZE],
        "method": "Cleaned scan with a rebuilt east gable and a shared baked atlas.",
    }
    for mesh in model["meshes"]:
        group = mesh["primitives"][0]
        positions = model["accessors"][group["attributes"]["POSITION"]]
        indices = model["accessors"][group["indices"]]
        metrics["lods"].append(
            {
                "name": mesh["name"],
                "triangles": indices["count"] // 3,
                "vertices": positions["count"],
                "bounds": [positions["min"], positions["max"]],
            }
        )
    (ASSET / "historical_metrics.json").write_text(json.dumps(metrics, indent=2) + "\n")
    model["buffers"][0]["byteLength"] = len(output)
    binary.write_bytes(output)
    path.write_text(json.dumps(model, separators=(",", ":")) + "\n")


def grain_field(rng, width, height, step):
    cells = rng.integers(
        0, 256, (height // step + 2, width // step + 2), dtype=np.uint8
    )
    return (
        np.asarray(
            Image.fromarray(cells).resize((width, height), Image.Resampling.BICUBIC),
            dtype=float,
        )
        - 127.5
    ) / 128


def paint_panel(panel, rect):
    x0, y0, x1, y1 = rect
    yp, xp = np.mgrid[y0:y1, x0:x1]
    u = (xp + 0.5 - ORIGIN[panel][0]) / DENSITY
    y = (ORIGIN[panel][1] - yp - 0.5) / DENSITY
    rng = np.random.default_rng(1682)
    h, w = y.shape
    chalk = grain_field(rng, w, h, 5)
    broad = grain_field(rng, w, h, 29)

    def mask(v):
        return np.clip(v, 0, 1)

    if panel == "roof":
        row = np.floor(y / 0.52)
        tile = u / 0.26 + 0.13 * np.sin(row * 3.5)
        rib = np.cos(2 * np.pi * tile)
        tone = (
            9 * rib
            + 4 * chalk
            + 6 * broad
            - 12 * np.exp(-(((y / 0.52 % 1) / 0.10) ** 2))
        )
        return np.uint8(
            np.clip([151, 103, 77] + tone[..., None] * [1, 0.85, 0.72], 0, 255)
        )

    # Varied ashlar courses with abrasion along the arrises and uneven lime joints.
    edges = np.cumsum(rng.uniform(0.39, 0.79, 70)) - 2
    row = np.clip(np.searchsorted(edges, y) - 1, 0, len(edges) - 1)
    across = (
        u / 0.96
        + 0.45 * np.sin(row * 3.4)
        + 0.08 * np.sin(u * 1.6 + row)
        + chalk * 0.013
    )
    col = np.floor(across)
    bed = np.minimum(
        abs(y - edges[row]), abs(y - edges[np.minimum(row + 1, len(edges) - 1)])
    )
    joint = np.minimum(bed, np.abs(across - np.rint(across)) * 0.93)
    block = np.sin(row * 61.8 + col * 37.7) * 6
    tone = block + 5 * broad + 2.7 * chalk - 12 * np.exp(-((joint / 0.034) ** 2))
    tone -= 9 * np.exp(-np.maximum(y - 0.8, 0) / 1.2) * (1 + 0.35 * broad)
    rgb = np.array([168.0, 147.0, 117.0]) + tone[..., None] * [1, 0.92, 0.78]
    if panel == "side":
        return np.uint8(np.clip(rgb, 0, 255))
    # Signed distance to an arch's two jambs and round head, in facade metres.
    relief = np.zeros_like(y)

    def arcade(center, r, spring, base):
        d = np.hypot(u - center, np.maximum(y - spring, 0)) - r
        extent = mask((y - base) * 5)
        for radius, amplitude, width in [
            (0, 0.12, 0.095),
            (0.24, 0.14, 0.095),
            (-0.17, 0.055, 0.065),
        ]:
            relief[:] += amplitude * np.exp(-(((d - radius) / width) ** 2)) * extent
        return d

    for center, r, spring in [
        (-10.1, 1.78, 9.1),
        (-6.25, 1.74, 12.15),
        (0, 3.52, 16.75),
        (6.25, 1.74, 12.15),
        (10.1, 1.78, 9.1),
    ]:
        d = arcade(center, r, spring, 1.3)
        # Occlusion under the carved mouldings reads even in full midday sun.
        jamb = np.exp(-(((d + 0.25) / 0.24) ** 2)) * mask((y - 1.25) * 6)
        inside = mask(-d * 3) * mask((y - 1.2) * 5)
        shade = 19 * jamb + inside * (
            5 + 9 * np.exp(-(((u - center + r * 0.8) / 0.46) ** 2))
        )
        rgb -= shade[..., None] * [1, 0.93, 0.82]
    # Low moulded plinth wraps beneath all five bays.
    for level in (1.38, 1.72):
        rgb += (
            12 * np.exp(-(((y - level) / 0.09) ** 2))
            - 15 * np.exp(-(((y - level + 0.14) / 0.10) ** 2))
        )[..., None]
    # Rose-tinted sanctuary window surround with carved double edging.
    window = np.hypot(u, np.maximum(y - 9.2, 0)) - 0.41
    frame = np.maximum(abs(u) - 1.44, np.maximum(y - 11.0, 5.25 - y))
    field = mask(-frame * 10)
    rgb += field[..., None] * [18, -4, -7]
    bead = 0.5 + 0.5 * np.cos(y * 17 + np.where(u < 0, 0, np.pi))
    relief += (
        0.09
        * bead
        * np.exp(-(((abs(u) - 1.22) / 0.09) ** 2))
        * mask(10.8 - y)
        * mask(y - 5.45)
    )
    relief += 0.14 * np.exp(-((frame / 0.12) ** 2)) + 0.07 * np.exp(
        -(((frame + 0.24) / 0.08) ** 2)
    )
    relief += 0.10 * np.exp(-(((window - 0.18) / 0.09) ** 2)) * mask((y - 5.6) * 8)
    opening = mask(-window * 18) * mask((y - 5.9) * 18)
    rgb = rgb * (1 - opening[..., None]) + np.array([64, 51, 39]) * opening[..., None]
    # Carved radiating fan, with a pendant pillar on the central axis.
    v = y - 17.2
    radius = np.hypot(u, v)
    angle = np.arctan2(v, u)
    fan = mask((3.05 - radius) * 7) * mask(v * 7) * mask((radius - 0.52) * 8)
    relief += fan * 0.18 * np.cos(14 * angle) + 0.1 * np.exp(
        -(((radius - 0.59) / 0.12) ** 2)
    )
    relief += (
        0.12
        * np.exp(-((u / 0.17) ** 4))
        * mask((17.15 - y) * 8)
        * mask((y - 15.55) * 8)
    )
    relief += 0.12 * np.exp(-(((y - 12.55) / 0.12) ** 2)) * mask((3.28 - abs(u)) * 6)
    for center in [-1.36, 0, 1.36]:
        d = arcade(center, 0.44, 23.45, 22.08)
        rgb -= (mask(-d * 12) * mask((y - 22.15) * 8) * 36)[..., None]
    gy, gx = np.gradient(relief)
    rgb += np.clip((gx - gy) * 390, -51, 46)[..., None]
    return np.uint8(np.clip(rgb, 0, 255))


def paint_atlas(atlas):
    for key, rect in {
        "front": (14, 1861, 612, 2464),
        "side": (665, 1861, 980, 2464),
        "roof": (1284, 1854, 1602, 2450),
    }.items():
        x0, y0, x1, y1 = rect
        atlas[y0:y1, x0:x1] = paint_panel(key, rect)


if __name__ == "__main__":
    replace_east_end()
