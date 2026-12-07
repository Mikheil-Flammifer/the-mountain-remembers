# Historical exterior cleanup

This pass replaces the visual representation used by `svetitskhoveli.tscn` with a cleaned adaptation of the same CC BY 4.0 model by **bumbeishvili**. Source URL and attribution remain in the scene, third-party notices and F9 credits.

The original archive was cropped into the previous calibrated coordinate frame. The surrounding town and ground, detached debris and the eastern construction area were excluded. A stepped, gabled eastern end replaces the obscured scan, with stone and window details projected from the cleaned reference views. This is a visual approximation suitable for a 16th–17th century setting, not a dated reconstruction. The shared atlas has some visible projection seams and baked photographic lighting.

The saved glTF has three indexed meshes and an external binary buffer; one 2048 x 2048 atlas and shared Godot material are assigned in the reusable scene. Standard Godot scene import replaces the need to build native resources offline on the author's machine. No scripts generate geometry at runtime. Existing collision and world placement are retained as approximations; inspect the rebuilt eastern end locally.

| LOD | Triangles |
|---|---:|
| Near | 23,999 |
| Middle | 7,000 |
| Far | 2,199 |

The distance boundaries remain 60 m and 115 m. Source buffer is 943,734 bytes; atlas is 259,614 bytes. Exact mesh bounds are recorded in historical_metrics.json. The older native resources remain in the repository for reference/recovery, but the landmark scene no longer references them. The original optimizer/build recipe refers to the earlier scan version and should not be rerun over the historical scene without deliberate review.

Validation in this pass: mesh bounds, unit normals, indices and shared atlas, CPU textured previews from south/east/oblique at all three detail levels, and uploaded Git blob checksum verification. Godot import, runtime LOD transitions, wall collision and Windows/MX330 FPS have not been tested in this environment. Open the project in Godot to import the new asset before running. The existing cathedral smoke test is a useful local integration check; it retains the earlier collision and distance checks. 
