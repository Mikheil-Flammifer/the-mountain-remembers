# Jvari Monastery exterior

![Four views in the F5 scene, captured in Godot Compatibility](../previews/jvari_exterior.webp)

## Inspect the church

Open `world/mtskheta/jvari_exterior.tscn` and press **F6**. Xizane starts on the upper trail looking toward Svetitskhoveli. Turn around to see Jvari or walk downhill to Mtskheta. **R** returns to the overlook. This scene inherits the full playable valley and uses the normal journal, equipment and autosaves. It skips checkpoint placement on launch. **F5** still starts at Svetitskhoveli or resumes the saved checkpoint.

For the standalone gate, chapel and ruins, open `world/mtskheta/jvari_grounds_preview.tscn` and press **F6**. **F9** shows the source credit.

## View toward Mtskheta

![The valley before and after reframing, captured in Godot Compatibility](../previews/jvari_valley.webp)

The right column shows the current valley. The top row shows the actual F6 start with the HUD hidden. The lower row uses an elevated inspection camera, adjusted in the new capture to approximate the supplied photograph. That camera is only for comparison.

In F5, the church foundations sit at Y = 257 m and Y = 61 m, about 1,123 m apart horizontally. The requested 196 m rise puts Svetitskhoveli about 9.9° below the horizontal from Jvari. This adjustment belongs to the playable route. The original 16-bit terrain survey is unchanged.

F6 opens across the confluence with the cathedral left of Xizane and the opposite slope behind it. On the open western lip the camera uses up to 2.12× the normal focal length (about 33.5° vertical field of view) and moves back proportionally, subject to collision. Turning in place leaves the lens alone. The normal wide view returns beside Jvari and in Mtskheta.

### Descent to the Aragvi bridge

The lens used to widen from 33.5° to 65° over 125 m near Jvari. This made the cathedral shrink as Xizane approached it. The lens and haze now change gradually with distance along the axis between the two churches. The camera arm lifts over rising ground behind Xizane, with a smaller adjustment to the viewing angle to keep the skyline in frame. The spring arm still checks for obstacles.

Run `godot --headless --fixed-fps 60 --script res://tests/jvari_smoke.gd` to repeat the ten measurements. The test samples equal intervals along the mapped trail from the F6 overlook to the centre of the bridge. Distance is the straight line from Xizane to the cathedral foundation in the game. Height is the projected foundation-to-roof span at 720p, including any part hidden by trees. The test aims toward town at each stop and checks that the roof and Xizane's feet remain in frame.

| Stop | Distance (m) | Previous height (px) | Revised height (px) |
| --- | ---: | ---: | ---: |
| 1 · Jvari overlook | 1,122.3 | 52.4 | 52.4 |
| 2 | 1,038.7 | 37.8 | 56.8 |
| 3 | 954.9 | 29.3 | 62.4 |
| 4 | 876.8 | 32.0 | 68.6 |
| 5 | 796.4 | 35.4 | 75.0 |
| 6 | 722.6 | 39.0 | 80.5 |
| 7 | 638.5 | 44.0 | 84.5 |
| 8 | 561.0 | 50.0 | 89.0 |
| 9 | 479.3 | 58.5 | 96.6 |
| 10 · Timber bridge | 396.2 | 70.7 | 105.9 |

### Valley scenery

The game uses hand-shaped river bends and a wider pool at the meeting of the currents. The shared channel layout also places the sound sources and bank planting. The background hill, fields and clusters of small houses are visual interpretations of the reference. Their positions are approximate. The houses are closed exteriors with a shared mesh of 14 triangles, a single MultiMesh and collision in the existing scenery body. The 53 placements in the test capture leave the main trail clear.

[Earlier skyline comparison](../previews/jvari_skyline.webp)

The standalone grounds preview uses a miniature valley. Its town sits roughly 184 preview units from the parapet, so the three backdrop meshes rise together by 21 units for a drop of about 32 units. This approximates the same viewing angle.

### Distant ridges

The playable valley and standalone grounds preview share a 4096 × 384 transparent panorama. It uses the original JAXA AW3D30 v4.1 export described in the [terrain notes](../../tools/terrain/README.md). The bake projects terrain from an eye height of 659 m, sampling outward to the tile boundary or 52 km. The panorama wraps clockwise from north. The horizontal line through its middle represents eye level.

The game exaggerates the apparent relief to make the mountains read clearly from the trail. The bake multiplies elevation angles by 1.58, lifts the far layers by up to 4.2° and adds small folds and atmospheric shading. These are artistic choices. The background stays fixed as the player moves. Only the nearer hills have parallax. The survey scene keeps its original panorama.

To rebuild, put GDAL's `gdal_translate` on PATH and run these commands from the project root with the original elevation tile.

```powershell
godot_console --headless --path . --script res://tools/terrain/bake_horizon.gd -- "D:\Terrain\V4_1_45.18_42.26.tif"
godot_console --headless --path . --import
```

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
