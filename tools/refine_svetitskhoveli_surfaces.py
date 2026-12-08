"""Prepare the cathedral's offline surface textures (Pillow and NumPy).

Run at the repository root. Pass the original checked-in Living Fresco atlas
(or the output of style_svetitskhoveli.py) to reproduce the exterior pass.
The optional fresco input is the full-resolution original portrait artwork.
"""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from svetitskhoveli_west_end import paint_atlas, west_mesh


EXTERIOR = Path("assets/environments/svetitskhoveli")
INTERIOR = Path("assets/environments/svetitskhoveli_interior")


def pixels(image):
    return np.asarray(image, dtype=np.float32)


def image_from(array):
    return Image.fromarray(np.uint8(np.clip(np.rint(array), 0, 255)))


# x center, top and bottom, half-width in the fixed 2464px UV atlas.
# These are the visible grid patterns rather than the surrounding stone trim.
WINDOW_GRILLES = [
    (436, 573, 655, 6.1), (395.5, 702, 756, 4.9), (471, 702, 758, 5.1),
    (580.3, 632, 658, 3.0), (670.4, 697, 731, 3.7), (759, 697, 731, 3.2),
    (1896.8, 542, 644, 6.6), (1931.8, 694, 747, 5.3), (1563, 714, 754, 3.8),
    (872.9, 1619, 1690, 6.8), (725.1, 1713, 1739, 3.7),
]


def paint_window_recesses(atlas):
    for x, top, bottom, radius in WINDOW_GRILLES:
        left, right = int(x - radius - 1), int(x + radius + 2)
        y, u = np.mgrid[top:bottom + 1, left:right]
        # Follow the existing arch shape and feather just inside its edges.
        crown = np.maximum(top + radius - y, 0)
        edge = radius - np.sqrt((u - x) ** 2 + crown ** 2)
        weight = np.clip(edge / 1.45, 0, 1) * np.clip((bottom - y) / 2, 0, 1)
        region = atlas[top:bottom + 1, left:right]
        shadow = np.quantile(region[weight > 0.75], 0.28, axis=0)
        relief = 5 * (u - x) / radius + 3 * (y - top) / (bottom - top)
        recess = shadow + relief[..., None] * [1, 0.86, 0.72]
        region[:] += (recess - region) * weight[..., None]


def refine_atlas(source, scan_reference):
    from svetitskhoveli_masonry import unify_masonry
    from svetitskhoveli_relief import finish_east_gable, paint_north_door
    from svetitskhoveli_tower import read_scan_reference

    image = Image.open(source).convert("RGB")
    rgb = pixels(image)
    result = rgb.copy()
    # Work per UV projection, including its padding. This avoids ringing where
    # independent projections meet and leaves unallocated atlas space intact.
    report_path = EXTERIOR / "fresco_report.json"
    report = json.loads(report_path.read_text())
    rng = np.random.default_rng(17166)
    for projection in report["projections"]:
        x0, y0, x1, y1 = projection["slot"]
        crop = image.crop((x0, y0, x1, y1))
        color = pixels(crop)
        luminance = np.sum(color * [0.2126, 0.7152, 0.0722], axis=2)
        grey = image_from(luminance)
        fine = luminance - pixels(grey.filter(ImageFilter.GaussianBlur(1.1)))
        broad = luminance - pixels(grey.filter(ImageFilter.GaussianBlur(3.6)))
        # Keep window recesses dark and avoid halos around strong edges.
        contrast = np.clip(0.55 * fine + 0.27 * broad, -9, 9)
        contrast *= np.clip((luminance - 31) / 47, 0, 1)
        # Low-chroma stone gains a little separation from the clay roofs.
        red, green, blue = np.moveaxis(color, -1, 0)
        stone = np.clip((30 - (red - green)) / 17, 0, 1)
        stone *= np.clip((luminance - 73) / 67, 0, 1)
        lift = stone * np.clip(148 - luminance, -33, 33) * 0.045
        result[y0:y1, x0:x1] = color + (contrast + lift)[..., None]
        surface = result[y0:y1, x0:x1]
        surface += stone[..., None] * [-1.4, 0.9, 1.2]
        paint_masonry(surface, luminance, stone, broad, projection["projection"], rng)
    paint_window_recesses(result)
    paint_atlas(result)
    reference = read_scan_reference(scan_reference)
    unify_masonry(result, report["projections"], reference, rng)
    finish_east_gable(result)
    paint_north_door(result)
    output = EXTERIOR / "living_fresco.webp"
    image_from(result).save(output, quality=96, method=6)
    report["atlas_bytes"] = output.stat().st_size
    report.pop("active_east_triangles", None)
    report.pop("active_west_triangles", None)
    report["authored_near_triangles"] = len(west_mesh()[3])
    report["method"] = "One shared atlas for the scan-derived walls, rebuilt roof sections, foundation and carved stone."
    report["refinement"] = (
        "Modest per-projection local contrast and warm-neutral stone separation "
        "applied to the original Living Fresco atlas, with scanned window grids painted into dark recesses. "
        "The scanned exterior shares the porch’s limestone and clay colours. Subtle ashlar courses blend into the flatter walls. "
        "Baked photographic highlights are softened while the scanned relief and shadowed openings retain depth. "
        "Depth-based shading picks out recessed masonry. The modeled exterior uses that palette on the dome drum, vaulted nave and eastern gable. "
        "A limestone and rose-stone swatch colours the beveled ornament, while finer incisions remain in the texture. "
        "The existing UVs and atlas dimensions are retained."
    )
    report_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")


