"""Seamless rubble masonry for the curtain walls and court buildings."""

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree


def rubble_tile(size=1024):
    rng = np.random.default_rng(1659)
    # Staggered courses of rough, flattened stones. Periodic nearest-neighbour
    # distances let offsets cross a tile boundary without cutting a stone there.
    ny, nx = 12, 8
    j, i = np.mgrid[:ny, :nx]
    cx = (i + 0.44 * (j % 2) + rng.uniform(-0.24, 0.24, i.shape)) % nx
    cy = (j + rng.uniform(-0.29, 0.29, i.shape)) % ny
    centers = np.stack((cx.ravel(), cy.ravel()), axis=1)
    y, x = np.mgrid[:size, :size] / size
    noise = rng.normal(size=x.shape)

    def variation(width):
        blurred = gaussian_filter(noise, width, mode="wrap")
        return blurred / blurred.std()

    surface = variation(7)
    px = (x * nx + 0.054 * surface + 0.046 * np.sin(y * 20 * np.pi)) % nx
    py = (y * ny + 0.07 * variation(11)) % ny
    distances, ids = cKDTree(centers, boxsize=(nx, ny)).query(
        np.stack((px, py), -1), k=2
    )
    edge = distances[:, :, 1] - distances[:, :, 0]
    joint = np.clip((edge - 0.024) / 0.135, 0, 1)
    bevel = joint * joint * (3 - 2 * joint)
    stone_id = ids[:, :, 0]
    # Match the cathedral's unlit sandstone (~163, 143, 112). Keep the
    # fieldstone slightly darker and reserve lighter cuts for the gate.
    palette = np.array(
        [
            [153, 134, 106],
            [163, 140, 109],
            [151, 135, 110],
            [168, 146, 116],
            [154, 131, 101],
            [159, 141, 113],
        ]
    )
    stone = palette[rng.integers(len(palette), size=len(centers))[stone_id]].astype(
        float
    )
    stone += (4 * surface + 2.5 * variation(2) + 4 * variation(28) + 1.2 * noise)[
        ..., None
    ]
    mortar = np.array([133, 117, 92]) + (3 * surface + 2 * noise)[..., None]
    # Bake bevel highlights and hairline crevices into albedo.
    slope = (
        np.roll(bevel, 2, 0)
        - np.roll(bevel, -2, 0)
        + 0.55 * (np.roll(bevel, 2, 1) - np.roll(bevel, -2, 1))
    )
    color = mortar + (stone - mortar) * bevel[..., None]
    color += (13 * slope - 8 * np.exp(-((edge / 0.030) ** 2)))[..., None]
    # A dressed bonding course also supplies cut stone to the gate archivolts.
    # The joints line up across repeats. Each arch wedge samples one block.
    band = (y >= 0.75) & (y < 0.875)
    col = np.floor(4 * x)
    vertical = np.abs(4 * x - np.rint(4 * x)) / 4
    dist = np.minimum(vertical, np.minimum(abs(y - 0.75), abs(y - 0.875)))
    dressed = (
        np.array([172, 150, 118])
        + (
            np.sin(col * 4.3) * 5
            + 3 * surface
            + 2 * variation(2)
            - 28 * np.exp(-((dist / 0.005) ** 2))
        )[..., None]
    )
    color[band] = dressed[band]
    return Image.fromarray(np.uint8(np.clip(color, 0, 255)))
