# Khevsurian equipment: first textured assets

The author requested two shields and a men's and women's garment, with simple geometry and textures around 1000 pixels. All four are usable native Godot scenes, prepared for the existing modular rig and Compatibility renderer. The source photographs guide the designs; no Tripo model, photograph cutout, or external runtime dependency is used.

![Actual equipment geometry, offline CPU render](../previews/khevsur_equipment.webp)

The sheet renders the actual saved meshes and UVs. Shields are enlarged for readability. It is an offline Blender CPU render, not a Godot screenshot or hardware benchmark.

## Assets and measured costs

| Scene / item stem | Triangles | Surfaces | Texture | Size / coverage |
|---|---:|---:|---|---|
| `khevsur_shield_riveted` | 484 | 1 | 1000 × 1000 | 0.29 m diameter, left hand |
| `khevsur_shield_dark` | 356 | 1 | 1000 × 1000 | 0.21 m diameter, left hand |
| `khevsur_male_tunic` | 596 | 1 | 1000 × 1000 | Torso, upper arms, forearms |
| `khevsur_female_dress` | 636 | 1 | 1000 × 1000 | Those regions plus upper and lower legs |

Scenes are in `actors/humanoid/equipment/`; their definitions are in `items/definitions/`. Shared materials and textures are in `assets/equipment/materials/` and `assets/equipment/textures/`.

The four source textures together occupy **878,838 bytes** on disk. Each is an opaque RGB WebP imported with mipmaps, VRAM compression, and a 1000-pixel limit. This source-file size is not their GPU memory usage. No normal, height, transparency, or layered detail maps are needed in this first pass.

Each item combines its authored parts into one mesh surface. Rivets and embroidery use texture detail; the silhouettes, shield thickness, grip, and boss use geometry. The garments share the body's existing 18-bone Skin, with at most four normalized influences per vertex. They have no separate skeleton, cloth solver, per-frame equipment script, or extra physics body. Cloth uses an opaque double-sided material so the open hems remain visible.

The women's long dress is a garment for the shared development mannequin, not a completed female character. Both clothes deform through existing body bones. The dress flares with the legs during running; further cloth weights and animation polish can follow local visual feedback.

## Try the variants

In the main courtyard, click to capture control:

- **5** switches between the riveted and dark shields.
- **6** switches between the men's tunic and women's dress for asset inspection.
- **3 / 4** remove or restore the shield / garment, preserving the selected style.
- Walk, run, jump, and orbit the camera to inspect placement and deformation.

The default player starts with the riveted shield and men's tunic. The wayfarer keeps the earlier prototype outfit. Equipment variants are a development preview, not a narrative choice or a completed inventory. Scene restart restores defaults; the journal save does not store equipment.

Changes are event-driven, and item definitions remain immutable shared data. Each actor owns its equipped scene instances and last selected variants. Cycling is blocked while control is released or a story panel is open. Invalid replacements still preserve the previously equipped visual.

## Source and cultural scope

The shields follow the two reference designs: a larger concentric riveted construction and a smaller dark plate construction. Their compact dimensions use the Georgian National Museum's listed Khevsurian shield pair, **29 cm and 21 cm**, as a scale reference. The exact identity of the uploaded photograph and the museum objects has not been established. The catalog lists iron/leather and a sixteenth-century date; this does not establish the game's final historical period. [1]

The clothing uses the uploaded dark-cloth embroidery as a style reference. We did not identify the two photographed pieces as male and female solely from their appearance. The game instead receives a men's knee-length tunic with side openings and a women's ankle-length dress with a decorated bib, cuffs, and hem. Museum and ethnographic references inform the broad silhouettes. These are Khevsurian-inspired adaptations, not a verified reconstruction of medieval dress. [2][3]

The image-generation tool produced new color artwork from the references. Offline image export reduced the generated intermediates to exactly 1000 × 1000. Those WebP files are the committed art sources for ordinary mesh regeneration. Exact prompts, UV rectangles, conversion recipes, and material parameters are recorded separately:

- [Shield source and prompts](khevsur-shields-source.md)
- [Garment source and prompts](khevsur-garments-source.md)
- [Earlier Tripo exploration](tripo-shields.md)

The small WebP source files are committed directly in Git. Existing LFS rules for PNG, GLB, Blender, and other configured formats remain unchanged; the author does not need to fetch separate LFS objects for these four items.

## Rebuild and verify

Ordinary play requires no generation step. To deliberately rebuild the saved native meshes after editing a recipe:

```powershell
godot_console --headless --path . --script res://tools/build_khevsur_shields.gd
godot_console --headless --path . --script res://tools/build_khevsur_garments.gd
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tests/khevsur_equipment_smoke.gd
godot_console --headless --path . --script res://tests/humanoid_smoke.gd
```

Change geometry in the recipes rather than editing their generated meshes directly. Generated art is nondeterministic if prompted again; retain the committed texture or inspect and adjust its UV rectangles deliberately.

The equipment suite checks real mesh arrays, dimensions, triangle budgets, UVs, material/texture sharing, texture resolution and mipmaps, rigid socket attachment, skin weights and inverse binds, sampled deformation, coverage, actor independence, and physical 5/6 input. It also checks held keys, cycling wraparound, 3/4 restoration, freed old visuals, released-control gating, and no input replay after recapture. The existing humanoid, movement, camera, and story integration checks pass with the added assets. Story tests include 5/6 while the journal is open.

The offline pose review caught open shoulders during raised-arm animation. Adding skinned shoulder caps fixed those openings. The men's upper-skirt weights were adjusted to reduce a protruding trouser patch during running. The corrected running and airborne poses were rendered again. These sampled checks do not cover every animation instant, camera angle, or slope.

To reproduce the asset preview with Blender installed:

```powershell
godot_console --headless --path . --script res://tools/export_equipment_preview.gd
blender --background --threads 2 --python tools/render_equipment_preview.py -- --input .godot/equipment_preview/poses.json --output .godot/equipment_preview/gallery --gallery --samples 32 --resolution 1000
```

The exporter evaluates actual Godot animation and CPU skinning; Blender renders those positions and the committed textures. Intermediate results stay under the ignored `.godot/` directory. Neither the game nor its tests require Blender.

No Windows/MX330 frame-rate claim is made. Test the final appearance, long-hem motion, hand placement, and UI on the author's PC before treating this first pass as finished production art.

## Primary cultural references

1. Georgian National Museum, Khevsurian shield / ubispari: https://museum.ge/index.php?cid=&col_id=11519&m=305
2. Art Palace of Georgia, Khevsurian Talaveri (catalogued 1900–1950): https://artsandculture.google.com/asset/khevsurian-talaveri/FgHb3g6dADcb7Q
3. National Parliamentary Library of Georgia, სადიაცო: https://www.nplg.gov.ge/wikidict/index.php/სადიაცო
