# Khevsurian garment asset source

Created December 7, 2026. These are original, simplified game adaptations of Khevsurian clothing for the existing `mountain_humanoid_v1` development mannequin. They are not dated historical reconstructions or new finished male/female character bodies. The author's uploaded garment photograph supplied color, geometric embroidery, and silhouette references; the photograph itself is not included in the repository. The two photographed objects were not assigned sexes from appearance alone.

## Saved assets

| Asset | Item / scene stem | Triangles | Covered body regions |
|---|---|---:|---|
| Men's long-sleeved knee-length tunic | `khevsur_male_tunic` | 1,072 | torso, upper arms, forearms |
| Women's long-sleeved ankle-length dress | `khevsur_female_dress` | 1,144 | torso, upper arms, forearms, upper legs, lower legs |

Scenes are in `actors/humanoid/equipment/`; definitions are in `items/definitions/`. Each garment is one opaque, double-sided mesh surface, one material, and one **1000 × 1000** color atlas. Both reference the existing external 18-bone Skin. There are no new bones, runtime mesh builders, cloth solvers, particle stitches, or decoration nodes. Covered body regions are hidden by the existing equipment system. The men's side openings retain the underlying trousers. Hands, head, and feet remain visible for both garments.

The torso, sleeve with closed shoulder cap, skirt, stand collar, and narrow woven waist band are authoring parts assembled into one mesh. Collar/cuff/hem embroidery shares the same atlas as the bib. Maximum influences are four per vertex, normalized; the body uses the original rest coordinates, +Y up and front −Z. Skirts use pelvis/thigh weights, and the lower dress hem blends in shin motion. This gives inexpensive first-pass deformation; it is not simulated cloth. Inspect deep strides and airborne poses in the game before treating the long dress as final animation-ready clothing.

The 3D recipe is `tools/build_khevsur_garments.gd`. It uses `tools/garment_fit.gd` for shared sleeve geometry, torso weights and smoothing. Additional skirt sections carry shallow folds through the stride. Normal regeneration only uses committed art:

```powershell
godot_console --headless --path . --script res://tools/build_khevsur_garments.gd
godot_console --headless --path . --editor --import
```

## Texture generation and conversion

Both albedo atlases were generated with the built-in image-generation tool, one call per atlas, using the author-supplied photograph as a **style reference**. No CLI/API fallback was used. Generation returned 1254 × 1254 PNG intermediates; Godot's offline Image conversion resized each to exactly 1000 × 1000 with Lanczos and saved lossy WebP at quality 0.90. Only those compact WebP source textures are runtime assets.

- `assets/equipment/textures/khevsur_male_garment.webp`
- `assets/equipment/textures/khevsur_female_garment.webp`

The paired `.import` files enable mipmaps, VRAM texture compression, and a 1000-pixel size limit. The materials use linear filtering with mipmaps, roughness 0.96, metallic 0, no normal map, no alpha transparency, and double-sided rendering for open cloth hems. The source WebP format is not one of the repository's configured LFS patterns; existing PNG/GLB/Blender LFS rules are unchanged.

To convert deliberately regenerated PNG artwork before rebuilding:

```powershell
godot_console --headless --path . --script res://tools/build_khevsur_garments.gd -- "D:\art\male-source.png" "D:\art\female-source.png"
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tools/build_khevsur_garments.gd
```

Regenerated art is nondeterministic and may require UV rectangle adjustments. The existing committed WebP files are the reproducible source for ordinary mesh regeneration.

### UV layout

Normalized coordinates use the image's top-left as (0,0). Chest and back panels are projected onto their respective torso sectors; both share plain dark cloth elsewhere. Trim regions wrap around cuffs, hems, collar, and waist. The generated embroidery panel bounds were inspected before setting these rectangles in the recipe.

