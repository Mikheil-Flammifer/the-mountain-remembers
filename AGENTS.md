# The Mountain Remembers

## Working agreement

- This is the user's Godot game project, developed collaboratively through GitHub.
- Read README.md, docs/ROADMAP.md, docs/WORKFLOW.md, and docs/technical/visual-performance-brief.md for the current implementation and design decisions.
- The user has authorized the assistant to commit and push completed project changes; the user pulls them into `D:\Portfolio\the-mountain-remembers` and tests locally.
- Read the current remote state before updating it. Preserve the user's commits and use normal fast-forward updates; never force-push to resolve divergence.
- Report the commit, what changed, how it was checked, and the local pull/run instructions. Do not claim hardware performance or visual testing that was not measured.

## Technical baseline

- Godot 4.7.2 standard edition, GDScript, Compatibility renderer.
- Blender is an authoring tool; the runtime project should accept exported `.glb` assets without requiring Blender.
- Initial low-quality target: 1280 x 720 at 30 FPS on a tested low-end reference PC. Dark Souls II is the hardware reference, not an achieved minimum specification.
- The user's current development GPU is an NVIDIA GeForce MX330; other machine specifications are not yet confirmed.
- Prefer small connected areas, modular actors/equipment, simple collision, static lighting, reusable materials, and simplified/image-based distant scenery.
- Treat visual detail, animation modifiers, AI, and physics as independent budgets. Do not put every decorative part in its own physics body or per-frame script.
- Read docs/technical/modular-humanoid.md before changing the character. tools/build_humanoid.gd generates the saved native prototype assets offline; keep source and generated resources consistent. Animation uses actual collision-aware travel, and equipped state belongs to each actor rather than shared item resources.
- The eight textured equipment items have offline sources: tools/build_khevsur_shields.gd, tools/build_khevsur_garments.gd, tools/build_georgian_swords.gd, and tools/build_khevsur_warrior.gd. Read docs/technical/khevsur-equipment.md and the relevant source record before changing generated scenes, UVs, or art. Preserve the 1000-pixel texture limit unless the author changes it. The mail coat and coif share one atlas/material; mail links remain texture detail. The author requested larger shield faces (0.50 m / 0.42 m) with unchanged hand grips; these gameplay sizes supersede the earlier museum-based scale.
- The current default warrior loadout is for prototype asset inspection, not confirmed story clothing. Left Arrow cycles shields, Right Arrow cycles swords, and 6/8 cycle garment/headgear; keys 1–4 toggle the selected equipment. Keep all equipment input behind the existing modal control gate and preserve per-actor selection when toggling a slot.
- Keep `.godot/` and generated builds out of Git. Preserve source UID files. Use Git LFS for the asset formats already configured in `.gitattributes`.
- Read docs/technical/svetitskhoveli.md before changing the cathedral. Its native compressed meshes are built offline from the author-supplied CC BY 4.0 scan; preserve source hashes, creator/license credit, shared material, matching LOD bounds, and simple collision. The landmark's 2048-pixel atlas is separate from the 1000-pixel equipment limit. Do not replace the source with invented imagery or describe the modern scan as an exact medieval reconstruction.
- Read docs/technical/story-interaction.md before changing dialogue, interaction, or journal persistence. Shared dialogue resources are immutable definitions; StoryProgress owns discovered IDs. Keep gameplay polling behind the camera's modal control gate. Save tests must use isolated temporary user-data folders, never the player's normal journal.

- English (`en`) and Georgian (`ka`) use localization/messages.csv and weapon_parts.csv. Translate at presentation boundaries; preserve stable item, anatomy, discovery, and save IDs. Read localization/README.md; bundle font support for any future script. Locale tests use isolated settings paths and must not overwrite a player's language preference.

## Narrative and scope

- The game is an exploration-led Georgian narrative adventure, not primarily a survival game.
- Xizane searches for his sister Samdzivari, whose choice to remain in the mountains is central to the ending.
- The opening centres on Mtskheta. Xizane is close to becoming a monk, has a vision of Dali that he interprets as demonic temptation, and afterward meets a merchant carrying words from his mother, Lelatuti. Treat the demonic interpretation as Xizane's belief, not an objective fact about Dali.
- The author has confirmed that an NPC saw Samdzivari in Mtskheta. The mother's exact message, the precise vision site, the sighting's timing, and whether merchant and witness are the same person remain open. Read docs/story/opening-canon.md before extending the opening; do not fill those gaps with invented canon.
- Do not present invented historical customs, geography, story incidents, or performance budgets as confirmed facts.
- Build and validate one small playable milestone at a time before expanding the full route.
