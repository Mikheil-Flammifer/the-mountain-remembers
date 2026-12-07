# Svetitskhoveli — full fortified complex

The author requested a separate complete complex that reuses the existing cathedral and preserves the original simpler enclosure and playable scene. The new model follows the Living Fresco / Golden Kartli art direction.

![Offline preview of exported enclosure meshes and reprojected cathedral source](../previews/svetitskhoveli_full.webp)

## Scenes

- Reusable full complex: `res://assets/environments/svetitskhoveli_full/svetitskhoveli_full.tscn`. Its `Cathedral` child directly instances the existing `res://assets/environments/svetitskhoveli/svetitskhoveli.tscn` at its established ground-fit offset, Y=-1.2. The new `Fortifications` child provides the enclosure, towers, gates, roofed range, and remains.
- Active exterior: `res://world/mtskheta/svetitskhoveli_full_exterior.tscn`. This contains only world geometry, paths, boundaries and the reusable full complex. The main scene directly instances it.
- Standalone walkable review: `res://world/mtskheta/svetitskhoveli_full_preview.tscn`. Open it and press F6. Xizane starts outside the larger gate, with the usual controls and F9 source credit. Both gates lead into the courtyard. The preview closes the approach opening with a safety boundary.
- F5 keeps the original course, player, camera, story, lighting and HUD. The full exterior is rotated -90 degrees around Y and positioned at (22.1, 0, -116.9). Its local +X approach faces the original course; the gate center at local Z=16.1 maps to world X=6. The two flat grounds overlap by 0.1 m at Y=0, and the 6 m opening in the exterior boundary aligns with the original course north-gate opening. The main gatehouse is approximately at world Z=-53.2. The second gate remains accessible by walking around the compound. The old `svetitskhoveli_exterior.tscn`, simpler enclosure, original cathedral and fortification assets remain unchanged. No story changes.

## Source and history

Source: the supplied archive `svetitskhoveli-cathedral-mtskheta-georgia(1).zip`, SHA-256 `fd93e4c53015c45f2fa4bcc92667fbfc10aa8b0ee15173c97f03cb0d393ba592`, containing the CC BY 4.0 [scan by bumbeishvili](https://sketchfab.com/3d-models/svetitskhoveli-cathedral-mtskheta-georgia-22362072fe5d4bd08ea78e89df4b3e4c). The inner source GLB hash matches the earlier recorded source.

The source was examined from above and in four side elevations. Seven wall runs follow the irregular scanned footprint and sampled crest heights. The clean reconstructed geometry preserves the perimeter scale and massing rather than importing unfiltered photogrammetry; the original modern streets, vehicles, vegetation, fixtures, scaffolding, reconstructed palace roofs, and modern bell tower are not shipped in this asset. The stone texture includes a low-frequency sample of an inspected clean stone wall patch, combined with authored masonry in the established warm palette.

The medieval enclosure, Melchizedek palace remains and 11th-century gate are historically documented. The recognizable surviving defensive wall and tower arrangement is mainly the 1787 reconstruction, **later than the game's 16th–17th-century setting**. At the author's request this full fortified version includes that visual vocabulary as an artistic interpretation. The older plain enclosure remains available as an alternative. The five clearly visible round tower locations, sixth approximate north projection, two rectangular projections, crenellation profiles, source-aligned gate locations and the palace remains/range are reconstructed interpretations, not a surveyed medieval reconstruction. The lower second gate excludes the modern belfry superstructure. The small roofed palace range is an interpretive reconstruction of the documented medieval palace, not the later Anton II palace. Its survival and form in the selected century are uncertain. The existing cathedral itself is unchanged and retains its earlier approximate eastern repair and scan limitations.

Historical references:
- [UNESCO, Historical Monuments of Mtskheta](https://whc.unesco.org/en/list/708/)
- [UNESCO, Mtskheta heritage documentation](https://whc.unesco.org/document/156436) (11th-century gate and palace remains, 18th-century wall and Anton II palace)
- [UNESCO/UNDP heritage and tourism master plan](https://whc.unesco.org/document/140426) (earlier enclosure and restoration; later bell tower)
- [Georgian tourism destination information](https://dmo.ge/en/region/Svetitskhoveli-monastery/) (1787 wall and gateways)

## Runtime geometry

| Part | Triangles |
| --- | ---: |
| Existing cathedral near LOD | 23,999 |
| Existing cathedral mid LOD | 7,000 |
| Existing cathedral far LOD | 2,199 |
| New masonry and battlements | 18,528 |
| Clay roofs | 12 |
| Dark architectural recesses | 138 |
| Total added geometry | 18,678 |

The enclosure is static, merged into three mesh instances/surfaces and two small repeating textures (1024px stone and 512px clay; opaque standard materials). No new runtime shader, mesh generation, dynamic simulation, or collision triangle mesh. There are 29 explicit box/cylinder collision proxies, with separate gate piers and overhead collision leaving the openings clear. Collision and wall top access are approximate; only ground-level exterior traversal is intended. There is no modeled church or palace interior. The prototype ground and paths are authored for the standalone scene, not modern roads extracted from the scan.

## Rebuilding and checks

After extracting the supplied archive's inner GLB, run:

```powershell
python tools/build_svetitskhoveli_full.py path/to/svet-gltf.glb assets/environments/svetitskhoveli_full
```

The builder uses NumPy, SciPy, OpenCV, Pillow, Numba and the existing two offline cathedral/enclosure tools. It verifies the source hash and records sampled profiles, measurements, triangle counts and collision shapes in `full_complex_report.json`. Generated *_preview.npz files are offline intermediates; do not commit them. The report also records the offline capsule-clearance checks performed after building.

Offline checks: finite mesh positions, normalized normals, valid UVs/indices and positive triangle areas; full exported fortifications rendered from multiple angles alongside the reprojected source cathedral; both gateway center corridors clear for a 0.35m radius and 1.7m tall capsule in the authored collision-proxy calculation; adjacent gate piers solid. Git blob hashes verified against the generated assets. Preview is not a Godot screenshot and does not render the exact runtime cathedral LOD. Godot is not available in the authoring environment, so editor import, movement, camera clearance, rendering and FPS require local validation. After import:

```powershell
godot_console --headless --path . --script res://tests/svetitskhoveli_full_smoke.gd
godot_console --headless --path . --script res://tests/svetitskhoveli_smoke.gd
```

The integration smoke check follows the actual main route, checks the floor seam and both gateway corridors, drives Xizane through the larger gate, and uses the original cathedral's local coordinates for facade collision and camera tests. The source credits, story save isolation and original reset behavior are retained. Local Godot import and rendered playtesting remain required.

The full exterior now includes a west-door interaction into the [new separate interior](svetitskhoveli-interior.md). The exterior scan and solid cathedral collision remain unchanged. Both main F5 and the separate F6 full preview use the same portal.
