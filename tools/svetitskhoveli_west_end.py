"""Rebuild the cathedral exterior in the original three-mesh glTF.

Fit the stone and roof sections in game metres using the archived scan.
Keep the single shared Living Fresco texture and retain the scan where its
architectural relief supplies detail.
"""

import json
from itertools import pairwise
from pathlib import Path

import numpy as np
from PIL import Image
from svetitskhoveli_arcades import (
    ARC_BASE,
    NAVE_EAVE,
    NAVE_END,
    NAVE_RIDGE,
    NAVE_START,
    NAVE_WIDTH,
    build_arcades,
    paint_arcade,
    retained_scan_triangles,
)
from svetitskhoveli_dome import build_dome, paint_dome, without_dome
from svetitskhoveli_east_roofs import (
    EAST_TILE,
    build_east_gable,
    build_east_roofs,
    build_transept_roofs,
    paint_east_wall,
    without_east_gable,
    without_east_roofs,
    without_transept_roofs,
)
from svetitskhoveli_seams import (
    build_foundations,
    build_lower_roof_seams,
    recess_south_footing,
    without_crossing_scraps,
    without_ground_spikes,
)
from svetitskhoveli_skin import relax_scan_skin
from svetitskhoveli_stonework import build_stonework, paint_carving_stone

ASSET = Path("assets/environments/svetitskhoveli")
SIZE = 2464
# (atlas left, top, horizontal world minimum, world top, texels per metre)
PANELS = {
    "upper": (9, 1863, -13.8, 29.0, 20),
    "narthex": (581, 1863, -13.8, 18.0, 22),
    "porch": (1205, 1863, -5.5, 11.6, 34),
    "side": (1595, 1863, 19.0, 27.9, 21),
    "flags": (821, 2300, 28.0, 3.0, 22),
    "vault": (587, 2300, 28.0, 7.20, 22),
    "nave_wall": (1240, 1620, 6.35, 23.45, 28),
    "nave_recess": (1750, 1620, 6.35, 23.45, 28),
    "plinth": (2240, 1620, -14.4, 2.5, 8.5),
    "roof": (2018, 1863, 19.5, 14.0, 21),
}
LIMESTONE = (165, 144, 114)
CLAY = (151, 113, 91)
BASE = 0.72
SKEW = 0.044


def section_texels(atlas_panel, panel, x, y, z):
    left, top, umin, vmax, scale = PANELS[atlas_panel]
    longitudinal = atlas_panel in (
        "roof",
        "side",
        "vault",
        "flags",
        "nave_wall",
        "nave_recess",
    )
    u = x if longitudinal else -z
    if panel == "nave_roof":
        u = x + 13.2
    if panel == "nave_roof_overlap":
        u = x + 16.14
    if panel == "east_roof":
        u = x + 43.4
    if panel == "east_return":
        u = x + 43.9
    if panel == "transept_roof":
        u = np.where(z < 0, z + 34, z + 16)
    v = (
        0.85 * z
        if panel == "east_roof"
        else z
        if atlas_panel in ("roof", "flags")
        else y
    )
    if panel == "transept_roof":
        v = x
    texel_y = scale
    if atlas_panel == "plinth":
        u = x - 20.0 if panel == "side_plinth" else z
        texel_y = 46
    texels = np.column_stack((left + (u - umin) * scale, top + (vmax - v) * texel_y))
    return texels


