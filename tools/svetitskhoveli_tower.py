"""Transfer the drum and dome from the original scan crop to the game's atlas."""

import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter
from style_svetitskhoveli import SIZE, VIEWS, project, raster, smoothstep
from svetitskhoveli_west_end import LIMESTONE


def read_scan_reference(reference):
    model = json.loads(reference.read_text())
    raw = (reference.parent / model["buffers"][0]["uri"]).read_bytes()
    surface = model["meshes"][0]["primitives"][0]

    def accessor(index):
        a = model["accessors"][index]
        v = model["bufferViews"][a["bufferView"]]
        width = {"VEC3": 3, "VEC2": 2, "SCALAR": 1}[a["type"]]
        dtype = np.dtype({5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]])
        return np.ndarray(
            (a["count"], width),
            dtype,
            raw,
            v.get("byteOffset", 0) + a.get("byteOffset", 0),
            (v.get("byteStride", width * dtype.itemsize), dtype.itemsize),
        )

    position = accessor(surface["attributes"]["POSITION"])
    uv = accessor(surface["attributes"]["TEXCOORD_0"])
    indices = accessor(surface["indices"]).reshape(-1, 3)
    source = np.asarray(
        Image.open(Path("assets/environments/svetitskhoveli/albedo.webp")).convert(
            "RGB"
        )
    )
    return position, uv, indices, source


def paint_tower(atlas, reference):
    position, uv, indices, source = reference
    triangles = indices[position[indices, 1].max(axis=1) > 26.5]
    for spec in VIEWS:
        _, axis_u, axis_v, axis_depth, sign, us, uo, vs, vo, _ = spec
        # Restrict the baking work to a padded projection of the central tower.
        tower = position[position[:, 1] > 30.5]
        screen = project(tower, spec, SIZE, (0, 0, 0, 0))
        x0, y0 = np.floor(screen[:, :2].min(axis=0)).astype(int) - 5
        x1, y1 = np.ceil(screen[:, :2].max(axis=0)).astype(int) + 6
        pix, depth, owner = raster(
            project(position, spec, SIZE, (x0, y0, x1, y1)),
            uv,
            triangles,
            source,
            x1 - x0,
            y1 - y0,
        )
        yy, xx = np.mgrid[y0:y1, x0:x1]
        world = np.empty((*depth.shape, 3), np.float32)
        world[:, :, axis_u] = ((xx + 0.5) / SIZE - uo) / us
        world[:, :, axis_v] = ((yy + 0.5) / SIZE - vo) / vs
        world[:, :, axis_depth] = depth * sign
        height = world[:, :, 1]
        radius = np.hypot(world[:, :, 0] + 0.67, world[:, :, 2] + 1.32)
        present = (owner >= 0) & (radius < 7.25) & (height > 27.6)
        nearest = distance_transform_edt(
            ~present, return_distances=False, return_indices=True
        )
        near = tuple(nearest)
        # Equalize the photographed light at a broader scale than the window
        # mouldings. Godot supplies the directional sun in the playable scene.
        luma = pix[near] @ [0.2126, 0.7152, 0.0722]
        broad = gaussian_filter(luma, 16)
        relief = np.clip((luma - broad) * 1.20 + (broad - 137) * 0.23, -78, 37)
        stone = np.array(LIMESTONE) + relief[..., None] * [1, 0.93, 0.84]
        roof = [117, 104, 94] + relief[..., None] * [0.83, 0.82, 0.76]
        y = height[near]
        mix = smoothstep(38.15, 39.0, y)[..., None]
        color = stone * (1 - mix) + roof * mix
        # Two pixels of bleed protect the exterior silhouette under mipmapping.
        dist = distance_transform_edt(~present)
        weight = (1 - smoothstep(0.75, 2.5, dist)) * smoothstep(28.25, 31.0, y)
        slot = atlas[y0:y1, x0:x1]
        slot += (color - slot) * weight[..., None]
