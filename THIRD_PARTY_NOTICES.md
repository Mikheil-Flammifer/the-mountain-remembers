# Third-party notices

## Svetitskhoveli Cathedral model

**Svetitskhoveli Cathedral, Mtskheta, Georgia** — original 3D model by **bumbeishvili**.

- Creator: https://sketchfab.com/bumbeishvili
- Original model: https://sketchfab.com/3d-models/svetitskhoveli-cathedral-mtskheta-georgia-22362072fe5d4bd08ea78e89df4b3e4c
- License: **Creative Commons Attribution 4.0 International (CC BY 4.0)** — https://creativecommons.org/licenses/by/4.0/
- Legal code: https://creativecommons.org/licenses/by/4.0/legalcode

The model and its texture are adapted for *The Mountain Remembers*. Changes include cropping the source scan, simplifying mesh geometry, optimizing textures, and conversion/preparation for Godot. Subsequent passes exclude modern construction, approximate the obscured eastern end, reproject and stylize the texture in the Living Fresco style, and trace the enclosure footprint from the supplied scan. The new stone enclosure geometry and texture are authored approximations, not an exact reconstruction. The original creator does not endorse this adaptation.

The Sketchfab model metadata was checked on December 7, 2026. It identifies license slug `by`, links to CC BY 4.0, and explicitly allows commercial use with credit. The original listing contains 2,977,420 faces and 1,490,332 vertices; optimized runtime measurements are recorded separately in the cathedral asset documentation. The small provenance record is [source_metadata.json](assets/environments/svetitskhoveli/source_metadata.json).

The cathedral model and its adapted geometry/texture retain this source attribution. These notices do not apply the cathedral's license to unrelated game code or original assets. Preserve the creator, source link, license link, and modification notice when redistributing these assets. The game's **F9 Asset credits** panel also contains this attribution and is part of the runtime scene.

## Noto Sans Georgian font

The interface bundles **Noto Sans Georgian Regular 2.001**, copyright **2019 Google LLC**, under the **SIL Open Font License 1.1**. The font is distributed unmodified.

- Upstream project: https://github.com/notofonts/georgian
- Bundled font: `localization/fonts/NotoSansGeorgian-Regular.ttf`
- License notice: [localization/fonts/OFL.txt](localization/fonts/OFL.txt)

See [the localization guide](localization/README.md) for the font provenance and English/Georgian interface setup.

## Jvari Monastery model

**Jvari Monastery, Georgia, UNESCO World Heritage** — original 3D scan by **Mikhail Volkov**.

- Creator: https://sketchfab.com/mgv
- Original model: https://sketchfab.com/3d-models/jvari-monastery-georgia-unesco-world-heritage-6d0b08cb79d14b0a96fd152e5e272b9d
- License: **Creative Commons Attribution 4.0 International (CC BY 4.0)** — https://creativecommons.org/licenses/by/4.0/
- Changes: cropped to the main church exterior; excluded modern surroundings and uncertain attachments; simplified geometry, optimized shared atlas and sampled colors, approximate stone infill and plain cross; later Living Fresco color treatment of the photographic atlas and fallback vertex colors, without changing geometry.

The original creator does not endorse this adaptation. The model is a period-inspired exterior, not an exact historical reconstruction. Preserve this attribution on redistribution. The Jvari preview's F9 panel also includes the source, license and modification notice. See [source metadata](assets/environments/jvari/source_metadata.json).

The separate full fortified Svetitskhoveli complex also uses measured profiles and a clean masonry color sample from the same CC BY 4.0 scan. Its new modeled fortifications and interpretive palace/gate features are adaptations, not a historical survey; the original cathedral is instanced unchanged. Attribution remains available in the full-complex preview's F9 panel. See [full complex notes](docs/technical/svetitskhoveli-full-complex.md).

## Footsteps

The valley footsteps use **RPG Audio** by [Kenney](https://kenney.nl/assets/rpg-audio), released under [CC0 1.0](https://github.com/Boyquotes/kenney-rpg-audio-for-godot/blob/22eb79bb843bbcadcaa6ed119353a33265ffad11/LICENSE).

The [source folder](https://github.com/Boyquotes/kenney-rpg-audio-for-godot/tree/22eb79bb843bbcadcaa6ed119353a33265ffad11/addons/kenney%20rpg%20audio) contains `footstep_0.ogg`, `footstep_1.ogg`, `footstep_2.ogg`, `footstep_5.ogg`, `footstep_6.ogg` and `footstep_7.ogg`. The offline build trims and filters these clips, adds surface texture and indoor reflections, and balances playback levels.

## River water

The Mtkvari and Aragvi loops use [stream2.wav by gluckose](https://freesound.org/people/gluckose/sounds/333987/), recorded in France and released under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The sounds represent the two rivers artistically.

The offline build uses Blanket’s [stream.ogg](https://github.com/rafaelmardojai/blanket/raw/89a0c289efc2fb3a6c0f302166011fb90798211e/data/resources/sounds/stream.ogg) ([source credits](https://github.com/rafaelmardojai/blanket/blob/89a0c289efc2fb3a6c0f302166011fb90798211e/SOUNDS_LICENSING.md)). It combines different sections at several playback speeds, filters them, matches loudness and crossfades the loop ends.
