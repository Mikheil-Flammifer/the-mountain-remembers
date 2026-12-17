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
- Xizane searches for his sister Samdzivari out of love, without returning to his home village or meeting his family. Her choice to remain in the forest is central to the peaceful reunion. Killing Cucqira unarmed in rage leads to a missed reunion; sparing or bypassing him preserves the peaceful ending. Neither ending defines Xizane's future.
- The opening centres on Mtskheta. Xizane prepares for monastic life without having taken vows. After prolonged prayer he falls asleep in his cell and dreams of Dali, who identifies herself and warns him of Samdzivari's danger without directing him to leave. He fears demonic temptation but remains uncertain; this is his interpretation, not an objective fact.
- Several days later a passing trader relays Lelatuti's plea to find Samdzivari. The mother withholds the underlying story; the merchant has never seen Samdzivari, and she was never in or near Mtskheta. The current courtyard sighting is superseded prototype content. Read [docs/story/opening-canon.md](docs/story/opening-canon.md) and [docs/story/narrative-design.md](docs/story/narrative-design.md) before writing or implementing narrative; distinguish confirmed facts, author-only information, proposals and open questions. Keep exact dialogue marked **Story draft** until author approval.
- Do not present invented historical customs, geography, story incidents, or performance budgets as confirmed facts.
- Build and validate one small playable milestone at a time before expanding the full route.
