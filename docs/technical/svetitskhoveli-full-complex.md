# Svetitskhoveli — full fortified complex

The playable complex uses the **late 17th century** as its visual reference. The main route leads from the gatehouse through the western porch and into the nave. The screenshots compare the previous cathedral exterior with the scan-fitted western entrance and show the corrected roofline and porch in Godot.

![Godot views comparing the old façade with the stepped western entrance and recessed porch](../previews/svetitskhoveli_west_entrance.webp)

## Scenes

- Reusable full complex: `res://assets/environments/svetitskhoveli_full/svetitskhoveli_full.tscn`. Its `Cathedral` child directly instances the existing `res://assets/environments/svetitskhoveli/svetitskhoveli.tscn` at its established ground-fit offset, Y=-1.2. The new `Fortifications` child provides the enclosure, towers, main gate, wall chapel, roofed range, and remains.
- Active exterior: `res://world/mtskheta/svetitskhoveli_full_exterior.tscn`. This contains only world geometry, paths, boundaries and the reusable full complex. The main scene directly instances it.
- Standalone walkable review: `res://world/mtskheta/svetitskhoveli_full_preview.tscn`. Open it and press F6. Xizane starts outside the main gate, with the usual controls and F9 source credit. The gatehouse leads into the courtyard. The chapel beside it has a closed door. The preview closes the approach opening with a safety boundary.
- F5 runs `scenes/main/mtskheta.tscn` with the cathedral and Jvari in the valley. From the courtyard, follow the worn path west to the gatehouse. The original course scene still connects to the same exterior through its north gate.

## Wall chapel and sandstone

![Godot views of the wall chapel, gateway, sanctuary and cathedral](../previews/svetitskhoveli_wall_chapel.webp)

The tall structure in the supplied model aligns with the second wall bay at local Z=39 m. The small church here is a period-inspired interpretation for the game. Its hall, bell chamber and roof were modeled by hand. The scanned structure provided a location and approximate silhouette. The door and steps are exterior details. The only walking route through this wall is the gatehouse at Z=16.1 m. The cathedral’s western porch still leads to the playable interior.

The chapel keeps the dressed blocks, recesses and roof tiles from the Living Fresco texture. Its stone uses the same neutral tint and ground lighting as the enclosure. The main cathedral keeps the same three levels of detail. Its shader warms the pale masonry and shades the sanctuary frame dark red in the eastern elevation of the 2464-pixel atlas. If the atlas is repacked, update the frame coordinates in `limestone_surface.gdshaderinc` and swatches in `tools/svetitskhoveli_chapel.py`.

## Aisles, transepts and sanctuary

The left column shows the previous exterior. The right shows the rebuilt sides, a closed side door and the eastern sanctuary under the same courtyard lighting.

![Godot before and after views of the north aisle, side door and eastern sanctuary](../previews/svetitskhoveli_facades.webp)

The long walls are planar stone courses with raised arches, capitals, jambs, sills and stepped cornices. They meet the existing western entrance and eastern sanctuary at the measured corners. The side bays and carved patterns are an interpretation for the game. The western porch remains the playable entrance.

Each distance model uses one surface and the same 2464 × 2464 atlas as before. Both aisle elevations use 26 texels per metre in the former scan slots. The offline bake adds contact shading, joints, incisions, narrow lights and ironwork. The far model keeps the large transept arches and uses the bake for the smaller mouldings. The lower walls now connect directly to the courtyard. The old backing and door patch are no longer instanced.

To regenerate the model, extract the asset directory at the pre-rebuild revision into a temporary directory outside the game. From the repository root, with Python, NumPy and Pillow installed, run the following commands in a POSIX shell.

```sh
source_dir=$(mktemp -d)
git archive 517ebe5d3c06468e2c6cd39ea3f98a932be5ca63:assets/environments/svetitskhoveli | tar -x -C "$source_dir"
python tools/svetitskhoveli_facades.py "$source_dir"
godot --headless --import
godot --headless --script res://tests/svetitskhoveli_full_smoke.gd
```

The builder checks the source buffer before reusing the authored sections. Always start from the specified revision to avoid recompressing the baked atlas multiple times.

## Courtyard lighting and planting

![Godot Compatibility views of the planted courtyard and the eastern sanctuary niches](../previews/svetitskhoveli_courtyard.webp)

The full exterior used by F5 and F6 shares a painted courtyard texture with worn paths and soft contact shading. Twelve cypresses and eight broadleaf trees frame the walkways. Grass tufts are grouped into 12 short-range MultiMesh batches. The grass uses opaque blade geometry with a small vertex wind shader and skips the shadow pass. Each type of tree uses one instanced mesh with painted vertex colors, and only trunks get simple cylinder collision. The worn approach to the western porch stays clear of tree trunks and grass clumps.

A 300-triangle shell casts the cathedral shadow across all three detail levels. The exterior combines baked masonry shading with direct sun and ambient fill. The courtyard, planting and fortifications receive the sun shadows. Godot visibility dependencies select the three models at 60 and 115 metres with a three-metre margin. The entrance, sixteen-sided drum, conical roof and carved sanctuary window retain their original profiles.

