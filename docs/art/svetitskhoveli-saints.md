# Six saints on the nave and crossing piers

![George and Theodore frame the entrance view of the nave in Godot](../previews/svetitskhoveli_saints_entrance.webp)

The game borrows three pairings from Georgian church painting. Their placement on these particular faces at Svetitskhoveli is an artistic choice. The [southern crossing paintings](svetitskhoveli-crossing.md) have a separate record of the surviving fragments.

| Where to look | Godot views | Georgian precedents |
| --- | --- | --- |
| First two piers from the west door | [George](../previews/svetitskhoveli_saints_george.webp) and [Theodore](../previews/svetitskhoveli_saints_theodore.webp) | [Iprari](https://www.atinati.com/news/6556367c7f5ded0038e4b3c1) depicts the two warriors on horseback. The standing figures at [Adishi](https://arthistory.tsu.ge/murals/galleries/adishi/) informed the choice of upright poses for the narrow shafts. |
| Inner faces of the same piers | [Michael](../previews/svetitskhoveli_saints_michael.webp) and [Gabriel](../previews/svetitskhoveli_saints_gabriel.webp) | The archangels face each other on the vault at [Iprari](https://www.atinati.com/news/6556367c7f5ded0038e4b3c1). Here they look across the nave. |
| Eastern supports of the dome | [Peter](../previews/svetitskhoveli_saints_peter.webp) and [Paul](../previews/svetitskhoveli_saints_paul.webp) | At [Gelati’s Church of St George](https://www.atinati.com/news/63468d196a2a8900387b4434) the apostles flank the Virgin in the sanctuary. In the game both turn toward the sanctuary, high enough for Peter to clear the canopy over the reserved seat. |

## Artwork

The built-in OpenAI image generator used the [crossing paintings](../../assets/environments/svetitskhoveli_interior/crossing_piers.webp) as a visual reference for the [original 1774 × 887 sheet](../../assets/environments/svetitskhoveli_interior/nave_saints.webp). FFmpeg converted the PNG to lossless WebP. Godot imports the sheet with GPU compression and mipmaps.

The [period art builder](../../tools/svetitskhoveli_period_art.mjs) wraps each 1.40 × 4.24 m panel over the shaft and its ribs. It reverses the horizontal texture coordinates for Theodore and Paul. The six figures share one static mesh of 60 triangles and the room lightmap. The scene report lists them under `interpretive_saints`.

<details>
<summary>Image generation prompt</summary>

```text
Use the attached game texture as a reference for brushwork, weathering, color palette and linework. Paint a NEW wide 2:1 landscape game texture sheet of SIX distinct full-length saints in the manner of Georgian Orthodox fresco painting, as if they were on the other piers in the same church. Exactly SIX narrow rectangular panels all equal width side by side in a single row, every panel the entire height, one adult subject per panel. Each figure nearly fills the height, slender long proportions with head, halo and both feet completely inside its own frame. Very narrow vermilion rules and fine matching leafy vine borders on each of the six panels. Flat orthographic painted plaster, richly detailed, strong fine dark contour lines, warm delicate expressive faces, deep mineral azurite blue fields, fine pale strokes defining folds, flat matte ochre gold halos, scattered little worn patches revealing warm limestone, some worn edges, clear faces. Edge to edge, no background outside the sheet. No perspective, lighting, shadows, lettering, inscriptions, watermarks, captions or modern elements.
Left to right:
ONE. Saint George as a standing Georgian warrior saint, youthful, short thick curly dark hair, clean shaven, gold scale cuirass over indigo tunic, vermilion cloak, long slim upright spear, round shield and high boots.
TWO. Saint Theodore standing in bronze lamellar armor, mature dark curly pointed beard, emerald green cloak, upright lance, painted red round shield and boots.
THREE. Archangel Michael wearing ornate red and gold jeweled imperial robes, rich tawny feathered wings folded vertically, slender golden staff and a small translucent sphere.
FOUR. Archangel Gabriel with muted rose wings, pale sea-green cloak over an ivory robe, holding a slender messenger staff. Michael and Gabriel incline their heads towards each other.
FIVE. Apostle Peter, strong older face with short curly white hair and short rounded white beard, warm yellow ochre mantle over deep blue tunic, carrying two large keys and a small rolled scroll.
SIX. Apostle Paul, high bald forehead and dark pointed beard, burgundy mantle over muted lilac tunic, holding a closed jewel-bound gospel codex to his chest.
Check there are six equally wide paintings, each one full height, no extra people or scenes.
```

</details>
