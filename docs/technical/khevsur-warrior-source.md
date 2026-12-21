# Khevsurian warrior mail: source and adaptation

The author supplied a photograph of two Khevsurian warriors and a separate mail-coat / head-covering display. This first wearable interpretation follows the long mail silhouette, plain straps, and restrained metal head cap. It does not identify or date the photographed objects. The figures' firearms are outside the requested outfit and are not included.

The coat is a skinned garment; the open-face coif and cap form a separate rigid head-slot item. Both share one opaque **1000 × 1000 RGB WebP** color atlas and one material. Mail links are texture detail rather than geometry. There are no independent ring objects, extra skeletons, cloth simulation, collision bodies, or runtime mesh generators.

## Runtime assets

| Asset | Scene | Item name |
|---|---|---|
| Coat | `actors/humanoid/equipment/khevsur_warrior_mail.tscn` | Khevsurian mail coat / ხევსურული ჯაჭვის პერანგი |
| Head covering | `actors/humanoid/equipment/khevsur_mail_coif.tscn` | Khevsurian mail coif / ხევსურული ჩაჩქანი |

Definitions use the corresponding stems in `items/definitions/`. English names are translation keys; the stable item IDs do not change with locale.

The shared material is `assets/equipment/materials/khevsur_warrior_mail.tres`; the texture is `assets/equipment/textures/khevsur_warrior_mail.webp`.

The Georgian headwear label follows the National Parliamentary Library of Georgia's ethnographic dictionary entry describing a bowl-shaped ჩაჩქანი with mail protecting ears and neck. This supports terminology; it does not date this game asset or establish it as a historical reconstruction. Source: https://www.nplg.gov.ge/wikidict/index.php/მუზარადი . The game adaptation deliberately leaves the face open for character readability.

## Geometry and movement

- The mail coat shares the existing `mountain_humanoid_v1` Skin and 18-bone rig. Vertices have at most four normalized bone influences.
- Covered regions are `torso`, `upper_arms`, and `forearms`. Trousers remain visible behind the front/back hem splits. Hands, face, and boots remain visible.
- The knee-length skirt has two halves, each following its own thigh. This avoids averaging opposite leg rotations at the hem. It is skeletal deformation, not cloth simulation.
- The coat uses `tools/garment_fit.gd` for rounded, closed shoulders, elbow sections, torso weights and smoothing. The waist follows the same bones on both sides of the seam.
- A leather waist belt, small buckle, and a diagonal strap are joined into the coat's single skinned surface. Their source geometry remains separately authored in the generator.
- The separate coif uses the head socket, so choosing it replaces the traveller's hat. The lower mail overlaps the coat collar. The head mesh has no Skin and does not add a new Skeleton3D.
- The low domed cap, neck drape, and open face are deliberate visual adaptations to the current mannequin. Strong future head-turn or combat poses may need updated drape geometry or skinning.

The burgundy cuff and hem bands echo the lozenges on Xizane’s collar. The split hem follows each thigh independently. Vertex colors tint samples from the existing atlas, keeping all trim, belt keepers and the rear strap on the same surface. This is an artistic interpretation shared by wearers of the mail coat.

The coat is **1,702 triangles**; the coif is **256 triangles**. The shared source texture occupies **358,242 bytes** on disk. Each item is one MeshInstance3D and one material surface. The material is opaque and double-sided, with roughness 0.86, metallic 0.10, and linear mipmapped filtering. One shared material keeps the atlas reusable; the numerical metallic value is a restrained visual compromise across iron, leather, cloth, and dull cap metal, not a complete physically based material set. No normal, roughness, or transparency map is required.

## Atlas layout

The generated source art is a new surface atlas guided by the supplied images. It contains no cutout from the photographs. UV rectangles sample inside the field boundaries to reduce seams and mip bleeding.

| Field | UV rectangle `(x,y,width,height)` | Used for |
|---|---|---|
| Mail | `(.018,.016,.964,.713)` | Torso, sleeves, split skirt, coif |
| Cloth | `(.025,.785,.350,.185)` | Stand collar |
| Leather | `(.425,.785,.290,.185)` | Belt and diagonal strap |
| Dull metal | `(.770,.785,.205,.185)` | Buckle and low cap |

The source image was exported through Godot Image: resize to 1000 × 1000 using Lanczos, convert to RGB8, save WebP with lossy quality 0.90. The import settings request mipmaps, VRAM compression, and a 1000-pixel size limit. File size is distinct from runtime GPU memory. The small WebP source is committed directly in Git; existing LFS rules for other art formats remain unchanged.

## Exact image-generation prompt

The built-in image-generation tool produced this one shared atlas. The attached display photograph was reference Image 1, and the archival two-warrior photograph was reference Image 2. The original output was 1254 × 1254 before the explicit 1000-pixel export.

```text
Use case: stylized-concept.
Asset type: one square low-resolution color/albedo texture atlas for a real-time 3D game, not a picture of a costume.
Primary request: newly authored worn iron chain-mail texture with a small area for dark cloth, brown leather and dull brass, inspired by the provided Khevsurian warrior armor photographs.
Input images: Image 1 is reference for the linked iron ring surface and restrained skullcap metal; Image 2 is reference for the dark mail coat and plain leather straps. Do not reproduce either photograph.
Composition: a precise flat square atlas with NO gutters, outlines, text, padding or labels. Top 75% of image, full width: uniform repeatable closely interlocking small iron rings, about 50 rings across and 36 rows high, readable alternating angled oval links, dark charcoal recesses, restrained grey worn edges and very slight warm oxidation. Rings are flat surface detail. Bottom 25% split into three adjacent solid material swatches: left 40% width dark charcoal woven cloth; middle 35% width muted dark brown leather; right 25% width dull warm bronze-grey metal with sparse tiny wear.
Style: restrained grounded game art; enough simple contrast to read at 720p; no shiny polished silver, no giant coarse chain rings.
Lighting: flat diffuse neutral albedo without cast shadows, baked directional lighting, specular highlights, vignette or perspective.
Constraints: opaque entire square. The image consists only of these four texture fields. No garments, silhouettes, shields, weapons, people, mannequins, diagrams, seams, text, watermark or background. Desired final atlas 1000x1000.
```

Regenerating an image with the prompt is nondeterministic. Keep the committed WebP for ordinary mesh rebuilding. Review the field boundaries before substituting a different generated atlas.

## Rebuild

No build step or Blender installation is required to play. To deliberately regenerate the native scenes after changing geometry:

```powershell
godot_console --headless --path . --script res://tools/build_khevsur_warrior.gd
godot_console --headless --path . --editor --import
```

For a replacement source atlas only, pass its local path after `--`; this writes the WebP and exits. Import before running the generator again without that argument.

```powershell
godot_console --headless --path . --script res://tools/build_khevsur_warrior.gd -- "D:\Art\mail-atlas.png"
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tools/build_khevsur_warrior.gd
```

See [the equipment overview](khevsur-equipment.md) for current controls and [the validation record](prototype-validation.md) for completed checks. Inspect walking/running/jumping, the face opening, shoulder motion, and shield clearance in the author's Godot renderer. No low-end hardware performance claim follows from geometry counts or a headless import.