The saved ground and plants require no mesh generation during play. To rebuild the ground and backing meshes, run `python tools/build_svetitskhoveli_courtyard_surfaces.py` with Pillow and NumPy. To rebuild the instanced vegetation, run `godot --path . --rendering-method gl_compatibility --script res://tools/build_svetitskhoveli_courtyard.gd` with a display. The headless dummy renderer cannot save MultiMesh transforms.

## Source and history

Source: the supplied archive `svetitskhoveli-cathedral-mtskheta-georgia(1).zip`, SHA-256 `fd93e4c53015c45f2fa4bcc92667fbfc10aa8b0ee15173c97f03cb0d393ba592`, containing the CC BY 4.0 [scan by bumbeishvili](https://sketchfab.com/3d-models/svetitskhoveli-cathedral-mtskheta-georgia-22362072fe5d4bd08ea78e89df4b3e4c). The inner source GLB hash matches the earlier recorded source.

The 11th-century cathedral underwent repeated repairs. Erik Thunø records the dome’s collapse in the 1656 earthquake and its subsequent restoration. The scan records the western end behind scaffolding. Measurements from its archived crop and Thunø’s north-west photograph guided the stepped roofline, upper blind arch, narthex and open entrance porch. At the opposite end, the rebuilt sanctuary elevation follows the scan’s tall central opening and flanking niches and retains its painted stone detail. Thunø identifies the western porch as the cathedral’s main entrance. [Princeton Medieval Black Sea Project, text and figures 2–3](https://medievalblackseaproject.princeton.edu/svetitskhoveli-cathedral-erik-thuno/)

Mariam Didebulidze dates Grigol Guljavarashvili’s paintings on the Life-Giving Pillar to 1678–1688. She identifies the shrine on the south side, its narrative scenes, and a New Testament Trinity on the north face. The game uses a cubic masonry base, an open arched canopy and four original AI-assisted painted compositions. They depict the rising pillar, Mirian and Nana in veneration, the Trinity and Mirian’s conversion. Their simplified arrangement and proportions are game artwork. [ATINATI, *Murals of Svetitskhoveli Cathedral in Mtskheta*](https://www.atinati.com/news/64a7236089f23d0038776c70)

The medieval gateway and palace remains provide evidence for the earlier complex. The surviving defensive circuit is associated with Erekle II’s works in 1787. The game uses the scan-informed perimeter for navigation, plain stretches of rubble wall, dressed gate surrounds and selective battlements. Tower locations, the roofed palace range, courtyard surface and gate orientations remain interpretive. The current palace of Anton II belongs to a later period. [Georgian destination information](https://dmo.ge/en/region/Svetitskhoveli-monastery/) · [UNESCO heritage documentation](https://whc.unesco.org/document/156436)

Historical references:
- [UNESCO, Historical Monuments of Mtskheta](https://whc.unesco.org/en/list/708/)
- [UNESCO, Mtskheta heritage documentation](https://whc.unesco.org/document/156436) (11th-century gate and palace remains, 18th-century wall and Anton II palace)
- [UNESCO/UNDP heritage and tourism master plan](https://whc.unesco.org/document/140426) (earlier enclosure and restoration; later bell tower)
- [Georgian tourism destination information](https://dmo.ge/en/region/Svetitskhoveli-monastery/) (1787 wall and gateways)

## Runtime geometry

| Part | Triangles |
| --- | ---: |
| Cathedral near LOD | 11,502 |
| Cathedral mid LOD | 6,660 |
| Cathedral far LOD | 2,378 |
| New masonry and battlements | 10,416 |
| Clay roofs | 12 |
| Dark architectural recesses | 138 |
| Wall chapel with bell chamber | 2,248 |
| Enclosure total | 12,814 |

The enclosure is static. Three merged mesh instances use two small repeating textures (1024px stone and 512px clay), and the masonry uses the courtyard's height-based tint. Geometry is saved in the project, with simple collision proxies and no dynamic simulation. A fourth mesh draws the chapel in one surface. There are 27 box or cylinder collision shapes, including a single solid chapel box and separate piers and lintel around the gate. Collision and wall top access are approximate; only ground-level exterior traversal is intended. The palace remains exterior geometry. The church interior loads at the timber door at the back of the western porch. The prototype ground and paths are authored for the standalone scene, not modern roads extracted from the scan.

The main tower, eastern roof wings and east gable use newly authored geometry. The dome’s windows have modeled recesses at near and mid distances. The far mesh uses texture shading for those recesses. [Dome and eastern elevation comparison](../previews/svetitskhoveli_exterior_rebuild.webp)

The upper nave rebuild replaces broken scan surfaces with backed arches and closes the junction between the roof and western gable. Fitted plinth courses hide openings along the foundation. The repair shares the existing material and atlas across all three detail levels. [Godot comparison](../previews/svetitskhoveli_nave_repair.webp)

Beveled mouldings give the cathedral's east ornaments and west portal real depth. Overlapping tile surfaces seal the roof cuts at the crossing and along the aisles. Fitted masonry closes the gaps at ground level after removing stretched scan fragments from the south wall. The updated detail levels still share one opaque surface and the existing texture atlas. [Godot comparison](../previews/svetitskhoveli_ornament_repairs.webp)

## Measured frame times

The dome and exterior pass compared the previous cathedral at commit `12ec888` with the rebuilt version using 48 measured frames per view on Mesa llvmpipe. Both runs used the Performance profile at 1280 × 720 output and 80% 3D scale. Times below are in milliseconds. The south-wall 95th percentile was higher in this pass. Performance on the MX330 still needs a hardware run.

| View | Previous median / p95 | Rebuilt median / p95 | Draw calls in both |
| --- | ---: | ---: | ---: |
| Gate | 53.31 / 67.51 | 51.88 / 67.92 | 31 |
| Courtyard | 46.08 / 55.77 | 46.49 / 69.90 | 22 |
| South wall | 43.55 / 53.53 | 44.15 / 83.96 | 35 |
| Nave | 53.32 / 64.54 | 56.58 / 68.80 | 18 |

### Earlier exterior comparisons

The western entrance pass compared commit `8719d1a` with the corrected exterior using the same four cameras, 72 measured frames per view, and the Performance profile at 1280 × 720 output with 80% 3D scale. Times are milliseconds from the Mesa llvmpipe software renderer.

| View | Previous median / p95 | Corrected median / p95 | Draw calls in both |
| --- | ---: | ---: | ---: |
| Gate | 50.98 / 84.24 | 49.87 / 53.46 | 31 |
| Courtyard | 45.47 / 52.14 | 45.27 / 48.81 | 22 |
| South wall | 43.45 / 50.08 | 43.44 / 57.42 | 35 |
| Nave | 52.99 / 62.11 | 53.32 / 60.78 | 18 |

The western entrance rebuild adds 83 triangles to each cathedral detail level and uses the existing material and texture dimensions. The MX330 still needs a hardware measurement.

### Earlier compound benchmark

The previous compound pass measured four fixed gameplay views on Mesa llvmpipe with eight CPU rasterizer threads in Godot 4.7.2. Each run used the Performance profile at 1280 × 720 output and 80% 3D scale. Each view had 13 warm-up frames and 96 measured frames. The first pass measured commit `4a05617` then the new complex. The second pass reversed the order. Each table cell gives the frame time in milliseconds for the first and second passes.

| View | Previous median | New median | Previous 95th percentile | New 95th percentile | Draw calls in both |
| --- | ---: | ---: | ---: | ---: | ---: |
| Gate | 51.99 / 52.32 | 50.21 / 50.63 | 66.70 / 62.90 | 61.50 / 59.58 | 31 |
| Courtyard | 48.15 / 46.27 | 45.55 / 46.73 | 69.35 / 52.73 | 53.79 / 59.42 | 22 |
| South wall | 43.75 / 44.22 | 45.43 / 43.72 | 52.77 / 54.21 | 70.03 / 54.06 | 35 |
| Nave | 65.59 / 66.20 | 52.85 / 52.18 | 77.11 / 74.49 | 63.80 / 62.23 | 18 |

The nave and gate were faster in both passes. Courtyard and south-wall medians varied briefly in either direction. The south wall took 70.03 ms at the 95th percentile in the first new-build pass. The second pass measured 54.06 ms there. Sustained 60 FPS requires a 16.67 ms frame budget. The MX330 still needs a hardware run. [Benchmark command and settings](lighting.md#cathedral-benchmark)

## Rebuilding and checks

After extracting the supplied archive's inner GLB, run:

```powershell
python tools/build_svetitskhoveli_full.py path/to/svet-gltf.glb assets/environments/svetitskhoveli_full
```

The saved profile is sufficient to regenerate the enclosure geometry and textures. Use `assets/environments/svetitskhoveli_full/full_complex_report.json` in place of the GLB argument.

The builder uses NumPy, SciPy, OpenCV, Pillow, Numba and the existing two offline cathedral/enclosure tools. It verifies the source hash and records sampled profiles, measurements, triangle counts and collision shapes in `full_complex_report.json`. Generated *_preview.npz files are offline intermediates; do not commit them.

The compound test checks the main gate, the wall chapel from both sides, the path around it, the shared sandstone texture, porch clearance, solid piers and the setbacks beyond the aisle ends. Run the Godot checks after import.

```powershell
godot_console --headless --path . --script res://tests/svetitskhoveli_full_smoke.gd
godot_console --headless --path . --script res://tests/svetitskhoveli_smoke.gd
godot_console --headless --path . --fixed-fps 10 --script res://tests/valley_walk.gd
```

The integration test walks Xizane through the main gate from the original course. It checks collision, camera clearance, source credits with the debug controls visible, story save isolation and reset behavior. The valley test covers the F5 spawn, water recovery and walk to Jvari.

Both F5 and the separate F6 full preview use the western porch doorway to enter the [cathedral interior](svetitskhoveli-interior.md). The inside exit faces the same arched door on the nave axis.

![Godot views of the western approach and matching interior door](../previews/svetitskhoveli_western_doorway.webp)
