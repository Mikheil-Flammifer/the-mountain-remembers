# Svetitskhoveli — Living Fresco / Golden Kartli

The user's request is to preserve the existing cathedral, use Jvari's mature painterly style with warmer Mtskheta pigments, improve the texture by about 20%, and add the surrounding wall while omitting modern objects for the 16th–17th-century setting.

## Source and historical scope

The supplied archive `svetitskhoveli-cathedral-mtskheta-georgia(1).zip` has SHA-256 `fd93e4c53015c45f2fa4bcc92667fbfc10aa8b0ee15173c97f03cb0d393ba592`, identical to the recorded earlier archive. Source model: [bumbeishvili, Svetitskhoveli Cathedral](https://sketchfab.com/3d-models/svetitskhoveli-cathedral-mtskheta-georgia-22362072fe5d4bd08ea78e89df4b3e4c), CC BY 4.0. See third-party notices and F9 credits.

The earlier enclosure is documented, but the surviving fortified wall was rebuilt in 1787 under Erekle II, later than the intended game period. The medieval gateway also has later alterations. References:
- [UNESCO/UNDP, A Heritage & Tourism Master Plan for Mtskheta (2003)](https://whc.unesco.org/document/140426)
- [UNESCO, Historical Monuments of Mtskheta](https://whc.unesco.org/en/list/708/)
- [Georgian tourism destination information](https://dmo.ge/en/region/Svetitskhoveli-monastery/)

The footprint is traced from the scan's calibrated top projection; height, section, coping and the open gateway are a **period-inspired gameplay approximation**, not a documented 1500s–1600s restoration. No later towers, battlements, modern belfry, modern annexes, vehicles, paving scan or surrounding street debris are imported. The gateway is placed at the existing prototype approach for continuity. The existing cathedral's approximate eastern repair remains unchanged; the atlas repair recesses are painted, not new modeled openings.

## Active resources

- `historical_lods.gltf` and `historical_lods.bin`: byte-for-byte unchanged. Near 23,999, mid 7,000, far 2,199 triangles. The 60/115 m bands remain the visual transitions. A dedicated solid mesh now provides a common shadow across those bands.
- `living_fresco.webp`: 2464 x 2464; 20.3125% more linear resolution and about 44.75% more texels than the 2048 atlas. Reprojected from original 4096 texture and existing five UV projections. Not a claim of a quantified subjective visual-quality improvement. Warm pigments and edge-preserving filtering retain stone and roof detail. The texture refinement adds mild stone contrast, painted chalk variation, fine pitting and restrained olive patina at the foot of the walls. Window grids in the scan are painted into dark recesses. One shared material, VRAM compression and mipmaps. The courtyard pass adds a small limestone shader using the same atlas. Original atlas is retained.
- `enclosure.obj`, `enclosure.tscn`: 608 authored triangles, one opaque material, one 1024 px masonry texture (27,496 bytes), ten simple static collision proxies. The arch is open; overhead collision is simplified. No added simulation.
- `world/mtskheta/svetitskhoveli_exterior.tscn`: instantiates the existing cathedral and separate enclosure, repositioned together at world Z=-104 so the scan-derived footprint fits the course. Flat prototype ground and path connect the original north gate to the new arch at X=6, Z≈-27.4. Outer invisible safety boundaries keep exploration on the ground. Main scene lighting is warmer; no story changes.

## Rebuild

Extract the supplied archive's inner `source/svet-gltf_glb.zip`, and extract `svet-gltf.glb` from it. Run the offline tools using Python, NumPy, OpenCV, Pillow, SciPy and Numba:

```powershell
python tools/style_svetitskhoveli.py path/to/svet-gltf.glb assets/environments/svetitskhoveli
python tools/refine_svetitskhoveli_surfaces.py --atlas-source assets/environments/svetitskhoveli/living_fresco.webp
python tools/build_svetitskhoveli_enclosure.py assets/environments/svetitskhoveli
```

Reports `fresco_report.json` and `enclosure_report.json` record projection and geometry budgets. The previous source atlas and all cathedral mesh data are intentionally preserved.

## Verification and local review

The source crop, atlas projections, wall mesh winding/normals/indices, budgets, open arch and offline source-projection preview were inspected; uploaded asset blobs are checked against local Git hashes. Preview is an offline render of the reprojected source crop, existing repair and actual enclosure mesh, not the exact imported runtime LOD or a Godot screenshot. The environment lacks a Godot executable; editor import, traversal, LOD transitions, lighting, collisions and FPS remain local checks. Run the updated `tests/svetitskhoveli_smoke.gd` after import and inspect the north-gate route in the main scene.

**Later integration:** The author subsequently selected the full fortified complex for the main game. The simpler exterior and its assets remain unchanged as an alternative. See [full complex and current main route](svetitskhoveli-full-complex.md).
