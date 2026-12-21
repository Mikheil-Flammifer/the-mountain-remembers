# The Living Fresco — regional art direction

[Georgian Minankari](minankari/README.md) is the shared art direction for the game. Use the regional colors below for local stone, earth and vegetation, then apply the Minankari palette to light, shadow and crafted details.

The Mountain Remembers is a 16th–17th-century Georgian historical-folklore adventure. The author selected a mature, painterly stylized 3D style: not childish, not photorealistic, not generic low-poly fantasy. Atmosphere and silhouette readability take inspiration from Hollow Knight without copying its visual identity or forcing a cold palette onto warm Kartli.

## Regional palettes

The author requested a gradual, warmer journey from Mtskheta to the high mountains, with Jvari only slightly different from its nearby town.

| Region | Mood | Core sRGB swatches |
| --- | --- | --- |
| Mtskheta — Golden Kartli | Warm, inhabited, sacred | `#E3CFA9` `#E8B961` `#AE6847` `#79834B` `#694831` |
| Jvari — Sacred Hill | Sun-exposed stone and dry grass; quiet, warm, open | `#DFCCAA` `#D2B477` `#B18C59` `#929354` `#79634A` |
| Road north — Green Passage | Warm valleys, earth, olive greens | `#D0C195` `#A9AD68` `#879252` `#697B49` `#61563B` |
| Lower Khevsureti — Mountain Green | Deeper forest and green slopes | `#B8B58A` `#8B9965` `#637B51` `#526957` `#45564A` |
| High mountains — Ancient Silence | Weathered rock, sage, restrained cool shadows | `#A6AA92` `#7E8B73` `#657C79` `#666B68` `#454D4A` |

The swatches are a guide, not a limit on natural material variations. Use controlled saturation and value contrast. Reserve intense blue-grey for snow or specific moods rather than the entire mountain route.

## Art rules

- Real Georgian monuments: keep authentic massing, proportions, roof profiles, window and doorway silhouettes. For the Jvari style pass, the author explicitly required the existing building shape to remain unchanged.
- Digital painted surfaces: simplify high-frequency photographic noise; retain medium-scale masonry, seams, reliefs and tile patterns. Use restrained ochre, earth, clay and olive pigments with clear distinctions between materials, not a single flat tint. Avoid adding unverified historical ornament.
- Keep lighting, silhouettes, and atmosphere readable with the Compatibility renderer: one opaque atlas/material per landmark when feasible, no expensive new runtime stylization shader, no additional geometry merely for visual texture.
- Georgian cultural character comes from authentic stone forms, restrained ornament, textile patterns and architectural details. Treat historical reconstructions and uncertain scan repairs as approximations.
- Review the actual exported 3D asset at close, medium and far distances; confirm color transitions and performance locally. No offline rendering establishes target-machine FPS.

## Jvari on the ridge

![Reconstructed exterior in the valley scene](../previews/jvari_exterior.webp)

The main church follows the measured outline of the original scan crop. Coursed stone, dark recessed windows, carved surrounds and clay pan tiles share one baked material. Keep small-scale grain secondary to the outline of the four arms and the drum. See the [Jvari model notes](../technical/jvari.md) for the reconstruction and the [earlier surface comparison](../previews/jvari_fresco.webp) for the previous scan treatment.

## Second style implementation: Svetitskhoveli — Golden Kartli

![Offline reprojected source crop, existing repaired end and actual enclosure mesh](../previews/svetitskhoveli_fresco.webp)

Warm honey-limestone, subdued red clay and olive earth distinguish the living town's cathedral from Jvari's quieter exposed hill. The existing historical-cleanup cathedral geometry stays unchanged. The 2464 px atlas is natively reprojected from the supplied 4096 px scan; the 608-triangle stone enclosure follows its footprint without copying the later fortified appearance. See [the style and enclosure record](../technical/svetitskhoveli-living-fresco.md).

## Full fortified Svetitskhoveli option

The author requested the complete fortified silhouette as a separate scene without removing the earlier simpler enclosure. The full option uses the same existing cathedral, source-calibrated wall profiles, towers, battlements, open arch gates and a reconstructed medieval palace area. The warm stone and muted clay are consistent with Golden Kartli. The surviving 1787 fortification style is an acknowledged artistic concession; no modern scan objects or later reconstructed palace/belfry are imported. See [full complex notes](../technical/svetitskhoveli-full-complex.md).

## Cathedral interior — Golden Kartli

The original, reusable interior uses warm limestone, muted blue/ochre painted panels, shadowed tall arches and restrained luminous candle/window accents. It is a stylized interpretation of the historical cross-domed, elongated cathedral, not a surveyed interior or a reproduction of specific surviving murals. See [interior scene and historical scope](../technical/svetitskhoveli-interior.md).
