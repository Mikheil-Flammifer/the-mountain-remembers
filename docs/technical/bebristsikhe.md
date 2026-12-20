# Bebristsikhe · ბებრისციხე

Open `res://world/mtskheta/bebristsikhe_exterior.tscn` in Godot and press **F6**.
Walk forward through the lower gate, up the sloped yard and through the second arch.
Press **R** with the default bindings to restart. The tower doors are closed.
The flat ground and sky provide a standalone model preview. The main game remains separate.

![Blender preview of the reconstructed exterior](../previews/bebristsikhe.webp)

## Source and interpretation

Adapted from [Bebristsikhe, Mtskheta, Georgia](https://sketchfab.com/3d-models/bebristsikhe-mtskheta-georgia-b65ef18ce7174699af4ad9eec8b4ebc5)
by [bumbeishvili](https://sketchfab.com/bumbeishvili), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Keep this attribution with the model. The modern scan supplied the footprint. The game
version rebuilds the walls, towers, roofs and gates with new geometry and materials.

V. Nikolaishvili and colleagues, [ბელტისციხე – ბებრისციხე](https://saunje.ge/index.php/eksponatebi?catid=9&id=1276%3A2012-07-12-17-35-42&view=article)
(Tbilisi, 2009), report use during the 14th–18th centuries. A tile from the site has a parallel
from the second half of the 17th century. The disturbed deposits cannot establish the condition
of each wall in the 1690s. The reconstruction imagines a usable fort with a low, weathered eastern tower.
The four levels of the southwest keep and three of the northern tower follow the archaeological
description. Roof shapes, the timber gallery, gate placement, lower enclosure, wall heights
and degree of repair are artistic estimates.

## Asset and rebuild

The reusable scene is `res://assets/environments/bebristsikhe/bebristsikhe.tscn`.
The original BebrisTsikheNew.glb has SHA-256
`e2d68f9d9a8590a8755e2b8b8386d8004f7791496851e6846b33a4317842910b`.
The scan was levelled using wall normals with approximate up vector (0.00673, 0.90093, 0.43392).
The plan was traced by hand from a top projection and scaled using the reported tower dimensions.
The editable points in the builder use metres. The source scan is not needed at runtime.

Run `python tools/build_bebristsikhe.py` with NumPy, SciPy and Pillow to regenerate the
glTF, binary buffer, 1024-pixel tileable texture and static collision. The near mesh has
15,760 triangles and the distant mesh has 1,824. They share a material and culling bounds,
switching at 145 metres. The static shell has 607 collision triangles.

After importing, run `godot --headless --path . --fixed-fps 10 --script res://tests/bebristsikhe_walk.gd`
to check the spawn, camera, both gates, upper court, reset and distance meshes.
