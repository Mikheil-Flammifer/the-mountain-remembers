# Jvari Monastery — exterior model

A reusable landmark for the game's 16th–17th-century setting. The main domed church dates to the late sixth/early seventh century. This is a game adaptation of a modern photographic scan, not a surveyed reconstruction of how the entire site appeared in 1500–1699.

## Asset and preview
- Reusable scene: `res://assets/environments/jvari/jvari.tscn`.
- Walkable standalone inspection scene: `res://world/mtskheta/jvari_exterior.tscn`. Open it and press F6, or run `godot --path . res://world/mtskheta/jvari_exterior.tscn`.
- Reusable exterior grounds: `res://assets/environments/jvari/jvari_grounds.scn`. The standalone scene places the grounds around the existing church and has its own player spawn and sky. The Mtskheta-to-Jvari route is still a separate milestone.
- Walk uphill with WASD, follow the flagstones through the gate, then bear left at the forecourt to reach the overlook. The path around the church leads to the smaller northern chapel and dwelling ruins. R resets Xizane to the approach. F9 displays attribution.

## Source and adaptations

Original: **Jvari Monastery, Georgia, UNESCO World Heritage** by **Mikhail Volkov** ([creator](https://sketchfab.com/mgv), [model](https://sketchfab.com/3d-models/jvari-monastery-georgia-unesco-world-heritage-6d0b08cb79d14b0a96fd152e5e272b9d)), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See the source metadata and third-party notices.

The supplied `.circ` is a binary glTF and matches the recorded source SHA-256. The church keeps its optimized scan, stonework, cruciform massing and octagonal drum. A recessed timber closure and low stonework help fill gaps at the lower porch in the exterior scene. The original geometry still carries visible photographic seams and some repair details.

The authored grounds use the scan and published site descriptions for the rocky ridge, fragmentary enclosure, northern chapel and views of the Aragvi and Mtkvari. The gate, footpaths, partial walls and distant town are laid out for exploration as a period-inspired interpretation. The valley is compressed to frame the confluence. [UNESCO site description](https://whc.unesco.org/document/140426#page=7) · [UNESCO nomination dossier](https://whc.unesco.org/document/154073#page=2)

## Geometry budget

| Representation | Triangles | Camera distance |
| --- | ---: | --- |
| Source scan | 401,116 | Not shipped |
| Near | 29,025 | 0–50 m |
| Mid | 8,474 | 50–95 m |
| Far | 2,334 | 95 m and farther |

All three use one surface and a shared 2048 × 2048 WebP atlas. The original photographic atlas (639,806 bytes) is retained for provenance and rebuilding; the runtime material now uses the 402,488-byte Living Fresco atlas. The distant meshes use palette-restyled, source-derived surface colors and a white atlas patch, avoiding distorted UVs. The near model uses photographic UVs with color fallback on 1,565 triangles. Scale is approximately 20.65 × 16.51 × 19.94 m (including cross). Saved meshes are glTF text files with embedded geometry; no Blender plugin or conversion at runtime is needed. Use the wrapper scene to apply the shared atlas. No per-frame LOD script: Godot visibility ranges and three-meter margins control transitions; far representation does not cast shadows. Collision uses three approximate static box proxies; the interior is intentionally inaccessible. Refine the proxies during a local walk test.

## Verification

The Godot 4.7.2 headless smoke test checks the church LOD resources, walkable uphill approach, gate opening and piers, overlook floor, and fall recovery. Target-hardware FPS remains a local check.

After importing in Godot, run:
```powershell
godot_console --headless --path . --script res://tests/jvari_smoke.gd
```

## Living Fresco — Sacred Hill

The author's requested visual direction is documented in [the regional art guide](../art/living-fresco.md). This pass is surface-only: edge-preserving offline texture filtering reduces photographic noise; a continuous palette remap creates pale warm masonry, terracotta roof tones and muted olive/umber shadows. Geometry-aware roof hints and matching recolored fallback vertex RGB support all three LODs. The actual original roof, windows, arches and exterior shape are not redesigned. The original scan still contains the pre-existing imperfections and repairs; no structural repairs are made in this pass.

The near/mid/far glTF files retain the exact position, normal, UV and index buffer bytes, vertex and triangle counts, and alpha values. Only RGB values at the constant fallback UV were modified. The scene and collision resources and visibility bands are unchanged. See [the geometry verification record](../../assets/environments/jvari/fresco_report.json). The material still uses one opaque StandardMaterial3D and one atlas, no extra shader or runtime texture processing. The exterior uses warm ambient light, ochre paths, muted olive scrub, and a pale Kartli sky above the valley haze.

![Same mesh before and after styling, offline render](../previews/jvari_fresco.webp)

### Rebuild

The preserved source snapshot is commit `bdca5717e5c2e44e561f47ca055db6d37e2d1f90`. Obtain its original `near.gltf`, `mid.gltf`, `far.gltf`, and `albedo.webp` in a separate folder (for example using `git worktree add --detach ../tmr-jvari-source bdca5717e5c2e44e561f47ca055db6d37e2d1f90`). Run the offline color tool with Python, NumPy, OpenCV and Pillow:
```powershell
python tools/style_jvari.py ../tmr-jvari-source/assets/environments/jvari assets/environments/jvari
```
Do not feed already graded vertex colors into the tool. The original surface comparison was rendered offline.

### Rebuild the grounds

The hill, enclosure, vegetation, and wider valley are baked in a native scene. The close hillside has one static ground collider. The gate and walls use simple static box proxies. The two rivers, rooftops, and far ridges are visual scenery. The original church LODs and shared atlas remain in use.

```powershell
godot_console --headless --path . --script res://tools/build_jvari_grounds.gd
```