def west_mesh(distant=False):
    positions, normals, uv, triangles = [], [], [], []

    def face(points, outward, panel, *, aligned=False, texels=None):
        local = np.array(points, dtype=float)
        # The longitudinal axis is slightly oblique to the project's X-axis.
        x, y, z = local.T
        world = (
            local
            if aligned
            else np.column_stack((x - SKEW * z, y, z + SKEW * (x - 16)))
        )
        normal = np.cross(world[1] - world[0], world[2] - world[0])
        normal /= np.linalg.norm(normal)
        if np.dot(normal, outward) < 0:
            world, local, normal = world[::-1], local[::-1], -normal
            if texels is not None:
                texels = texels[::-1]
        if texels is None:
            x, y, z = local.T
            atlas_panel = {
                "nave_roof": "roof",
                "nave_roof_overlap": "roof",
                "east_roof": "roof",
                "east_return": "side",
                "transept_roof": "roof",
                "east_aisle_eave": "east_wall",
                "side_plinth": "plinth",
            }.get(panel, panel)
            if panel == "transept_closure":
                u = 0.007036 * x + 0.187847 if z[0] > 0 else 0.767134 - 0.007033 * x
                texels = SIZE * np.column_stack((u, 0.362770 - 0.007034 * (y - 0.48)))
            elif panel == "east_front":
                texels = SIZE * np.column_stack(
                    (0.007043 * z + 0.372577, 0.738326 - 0.007044 * y)
                )
            elif atlas_panel == "east_wall":
                left, top, _, _ = EAST_TILE
                height = y if panel == "east_wall" else y + 9.35
                texels = np.column_stack(
                    (left + (x + 23.55) * 16, top + (23.75 - height) * 18)
                )
            else:
                texels = section_texels(atlas_panel, panel, x, y, z)
        start = len(positions)
        positions.extend(world)
        normals.extend([normal] * len(world))
        uv.extend(np.asarray(texels) / SIZE)
        triangles.extend(
            (start, start + i, start + i + 1) for i in range(1, len(world) - 1)
        )

    def tier(
        back, front, width, eave, ridge, panel, bottom=BASE, cap=True, side_walls=True
    ):
        # Sloped faces are continuous across each gable. Stone wall caps and
        # projecting eaves have depth so their silhouette reads in side light.
        for sign in (-1, 1):
            wall = sign * width
            lip = sign * (width + 0.18)
            high = eave + 0.13
            if side_walls:
                face(
                    [
                        (back, bottom, wall),
                        (front, bottom, wall),
                        (front, eave, wall),
                        (back, eave, wall),
                    ],
                    [0, 0, sign],
                    "side",
                )
            face(
                [
                    (back, eave, wall),
                    (front, eave, wall),
                    (front, high, lip),
                    (back, high, lip),
                ],
                [0, -1, sign],
                "roof" if side_walls else "nave_roof",
            )
            face(
                [
                    (back, high, lip),
                    (front + 0.15, high, lip),
                    (front + 0.15, ridge, 0),
                    (back, ridge, 0),
                ],
                [0, 1, sign],
                "roof" if side_walls else "nave_roof",
            )
            face(
                [
                    (front, eave, wall),
                    (front + 0.15, high, lip),
                    (front + 0.15, ridge, 0),
                    (front, ridge - 0.22, 0),
                ],
                [1, 0, 0],
                panel,
            )
        if cap:
            face(
                [
                    (front, bottom, -width),
                    (front, bottom, width),
                    (front, eave, width),
                    (front, eave, -width),
                ],
                [1, 0, 0],
                panel,
            )
        face(
            [(front, eave, -width), (front, eave, width), (front, ridge - 0.22, 0)],
            [1, 0, 0],
            panel,
        )

    # The scanner crop breaks off between 21 and 22 m. Tuck the rear edge
    # underneath its irregular boundary and match the original clerestory.
    tier(19.48, 22.48, 12.30, 13.49, 19.18, "upper")
    tier(
        NAVE_START,
        NAVE_END,
        NAVE_WIDTH,
        NAVE_EAVE,
        NAVE_RIDGE,
        "upper",
        ARC_BASE,
        side_walls=False,
    )
    for sign in (-1, 1):
        lip = sign * (NAVE_WIDTH + 0.18)
        face(
            [
                (4.41, NAVE_EAVE - 0.02, lip),
                (NAVE_START + 0.10, NAVE_EAVE - 0.02, lip),
                (NAVE_START + 0.10, NAVE_RIDGE - 0.15, 0),
                (4.41, NAVE_RIDGE - 0.15, 0),
            ],
            [0, 1, sign],
            "nave_roof_overlap",
        )
    build_arcades(face)
    tier(22.48, 28.98, 12.33, 8.38, 13.55, "narthex")
    tier(22.48, 28.98, 4.68, 14.48, 16.96, "narthex", 11.30)

    # Leave the porch mouth open. Build its two piers and a barrel vault.
    front, back, half, radius, spring, eave = 36.28, 28.98, 4.62, 2.61, 4.30, 7.24
    tier(back, front, half, eave, 10.76, "porch", cap=False)
    for sign in (-1, 1):
        a, b = sign * radius, sign * half
        face(
            [(front, BASE, a), (front, BASE, b), (front, eave, b), (front, eave, a)],
            [1, 0, 0],
            "porch",
        )
        face(
            [(back, BASE, a), (front, BASE, a), (front, spring, a), (back, spring, a)],
            [0, 0, -sign],
            "vault",
        )
    angles = np.linspace(0, np.pi, 13)
    arc = [(spring + radius * np.sin(a), radius * np.cos(a)) for a in angles]
    for (y0, z0), (y1, z1) in pairwise(arc):
        face(
            [(front, y0, z0), (front, y1, z1), (front, eave, z1), (front, eave, z0)],
            [1, 0, 0],
            "porch",
        )
        face(
            [(front, y0, z0), (back, y0, z0), (back, y1, z1), (front, y1, z1)],
            [0, -1, -(z0 + z1) / 2],
            "vault",
        )
    face(
        [
            (back, 1.235, -radius),
            (front + 0.08, 1.235, -radius),
            (front + 0.08, 1.235, radius),
            (back, 1.235, radius),
        ],
        [0, 1, 0],
        "flags",
    )
    # Replace the broken ground edge with stepped masonry fitted to
    # horizontal scan sections. Start the side runs clear of both doors.
    build_plinth(
        face,
        [
            [-22.93, -13.9],
            [-23.37, -8.0],
            [-23.76, -2.0],
            [-24.16, 4.0],
            [-24.80, 10.7],
        ],
        [-1, 0, 0],
        "plinth",
    )
    build_plinth(
        face,
        [[10.2, -13.16], [15.5, -12.93], [20.0, -12.75], [22.44, -12.30]],
        [0, 0, -1],
        "side_plinth",
    )
    build_plinth(
        face,
        [[10.65, 12.43], [16.2, 12.66], [20.45, 12.82], [22.44, 12.81]],
        [0, 0, 1],
        "side_plinth",
    )
    build_dome(face, distant)
    build_east_roofs(face)
    build_east_gable(face)
    build_transept_roofs(face)
    build_lower_roof_seams(face)
    build_foundations(face)
    build_stonework(face, distant)
    # Shared normals/UVs are welded off-line; no extra material or scene node.
    attrs = np.column_stack((positions, normals, uv)).astype(np.float32)
    unique, remap = np.unique(attrs, axis=0, return_inverse=True)
    return unique[:, :3], unique[:, 3:6], unique[:, 6:], remap[np.asarray(triangles)]


