# Khevsurian equipment: first textured assets

The author requested two shields, a men's and women's garment, and then a warrior mail outfit, with simple geometry and textures around 1000 pixels. The six shield/clothing items are usable native Godot scenes, prepared for the existing modular rig and Compatibility renderer. Together with the two swords, the project now has eight textured equipment items. The source photographs guide the designs; no Tripo model, photograph cutout, or external runtime dependency is used.

![Actual equipment geometry, offline CPU render](../previews/khevsur_equipment.webp)

The sheet renders the actual saved meshes and UVs. Individual assets are arranged for readability, so use the dimensions below when assessing scale. It is an offline Blender CPU render, not a Godot screenshot or hardware benchmark.

![Warrior mail coat, open-face coif, and larger shield on the shared character](../previews/khevsur_warrior.webp)

The warrior preview renders the actual shared character and equipment geometry. The coat deforms with the body; the coif is a separate head attachment. The game's default loadout selects them for inspection.

## Assets and measured costs

| Scene / item stem | Triangles | Surfaces | Texture | Size / coverage |
|---|---:|---:|---|---|
| `khevsur_shield_riveted` | 484 | 1 | 1000 × 1000 | 0.50 m diameter, left hand |
| `khevsur_shield_dark` | 356 | 1 | 1000 × 1000 | 0.42 m diameter, left hand |
| `khevsur_male_tunic` | 1,072 | 1 | 1000 × 1000 | Torso, upper arms, forearms |
| `khevsur_female_dress` | 1,144 | 1 | 1000 × 1000 | Those regions plus upper and lower legs |
| `khevsur_warrior_mail` | 1,702 | 1 | 1000 × 1000, shared atlas | Torso, upper arms, forearms |
| `khevsur_mail_coif` | 256 | 1 | Same atlas as mail coat | Head socket, face remains visible |

Scenes are in `actors/humanoid/equipment/`; their definitions are in `items/definitions/`. Shared materials and textures are in `assets/equipment/materials/` and `assets/equipment/textures/`.

The six shield/clothing items use five source textures totaling **1,237,080 bytes**: the coat and coif share one **358,242-byte** atlas. Including the swords, all eight textured items use seven source images totaling **1,353,720 bytes**. Each is an opaque RGB WebP imported with mipmaps, VRAM compression, and a 1000-pixel limit. Source-file sizes are not GPU memory measurements. No normal, height, transparency, or layered detail maps are needed in this first pass.

Each item combines its authored parts into one mesh surface. Rivets, embroidery, and mail links use texture detail; the silhouettes, shield thickness, grip, and boss use geometry. The garments share the body's existing 18-bone Skin, with at most four normalized influences per vertex. They have no separate skeleton, cloth solver, per-frame equipment script, or extra physics body. Cloth uses an opaque double-sided material so the open hems remain visible.

The three garments share the offline sleeve and torso fit in `tools/garment_fit.gd`. Inner shoulders stay closer to the chest, outer shoulders follow the arm, and extra sections distribute bending around the elbows. The cuff follows the forearm so the wrist can rotate inside it. The bodice and skirt share weights at their waist seam. The garment smoke test samples this seam during walking, running and jumping. Deep bends and unusual strides can still cause clipping.

The women's long dress is a garment for the shared development mannequin, not a completed female character. Both clothes deform through existing body bones. The dress flares with the legs during running; further cloth weights and animation polish can follow local visual feedback.

The warrior coat has a split knee-length mail silhouette and simple belt details over the shared character. It hides `torso`, `upper_arms`, and `forearms`, keeping the trousers visible behind the skirt openings. Its matching coif has an open face and small metal skullcap. The coif uses the existing rigid head socket and keeps the face visible; it replaces the hat in the same slot. The two pieces are independently selectable and share one opaque material and atlas. See [the warrior source record](khevsur-warrior-source.md) for its prompt, UV layout, geometry, and rebuild recipe.

## Try the variants

In the main courtyard, click to capture control:

