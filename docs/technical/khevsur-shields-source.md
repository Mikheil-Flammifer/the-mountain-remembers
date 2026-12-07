# Khevsurian-inspired shield assets

These two original game adaptations use the author's supplied photograph of two round shields as a visual reference. They are not imported Tripo meshes or archaeological reconstructions. The author requested larger shields after trying the first pass, so the game diameters are now **50 cm and 42 cm**. This is an intentional gameplay scale choice. The earlier 29 cm / 21 cm dimensions came from a Georgian National Museum catalogue pair and are retained here only as the source of the previous scale: https://museum.ge/index.php?cid=&col_id=11519&m=305

| Asset | Diameter | Triangles | Mesh surfaces | Albedo |
|---|---:|---:|---:|---|
| `khevsur_shield_riveted` | 0.50 m | 484 | 1 | 1000 × 1000 WebP |
| `khevsur_shield_dark` | 0.42 m | 356 | 1 | 1000 × 1000 WebP |

## Geometry, UVs, and materials

Each saved scene contains one static MeshInstance3D. Fronts face local -X, +Y is up, and the grip crosses the socket origin. Rims, a shallow shell, the riveted shield's boss, and the grip have geometry. Plate seams, rivets, and wear are albedo detail. The two shields have separate shared opaque StandardMaterial3D resources. There are no item physics bodies, skeletons, runtime mesh builders, transparency, normal-map lookups, or per-frame item scripts.

The new diameters enlarge the radial face profile without scaling the hand grip, socket offset, or shell depth. The face center remains at local Y = 0.02 m; the rear shell is at X = -0.042 m. The grip is 0.028 × 0.114 × 0.028 m, centered at (0.008, 0.02, 0), with its two supports unchanged. This keeps the hand fit while giving the shield a larger visible silhouette. Saved metadata records `diameter_m` and `grip_length_m`; triangle counts, UV coverage, materials, and texture resolution remain unchanged.

Front UVs project the shield Y/Z plane into a circle centered at (0.5, 0.5). The texture-space radius is 0.468 for the riveted shield and 0.448 for the dark shield, fitted to the actual generated disc boundaries. The rear shell samples (0.50, 0.285); joined grip geometry samples (0.50, 0.30) with a brown vertex tint. Rear/edge faces and the grip share the face material.

Riveted material: metallic 0.55, roughness 0.82. Dark material: metallic 0.35, roughness 0.91. Both use linear filtering with mipmaps.

The roughness and metallic values are broad artistic approximations. The generated textures contain some painted shading, so they are not measured PBR scans. They are appropriate to this low-detail prototype and still need review in Godot's actual lighting.

## Source and rebuild

`tools/build_khevsur_shields.gd` recreates the native `.tscn` meshes and `.tres` materials from the committed textures. It does not regenerate the artwork. Run:

```powershell
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tools/build_khevsur_shields.gd
```

The built-in image-generation tool created the two original square texture images on 2026-12-07 using the supplied photograph only as a reference. No supplied photograph was modified or embedded in the project. Godot Image exported the generated artwork at exactly 1000 × 1000 pixels into RGB WebP, quality 0.86. The committed import settings enable mipmaps and S3TC VRAM compression for the desktop Compatibility renderer. Source-file compression size does not equal runtime memory use.

## Prompts used

### Riveted shield

Use case: stylized-concept. Asset type: a square 1000 x 1000 pixel low-detail diffuse/albedo texture for the face of a low-poly Georgian Khevsurian round shield in a 3D game. The attached image is a style/reference image only: use the LARGER LEFT SHIELD. Create a single front-on orthographic circle, precisely centered at (500,500), outer radius450 pixels, on a uniform charcoal iron-colored background. Steel-grey concentric overlapping iron bands, simple rows of rivet heads, a central square reinforcement plate with tiny stepped tab silhouettes and a small round boss. Restrained realistic weathered iron, worn mottled charcoal and medium cool greys, readable broad shapes, very little fine detail, no ornate fantasy designs. Texture is flat albedo with neutral uniform illumination, no reflections, no strong directional highlights, no cast shadows, no perspective, no scene, no cloth background, no text, no frame, no other objects. The metal disc must be a perfect circle, all visible at once, occupying90 percent of image width and height. This is a texture map intended for projection onto actual round 3D geometry, not a concept illustration. Do not show the smaller right shield.

### Dark shield

Use case: stylized-concept. Asset type: a square 1000 x 1000 pixel low-detail diffuse/albedo texture for the face of a low-poly Georgian Khevsurian round shield in a 3D game. The attached image is a style/reference image only: use the SMALLER RIGHT SHIELD. Create a single front-on orthographic circle, precisely centered at (500,500), outer radius450 pixels, on a uniform charcoal iron-colored background. Dark brown-black weathered iron face with four broad curved reinforcing plates forming a rough four-pointed diamond around a square central field, a broad dark rim and sparse simple rivets. Modest old iron texture, restrained charcoal, deep brown and muted grey. Very little fine detail, readable shapes, no fantasy ornament. Texture is flat albedo with neutral uniform illumination, no reflections, no strong directional highlights, no cast shadows, no perspective, no scene, no cloth background, no text, no frame, no other objects. The metal disc must be a perfect circle, all visible at once, occupying90 percent of image width and height. This is a texture map intended for projection onto actual round 3D geometry, not a concept illustration. Do not show the larger left shield.
