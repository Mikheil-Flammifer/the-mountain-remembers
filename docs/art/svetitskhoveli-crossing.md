# Svetitskhoveli’s southern crossing piers

Stand in the nave facing the sanctuary. The nearest pier on the right, beside the throne, is the southwest support of the dome. The southeast support is farther ahead beside the sanctuary. The links below open Godot 4.7.2 Compatibility captures taken with inspection cameras.

| View | Evidence and choices for the game |
| --- | --- |
| [Southwest pier from the entrance side](../previews/svetitskhoveli_crossing_angel.webp) | The [Georgian inventory](https://ekaterinetsatsalashvili.blogspot.com/p/blog-page_8807.html) places an angel on the west face with Christ above in a segment of sky. The game gives the angel a staff and copper wings. |
| [Southwest pier from the nave](../previews/svetitskhoveli_crossing_chalice.webp) | The same inventory records two saints with a chalice on the north face. The game places them above the earlier portrait and leaves them unnamed. |
| [Southwest pier from the sanctuary](../previews/svetitskhoveli_crossing_donors.webp) | [Dzeglebi](https://www.dzeglebi.ge/dzeglebi/s/sveticxoveli.html) records the Virgin and Child above Queen Mariam and Otia but calls this the southeast pier. The inventory places the donors on the east face of the southwest pier. The game keeps that location beside the throne and adopts the vertical grouping from Dzeglebi. |
| [Southeast pier from the crossing](../previews/svetitskhoveli_crossing_medallions.webp) | The inventory lists fragments of a six-winged figure, saints in medallions, a building and foliage on this pier. The west face, the vertical arrangement, the two portraits and the identification of the building as a church are artistic choices. |
| [Arch above the Life-Giving Pillar](../previews/svetitskhoveli_crossing_vine.webp) | The inventory describes surviving plant ornament on the southwest arch of the nave. The game repeats a painted vine along the exposed underside and the narrow projecting trim. |

The [Georgian Fresco Archive](https://www.frescoarchive.ge/en/landmarks/dcf44d45-8125-42eb-8471-9996c4572c06) catalogues a southeast pier fragment and the donor portrait by the throne. [Mariam Didebulidze](https://www.atinati.com/news/64a7236089f23d0038776c70) describes losses following nineteenth-century whitewashing. The game imagines fuller paintings for its late seventeenth-century setting. The heights, colours, figure designs and extent of each surviving subject are interpretive. The chapel side walls remain bare.

## Artwork and placement

The built-in OpenAI image generator produced the original [1536 × 1024 painting sheet](../../assets/environments/svetitskhoveli_interior/crossing_piers.webp) from the prompt below. FFmpeg converted the PNG to lossless WebP. The game uses the mipmapped GPU-compressed import. No archive photographs are embedded.

`crossingPaintings` in [the period art builder](../../tools/svetitskhoveli_period_art.mjs) maps the four strips over the stone ribs. The border above the chalice supplies both vine bands. The 84 triangles share one opaque mesh and the existing room lightmap. The [interior guide](../technical/svetitskhoveli-interior.md#room-assets) covers rebuilding the scene.

<details>
<summary>Image generation prompt</summary>

```text
Create an original game albedo texture atlas, landscape 3:2, filled edge to edge with FOUR SEPARATE, equally wide, very tall narrow rectangular Georgian Orthodox fresco strips standing side by side in ONE row. Each strip has the same height, running all the way from top to bottom. Strict straight-on flat orthographic reproduction of painted plaster, no perspective, no architecture outside the paintings, no frame shadows, no lighting, no 3D. Use a very narrow double vermilion painted rule separating each strip. Coordinate the partitions at 25%, 50%, 75%. No margins, no blank space.
In the idiom of 17th century wall painting in Mtskheta, Georgia. Finely painted, matte, fresco secco with expressive elongated, refined Georgian faces and very fine dark wine ink lines and highlight strokes. Matte ochre halos, worn azurite blue grounds, iron red, malachite, ivory, dusty violet, muted honey and terracotta. Moderate plaster wear around edges and small scattered scuffs hinting old limestone, faces kept clear. Organic pigment variations. No artificial gloss or photorealism. Each vertical strip has its own slim hand-painted border of winding leaves. Sacred and contemplative.
Strip ONE at far left: one full-length standing haloed ANGEL with rich copper feathered wings, graceful pale blue and white himation and long staff, looking up toward a small half-circle of blue heaven emerging at the top containing a miniature blessing Christ with a cruciform halo. Both feet visible.
Strip TWO: a pair of bearded, haloed, full-length male saints in flowing red-brown and muted green mantles, turning toward one another holding a single golden Eucharistic chalice between them. Both heads and feet visible.
Strip THREE: the Virgin Mary with a deep burgundy hooded mantle and small gold stars, standing full length, holding the haloed Christ Child in ochre robes in her left arm, pointing gently toward him, iconic Hodegetria.
Strip FOUR at far right: an ornamental vertical band of FOUR STACKED SQUARE motifs aligned on a central axis. Its top quarter shows a single red six-winged seraph with face in center and folded, overlapping wings. Second quarter shows a single ochre round medallion with a bearded saint bust. Third quarter another distinct round medallion with a younger clean-shaven saint bust. Bottom quarter shows a tiny painted medieval church with an ochre stone drum and red conical roof. Frame each motif in the same twisting vine foliage.
No inscriptions or letters, no text, no captions or labels anywhere, no watermark, no modern elements. A single painted texture sheet for mapping onto the four sides of stone piers.
```

</details>