- **Left Arrow** switches between the riveted and dark shields.
- **6** cycles the men's tunic, women's dress, and warrior mail coat for asset inspection.
- **8** switches between the mail coif and the traveller's hat.
- **1 / 3 / 4** remove or restore headgear / shield / garment, preserving the selected style.
- Walk, run, jump, and orbit the camera to inspect placement and deformation.

The default player starts with the mail coat, mail coif, riveted shield, and curved sword. The wayfarer keeps the earlier prototype outfit. Equipment variants are a development preview, not a narrative choice or a completed inventory. In particular, the selected warrior outfit does not establish Xizane's clothing in the monastic opening. The main game restores saved equipment selections.

Changes are event-driven, and item definitions remain immutable shared data. Each actor owns its equipped scene instances and last selected variants. Cycling is blocked while control is released or a story panel is open. Invalid replacements still preserve the previously equipped visual.

## Source and cultural scope

The shields follow the two reference designs: a larger concentric riveted construction and a smaller dark plate construction. Their previous **29 cm and 21 cm** sizes used the Georgian National Museum's listed pair as a scale reference. [1] After the author found those models too small in play, their face diameters changed to **50 cm and 42 cm**, with unchanged hand grips and triangle counts. These are intentional gameplay dimensions. The exact identity of the uploaded photograph and museum objects has not been established, and the game’s final historical period remains open.

The clothing uses the uploaded dark-cloth embroidery as a style reference. We did not identify the two photographed pieces as male and female solely from their appearance. The game instead receives a men's knee-length tunic with side openings and a women's ankle-length dress with a decorated bib, cuffs, and hem. Museum and ethnographic references inform the broad silhouettes. These are Khevsurian-inspired adaptations, not a verified reconstruction of medieval dress. [2][3]

The later warrior references show mail coats and head coverings. The game adapts those visible shapes into a modular coat and open-face coif that suit the existing character and camera. The names are **Khevsurian mail coat / ხევსურული ჯაჭვის პერანგი** and **Khevsurian mail coif / ხევსურული ჩაჩქანი**. The author can review the Georgian wording in the running language toggle.

The image-generation tool produced new color artwork from the references. Offline image export reduced the generated intermediates to exactly 1000 × 1000. Those WebP files are the committed art sources for ordinary mesh regeneration. Exact prompts, UV rectangles, conversion recipes, and material parameters are recorded separately:

- [Shield source and prompts](khevsur-shields-source.md)
- [Garment source and prompts](khevsur-garments-source.md)
- [Warrior coat / coif source and prompt](khevsur-warrior-source.md)
- [Earlier Tripo exploration](tripo-shields.md)

The small WebP source files are committed directly in Git. Existing LFS rules for PNG, GLB, Blender, and other configured formats remain unchanged; the author does not need to fetch separate LFS objects for these equipment textures.

## Rebuild and verify

Ordinary play requires no generation step. To deliberately rebuild the saved native meshes after editing a recipe:

```powershell
godot_console --headless --path . --script res://tools/build_khevsur_shields.gd
godot_console --headless --path . --script res://tools/build_khevsur_garments.gd
godot_console --headless --path . --script res://tools/build_khevsur_warrior.gd
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tests/khevsur_equipment_smoke.gd
godot_console --headless --path . --script res://tests/humanoid_smoke.gd
```

Change geometry in the recipes rather than editing their generated meshes directly. Generated art is nondeterministic if prompted again; retain the committed texture or inspect and adjust its UV rectangles deliberately.

The equipment suites check real mesh arrays, dimensions, triangle budgets, UVs, material/texture sharing, texture resolution and mipmaps, rigid socket attachment, skin weights and inverse binds, sampled deformation, coverage, actor independence, and variant input. They also check held keys, cycling wraparound, slot restoration, freed old visuals, released-control gating, and no input replay after recapture. Story tests cover equipment input while the journal is open. See [the validation record](prototype-validation.md) for the checks completed for each milestone and their limits.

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
