# Jvari Monastery — exterior model

A reusable landmark for the game's 16th–17th-century setting. The main domed church dates to the late sixth/early seventh century. This is a game adaptation of a modern photographic scan, not a surveyed reconstruction of how the entire site appeared in 1500–1699.

## Asset and preview
- Reusable scene: `res://assets/environments/jvari/jvari.tscn`.
- Walkable standalone inspection scene: `res://world/mtskheta/jvari_exterior.tscn`. Open it and press F6, or run `godot --path . res://world/mtskheta/jvari_exterior.tscn`.
- The main game scene, existing cathedral and story progression are unchanged. This preview uses an intentionally simple flat ground and invisible perimeter, not a reconstruction of the hill or the Mtskheta road.
- WASD and mouse camera; R resets the player. F9 displays the original model attribution.

## Source and adaptations

Original: **Jvari Monastery, Georgia, UNESCO World Heritage** by **Mikhail Volkov** ([creator](https://sketchfab.com/mgv), [model](https://sketchfab.com/3d-models/jvari-monastery-georgia-unesco-world-heritage-6d0b08cb79d14b0a96fd152e5e272b9d)), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See the source metadata and third-party notices.

The source is the user-supplied binary glTF scan (the filename ends in .circ). The large surrounding scan, ground, neighboring buildings and uncertain attached structures were excluded rather than inventing their historical state. The main church's stonework, cruciform massing and octagonal roof drum were retained. Small scan gaps and an occluded area were filled approximately; a simple cross was added as a period-inspired placeholder. Some modern restoration details and lighting are baked into the source, and photographic seams may still show. No interior, full monastery enclosure, or exact period reconstruction is claimed.

## Geometry budget

| Representation | Triangles | Camera distance |
| --- | ---: | --- |
| Source scan | 401,116 | Not shipped |
| Near | 29,025 | 0–50 m |
| Mid | 8,474 | 50–95 m |
| Far | 2,334 | 95 m and farther |

All three use one surface and a shared 2048 × 2048 WebP atlas. The original photographic atlas (639,806 bytes) is retained for provenance and rebuilding; the runtime material now uses the 402,488-byte Living Fresco atlas. The distant meshes use palette-restyled, source-derived surface colors and a white atlas patch, avoiding distorted UVs. The near model uses photographic UVs with color fallback on 1,565 triangles. Scale is approximately 20.65 × 16.51 × 19.94 m (including cross). Saved meshes are glTF text files with embedded geometry; no Blender plugin or conversion at runtime is needed. Use the wrapper scene to apply the shared atlas. No per-frame LOD script: Godot visibility ranges and three-meter margins control transitions; far representation does not cast shadows. Collision uses three approximate static box proxies; the interior is intentionally inaccessible. Refine the proxies during a local walk test.

## Verification

The exported buffers, indices, UV/color streams, triangle counts and bounds were checked offline. Two-sided offline renders were visually inspected. Godot was not available in the authoring environment; actual editor import, collision feel, LOD transitions, and FPS on target hardware remain local checks.

After importing in Godot, run:
```powershell
godot_console --headless --path . --script res://tests/jvari_smoke.gd
```

## Living Fresco — Sacred Hill

The author's requested visual direction is documented in [the regional art guide](../art/living-fresco.md). This pass is surface-only: edge-preserving offline texture filtering reduces photographic noise; a continuous palette remap creates pale warm masonry, terracotta roof tones and muted olive/umber shadows. Geometry-aware roof hints and matching recolored fallback vertex RGB support all three LODs. The actual original roof, windows, arches and exterior shape are not redesigned. The original scan still contains the pre-existing imperfections and repairs; no structural repairs are made in this pass.

The near/mid/far glTF files retain the exact position, normal, UV and index buffer bytes, vertex and triangle counts, and alpha values. Only RGB values at the constant fallback UV were modified. The scene and collision resources and visibility bands are unchanged. See [the geometry verification record](../../assets/environments/jvari/fresco_report.json). The material still uses one opaque StandardMaterial3D and one atlas, no extra shader or runtime texture processing. The standalone exterior preview uses warmer ambient light, a golden-olive ground and a muted pale sky, without changing terrain geometry.

![Same mesh before and after styling, offline render](../previews/jvari_fresco.webp)

### Rebuild

The preserved source snapshot is commit `bdca5717e5c2e44e561f47ca055db6d37e2d1f90`. Obtain its original `near.gltf`, `mid.gltf`, `far.gltf`, and `albedo.webp` in a separate folder (for example using `git worktree add --detach ../tmr-jvari-source bdca5717e5c2e44e561f47ca055db6d37e2d1f90`). Run the offline color tool with Python, NumPy, OpenCV and Pillow:
```powershell
python tools/style_jvari.py ../tmr-jvari-source/assets/environments/jvari assets/environments/jvari
```
Do not feed already graded vertex colors into the tool. The exported bytes were checked against Git blob hashes, and offline rendered views were reviewed. The current environment does not have Godot; import, actual lighting, LOD transition and performance are still to be verified in Godot on the author's machine. The offline comparison is not a Godot screenshot.
