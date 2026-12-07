# Georgian-inspired sword assets

Two original game adaptations follow the author's new sword photographs and typology drawings. The curved version is a single-edged sword with a crossguard, gently curved blade, thick spine, and shaped horn/wood grip. The straight version is a double-edged sword with a crossguard and shallow fuller. These are swords, not the dagger shown in the separate dagger photograph. No specific historical subtype, exact period, museum identification, or reconstruction accuracy is asserted.

## Asset measures

| Asset | Triangles | Surfaces | Total height | Blade station span | Texture |
|---|---:|---:|---:|---:|---|
| Curved sword | 476 | 1 | 0.909 m | 0.697 m | 1000 × 1000 RGB WebP |
| Straight sword | 446 | 1 | 0.913 m | 0.697 m | 1000 × 1000 RGB WebP |

Both assets use the existing right-hand convention: grip at the origin and blade extending along local -Y. The lowest local vertex is Y = -0.794 m. At the rig's nominal rest hand height of 0.98 m, this leaves 0.186 m above a flat floor. Animation, slopes, and collisions can change that clearance; this rest calculation is not a guarantee for every pose.

Each scene contains one MeshInstance3D with one joined ArrayMesh surface and one shared opaque StandardMaterial3D. There are no item physics bodies, additional skeletons, runtime geometry builders, or per-frame item scripts. Curvature, tapered cutting edges, the thick back of the curved blade, and shallow fuller grooves exist in geometry. Both blades terminate at a true single point, avoiding a microscopic multi-sided endcap and its unnecessary tiny triangles.

## Composition and parts

The offline builder authors blade, guard, grip, grip fittings, and pommel separately, then joins their triangles into one mesh. Its component_triangle_ranges metadata records each section's triangle start/count without adding rendering objects. Part labels are immutable item definition data and are translated by the common localization system.

The curved sword lists blade, grip, guard, pommel, fuller, spine, edge, and point. The straight double-edged sword omits a non-cutting spine from its labels. These descriptive parts do not add combat hitboxes or independent movement.

The grip and guard proportions are deliberately fitted to the shared prototype hand. The small brass ferrules and pommels are artistic choices inspired by the supplied fittings, not claims about a named historical sword type.

## UVs, material, and import

Both texture atlases contain three material swatches. Iron UVs stay inside rectangle (0.04, 0.04, 0.55, 0.91); horn/wood uses (0.70, 0.04, 0.25, 0.40); brass uses (0.70, 0.56, 0.25, 0.38). Rectangles specify X, Y, width, height in normalized texture coordinates and leave gutters between materials. Blade UVs run lengthwise along the iron swatch. Vertex colors darken the fuller and selected facets.

The single material uses metallic 0.35 and roughness 0.76, plus linear texture filtering with mipmaps. Those shared values trade physically accurate material separation for one uncomplicated surface in the prototype. They are not measured PBR values.

The built-in image-generation tool generated two new material atlases on 2026-12-07. The supplied sword images were reference images only and were not modified or copied into the repository. The dagger photograph was inspected to distinguish the requested weapons and was not used as a sword asset or image-generation reference.

Godot Image exported the generated atlases to exactly 1000 × 1000 RGB WebP at quality 0.86. Import metadata enables S3TC VRAM compression, mipmaps, and a 1000-pixel size limit for the desktop Compatibility renderer. File compression size does not equal runtime memory consumption.

## Rebuild

The committed textures are source art. Regenerating the geometry does not require another image-generation request:

```powershell
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tools/build_georgian_swords.gd
```

The builder writes the two native Godot scenes and their material resources. The running game loads those saved assets.

## Exact image-generation prompts

### Curved sword atlas

Use case: stylized-concept. Asset type: 1000 x 1000 square UV material atlas for a low-poly Georgian-inspired curved sword in a Godot game. Attached photograph is only a material/style reference, not an edit target. Create a flat texture atlas with three clearly separated rectangular swatches and NO TEXT: LEFT TWO THIRDS of square (x0 to650, full height) is continuous muted worn grey iron blade metal with very subtle longitudinal polishing marks running vertically; TOP RIGHT rectangle (x680 to1000, y0 to480) is dark warm brown horn/wood for a sword handle, low-contrast natural grain; BOTTOM RIGHT rectangle (x680 to1000,y520 to1000) is aged muted yellow brass, plain with restrained wear. Fill the gutters with midgrey. Flat neutral albedo, no perspective, no cast shadows, no directional lighting, no labels, no sword silhouettes, no objects, no engraving or fantasy ornament. Low fine detail and broad believable old material variation, suitable for a low-end historical-inspired game. The atlas will be UV mapped onto real 3D sword geometry. Resolution about1000pixels, not high resolution.

### Straight sword atlas

Use case: stylized-concept. Asset type: 1000 x 1000 square UV material atlas for a low-poly Georgian-inspired straight double-edged sword in a Godot game. Attached typology chart and weapon photograph are style references only, not edit targets. Create a flat texture atlas with three clearly separated rectangular swatches and NO TEXT: LEFT TWO THIRDS of square (x0 to650, full height) is continuous cool medium grey steel blade metal with restrained weathering and subtle vertical polishing marks; TOP RIGHT rectangle (x680 to1000,y0 to480) is dark nearly black brown hardwood/horn for a sword handle with broad subtle grain; BOTTOM RIGHT rectangle (x680 to1000,y520 to1000) is muted old bronze/brass, plain and slightly worn. Fill the gutters with midgrey. No sword silhouettes, no rendered objects, no labels, no borders, no perspective, no cast shadows, no reflections or directional lighting, no ornate engraving. Simple flat diffuse/albedo suitable for a 3D game texture, clear low detail, around1000pixels square, not high resolution.