def paint_masonry(surface, luminance, stone, relief, projection, rng):
    height, width = stone.shape

    def pigment_field(cell_width, cell_height):
        seeds = image_from(rng.uniform(0, 255, (cell_height, cell_width)))
        return (pixels(seeds.resize((width, height), Image.Resampling.BICUBIC)) - 127.5) / 127.5

    # Broad pigment sits over smaller chalk flecks and a few quiet surface pits.
    # Dark apertures and the warmer clay already have strong scanned detail.
    age = pigment_field(max(3, width // 43), max(3, height // 36))
    chalk = pigment_field(max(3, width // 11), max(3, height // 9))
    grit = pigment_field(max(3, width // 3), max(3, height // 3))
    pits = np.maximum(0, -grit - 0.33)
    variation = 8.5 * age + 5 * chalk + 2.6 * grit - 5.5 * pits
    surface += (stone * variation)[..., None] * [1, 0.95, 0.88]
    surface += (stone * np.maximum(age, 0))[..., None] * [3.2, 2.0, -0.5]
    if projection == "top":
        return
    # The four elevation slots have the same vertical scale. Keep patina in
    # patches near eye level and let the actual scanned recesses drive staining.
    rows = np.arange(height)[:, None]
    base = np.clip((rows - 740) / 150, 0, 1)
    stains = np.clip(0.33 + 0.69 * age + 0.28 * chalk - np.clip(relief, -12, 12) * 0.022, 0, 1)
    stains *= base * np.clip((luminance - 50) / 51, 0, 1)
    surface += stains[..., None] * [-8.0, -1.5, -11.5]


def texture_noise(size, cells, rng):
    # Wrap the low-resolution samples before resizing so all texture edges tile.
    low = image_from(rng.uniform(0, 255, (cells, cells)))
    padded = Image.new("L", (cells * 3, cells * 3))
    for y in range(3):
        for x in range(3):
            padded.paste(low, (x * cells, y * cells))
    large = padded.resize((size * 3, size * 3), Image.Resampling.BICUBIC)
    return (pixels(large.crop((size, size, size * 2, size * 2))) - 127.5) / 127.5


def bake_interior_textures():
    size = 512
    rng = np.random.default_rng(1731)
    y, x = np.mgrid[:size, :size] / size
    broad = texture_noise(size, 7, rng)
    medium = texture_noise(size, 25, rng)
    fine = texture_noise(size, 101, rng)
    grain = rng.normal(0, 1.2, (size, size))
    mineral = broad * 9 + medium * 5 + fine * 2 + grain
    color_shift = texture_noise(size, 4, rng)
    stone = np.array([183, 165, 139]) + mineral[..., None] * [1, 0.92, 0.79]
    stone += color_shift[..., None] * [5, 1, -5]

    # Four slightly unequal courses, with staggered, irregular vertical joints.
    bounds = [0, 0.215, 0.46, 0.75, 1]
    mortar = np.zeros((size, size))
    for row, (bottom, top) in enumerate(zip(bounds, bounds[1:])):
        yy = (y + 0.003 * medium) % 1
        here = (yy >= bottom) & (yy < top)
        xx = (x + (0.17 if row % 2 else 0) + 0.003 * medium) % 1
        joints = np.array([0, 0.31 + 0.02 * row, 0.69 - 0.016 * row, 1])
        joint_distance = np.min(abs(xx[..., None] - joints), axis=2)
        edge = np.minimum(np.minimum(yy - bottom, top - yy), joint_distance)
        mortar[here] = np.clip((0.009 - edge[here]) / 0.0075, 0, 1)
        for column, value in enumerate([2, -4, 4] if row % 2 else [-3, 4, 0]):
            block = here & (xx >= joints[column]) & (xx < joints[column + 1])
            stone[block] += value
    # Worn lime catches in the joints. Fine diagonal dressing marks and pockets
    # of exposed warm stone remain visible through the thin plaster wash.
    lime = np.clip(.37 + .60*broad + .44*medium, 0, 1)
    striae = np.cos(2*np.pi*(53*x+37*y+.34*medium))
    stone += lime[...,None] * [9.0,10.5,10.0]
    stone += (striae*np.clip(-broad+.1,0,1)*2.8)[...,None]
    stone -= (mortar*(1-.39*lime))[...,None]*[26,25,22]
    image_from(stone).save(INTERIOR / "nave_limestone.webp", quality=90, method=6)

    flags = np.array([158, 143, 124]) + mineral[..., None] * [1.2, 1.1, 1.0]
    flags += color_shift[..., None] * [8, 6, 3]
    image_from(flags).save(INTERIOR / "floor_limestone.webp", quality=88, method=6)

    # Small sand grains and softer patches of ash and wax will remain visible
    # at inspection distance. Each tray rotates this same texture region.
    sand_size = 256
    sand_grain = rng.normal(0, 12, (sand_size, sand_size))
    sand_grain += texture_noise(sand_size, 18, rng) * 10
    sand = np.array([179, 140, 85]) + sand_grain[..., None] * [1, 0.83, 0.55]
    image_from(sand).save(INTERIOR / "votive_sand.webp", quality=93, method=6)


def bake_fresco(source):
    fresco = Image.open(source).convert("RGB")
    fresco.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
    width, height = fresco.size
    color = pixels(fresco)
    # Fade the plaster edges and key out the pale corners outside the arch,
    # while preserving gold highlights and the chalk texture inside it.
    light = np.min(color, axis=2)
    chroma = np.ptp(color, axis=2)
    yy, xx = np.mgrid[0:1:complex(0, height), 0:1:complex(0, width)]
    corners = (yy < 0.38) & (abs(xx - 0.5) > 0.22)
    paper = np.clip((light - 207) / 20, 0, 1) * np.clip((29 - chroma) / 17, 0, 1)
    edge = np.minimum.reduce([xx / 0.065, (1 - xx) / 0.065, yy / 0.035, (1 - yy) / 0.075])
    alpha = image_from(np.clip(edge, 0, 1) * (1 - corners * paper) * 255)
    alpha = alpha.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(3.2))
    fresco.putalpha(alpha)
    fresco.save(INTERIOR / "apse_fresco.webp", quality=91, method=6)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--atlas-source", type=Path)
    parser.add_argument("--fresco-source", type=Path)
    parser.add_argument("--scan-reference", type=Path, default=Path(".godot/svetitskhoveli_preview/reference.gltf"))
    args = parser.parse_args()
    if args.atlas_source and not args.scan_reference.is_file():
        parser.error("Export the scan reference with export_svetitskhoveli_preview.gd -- --scan-reference.")
    if not args.atlas_source or args.fresco_source:
        bake_interior_textures()
    if args.atlas_source:
        refine_atlas(args.atlas_source, args.scan_reference)
    if args.fresco_source:
        bake_fresco(args.fresco_source)


if __name__ == "__main__":
    main()
