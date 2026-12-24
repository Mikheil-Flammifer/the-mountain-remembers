# Mtskheta to Jvari • terrain survey

Open res://world/terrain/mtskheta_jvari.tscn and press F6. The scene is independent of the main game. It includes a camera for inspecting relief, with the original fortified cathedral and Jvari church. It omits characters, a modelled water surface or a finished trail.

- Drag the left mouse button to orbit. Scroll to zoom in overview.
- 1 frames Svetitskhoveli from the south, 2 frames Jvari from the southwest. Hold W toward Jvari or S toward Mtskheta. Drag to look around. Space switches views. R resets.
- The gold ribbon traces the proposed route in overview. The lighter terrain follows playable.tif. Only triangles with all three vertices in its core receive collision. The dark skirt supplies visual context and has no collision.

One unit is one metre. X is east, Z is south, and Y is elevation minus 400 m. The local origin in plan is the Mtskheta anchor. The original JAXA AW3D30 v4.1 export has 253.8 m sampling. Cubic interpolation onto the 31.73 m mask grid preserves regional relief but cannot resolve individual cliffs, bridges or banks. The centreline can cross water. The panorama is a single colour backdrop from the same elevation data, with an approximate midpoint viewpoint. It cannot show parallax.

To rebuild, run python tools/terrain/region.py /path/to/V4_1_45.18_42.26.tif with GDAL, NumPy, SciPy and Pillow. The generated data contains UInt16 centimetres above the datum and original UInt16 mask weights. Only the colour panorama uses WebP. If changing the mask, review the crop and intermediate route points in region.py. Regenerate, import the project, then run godot --headless --script res://tests/terrain_route.gd to check camera modes, normals and collision.

## Playable valley bake

The game and Jvari preview load `world/terrain/valley.res` directly. The separate F6 survey above still builds from the original grid. Rebuild the playable resource after changing the survey, relief, routes, landmark or bridge positions, river geometry, procedural textures, planting, stones, house footprints or scenery generators. Commit the resource alongside the changed inputs.

Run these commands from the project root after importing assets. The bake needs a graphics device to serialize instance transforms and colors. The validation runs headless.

```powershell
godot --path . --rendering-method gl_compatibility --script res://tools/terrain/bake_valley.gd
godot --headless --path . --script res://tests/valley_bake_smoke.gd
godot --rendering-method gl_compatibility --fixed-fps 60 --script res://tests/minankari_stones.gd
godot --headless --fixed-fps 10 --script res://tests/valley_walk.gd
```

The bake computes normals across the entire valley before splitting it into sections of up to 48 × 48 cells. The duplicates along section boundaries keep the original positions, normals and sediment colors. The 73,872 terrain triangles retain their original diagonals. More visible sections can mean more draw calls, especially on the overlook. The saved data also contains the grain, gravel, trail and contact mipmaps, the indexed water surface and the seeded scenery batches. The bridge and player state remain separate.

When changing the cathedral or its enclosure, verify the occluders in `world/terrain/valley.gd` against each exterior LOD, including views through both gates and under the porch. Toggle viewport occlusion culling from the remote inspector to compare the same view. The occluders follow the exterior's visibility when entering the cathedral.

## Landmark alignment

Project WGS84 positions into EPSG:32638 and subtract the projected origin (41.842 N, 44.721 E). Negate the northing difference for Godot Z. The references locate the sites approximately, without survey-grade building corners or exact bearings.

- [Svetitskhoveli](https://en.wikipedia.org/wiki/Svetitskhoveli_Cathedral) at 41.8419 N, 44.7211 E. Use the local DEM estimate of 461 m. Rotate the full complex by 180 degrees so its +X western porch faces west.
- [Jvari](https://en.wikipedia.org/wiki/Jvari_Monastery) at 41.83861 N, 44.73389 E. Use the [reported 656 m summit](https://afe-adb.org/sites/default/files/images/newsletter-65.pdf#page=20) to restore the peak smoothed by the DEM. Retain the existing church orientation.

The scene levels the footprints and blends back into the source relief. The original 16-bit data stays unchanged. Survey endpoints are viewpoints outside the buildings. Reuse the landmark assets directly to avoid importing the other scenes' ground planes, cameras and player.

Original scans under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) with project adaptations documented in [Svetitskhoveli](../../docs/technical/svetitskhoveli.md) and [Jvari](../../docs/technical/jvari.md). Cathedral by [bumbeishvili](https://sketchfab.com/3d-models/22362072fe5d4bd08ea78e89df4b3e4c), monastery by [Mikhail Volkov](https://sketchfab.com/3d-models/6d0b08cb79d14b0a96fd152e5e272b9d).
