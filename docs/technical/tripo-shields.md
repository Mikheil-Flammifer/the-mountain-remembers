# Tripo shield handoff

## Author-provided designs

On December 7, 2026, the author supplied this Tripo project for use in the game:

[Shared shield canvas](https://studio.tripo3d.ai/canvas/share/01a24fe2-076c-7abc-97be-190f786e80c9?utm_campaign=canvas&invite_code=G4W390)

The accessible canvas shows two design branches named **Left Round Riveted Shield** and **Right Round Iron Shield**, with multi-view reference images and mesh/UV/texture results. These are author-selected visual references. Their labels do not establish historical provenance or archaeological accuracy.

**Earlier status: exported model files were unavailable.** The canvas and thumbnails were accessible, but the browser's 3D viewer failed to create a WebGL context. No shield model or texture was downloaded, imported, measured, or installed in the game. No Tripo assets were used. The author subsequently requested that the assistant generate the assets directly. The game now equips the separately created [Khevsurian equipment assets](khevsur-equipment.md); they do not depend on Tripo exports.

## Optional future Tripo import

Export each finished textured shield from Tripo as **GLB**, including its textures. A rigid shield does not need an exported skeleton or animation. Attach both GLBs, or a ZIP containing the models and any separate texture files. Preserve the original export before optimizing it.

Tripo's documented route is to select the finished model, open Export, choose the format and texture options, then download. Export availability depends on the account and model. Godot recommends glTF 2.0 and supports GLB with its embedded mesh and textures. [1][2]

## Integration after receipt

1. Inspect the actual file: dimensions, orientation, triangle count, mesh surfaces, materials, texture sizes, and any missing back faces or handle geometry. Do not infer these measurements from thumbnails.
2. Preserve the source export under `source_art/`; place prepared runtime GLBs under `assets/equipment/shields/`.
3. Use an authored `Node3D` wrapper under `items/equipped_visuals/`. Align the grip with the existing left-hand socket origin, use meters, keep +Y up, and face the carried shield along local -X. The current prototype shield is about 0.534 m in diameter; use that only as an initial scale comparison.
4. Make the shield a rigid visual attachment with no separate skeleton, per-frame script, or physics body. Keep materials and meshes shared between instances. Preserve the current per-actor equipment ownership.
5. Repoint an item definition to the prepared visual when it is ready. Do not overwrite the generated `actors/humanoid/equipment/shield.tscn`; the humanoid generator recreates that placeholder.
6. Inspect silhouette, material appearance, hand placement, and animated clearance. Reduce dense geometry and oversized textures only after inspecting the source. Fine surface detail can be retained in textures/normal maps when appropriate; a universal polygon budget has not been established.
7. Import in Godot 4.7.2, run the humanoid/equipment checks, and update measured asset counts. The existing all-palette assertion must be scoped to prototype meshes; imported textured shields should instead be checked for resource sharing between independent instances.
8. Commit binaries through the configured Git LFS workflow and upload the actual LFS objects before publishing references. A committed pointer alone does not deliver a usable shield to the author's Windows checkout.

No imported-shield performance or historical-accuracy claim is made before those checks. The Compatibility renderer and the author's MX330 remain the target for a local visual/performance pass.

## Primary references

1. [Tripo export settings](https://www.tripo3d.ai/product-doc/studio/export-and-integration/export-dcc)
2. [Godot supported 3D formats](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html)
3. [Tripo shared canvases, previews, and export](https://www.tripo3d.ai/product-doc/studio/agentic-canvas/agentic-canvas-guide)