def build_plinth(face, footprint, outward, panel):
    # The last course tucks inside the retained scan to avoid a raised seam.
    profile = (
        (0.0, 1.02),
        (0.0, 1.40),
        (0.09, 1.51),
        (0.09, 1.67),
        (0.30, 1.90),
        (0.53, 1.91),
    )
    offset = np.array([outward[0], outward[2]])

    def position(point, course):
        inset, height = course
        x, z = point - inset * offset
        return (x, height, z)

    for start, end in pairwise(np.asarray(footprint)):
        for lower, upper in pairwise(profile):
            face(
                [
                    position(start, lower),
                    position(end, lower),
                    position(end, upper),
                    position(start, upper),
                ],
                np.array(outward) + [0, 0.30, 0],
                panel,
                aligned=True,
            )
    for end, facing in ((0, footprint[0]), (-1, footprint[-1])):
        boundary = np.asarray(facing)
        inward = boundary - 0.54 * offset
        cap = [position(inward, (0, profile[0][1]))]
        cap.extend(position(boundary, course) for course in profile)
        cap.append(position(inward, (0, profile[-1][1])))
        direction = boundary - np.asarray(footprint[1 if end == 0 else -2])
        face(cap, [direction[0], 0, direction[1]], panel, aligned=True)


def replace_west_end():
    path = ASSET / "historical_lods.gltf"
    model = json.loads(path.read_text())
    binary = ASSET / model["buffers"][0]["uri"]
    original = binary.read_bytes()
    output = bytearray()
    near_repair = west_mesh()
    far_repair = west_mesh(distant=True)
    old_metrics = json.loads((ASSET / "historical_metrics.json").read_text())
    saved_scan_counts = {
        lod["name"]: lod.get("scan_triangles") for lod in old_metrics["lods"]
    }
    retained_counts = {}
    for mesh in model["meshes"]:
        repair = far_repair if mesh["name"] == "LODFar" else near_repair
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
        # Original scanner triangles precede the authored extension at every LOD.
        # Fixed boundaries also permit an overlap at the ragged scan cut.
        retained = (
            saved_scan_counts.get(mesh["name"])
            or {
                "LODNear": 23916,
                "LODMid": 6917,
                "LODFar": 2116,
            }[mesh["name"]]
        )
        scan, previous = indices[:retained], indices[retained:]
        if len(previous) not in (
            68,
            83,
            151,
            583,
            1627,
            1971,
            1600,
            2112,
            len(repair[3]),
        ) or np.any(arrays[0][scan, 0].min(axis=1) >= 22):
            raise ValueError("Unexpected scan boundary in " + mesh["name"])
        if not old_metrics.get("outer_shell_rebuilt"):
            scan = retained_scan_triangles(arrays[0], scan)
            scan = without_dome(arrays[0], scan)
            scan = without_east_roofs(arrays[0], scan)
            scan = without_transept_roofs(arrays[0], scan)
            scan = without_east_gable(arrays[0], scan)
            arrays[0] = relax_scan_skin(arrays[0], scan)
        scan = without_ground_spikes(arrays[0], scan)
        scan = without_crossing_scraps(arrays[0], scan)
        arrays[0] = recess_south_footing(arrays[0])
        retained_counts[mesh["name"]] = len(scan)
        used, remap = np.unique(scan, return_inverse=True)
        new = [np.concatenate((a[used], b)) for a, b in zip(arrays[:3], repair[:3])]
        new.append(
            np.concatenate((remap.reshape(-1, 3), repair[3] + len(used))).reshape(-1, 1)
        )
        for idx, a, old in zip(ids, new, arrays, strict=True):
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
        "outer_shell_rebuilt": True,
        "method": "Rebuilt roof junctions, fitted foundations and beveled stone ornaments over the archived scan.",
    }
    for mesh in model["meshes"]:
        group = mesh["primitives"][0]
        positions = model["accessors"][group["attributes"]["POSITION"]]
        indices = model["accessors"][group["indices"]]
        metrics["lods"].append(
            {
                "name": mesh["name"],
                "triangles": indices["count"] // 3,
                "scan_triangles": retained_counts[mesh["name"]],
                "vertices": positions["count"],
                "bounds": [positions["min"], positions["max"]],
            }
        )
    (ASSET / "historical_metrics.json").write_text(json.dumps(metrics, indent=2) + "\n")
    model["buffers"][0]["byteLength"] = len(output)
    binary.write_bytes(output)
    path.write_text(json.dumps(model, separators=(",", ":")) + "\n")


