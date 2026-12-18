# The Mountain Remembers
## Technical and visual design brief - v0.3

The playable cathedral route now targets 60 FPS at 1280 × 720 on the development PC. The older 30 FPS hardware goals below remain reference points for low-end testing. See the [cathedral benchmark](lighting.md#cathedral-benchmark).

Updated: December 7, 2026

**Status: working design and research handoff. See README.md and docs/ROADMAP.md for implemented features. Hardware performance targets remain unverified.**

This document preserves the technical direction discussed with the author, including the latest request for Dark Souls II-class hardware, image-based backgrounds, and simple geometry. It distinguishes the author's requirements from proposed implementation choices. It does not replace the separate story draft or turn proposed story events into confirmed canon.

The repository is the durable project record. Read AGENTS.md, README.md, and docs/WORKFLOW.md when continuing work. The author has authorized the assistant to push completed changes, then the author pulls them into the local Windows project. This replaces the earlier file-only handoff.

## 1. Author requirements and project identity

The game is an exploration-led, third-person 3D narrative adventure in Godot. Its setting is inspired by Georgian mountain landscapes and traditions, especially the author's Mtskheta-Mtianeti route. The emotional focus is Xizane searching for Samdzivari and learning to respect her decisions. It should not become primarily a survival game or assume that a Dark Souls visual reference requires Soulslike combat.

The author wants roughly Dark Souls 1-era visual ambition, with weak-PC accessibility and Dark Souls II as the hardware reference. Characters, clothing, hats, swords, shields, objects, and items should be modular. Movement should feel natural without excessive simulation cost. Image-based distant scenery and simplified boxlike forms are explicitly welcome.

**Core design rule: compose logically, render selectively, simulate only what matters.**

The updated narrative plan is documented in [the narrative design](../story/narrative-design.md) and [opening record](../story/opening-canon.md). The opening centres on Mtskheta, followed by connected northern and mountain regions, optional Khevari, a cave pass, a burial village and a final forest. Xizane does not visit his home village. The earlier ten-part location plan is superseded as a fixed sequence; the specific role of Jvari and exact geography/chapter boundaries remain undecided. Build connected small areas, not a simultaneous full world or purported historical itinerary.

The verified repository is `Mikheil-Flammifer/the-mountain-remembers`. The author uploaded the initial Godot scaffold as commit `6a3fd1def25375f843fae7b1e41e048a0c78eb19` on December 7, 2026. Check the current remote head before each future update.

## 2. Hardware reference and validation policy

For planning, interpret the reference as the **original Dark Souls II**, not automatically Scholar of the First Sin. This is a planning assumption because the author did not specify an edition.

Steam's original-game listing gives the following Intel/NVIDIA examples. These are historical comparison specifications, not requirements already achieved by this project. [S1]

| Component | Listed minimum example | Listed recommended example |
|---|---|---|
| CPU | Core 2 Duo E8500 | Core i3-2100 |
| GPU | GeForce 9600 GT | GeForce GTX 750 |
| System RAM | 2 GB | 4 GB |

The author's low-end ambition is retained. The proposed validation sequence is to first obtain a stable 720p/30 FPS export on the recommended reference class, then test downward toward the older minimum class. **This does not redefine the author's request as a confirmed 4 GB minimum.** Both the 2 GB goal and support for the oldest GPUs remain unproven.

Current Godot documentation requires SSE4.2 for its standard x86_64 desktop builds and describes a 32-bit/SSE2 alternative. Compatibility rendering also needs a supported graphics API and working drivers. These constraints must be checked separately from game speed. Do not copy an old game's operating-system support or CPU list onto a new Godot export. [S2]

Proposed performance modes:

| Mode | Goal | Status |
|---|---|---|
| Low | 1280 x 720, stable 30 FPS | First engineering target |
| Higher quality | 1920 x 1080, 60 FPS on capable machines | Optional later target |
| Very low | Reduce decoration, shadows, effects, and possibly resolution | Experimental scaling path |

Thirty frames per second allows approximately 33.3 ms per frame; sixty allows approximately 16.7 ms. Reserve headroom rather than treating a nearly saturated scene as finished. Measure frame-time spikes, not just averages.

No public minimum requirements, total game memory requirement, or frame-rate guarantee has been established. No reference hardware has been benchmarked in this session.

## 3. Engine and renderer policy

Use Godot 4 with **Compatibility as the baseline candidate**. Godot documents this renderer as its broadest older-hardware option. Mobile is a possible later comparison on suitable newer hardware, not a requirement for the lowest preset. [S3]

The author has installed Godot **4.7.2 standard**, and the assistant environment has the same version. This is the initial engine baseline. Match export templates and engine-specific APIs to it. Blender **5.3.0** is installed on the author's development PC. The reported development GPU is an **NVIDIA GeForce MX330**; CPU, RAM, and representative game performance are not yet confirmed.

Do not make modern effects or renderer-specific features essential to the game's appearance. Lighting and materials should be authored in the baseline renderer from the beginning, not converted at the end from a much more expensive setup.

## 4. Three-layer composition architecture

Separate shared definitions, mutable instance state, and runtime representation.

| Layer | Example contents |
|---|---|
| Definition | Item ID, model reference, equipment slot, grip offset, component descriptions |
| Instance state | Owner, condition, equipped state, quest relevance |
| Runtime scene | Visible mesh, attachment, collision, interaction, animation |

Godot Resources are data containers, and disk-loaded resources are normally reused. Share immutable definitions, meshes, and textures; keep per-owner mutations separate. [S4]

An inventory sword does not need an invisible sword scene running in memory. Its inventory entry can be data. Its equipped appearance and its dropped pickup are distinct representations of the same item state.

Use one actor foundation for the player, villagers, and human enemies, with different controllers and configurations. Avoid deep class inheritance and an elaborate custom ECS until actual profiling justifies it.

```text
Actor (CharacterBody3D)
|-- CollisionShape3D
|-- Controller              # Player input OR AI intentions
|-- MovementMotor
|-- EquipmentComponent
|-- InteractionComponent
|-- HealthComponent         # Only where required
`-- VisualRoot
    |-- AnimationPlayer
    |-- AnimationTree
    `-- Skeleton3D
        |-- BodyMesh
        |-- GarmentMesh
        |-- BootsMesh
        |-- HeadSocket (BoneAttachment3D)
        |   `-- Hat
        |-- HandSocket (BoneAttachment3D)
        |   `-- Sword
        |-- ShieldSocket (BoneAttachment3D)
        |   `-- Shield
        |-- BeltSocket (BoneAttachment3D)
        |   `-- Sheath
        |-- FootPlacementModifier
        `-- SecondaryMotionModifier
```

Components should react to changes and explicit events. Their existence does not imply that every component needs `_process()`.

## 5. Equipment and body decomposition

Use rigid attachments for hats, helmets, held weapons, and shields. BoneAttachment3D follows a selected skeleton bone; ordinary attachments should not override the pose. [S5]

Use skinned meshes for garments that bend over multiple joints. MeshInstance3D exposes skeleton and Skin references. [S6] Our production convention should fix compatible skeleton hierarchy, rest pose, scale, and bind information. Matching bone names alone is not a complete garment-fitting procedure.

| Asset | Logical parts | Proposed visible representation |
|---|---|---|
| Sword | Blade, guard, grip, pommel | One assembled mesh for an authored combination |
| Shield | Face, rim, boss, straps | Usually one assembled attached mesh |
| Tunic | Outfit definition and coverage rules | One compatible skinned garment |
| Cloak | Main cloth and loose sections | Skinned mesh plus a few secondary-motion bones |
| Building | Wall modules, roof, doors, windows | Static sections; moving doors separate |
| Breakable prop | Intact state and broken state | Swap to a limited pre-authored broken version |

Authored decomposition does not require a separate node, material, rigid body, or draw submission for every part. Merge appropriate fixed assemblies during asset production, not every frame. Preserve separation where movement, equipment swapping, interaction, or culling requires it. Large indiscriminate merges sacrifice culling opportunities. [S7]

Add outfit coverage metadata: a long tunic can hide selected torso/upper-leg body regions; boots hide feet; a helmet can hide incompatible hair. Use a small set of meaningful regions, not hundreds of tiny pieces. Test the full allowed animation range for clipping.

The first [modular humanoid prototype](modular-humanoid.md) now exercises this policy: one shared body/garment skeleton, rigid hat/sword/shield attachments, tunic coverage, per-actor equipped state, and shared item resources. The prototype assets are built offline and saved as native Godot text resources. They establish the component and skinning contract while final character art and historical costume research remain pending.

## 6. Natural motion without universal physics

Start with authored locomotion and strong transitions. AnimationTree can blend animations and use state machines; its root-motion output can drive collision-aware movement. [S8]

Our initial controller policy is code-driven ordinary movement, with animation speed matched to actual travel speed. Selected climbs, steps, and committed actions may use root motion. Do not let the visual character separate from its collision body. Good starts, stops, turns, weight shifts, and foot-contact timing come before extra procedural effects.

For nearby important actors, ground samples can drive two-bone foot placement. Blend corrections using foot-contact phases so a swinging foot still lifts. Limit pelvis displacement and avoid snapping. The currently documented TwoBoneIK3D is one candidate; confirm availability in the pinned release. [S9]

Use small spring-bone chains for loose cloth, hair, or straps. SpringBoneSimulator3D supplies secondary chain motion with stiffness, drag, gravity, and its own collision helpers. [S10] Our low preset should apply this mainly to Xizane and selected close story actors. Rigid swords and helmets remain rigid; a dangling sheath may move modestly.

Keep gameplay physics timing independent of cosmetic quality. Test interpolation, teleports, camera movement, equipment reattachment, and scene transitions on the pinned engine version. Disable or simplify optional procedural motion before reducing movement responsiveness.

Full cloth, universal ragdolls, loose physics constraints on every item, and simulated cloth-on-cloth interactions are out of the initial scope.

### Camera movement

The author also requested a camera dead zone: small player movements inside an invisible screen rectangle should not immediately pan the view. The prototype implements a soft rectangle with damped following, separate depth slack for the freely orbiting 3D view, and collision priority near walls. F3 displays the rectangle and torso focus dot. This affects camera framing, not the actor's movement capsule or animation. See [camera settings, implementation, and validation](camera-follow.md); perceived smoothness and hardware cost still need the author's Windows play test.

## 7. Independent visual and simulation LOD

Treat geometry, materials, animation, procedural motion, shadows, AI decisions, and physics as separate detail controls.

| Situation | Visual policy | Behavior policy |
|---|---|---|
| Xizane, conversation partner, active combatant | Highest useful detail | Responsive active simulation |
| Nearby background NPC | Simplified outfit and fewer procedural modifiers | Staggered decision updates |
| Distant NPC | Lower-detail representation and simple animation | Coarse schedule where safe |
| Unloaded area | No rendered actor | Persisted state and necessary story logic |

Visibility alone is not authority to suspend gameplay. An off-camera enemy or important timed event may still require active behavior. Never use quality settings to alter combat fairness or quest correctness.

Automatic mesh LOD reduces geometry, not the entire actor's workload. Godot uses meshoptimizer for generated LODs and warns that skinned meshes may require inspection. [S11] Test wardrobe combinations and silhouettes at every useful LOD. Simplify animation graphs before attempting reduced-frequency pose evaluation; stepped animation needs interpolation and visual review.

## 8. Hybrid 3D and image-based environments

The new visual direction is **real 3D near the player, simple geometry in the middle distance, image-based scenery beyond meaningful interaction**. These are author-approved techniques; the exact implementation remains proposed.

| Layer | Proposed representation | Requirements |
|---|---|---|
| Reachable foreground | Real geometry, interactive objects, collision | Correct shape and navigation |
| Nearby visible scenery | Low-poly meshes and simplified materials | Sufficient depth for camera movement |
| Far settlement/forest | Merged proxy or a small number of impostor groups | Consistent scale, lighting, and angle |
| Very distant peaks/sky | Panorama or background image system | No meaningful translation parallax required |

Godot's PanoramaSkyMaterial accepts an equirectangular image and provides skybox-like backgrounds. [S12] Treat it as a direction-based distant view, not a giant wall attached in front of the camera.

The artistic boundary is parallax. When Xizane walks sideways, a nearby building should shift relative to a far ridge. A flat image cannot reproduce arbitrary new viewpoints, hidden sides, or newly exposed spaces. Therefore:

- Keep silhouettes, ledges, doorways, corners, and gameplay-relevant edges in geometry when the camera can inspect them.
- Use a simple textured terrain shell where a far ridge still needs visible depth.
- Reserve pure panorama content for genuinely remote scenery.
- Match sun direction, horizon, fog color, contrast, scale, and exposure across all layers.
- Give each region a consistent landmark layout. Do not paint a tower in a place that contradicts its playable counterpart.

A building or mountain baked into the panorama should not rotate independently to face the camera. Individual vegetation billboards and fixed distant architectural proxies have different visual requirements.

A 360-degree image is appropriate for a freely rotating camera. A single painting behind everything is only convincing within its intended view range. Depth-reprojected images and multi-view impostors are optional later tools, not prerequisites for the first slice.

## 9. Impostors and background cost

An impostor is a pre-rendered representation replacing a more complex object. Godot documents distant billboards and grouped impostors as useful strategies, with overlapping transparency as an important limitation. [S13]

For this project, test grouped distant trees or rooftops rather than many layers of large transparent rectangles. Prefer opaque distant geometry where it looks adequate. Give cutout meshes tight silhouettes and avoid large invisible areas that still occupy screen space.

A two-triangle image is not free: pixel shading, transparency, texture bandwidth, and memory still matter. Do not assume every photograph is cheaper than a simple opaque mountain mesh.

Make panoramas from project-owned renders or appropriately licensed imagery. A practical proposed pipeline is to author a distant scene offline, render it from approved view regions, and retain the source scene for consistent revisions. Do not claim that any panorama assets have already been created.

## 10. Making simple forms look convincing

Use boxes/parallelepipeds, wedges, cylinders, and low-sided prisms as construction tools. Preserve the silhouette and the visible depth first. Add limited geometry for rooflines, doorway recesses, tower taper, broken corners, and prominent steps.

Normal maps alter surface lighting without altering the geometry. Baked ambient occlusion and roughness information supply complementary surface cues. [S14] They are suitable for masonry relief, wood grain, stitching, and small wear, not for replacing an accessible doorway or a cliff silhouette.

Proposed wall recipe: one simple wall section; a shared stone material; real geometry for the doorway and visible outer edges; a few silhouette chips; baked lighting; restrained discoloration. Do not make every stone a separate runtime object.

Use small bevels only where their shape is visually valuable. Prefer a few extra vertices when that makes a visible edge believable, rather than making the entire screen run an elaborate depth shader.

Height/parallax mapping is not a free geometry replacement. Godot explicitly describes it as demanding, with deep parallax more expensive still. [S15] Keep it off the initial low preset. A flat textured wall is cheaper to shade, but incorrect major shapes must still be fixed with geometry.

CSG is suitable for blockout. Godot warns of its CPU cost and provides baking to static resources. [S16] Bake or export finished construction; do not ship the whole world as a constantly rebuilt Boolean hierarchy.

## 11. Static lighting and restrained shadows

Use baked lighting for mostly static scenery. Lightmaps can hold indirect and direct illumination; they are static and use texture storage rather than being a free dynamic-light solution. They require suitable secondary UVs. [S17]

Proposed lighting recipe: fixed chapter lighting; baked interiors and architecture; one restrained sun setup; dynamic character illumination; very few local real-time lights; no local shadow-casting lights in the first low preset. Evaluate light probes for moving actors using the pinned engine's supported workflow.

Bake directional ambient/contact cues into appropriate assets without accidentally baking a specific world-direction sun into every reusable material. Match the panorama to the light setup. Do not put a bright midday backdrop behind a dusk-lit foreground.

Keep real-time shadow range short and protect Xizane's grounding before distant foliage shadows. A blob-shadow fallback can be prototyped, but must be tested on slopes, steps, ledges, and moving surfaces. Do not assume Decal availability across engine versions and renderers; a ground-conforming mesh fallback has its own artifacts and overdraw cost.

No full dynamic day/night cycle is required in the first version. The spring epilogue may use a separate authored light/vegetation state rather than a complete seasonal simulation.

## 12. Materials, textures, and memory

Build a small reusable library of stone, wood, plaster, leather, iron, cloth, and ground materials. Use texture atlases/trim layouts where useful, while preserving correct texel scale and padding for mipmaps.

Start with many shared 512-1024 textures, selective 2K assets, and no automatic 4K default. These are proposed production limits, not historical Dark Souls asset specifications.

Godot supports GPU-compressed textures and mipmaps; disk compression alone does not imply reduced video-memory usage. [S18] Inspect imported memory cost, including lightmaps and sky resources, not only PNG/JPEG file size. Load only the relevant region's large backgrounds where possible.

An illustrative RGBA8 calculation: a 4096 x 2048 image occupies 32 MiB before compression and mipmaps; a complete mip chain brings it to roughly 42.7 MiB. HDR formats and generated lighting resources can have different costs. This is an example, not a measurement of a future panorama.

Use simple materials at distance. Do not stack normal, detail, height, transparency, and special effects everywhere. Packed occlusion/roughness/metallic textures are available through ORMMaterial3D. [S14]

## 13. LOD, HLOD, instancing, and culling

**Mesh LOD:** reduce triangle density where screen-space detail no longer matters. Preserve important silhouettes. [S11]

**HLOD:** replace groups of distant objects with simpler groups. Godot visibility ranges support different representation types and hysteresis margins that prevent rapid switching near a threshold. [S19]

**Instancing:** use MultiMesh for appropriate repeated decoration. Each MultiMesh is culled as a group, so partition by spatial region instead of making one world-sized batch. [S20]

**Culling:** use level layout and simple occluders to hide unnecessary areas. Occlusion culling has CPU cost and is most useful when views are actually blocked; measure it in open landscapes. [S21]

**Material sharing:** useful for memory and state reuse, but not a guarantee of one draw call. Godot documents automatic instancing as Forward+-specific; the Compatibility baseline should use explicit MultiMesh or authored grouping when appropriate. [S13]

Illustrative, unvalidated scene bands: detailed interaction space near the player; simpler meshes over the next streets or slopes; grouped proxies across the valley; panorama at the horizon. Do not lock all transitions to one distance. Object size, camera field of view, landmark importance, and silhouette error matter.

Rendering a low-detail distant village does not require loading that village's NPCs, collisions, interiors, or navigation. The visible proxy and playable scene are separate resources.

## 14. Low-cost environmental motion and effects

Proposed wind implementation: a shared time/wind input, a vertex weight pinning the plant base, and a small periodic offset with per-instance phase. A simple conceptual expression is `offset = amplitude * weight * sin(time * frequency + phase)` along a chosen wind direction. This is an authored deformation, not physical plant simulation.

Our river can start with a simple surface, scrolling texture/normal detail, authored bank foam, and sound. It does not need fluid simulation, refraction, or live planar reflections in the low preset.

Use a few local animated flames, restrained particles, and baked warm contribution. Rain/snow should emphasize the camera's neighborhood rather than simulating an entire valley. Limit particle screen coverage, not only particle count.

Movement should express plausible weight: modest cloak lag, restrained sheath motion, stable hand-held equipment, and unsynchronized vegetation. Do not make every object wiggle to prove it is dynamic.

## 15. Physics, collision, and navigation

Separate render, collision, and navigation representations. A detailed prop can use a box or a small convex approximation. Godot recommends primitive shapes for many dynamic bodies because they are reliable and often faster. [S22]

Use a capsule for ordinary character locomotion. Keep selected ledges and stairs accessible; a ramp proxy may improve movement, but must agree sufficiently with visible footing. Avoid collision on background images and unreachable skyline geometry.

An equipped sword is an attachment with purpose-built hit detection. Its dropped representation may be a simple rigid body. Do not create a physics joint and body for each sword component. Limit active debris and put nonessential settled objects out of simulation when safe.

Bake navigation from simplified appropriate geometry, not every decorative mesh. Stagger path requests and avoid requesting a new path each frame for an unchanged target. Godot's navigation guidance specifically identifies geometry complexity and excessive queries as performance concerns. [S23]

A scheduler should distribute NPC decisions across frames without slowing critical player movement or combat. Cosmetic detail settings must not change authoritative gameplay state.

## 16. Loading, activation, and first-use pauses

Keep a compact set of connected scenes active. Preserve unloaded world state as data. Use turns, interiors, gates, and passes as authored transition opportunities; accept a brief explicit loading transition rather than destabilize low-memory machines.

ResourceLoader exposes threaded loading, status queries, and retrieval. Retrieving a resource before completion can block. [S24] Separately budget scene instantiation, tree entry, collision registration, and texture upload; asynchronous file loading alone does not guarantee a hitch-free transition.

Compatibility shader warm-up should display representative materials/effects in the view during loading, rather than merely preload their files. Godot documents this legacy approach separately from modern-renderer pipeline precompilation. [S25]

Avoid holding every chapter's panoramas, characters, music, and lightmaps simultaneously. Repeated transitions should be checked for retained references and memory growth.

## 17. Proposed asset budgets retained from the discussion

These are initial authoring guides, not verified maximum counts or guarantees.

| Item | Starting guide |
|---|---|
| Xizane including visible gear | Roughly 10,000-20,000 triangles in the close representation |
| Ordinary nearby NPC | Roughly 4,000-8,000 triangles |
| Player material surfaces | Aim around 4-8 |
| Ordinary NPC material surfaces | Aim around 2-4 |
| Full-detail nearby actors | Begin stress tests with 4-8 |
| Secondary bones | A small number of short chains on important actors |
| Local shadow-casting lights on low | None initially |
| Debris | Explicit small cap |

Reduce these limits when measurements demand it. A low triangle count does not compensate for a costly shader, excessive draw submissions, dense transparency, or unnecessary AI. Avoid pretending that a single universal triangle/draw-call number defines weak-GPU performance.

Expose 3D resolution scaling independently of UI readability. Bilinear scaling is supported across renderers; do not assume FSR support in Compatibility. [S26] At 720p there are about 44.4% as many pixels as at 1080p, but performance does not necessarily scale by that ratio.

## 18. Proposed project organization

```text
res://
|-- actors/
|   |-- actor_base.tscn
|   |-- controllers/
|   `-- visuals/
|       |-- humanoid_rig.tscn
|       |-- wardrobe/
|       `-- animation/
|-- components/
|   |-- health_component.gd
|   |-- character_movement_component.gd
|   `-- ...
|-- items/
|   |-- definitions/
|   |-- equipped_visuals/
|   `-- world_pickups/
|-- world/
|   |-- regions/
|   |-- architecture/
|   |-- vegetation/
|   `-- distant_proxies/
|-- backgrounds/
|   |-- panoramas/
|   |-- impostor_atlases/
|   `-- source_renders/
|-- materials/
|   |-- shared/
|   `-- shaders/
|-- systems/
|   |-- world_loading/
|   |-- actor_update_scheduler/
|   |-- quality_settings/
|   `-- persistence/
|-- tools/
|   `-- asset_validation/
|-- tests/
|   |-- equipment_test.tscn
|   |-- animation_test.tscn
|   `-- performance_test.tscn
`-- docs/
    |-- story/
    |-- world_design/
    `-- technical/
```

Repository path for this document: `docs/technical/visual-performance-brief.md`.

For each asset, record its source, license, close representation, distant representation, material/surface count, collision rule, navigation relevance, outfit dependencies, and visibility policy. Prefer repeatable import/export settings over manual per-instance fixes.

## 19. Representative first benchmark

Build one small authored scene before committing to all chapters: a path or courtyard; Xizane with interchangeable clothing and equipment; several NPCs; uneven footing; a building and interior; vegetation; a distant valley; and a controlled transition.

Compare three versions of a representative background: ordinary geometry, low-poly proxy, and image-based impostor/panorama. Keep camera route, resolution, lighting intent, and foreground content comparable. A visually worse or slower image version should not be kept merely because it has fewer triangles.

The repeatable test should include wide views, close conversations, rapid turns, wardrobe changes, first-time effect use, and crossing a loading boundary. Inspect animation and silhouette changes while moving, not only in still screenshots.

Record machine model, CPU, GPU, driver, RAM, OS, engine version, export mode, resolution, quality preset, CPU/GPU timings where available, frame-time percentiles, worst hitches, resource memory, and draw/triangle counters. Do not measure only the editor on a strong development machine.

Quality acceptance is proposed as: stable camera and footing; coherent foreground/background lighting; no obvious panorama sliding or exposed card edges; no quest/combat changes between presets; no repeated memory growth; and enough frame-time headroom on the actual reference PC. No such acceptance test has been run yet.

## 20. Decisions still open

The exact low-end reference computer and OS, oldest supported export architecture, 2 GB viability, background resolution, shadow fallback, view ranges, and final asset budgets remain open pending representative benchmarks. Engine upgrades beyond the selected Godot 4.7.2 must be evaluated explicitly.

The author has accepted the *direction* of image-based scenery and simple forms, not a specific panorama, shader, numerical budget, or guaranteed frame rate. Preserve that distinction in future work.

The first movement prototype is tracked in docs/ROADMAP.md. It is a foundation for a later modular rig, representative art, and actual hardware measurements. Do not equate a primitive test course with the complete visual or performance target.

## Primary research references

The sources support engine behavior and the historical hardware comparison, not the project's untested performance targets. Consult the documentation for the pinned release before implementation. Sources were reviewed on December 6, 2026; `/stable/` pages can change later.

[S1] Original Dark Souls II Steam listing: https://store.steampowered.com/app/236430/DARK_SOULS_II/

[S2] Godot system requirements: https://docs.godotengine.org/en/stable/about/system_requirements.html

[S3] Renderer overview: https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html

[S4] Resources: https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html

[S5] BoneAttachment3D: https://docs.godotengine.org/en/stable/classes/class_boneattachment3d.html

[S6] MeshInstance3D: https://docs.godotengine.org/en/stable/classes/class_meshinstance3d.html

[S7] GPU optimization: https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html

[S8] AnimationTree: https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html

[S9] TwoBoneIK3D: https://docs.godotengine.org/en/stable/classes/class_twoboneik3d.html

[S10] SpringBoneSimulator3D: https://docs.godotengine.org/en/stable/classes/class_springbonesimulator3d.html

[S11] Mesh LOD: https://docs.godotengine.org/en/stable/tutorials/3d/mesh_lod.html

[S12] PanoramaSkyMaterial: https://docs.godotengine.org/en/stable/classes/class_panoramaskymaterial.html

[S13] 3D performance, including impostors and instancing: https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html

[S14] Standard/ORM materials: https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html

[S15] BaseMaterial3D height/parallax options: https://docs.godotengine.org/en/stable/classes/class_basematerial3d.html

[S16] CSGShape3D and static baking: https://docs.godotengine.org/en/stable/classes/class_csgshape3d.html

[S17] Baked lightmaps: https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/using_lightmap_gi.html

[S18] Texture importing, GPU compression, and mipmaps: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html

[S19] Visibility ranges/HLOD: https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html

[S20] MultiMesh: https://docs.godotengine.org/en/stable/classes/class_multimesh.html

[S21] Occlusion culling: https://docs.godotengine.org/en/stable/tutorials/3d/occlusion_culling.html

[S22] Collision shapes: https://docs.godotengine.org/en/stable/tutorials/physics/collision_shapes_3d.html

[S23] Navigation performance: https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_optimizing_performance.html

[S24] ResourceLoader: https://docs.godotengine.org/en/stable/classes/class_resourceloader.html

[S25] Shader/pipeline compilation stutter: https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html

[S26] Resolution scaling: https://docs.godotengine.org/en/stable/tutorials/3d/resolution_scaling.html