| Region | Men's atlas x/y/width/height | Women's atlas x/y/width/height |
|---|---|---|
| Front chest bib | .025 / .060 / .533 / .450 | .030 / .057 / .520 / .412 |
| Back panel | .620 / .060 / .350 / .180 | .610 / .108 / .357 / .280 |
| Main embroidered trim | .005 / .594 / .990 / .103 | .005 / .581 / .990 / .108 |
| Narrow embroidered trim | .005 / .762 / .990 / .068 | .005 / .752 / .990 / .060 |
| Plain wool | .030 / .890 / .920 / .090 | .030 / .890 / .920 / .090 |

### Exact generation prompts

**Men's atlas**

> Use case: stylized-concept. Asset type: square 1000 by 1000 pixel low detail albedo texture atlas for a simple 3D men's Khevsurian inspired tunic for a Georgian mountain game. The provided photograph is a STYLE REFERENCE for geometric embroidery only, not an edit target. Make a completely flat unlit dark navy-black woven wool texture sheet, no garment silhouette, no mannequin, no perspective, no cast shadows, no highlights, no text or labels, no outlines showing UV islands. Arrange sparse cream, muted ochre and rust red geometric stitched crosses and zigzags as follows: a rectangular chest embroidered panel occupies the upper-left rectangle from 5% to 55% width and 5% to 49% height, with big nested zigzag triangles and two simple crosses; a smaller simple back embroidery panel occupies upper-right from 64% to 95% width and 5% to 49% height; a continuous horizontal red and cream diamond embroidered trim strip spans entire width at 60% to 69% height; another thinner red and cream hem trim strip spans entire width at 77% to 84% height. Keep every other area dark navy-black plain woven cloth, especially the whole bottom strip from 90% to100% height. Strong legible simple patterns without excessive details; restrained natural worn cloth, approximately early2010s3D game texture quality. No metal studs, no armor, no belts, no objects, only flat fabric albedo atlas.

**Women's atlas**

> Use case: stylized-concept. Asset type: square 1000 by 1000 pixel low detail albedo texture atlas for a simple 3D women's Khevsurian inspired long dress for a Georgian mountain game. The provided photograph is a STYLE REFERENCE for geometric embroidery only, not an edit target. Make a completely flat unlit charcoal-indigo woven wool texture sheet, no garment silhouette, no mannequin, no perspective, no cast shadows, no highlights, no text or labels, no outlines showing UV islands. Arrange cream, muted ochre, dark red and subdued green geometric stitched crosses, diamonds and zigzags as follows: a rectangular chest embroidered bib panel occupies upper-left rectangle from 5% to 55% width and 5% to 49% height, with simple mirrored small cream crosses, red diamonds, and a narrow decorative ochre border; a smaller back embroidery panel occupies upper-right from 64% to 95% width and 5% to 49% height with one repeated zigzag; a continuous horizontal dark red, cream and subdued green diamond embroidered trim strip spans entire width at 60% to 69% height; another thinner colored hem trim strip spans entire width at 77% to 84% height. Keep every other area charcoal-indigo plain woven cloth, especially the whole bottom strip from 90% to100% height. Strong legible simple patterns without excessive details; restrained natural worn cloth, approximately early2010s3D game texture quality. No metal studs, no armor, no belts, no objects, only flat fabric albedo atlas.

## Reference scope

The Art Palace museum's costume account describes side slits in Khevsurian shirts; its collection example is later than a medieval setting. The National Parliamentary Library of Georgia's ethnographic entry for *sadiatso* describes a decorated chest/bib and an extension reaching the ankles. These sources informed broad silhouette choices only. Exact motifs, dimensions, materials, and their use by the game characters remain artistic adaptations.

- Art Palace, *Georgian Costumes in the Art Palace*: https://artsandculture.google.com/story/georgian-costumes-in-the-art-palace-georgian-state-museum-of-theatre-music-film-and-choreography-art-palace/zwUhBR2Ot-uLLg?hl=en
- National Parliamentary Library of Georgia, *სადიაცო*: https://www.nplg.gov.ge/wikidict/index.php/სადიაცო