def ashlar(u, y, grain, rng):
    """Return mortar, arris and pigment variation for staggered limestone courses."""
    rows = np.cumsum(rng.uniform(0.42, 0.7, 85)) - 3
    yc = y + 0.012 * grain
    row = np.clip(np.searchsorted(rows, yc) - 1, 0, len(rows) - 2)
    joint_h = np.minimum(yc - rows[row], rows[row + 1] - yc)
    widths = rng.uniform(0.74, 1.49, (len(rows), 90))
    starts = np.cumsum(widths, axis=1) - 25
    col = np.empty_like(row)
    for n in np.unique(row):
        mask = row == n
        col[mask] = np.clip(
            np.searchsorted(starts[n], (u + 0.014 * grain)[mask]) - 1, 0, 88
        )
    joint_v = np.minimum(u - starts[row, col], starts[row, col + 1] - u)
    division = np.minimum(joint_v, joint_h)
    joint = np.exp(-((division / 0.027) ** 2))
    arris = np.exp(-(((division - 0.046) / 0.030) ** 2))
    tint = rng.normal(0, 4.0, (len(rows), 90))[row, col]
    return joint, arris, tint, row, col


def paint_panel(name, width, height, source, seed):
    _, _, umin, vmax, scale = PANELS[name]
    yy, xx = np.mgrid[:height, :width]
    u = (xx - 4.5) / scale + umin
    y = vmax - (yy - 4.5) / (46 if name == "plinth" else scale)
    rng = np.random.default_rng(seed)

    def noise(cells):
        small = Image.fromarray(
            rng.integers(
                0,
                256,
                (max(3, height // cells), max(3, width // cells)),
                dtype=np.uint8,
            )
        )
        return (
            np.asarray(small.resize((width, height), Image.Resampling.BICUBIC)) / 128.0
            - 1
        )

    broad = noise(35)
    small = noise(5)
    patina = noise(77)
    if name == "roof":
        # The scanned roof has long straight seams down each slope.
        seam = (u * 2.72 + 0.019 * broad) % 1
        dist = np.minimum(seam, 1 - seam)
        course = np.floor(u * 2.72)
        variation = np.sin(course * 7.13) * 3.5 + 4 * broad + 2.2 * small + 3 * patina
        relief = 16 * np.exp(-((dist / 0.095) ** 2)) - 11 * np.exp(
            -(((seam - 0.12) / 0.07) ** 2)
        )
        rgb = np.array(CLAY) + (variation + relief)[..., None] * [
            1,
            0.87,
            0.78,
        ]
    else:
        joint, arris, tint, row, col = ashlar(u, y, small, rng)
        photo = (
            np.asarray(source)[
                (yy + row * 7) % source.height, (xx + col * 11) % source.width
            ].astype(float)
            - 128
        )
        tone = 3.2 * broad + 3.8 * patina + 1.4 * small + tint - 18 * joint + 6 * arris
        rgb = (
            np.array(LIMESTONE)
            + tone[..., None] * [0.99, 0.91, 0.73]
            + np.clip(photo, -14, 14) * 0.33
        )
        rgb += np.clip((2.7 - y) / 2.7, 0, 1)[..., None] * np.array([-12, -9, -5])

        # Signed distance to an arch; the lower limit clips its straight jambs.
        def arch(radius, spring, base):
            return np.maximum(np.hypot(u, np.maximum(0, y - spring)) - radius, base - y)

        def mould(d):
            return 12 * np.exp(-(((d - 0.04) / 0.055) ** 2)) - 16 * np.exp(
                -(((d + 0.075) / 0.065) ** 2)
            )

        def band(line, strength=1):
            return strength * (
                14 * np.exp(-(((y - line) / 0.055) ** 2))
                - 18 * np.exp(-(((y - line + 0.11) / 0.08) ** 2))
            )

        if name == "upper":
            edge = arch(4.83, 19.3, 12.3)
            relief = 1.55 * (
                mould(edge) + mould(edge + 0.26) + mould(edge + 0.47)
            ) - 10 * np.clip(-edge * 3, 0, 1)
            recess = arch(0.28, 21.70, 19.0)
            relief -= 45 * np.clip(-recess * 20, 0, 1)
            relief += mould(arch(0.72, 21.70, 18.75))
            relief += band(22.91 - 0.73 * (np.abs(u) - 5.9))
            rgb += relief[..., None]
        if name == "narthex":
            rgb += band(14.44 - 0.49 * (np.abs(u) - 4.68))[..., None]
            rgb += band(14.04 - 0.49 * (np.abs(u) - 4.68), 0.62)[..., None]
            opening = arch(0.24, 15.18, 13.13)
            rgb -= np.clip(-opening * 24, 0, 1)[..., None] * [60, 54, 40]
            rgb += mould(arch(0.41, 15.18, 12.98))[..., None]
            # Timber leaves at the back of the porch, seven metres behind the arch.
            entry = arch(1.68, 3.55, 0.45)
            w = np.clip(-entry * 20, 0, 1)
            plank = (u + 0.04) * 4.9 % 1
            timbre = (
                4.5 * broad
                + 2 * small
                - 10 * np.exp(-((np.minimum(plank, 1 - plank) / 0.055) ** 2))
            )
            timbre -= 13 * np.exp(-((u / 0.045) ** 2))
            wood = np.array([88, 66, 45]) + timbre[..., None]
            rgb = rgb * (1 - w[..., None]) + wood * w[..., None]
            rgb += mould(arch(1.89, 3.55, 0.40))[..., None]
            shade = np.clip((6.95 - y) * 1.8, 0, 1) * np.clip(
                (2.65 - np.abs(u)) * 1.8, 0, 1
            )
            rgb *= 1 - 0.32 * shade[..., None]
        if name == "porch":
            edge = arch(2.63, 4.30, BASE - 0.4)
            relief = (
                mould(edge - 0.14)
                + mould(edge - 0.40)
                + band(7.23 - 0.75 * (np.abs(u) - 4.62))
            )
            # Radial joints follow the structural arch ring.
            angle = np.arctan2(np.maximum(0, y - 4.30), u)
            radial = angle / np.pi * 17
            relief -= (
                21
                * np.exp(-(((radial - np.rint(radial)) / 0.057) ** 2))
                * ((edge >= 0) & (edge < 0.42) & (y > 4.30))
            )
            rgb += relief[..., None]
        if name in ("nave_wall", "nave_recess"):
            paint_arcade(rgb, u, y, name)
        if name == "side":
            cornice = np.where(u < 22.48, 13.46, np.where(u < 29.0, 8.28, 7.12))
            rgb += (band(cornice) + band(cornice - 0.24, 0.55))[..., None]
        if name == "plinth":
            rgb += (band(1.48, 0.54) + band(1.85, 0.46))[..., None]
            rgb -= (7 * np.clip((1.66 - y) / 0.48, 0, 1))[..., None]
        if name == "vault":
            rgb *= np.clip(0.62 + 0.25 * (u - 29) / 7.3, 0.59, 0.91)[..., None]
        if name == "flags":
            rgb = (rgb - 148) * 0.65 + [151, 137, 116]
            rgb *= np.clip(0.74 + 0.22 * (u - 29) / 7.3, 0.71, 0.98)[..., None]
    return np.clip(rgb, 0, 255)


def paint_atlas(atlas):
    """Bake joints, spring mouldings and shaded vault into spare atlas space."""
    # Each patch includes a mip gutter. The source sample is lower nave masonry
    # from the untouched first projection, avoiding the scan's scaffold boards.
    stone = atlas[679:776, 502:553].astype(float)
    stone -= np.median(stone, axis=(0, 1))
    source = Image.fromarray(np.uint8(np.clip(stone + 128, 0, 255)))
    # Width and height of the reserved slot, including its padding.
    extents = {
        "upper": (560, 590),
        "narthex": (613, 417),
        "porch": (379, 398),
        "side": (387, 594),
        "vault": (203, 157),
        "flags": (203, 145),
        "roof": (391, 595),
        "nave_wall": (472, 221),
        "nave_recess": (472, 221),
        "plinth": (215, 80),
    }
    for index, (name, (width, height)) in enumerate(extents.items()):
        left, top, *_ = PANELS[name]
        x, y = left - 5, top - 5
        atlas[y : y + height, x : x + width] = paint_panel(
            name, width, height, source, 714 + index
        )

    paint_dome(atlas, ashlar)
    paint_east_wall(atlas, ashlar)
    paint_carving_stone(atlas, source)


if __name__ == "__main__":
    replace_west_end()
