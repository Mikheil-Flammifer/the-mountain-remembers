# Jvari Monastery exterior

![Four views in the F5 scene, captured in Godot Compatibility](../previews/jvari_exterior.webp)

## Inspect the church

**F5** loads the valley. Follow the ochre trail from Svetitskhoveli, cross the Aragvi and climb to Jvari. For a shorter walk, open `world/mtskheta/jvari_exterior.tscn` and press **F6**. This preview has its own terrain, gate, smaller northern chapel, ruins and overlook. Both scenes instance `assets/environments/jvari/jvari.tscn`. **F9** shows the source credit.

## Reconstruction

The supplied binary glTF matches the source SHA-256 in [source_metadata.json](../../assets/environments/jvari/source_metadata.json). The original model is [Jvari Monastery, Georgia, UNESCO World Heritage](https://sketchfab.com/3d-models/jvari-monastery-georgia-unesco-world-heritage-6d0b08cb79d14b0a96fd152e5e272b9d) by [Mikhail Volkov](https://sketchfab.com/mgv), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The former near mesh contained holes through the lower church and triangles with flat fallback colors. The new exterior uses the footprint, wall sections, roof heights, octagonal drum and slight rotation measured on that scan crop. Its foundation extends 32 cm below the local ground plane. The top of the cross remains at 19.915 m. The rebuilt mesh supplies its own porch and threshold, so the standalone preview hides the earlier repair on the grounds.

Stone courses, arches, woodwork, clay tiles and low reliefs are artistic interpretations for the game. The [eastern and southern ornament](https://en.wikipedia.org/wiki/Jvari_Monastery#Architecture) is simplified. No inscription was reconstructed. The three existing collision boxes remain approximate and the church interior remains closed. The small steps and moldings are visual details.

## Runtime budget

| Camera distance | Previous triangles | Current triangles |
| --- | ---: | ---: |
| Under 50 m | 29,025 | 15,415 |
| 50–95 m | 8,474 | 3,634 |
| Beyond 95 m | 2,334 | 631 |

All three meshes use a shared culling box and one opaque material with one 2048 × 2048 WebP atlas. Godot visibility ranges switch the meshes with 3 m margins. The far mesh casts no shadows. The saved glTF meshes include normals, normalized UVs and baked vertex shading. There is no runtime modeling or texture generation. Triangle counts alone do not establish frame rate on target hardware.

## Rebuild and test

With Python, NumPy, SciPy and FFmpeg with WebP support installed, run the following from the project root.

```powershell
python tools/jvari/build.py
godot_console --headless --path . --import
godot_console --headless --path . --script res://tests/jvari_smoke.gd
godot_console --headless --path . --fixed-fps 10 --script res://tests/valley_walk.gd
```

Use `--mesh-only` to skip baking the atlas. The measured profiles live in `tools/jvari/build.py`. The source scan is unnecessary for a normal rebuild. The independent preview grounds still use `tools/build_jvari_grounds.gd`.

The [previous revision](https://github.com/Mikheil-Flammifer/the-mountain-remembers/tree/8c9e4436cc637ee9082689f4f0e42780e335fa56/assets/environments/jvari) preserves the earlier geometry. Its optimization and fresco reports, `albedo.webp` and `tools/style_jvari.py` document the old scan pipeline. Running that color tool on the new assets would overwrite the current UV sheet.
