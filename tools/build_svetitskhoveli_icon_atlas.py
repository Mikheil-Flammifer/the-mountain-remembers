"""Assemble the sanctuary game artwork (Pillow and NumPy).

The input sheets contain the apse figures and sanctuary motifs. Four shrine
paintings from source_art share the last two atlas cells. The interior mesh
builder uses the same tile order.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps


ART = Path("assets/environments/svetitskhoveli_interior")
TILE = (256, 384)
LUMA = np.array([0.2126, 0.7152, 0.0722])


def rgba_fresco(tile, crop_sides=0):
    """Keep the silhouettes and let the scene's limestone show through the plaster."""
    image = tile.convert("RGB")
    if crop_sides:
        image = image.crop((crop_sides, 0, image.width - crop_sides, image.height))
    smooth = np.asarray(image.filter(ImageFilter.GaussianBlur(1.7)), dtype=np.float32)
    outside = np.vstack((smooth[:, :7].reshape(-1, 3), smooth[:, -7:].reshape(-1, 3)))
    plaster = np.median(outside, axis=0)
    delta = smooth - plaster
    lightness = delta @ LUMA
    pigment = np.linalg.norm(delta - lightness[..., None], axis=2)
    strength = np.maximum(-lightness, 0.0) + 0.55 * pigment
    weight = np.clip((strength - 5.0) / 16.0, 0, 1)
    mask = Image.fromarray(np.uint8(weight * 255))
    mask = mask.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))
    mask = mask.filter(ImageFilter.GaussianBlur(1.0))
    y, x = np.mgrid[:image.height, :image.width]
    edge = np.minimum.reduce((x, image.width - 1 - x, y, image.height - 1 - y))
    faded = np.asarray(mask) * np.clip(edge / 7, 0, 1) * 0.94
    image.putalpha(Image.fromarray(np.uint8(faded)))
    return image


def door_icon(source):
    # Preserve the grounded tempera field on the wooden leaves. These small
    # paintings need a continuous backdrop to read against dark timber.
    x_margin = round(source.width * 0.09)
    tile = source.crop((x_margin, 0, source.width - x_margin, source.height))
    tile = Image.blend(tile, Image.new("RGB", tile.size, "#9d724a"), 0.20)
    y, x = np.mgrid[:tile.height, :tile.width]
    edge = np.minimum.reduce((x, tile.width - 1 - x, y, tile.height - 1 - y))
    alpha = 228 * np.clip(edge / 21, 0, 1)
    tile.putalpha(Image.fromarray(np.uint8(alpha)))
    return tile


def icon_tiles(path, columns, row_boundaries):
    source = Image.open(path).convert("RGB")
    ys = [round(source.height * fraction) for fraction in row_boundaries]
    return [
        source.crop((i * source.width // columns, top, (i + 1) * source.width // columns, bottom))
        for top, bottom in zip(ys, ys[1:])
        for i in range(columns)
    ]


def medallion(source):
    vignette = Image.new("L", (256, 224))
    ImageDraw.Draw(vignette).ellipse((11, 8, 245, 215), fill=240)
    vignette = vignette.filter(ImageFilter.GaussianBlur(5))
    icon = ImageOps.fit(source.convert("RGB"), vignette.size, method=Image.Resampling.LANCZOS)
    aged = ImageOps.colorize(icon.convert("L"), "#59422F", "#D9BB8B")
    aged = Image.blend(icon, aged, 0.60)
    aged.putalpha(vignette)
    return aged.resize(TILE, Image.Resampling.LANCZOS)


def plaster_border():
    rng = np.random.default_rng(807)
    y, x = np.mgrid[:TILE[1], :TILE[0]]
    edge = np.clip(np.minimum(x, TILE[0] - 1 - x) / 19, 0, 1)
    course = np.maximum(
        np.clip(1 - abs(y - 151 - 2 * np.sin(x * 0.12)) / 44, 0, 1),
        0.58 * np.clip(1 - abs(y - 270) / 29, 0, 1),
    )
    grain = 0.26 + rng.random(x.shape) * 0.74
    pixels = np.empty((*x.shape, 4), dtype=np.uint8)
    pixels[..., :3] = np.where((y < 221)[..., None], [120, 68, 46], [158, 108, 62])
    pixels[..., 3] = np.uint8(171 * course * edge * grain)
    return Image.fromarray(pixels, "RGBA")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apse_sheet", type=Path)
    parser.add_argument("motif_sheet", type=Path)
    args = parser.parse_args()

    apse = icon_tiles(args.apse_sheet, 4, (0, 0.25, 0.5, 0.75, 1))
    motifs = icon_tiles(args.motif_sheet, 2, (0, 0.302, 0.654, 1))
    atlas = Image.new("RGBA", (TILE[0] * 8, TILE[1] * 5))

    def write(slot, picture):
        atlas.paste(picture.resize(TILE, Image.Resampling.LANCZOS),
                    (slot % 8 * TILE[0], slot // 8 * TILE[1]))

    for index, tile in enumerate(apse):
        # The Virgin turns outward to Peter, the Apostle next to her.
        if index == 0:
            tile = ImageOps.mirror(tile)
        write(index, rgba_fresco(tile, 18 if index < 14 else 8))
    for index, tile in enumerate(motifs):
        write(16 + index, rgba_fresco(tile, 14) if index < 2 else door_icon(tile))

    for slot, tile in enumerate(apse[:14]):
        # Mary in the epistyle intercedes without the Child, unlike the apse.
        tile = motifs[3].crop((145, 8, 365, 248)) if slot == 0 else tile.crop((60, 0, 197, 150))
        write(22 + slot, medallion(tile))

    # Reuse only a bust crop in the templon's tiny central medallion.
    # The art and UVs of the main Christ fresco are left alone.
    christ = Image.open(ART / "apse_fresco.webp")
    w, h = christ.size
    write(36, medallion(christ.crop((round(w*.27), round(h*.083), round(w*.73), round(h*.485)))))
    write(37, plaster_border())
    narratives = icon_tiles(Path("source_art/svetitskhoveli/pillar_narratives.webp"), 2, (0, .5, 1))
    for i, painting in enumerate(narratives):
        size = (TILE[0], TILE[1] // 2)
        origin = ((6 + i % 2) * TILE[0], 4 * TILE[1] + i // 2 * size[1])
        atlas.paste(painting.resize(size, Image.Resampling.LANCZOS), origin)
    output = ART / "sanctuary_icons.webp"
    temporary = output.with_suffix(".tmp")
    atlas.save(temporary, format="WEBP", quality=92, method=4)
    temporary.replace(output)


if __name__ == "__main__":
    main()
