# Svetitskhoveli — Living Fresco / Golden Kartli

The user's request is to preserve the existing cathedral, use Jvari's mature painterly style with warmer Mtskheta pigments, improve the texture by about 20%, and add the surrounding wall while omitting modern objects for the 16th–17th-century setting.

## Source and historical scope

The supplied archive `svetitskhoveli-cathedral-mtskheta-georgia(1).zip` has SHA-256 `fd93e4c53015c45f2fa4bcc92667fbfc10aa8b0ee15173c97f03cb0d393ba592`, identical to the recorded earlier archive. Source model: [bumbeishvili, Svetitskhoveli Cathedral](https://sketchfab.com/3d-models/svetitskhoveli-cathedral-mtskheta-georgia-22362072fe5d4bd08ea78e89df4b3e4c), CC BY 4.0. See third-party notices and F9 credits.

The earlier enclosure is documented, but the surviving fortified wall was rebuilt in 1787 under Erekle II, later than the intended game period. The medieval gateway also has later alterations. References:
- [UNESCO/UNDP, A Heritage & Tourism Master Plan for Mtskheta (2003)](https://whc.unesco.org/document/140426)
- [UNESCO, Historical Monuments of Mtskheta](https://whc.unesco.org/en/list/708/)
- [Georgian tourism destination information](https://dmo.ge/en/region/Svetitskhoveli-monastery/)

The footprint is traced from the scan's calibrated top projection; height, section, coping and the open gateway are a **period-inspired gameplay approximation**, not a documented 1500s–1600s restoration. No later towers, battlements, modern belfry, modern annexes, vehicles, paving scan or surrounding street debris are imported. The gateway is placed at the existing prototype approach for continuity. The western façade follows the original scan’s three roof steps. A recessed entrance porch, arched vault and flagstone threshold fit the archived scan crop and the northwest reference photograph.

## Active resources

- `historical_lods.gltf` and `historical_lods.bin`: the three meshes retain the scan and share the rebuilt dome, nave roofs, eastern façade, west entrance and fitted base courses. Near 14,975, mid 6,838, far 3,200 triangles. The 60/115 m bands remain the visual transitions. A dedicated solid mesh now provides a common shadow across those bands.
- `living_fresco.webp` is the shared 2464 × 2464 atlas for all three detail levels. The four façades use the western porch’s limestone palette, ashlar courses and muted mortar. Roof slopes use its clay palette and retain tile relief from the scan. The bake uses scan depth to shade recessed masonry and keeps clay on continuous roof slopes. Beveled stone geometry brings out the east fan, rose limestone window surround, tall arches and western porch. Fine incisions remain in the shared texture. The oak north-door backing keeps its existing mesh. The far model uses a baked slit-window pattern on the sixteen-sided drum. Godot uses the same opaque material, VRAM compression and mipmaps.
- `enclosure.obj`, `enclosure.tscn`: 608 authored triangles, one opaque material, one 1024 px masonry texture (27,496 bytes), ten simple static collision proxies. The arch is open; overhead collision is simplified. No added simulation.
- `world/mtskheta/svetitskhoveli_exterior.tscn`: instantiates the existing cathedral and separate enclosure, repositioned together at world Z=-104 so the scan-derived footprint fits the course. Flat prototype ground and path connect the original north gate to the new arch at X=6, Z≈-27.4. Outer invisible safety boundaries keep exploration on the ground. Main scene lighting is warmer; no story changes.

## Rebuild

Extract the supplied archive's inner `source/svet-gltf_glb.zip`, and extract `svet-gltf.glb` from it. Run the offline tools using Python, NumPy, OpenCV, Pillow, SciPy and Numba:

```powershell
python tools/style_svetitskhoveli.py path/to/svet-gltf.glb assets/environments/svetitskhoveli
python tools/svetitskhoveli_west_end.py
godot --headless --path . --script res://tools/export_svetitskhoveli_preview.gd -- --scan-reference
python tools/refine_svetitskhoveli_surfaces.py --atlas-source assets/environments/svetitskhoveli/living_fresco.webp
python tools/build_svetitskhoveli_enclosure.py assets/environments/svetitskhoveli
```

The Godot export uses the preserved near mesh from the supplied scan to distinguish clay roofs from limestone and shade the remaining scanned masonry. The rebuilt drum and dome use painted stone and roof panels in the same atlas. The atlas source is the base product of `style_svetitskhoveli.py`. The reports record the western entrance geometry and each level of detail.

## Verification and local review

The Godot comparisons show the western profile and the shared exterior finish under the play scene’s lighting. [Masonry and roof comparison](../previews/svetitskhoveli_masonry.webp) · [Carved façade and doorway comparison](../previews/svetitskhoveli_carved_stone.webp) Measured sections from the archived scan guide the sixteen-bay drum, conical roof, east façade, and side roof pitches. The front retains the scan's fan relief and rose window surround. Small normal-directed adjustments smooth the remaining scan surface without opening UV cuts. [Dome and eastern elevation comparison](../previews/svetitskhoveli_exterior_rebuild.webp)

The archived scan's upper nave sections also establish the west eave heights and bay positions. Three recessed arches per side, their backing and ceilings, and one continuous roof replace the fractured geometry west of the crossing. New plinth courses close gaps at ground level. Every detail level shares those repairs. [Arcade and roof comparison](../previews/svetitskhoveli_nave_repair.webp) In 5,694 height samples from the central narthex and porch roof slopes, the median absolute difference from the archived scan crop fell from 14.92 m to 0.13 m. The reconstruction uses its own ashlar, recesses and timber door where scaffolding hid the masonry.

Roof courses now overlap around the drum and along the aisle valleys. Base courses follow the surveyed north and south wall contours, with the south doorway and its existing approach left clear. Torn scan fragments beyond the south footing were removed from all three detail levels. Godot smoke tests probe the roof joins, the base of both walls, and the depth of the eastern arches. [Ornament and exterior repairs](../previews/svetitskhoveli_ornament_repairs.webp)

**Later integration:** The author subsequently selected the full fortified complex for the main game. The simpler exterior and its assets remain unchanged as an alternative. See [full complex and current main route](svetitskhoveli-full-complex.md).
