"""Bake the courtyard albedo and the cathedral's solid shadow/backing meshes.

Run at the Godot project root with Pillow and NumPy. Uses the saved landmark
scale and authored planting layout. The original scan, atlas and UVs are untouched.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image


CATHEDRAL = Path("assets/environments/svetitskhoveli")
COURTYARD = Path("assets/environments/svetitskhoveli_full/courtyard")
SIZE = 1024
BOUNDS = (-84, -67, 93, 101)


def noise_field(rng, width, height, resampling=Image.Resampling.BICUBIC):
    small = Image.fromarray(rng.integers(0, 256, (height, width), dtype=np.uint8))
    return np.asarray(small.resize((SIZE, SIZE), resampling), dtype=np.float32) / 255


def paint_ground(layout):
    x0, z0, x1, z1 = BOUNDS
    z, x = np.mgrid[z0:z1:complex(0, SIZE), x0:x1:complex(0, SIZE)]
    rng = np.random.default_rng(1880)
    broad = noise_field(rng, 14, 13)
    brush = noise_field(rng, 61, 110)
    detail = noise_field(rng, 470, 390)
    grain = rng.normal(0, 1.2, x.shape)
    shading = 18 * (broad - 0.5) + 17 * (brush - 0.5) + 8 * (detail - 0.5) + grain

    grassy = np.zeros_like(x)
    for cx, cz, rw, rh, _ in layout["meadow_patches"]:
        distance = np.hypot((x - cx) / rw, (z - cz) / rh)
        grassy = np.maximum(grassy, np.clip(1.46 - distance + .32 * (brush - .5), 0, 1))
    meadow = np.clip(0.16 + 0.33 * broad + 0.56 * grassy, 0, 1)
    soil = np.array([149, 126, 87])
    grass = np.array([104, 119, 65])
    color = soil + (grass - soil) * meadow[..., None] + shading[..., None] * [1, .89, .67]

    # Worn routes retain the gate alignments and blend softly into the meadow.
    door_x, door_z, path_end, door_width = layout["south_door_path"]
    routes = [
        ((91, 16.1), (28, 16.1), 2.45),
        ((91, 39), (27, 39), 1.95),
        ((27, 39), (24, 20), 1.65),
        ((28, 16.1), (24, 20), 1.9),
        ((24, 20), (-24, 19), 1.20),
        ((door_x, path_end), (door_x, door_z), door_width),
        ((-24, 19), (-32.7, 9), 1.36),
        ((-32.7, 9), (-32, 0), 1.28),
        ((-40, 0), (-24, 0), 1.50),
    ]
    # Secondary foot traffic between the gate, the palace range and its remains.
    routes.extend([((-24,19),(-45,23),1.08),((-45,23),(-49,39),1.18)])
    path = np.zeros_like(x)
    for (ax, az), (bx, bz), width in routes:
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
        distance = np.hypot(x - ax - dx * t, z - az - dz * t)
        path = np.maximum(path, np.clip((width - distance) / .83 + .48 + .52 * (brush - .5), 0, 1))
    worn = np.array([157, 131, 94]) + shading[..., None] * [1.2, 1, .67]
    color += (worn - color) * path[..., None] * .88

    # Worn limestone setts around the two gate thresholds. Bake the shallow
    # joints into the existing courtyard texture so the traversal floor stays flat.
    for gate_x, gate_z in [(63.7,16.1),(64.6,39.0)]:
        apron = np.clip(1.2 - (np.abs((x-gate_x)/6.3)**4 +
                                np.abs((z-gate_z)/2.7)**4),0,1)
        course = np.floor((x+.10*brush)/.74)
        across = z/1.18 + .47*(course%2) + .18*brush
        joint = np.minimum(np.abs(across-np.round(across)),
                           np.abs((x+.1*brush)/.74-np.round((x+.1*brush)/.74)))
        tone = 7*np.sin(course*2.4 + np.floor(across)*4.83) - 24*np.exp(-(joint/.092)**2)
        setts = np.array([162,143,109]) + (tone+shading)[...,None]*[1,.92,.76]
        color += (setts-color)*apron[...,None]*.89

    # Short contact patches anchor trunks and the masonry base even past real-time shadows.
    contact = np.zeros_like(x)
    for kind, reach in [("cypress", 1.3), ("broadleaf", 2.1)]:
        for cx, cz, scale in layout[kind]:
            ring = np.exp(-((x - cx) ** 2 + (z - cz) ** 2) / (reach * scale) ** 2)
            contact = np.maximum(contact, ring * .77)
    base = np.maximum.reduce((abs((x - 2) / 27), abs((z + 1) / 12)))
    contact = np.maximum(contact, np.clip((1.15 - base) * 4.8, 0, .78))
    color -= contact[..., None] * [29, 25, 18]
    Image.fromarray(np.uint8(np.clip(color, 0, 255))).save(
        COURTYARD / "courtyard_earth.webp", quality=90, method=4)


class SolidMesh:
    def __init__(self):
        self.lines = ["# Closed, original shadow or wall backing geometry"]
        self.vertices = 0

    def face(self, points, outward, textured=False, uv_projection=None):
        points = np.asarray(points, dtype=float)
        normal = np.cross(points[1] - points[0], points[2] - points[0])
        normal /= np.linalg.norm(normal)
        if np.dot(normal, outward) < 0:
            points = points[::-1]
            normal *= -1
        for x, y, z in points:
            self.lines.append(f"v {x:.4f} {y:.4f} {z:.4f}")
        if textured:
            axes = [0, 2] if abs(normal[1]) > .7 else [2, 1] if abs(normal[0]) > .7 else [0, 1]
            for vertex in points:
                if uv_projection:
                    u, v = uv_projection(vertex)
                else:
                    u, v = vertex[axes[0]] / 2.65, vertex[axes[1]] / 2.65
                self.lines.append(f"vt {u:.5f} {v:.5f}")
        ids = range(self.vertices + 1, self.vertices + len(points) + 1)
        self.lines.append("f " + " ".join(f"{i}/{i}" if textured else str(i) for i in ids))
        self.vertices += len(points)

    def ring_prism(self, rings, textured=False):
        center = np.asarray(rings[0]).mean(axis=0)
        self.face(rings[0], [0, -1, 0], textured)
        self.face(rings[-1], [0, 1, 0], textured)
        for bottom, top in zip(rings, rings[1:]):
            for i in range(len(bottom)):
                j = (i + 1) % len(bottom)
                side = [bottom[i], bottom[j], top[j], top[i]]
                outward = (np.asarray(bottom[i]) + bottom[j]) * .5 - center
                outward[1] = 0
                self.face(side, outward, textured)

    def blocks(self, footprint, low, high, textured=False):
        self.ring_prism([[(x, y, z) for x, z in footprint] for y in (low, high)], textured)

    def gable(self, length, widths, levels, axis="x"):
        a, b, middle = widths
        low, eaves, ridge = levels
        section = [(a, low), (b, low), (b, eaves), (middle, ridge), (a, eaves)]
        west, east = [
            [(end, y, width) if axis == "x" else (width, y, end) for width, y in section]
            for end in length
        ]
        sign = [1, 0, 0] if axis == "x" else [0, 0, 1]
        self.face(west, -np.array(sign))
        self.face(east, sign)
        middle = np.asarray([*west, *east]).mean(axis=0)
        for i in range(len(section)):
            j = (i + 1) % len(section)
            side = [west[i], west[j], east[j], east[i]]
            self.face(side, np.asarray(side).mean(axis=0) - middle)

    def write(self, name):
        (CATHEDRAL / name).write_text("\n".join(self.lines) + "\n", encoding="utf-8")


def build_masonry():
    # These shells sit inside the scan. Recesses remain legible, and the solid
    # matte wall behind the scan catches gaps without changing the scanned UVs.
    backing = SolidMesh()
    backing.blocks([(-20.9,-13.3),(21.7,-11.7),(28.5,-11.6),(28.5,11.8),
                    (4.5,10.8),(-17.9,9.97),(-20.9,9.67)], -.65, 4.7, True)
    backing.blocks([(-18.6,9.1),(-7.5,9.4),(-7.5,11.4),(-18.6,11.35)], -.7, 3.8, True)
    backing.write("wall_backing.obj")

    # Bring the scanned backs of the two eastern sanctuary niches forward only within
    # their recesses. Keep the original carved arches as the front surface.
    recess = SolidMesh()
    project_apse = lambda point: (0.007043 * point[2] + 0.372577, 0.261674 + 0.007044 * point[1])
    for x, z, base, spring, r in [(-22.88, -7.45, 2.15, 13.62, 1.53),
                                   (-22.87, 2.7, 2.17, 13.65, 1.48)]:
        recess.face([(x, base, z-r), (x, spring, z-r), (x, spring, z+r), (x, base, z+r)],
                    [-1,0,0], True, project_apse)
        for i in range(12):
            a, b = i * np.pi / 12, (i + 1) * np.pi / 12
            recess.face([(x, spring, z), (x, spring + r*np.sin(a), z + r*np.cos(a)),
                         (x, spring + r*np.sin(b), z + r*np.cos(b))],
                        [-1,0,0], True, project_apse)
    # Fit the oak leaves just behind the north jambs. Map the clean part of the
    # matching atlas doorway so the inset covers the bright scan fragments.
    recess.face(
        [(7.24, 1.02, -12.63), (8.83, 1.02, -12.78),
         (8.83, 4.37, -12.78), (7.24, 4.37, -12.63)],
        [0, 0, -1],
        True,
        lambda point: (
            (1761.5 - (point[0] - 7.24) * 13.8) / 2464,
            1 - (874.5 - (point[1] - 1.02) * 15.6) / 2464,
        ),
    )
    recess.write("west_recess_insets.obj")

    # A single closed, coarse caster stays present across all visual LODs.
    shadow = SolidMesh()
    shadow.blocks([(-22.0,-14.1),(22.6,-12.15),(21.8,12.1),
                   (4.5,11.35),(-17.9,10.6),(-22.0,10.4)], -1.0, 15.2)
    shadow.blocks([(-18.55,9.35),(-7.0,9.7),(-7.0,11.95),(-18.55,11.83)], -.8, 8.05)
    shadow.gable((-24.0,22.35), (-8.95,4.7,-1.45), (13.6,22.1,28.8))
    shadow.gable((-14.5,11.55), (-9.45,6.25,-1.1), (13.3,21.4,29.7), axis="z")
    # Match the descending roof masses and keep daylight through the porch mouth.
    shadow.gable((21.8,28.9), (-11.93,12.62,.39), (-.6,8.25,13.45))
    shadow.gable((21.8,28.9), (-4.2,5.1,.45), (11.3,14.3,16.85))
    shadow.gable((28.88,36.18), (-3.9,5.30,.70), (6.94,7.12,10.60))
    for side in (-1,1):
        inner,outer=side*2.67,side*4.55
        footprint=[(x-.044*z,z+.044*(x-16)) for x,z in
                   [(29,inner),(36.2,inner),(36.2,outer),(29,outer)]]
        shadow.blocks(footprint,-.6,7.06)
    center_x, center_z = -0.75, -1.25
    theta = np.arange(12) * 2 * np.pi / 12
    shadow.ring_prism([
        [(center_x + radius * np.cos(t), y, center_z + radius * np.sin(t)) for t in theta]
        for y, radius in [(27.5,5.85), (37.3,5.85), (39.7,5.98), (40.2,5.6), (49.5,.16)]
    ])
    shadow.write("shadow_shell.obj")


if __name__ == "__main__":
    layout = json.loads((COURTYARD / "planting.json").read_text(encoding="utf-8"))
    paint_ground(layout)
    build_masonry()
