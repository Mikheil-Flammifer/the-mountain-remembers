# Playable milestones

The goal is a Georgian exploration-led narrative adventure. Each milestone should produce a small playable result and a clear local test, rather than start all ten chapters simultaneously.

## 0. Shared project — established

The author uploaded the initial Godot scaffold in commit `6a3fd1def25375f843fae7b1e41e048a0c78eb19`. GitHub is the shared source of truth; the assistant pushes changes and the author pulls them.

## 1. Movement and camera — first prototype

Deliver a reusable third-person actor and a small course with flat ground, walls, a doorway, a slope, a platform, and recovery after a fall. Include walking, running, jumping, mouse orbit, camera collision, release/re-capture, and a visible FPS sample.

The prototype now includes the author's requested camera follow rectangle: small screen-space movements hold the view, larger movements trigger damped following, and 3D depth has a separate allowance. F3 exposes the rectangle and torso focus for tuning. See [camera behavior](technical/camera-follow.md).

Acceptance: movement is camera-relative, diagonal travel is not faster, the actor lands and climbs the intended slope, releasing controls stops unintended movement, and camera behavior is acceptable around walls. Use the headless integration check for physics behavior and the author's Windows machine for visual/input feedback. A successful primitive scene is not proof of performance in the finished game.

## 2. Modular character and animation — first prototype

Agree one humanoid skeleton and export convention. Replace the placeholder visuals with a simple authored body and basic idle/walk/run animation. Demonstrate a hat, sword, and shield as attachments and one compatible skinned garment. Hide covered body regions and test the combinations for clipping.

The first implementation provides a native Godot humanoid, saved keyframe clips, rigid equipment sockets, a skinned tunic, coverage metadata, and event-driven equipment changes on keys 1–4. Item definitions are shared while loadouts and animation state remain per actor. See [the implementation and authoring convention](technical/modular-humanoid.md). This establishes a prototype rig convention, not a final production model or costume.

Acceptance: items can change without replacing movement or camera code; skin deformation stays correct; equipment adds no unnecessary rigid bodies. This is a small outfit demonstration, not a full inventory or crafting system.

### Equipment art extension — first pass

At the author's request, two shields, two swords, a men's tunic / women's dress, and a warrior mail coat / coif now extend the shared rig. The eight textured items use seven 1000 × 1000 textures; the coat and coif share one atlas and material. Left Arrow / Right Arrow cycle shield / sword styles, and 6/8 cycle garment / headgear styles; 1/2/3/4 preserve the selected item when removing/restoring it. F7 exposes the equipped weapon's part labels; F8 switches English and Georgian using catalogs and a bundled font. The current dialogue/journal also use this language system without changing their story IDs.

The latest warrior outfit uses the supplied mail-armor references, a skinned coat, and a separate open-face headpiece. Mail links are texture detail, and both pieces reuse the existing skeleton or socket without extra simulation. Both shields now have larger faces (**0.50 m / 0.42 m**) with their original hand grips; these are the author's requested gameplay dimensions. The warrior loadout is selected for inspection in the courtyard, without establishing a new story outfit. Saved native scenes, offline generators, texture sources, and focused checks remain part of the project. See [the equipment milestone](technical/khevsur-equipment.md) and [warrior sources](technical/khevsur-warrior-source.md). This does not add combat or establish the finished game's performance.

## 3. One narrative interaction — first prototype

Add an interactable object and one conversation with an NPC, using data-driven dialogue. Show a clue about Samdzivari and retain that discovery across a save/load. Any new story wording remains a proposal until the author confirms it.

Acceptance: the player approaches, sees a prompt, interacts, learns something, and can resume without losing progress. Input correctly switches between movement and dialogue.

The courtyard now includes a wayfarer and a folded note on a bench. E opens an authored conversation or inspection; J shows a journal. Either discovery order works, repeated discoveries are idempotent, and discovered IDs persist in a versioned local save. A confirmation protects journal reset. The wayfarer now states the author-confirmed sighting of Samdzivari in Mtskheta; exact dialogue and the sketch remain visibly marked as story drafts. See [the interaction and save design](technical/story-interaction.md).

## 4. Compact Mtskheta opening

Build one short street, a market/courtyard, a river viewpoint, and a clearly readable route toward Jvari. The opening's confirmed premise is Xizane preparing to become a monk, experiencing a vision of Dali that he interprets as demonic temptation, then meeting a merchant carrying Lelatuti's words. Confirm her exact message and the unresolved staging before implementing those scenes. The witness's sighting of Samdzivari in Mtskheta is confirmed, but its placement relative to the vision and merchant encounter is still open. Use placeholders and a small architectural kit while the route and story beats are tuned. See [the opening story record](story/opening-canon.md).

Acceptance: a new player can follow the opening without a developer explaining where to go. Real landmarks and historical details need research; do not present the prototype course as an accurate reconstruction.

### Svetitskhoveli landmark — exterior asset pass

The author's supplied cathedral scan now provides the first recognizable architectural landmark. A north gate connects the original course to an exterior courtyard. The church uses three simplified meshes (31,996 / 8,996 / 2,497 triangles), one shared 2048-pixel atlas, and simple fitted collision. The scan's original compound and modern surroundings are not reproduced as a historical town layout. F9 supplies the creator/source/license credit in the bilingual interface. See [the asset record](technical/svetitskhoveli.md).

The main route now uses the author-selected [full fortified complex](technical/svetitskhoveli-full-complex.md), including towers, battlements, two gates and the palace area; the original cathedral and simpler enclosure are preserved. The cathedral now has a separate walkable, period-inspired [interior](technical/svetitskhoveli-interior.md), accessible at the western entrance with the Interact key. The monastic opening, merchant sequence and route to Jvari are not yet implemented. Local review should check image quality, collision, distance changes, and frame time before surrounding the landmark with more detailed streets.

## 5. Representative visual and performance pass

Replace selected placeholders with stone/wood/cloth materials, authored lighting, and one distant mountain panorama or proxy. Compare image scenery with low-poly geometry from the same camera route. Introduce mesh LOD, grouped repeated decoration, and quality options only where measurements identify useful savings.

Acceptance: an exported Windows build is tested at 1280 x 720, with CPU, GPU, RAM, driver, and settings recorded. Evaluate frame-time spikes, memory, shadows, and transparency. The low target is stable 30 FPS on an explicitly named reference machine; Dark Souls II requirements are a reference, not an achieved guarantee.

## 6. Expand the journey

Only after the opening works, extend into the next connected area. The author's location plan is Mtskheta; Jvari; the road north; lower Khevsureti; Sakhare; the bridge and Khevari; deeper Khevsureti; the high mountains; the high village; and the spring epilogue. This plan does not fix the unresolved staging of Dali's vision or the merchant encounter. Scene loading, distance proxies, and reuse should support the journey without loading every chapter at once.

## Current priorities

The author accepted the movement/character setup with “YES IT IS good” on December 7, 2026. This is qualitative play feedback, not a measured performance result. The current local acceptance step adds the optimized cathedral to the existing outfit and story checks: walk the north-gate route, inspect walls and roof shapes, check camera clearance and distance transitions, and record Windows frame time. Existing outfit animation, dialogue, and saved discoveries should continue to behave correctly.

After that interaction works locally, build the compact Mtskheta opening around a short playable route and confirm its story beats with the author. Expensive effects, combat breadth, full cloth, crafting, a seamless world, and detailed models of every landmark remain outside the current milestone.
