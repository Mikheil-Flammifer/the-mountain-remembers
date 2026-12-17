# Mtskheta to Jvari • terrain survey

Open res://world/terrain/mtskheta_jvari.tscn and press F6. The scene is independent of the main game. It includes a camera for inspecting relief, without buildings, characters, a modelled water surface or a finished trail.

- Drag the left mouse button to orbit. Scroll to zoom in overview.
- 1 starts at Mtskheta, 2 at Jvari. Hold W toward Jvari or S toward Mtskheta. Drag to look around. Space switches views. R resets.
- The gold ribbon traces the proposed route in overview. The lighter terrain follows playable.tif. Only triangles with all three vertices in its core receive collision. The dark skirt supplies visual context and has no collision.

One unit is one metre. X is east, Z is south, and Y is elevation minus 400 m. The local origin in plan is the Mtskheta anchor. The original JAXA AW3D30 v4.1 export has 253.8 m sampling. Cubic interpolation onto the 31.73 m mask grid preserves regional relief but cannot resolve individual cliffs, bridges or banks. The centreline can cross water. The panorama is a single colour backdrop from the same elevation data, with an approximate midpoint viewpoint. It cannot show parallax.

To rebuild, run python tools/terrain/region.py /path/to/V4_1_45.18_42.26.tif with GDAL, NumPy, SciPy and Pillow. The generated data contains UInt16 centimetres above the datum and original UInt16 mask weights. Only the colour panorama uses WebP. If changing the mask, review the crop and intermediate route points in region.py. Regenerate, import the project, then run godot --headless --script res://tests/terrain_route.gd to check camera modes, normals and collision.
