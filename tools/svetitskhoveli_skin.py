"""Smooth scan chatter across UV cuts while preserving walls, ledges and ridges."""

import numpy as np


def relax_scan_skin(position, triangles):
    # Group UV duplicates before relaxation so texture seams do not split.
    _, unique, welded_ids = np.unique(
        np.rint(position * 10000).astype(np.int32),
        axis=0,
        return_index=True,
        return_inverse=True,
    )
    welded = position[unique].astype(float)
    faces = welded_ids[triangles]
    edges = faces[:, (0, 1, 1, 2, 2, 0)].reshape(-1, 2)
    edges, incidence = np.unique(np.sort(edges, axis=1), axis=0, return_counts=True)
    start, end = edges.T

    # Flat wall and roof patches are noisy at the decimation scale. Use the
    # surface normals to avoid averaging the opposite side of a sharp edge.
    normal = np.zeros_like(welded)
    a, b, c = welded[faces].transpose(1, 0, 2)
    cross = np.cross(b - a, c - a)
    for corner in faces.T:
        np.add.at(normal, corner, cross)
    normal /= np.maximum(1e-8, np.linalg.norm(normal, axis=1, keepdims=True))
    delta = welded[end] - welded[start]
    length = np.linalg.norm(delta, axis=1)
    agreement = np.einsum("ij,ij->i", normal[start], normal[end])
    weight = np.clip((agreement - 0.4) / 0.60, 0, 1) ** 2
    weight /= np.maximum(0.22, length)
    weight *= incidence == 2
    offsets = np.zeros_like(welded)
    total = np.zeros(len(welded))
    np.add.at(offsets, start, weight[:, None] * delta)
    np.add.at(offsets, end, -weight[:, None] * delta)
    np.add.at(total, start, weight)
    np.add.at(total, end, weight)
    offset = offsets / np.maximum(1e-6, total[:, None])

    # Move only along the normal. Keep all boundaries, and the first course
    # near the courtyard where walls and the player collision must agree.
    distance = np.einsum("ij,ij->i", offset, normal)
    distance = np.clip(0.78 * distance, -0.22, 0.22)
    distance[np.unique(edges[incidence != 2])] = 0
    distance[welded[:, 1] < 2.10] = 0
    return (welded + normal * distance[:, None])[welded_ids].astype(position.dtype)
