"""Read the archived scan used to project the original cathedral textures."""

import json
from pathlib import Path

import numpy as np
from PIL import Image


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
