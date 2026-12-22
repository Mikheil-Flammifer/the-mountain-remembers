# Modular humanoid prototype

This milestone replaces the capsule-shaped visual placeholder with a small humanoid rig, movement animation, and interchangeable equipment. The existing player controller, camera, and course remain the playable test environment.

Xizane and the development mannequin share a skeleton and a restrained cloth, leather and metal palette. The default player now uses the [textured warrior coat and coif](khevsur-warrior-source.md), curved sword, and enlarged riveted shield. This loadout is for testing silhouette, deformation, and composition; it is not a researched reconstruction of Georgian historical dress, final character art, or a confirmed outfit for the story's opening.

## Xizane’s appearance

The player uses `actors/player/appearance/xizane.tscn`, which inherits the shared rig and overrides all eight body regions. The cheekbones, eye sockets, eyelids, nose, lips, short beard and swept hair use geometry and vertex colors. The head region includes a folded madder-colored collar weighted to chest and neck. Its four small lozenges echo the equipment palette. The short beard, hair and clothing details are character design choices. The development course keeps the original mannequin.

Run `godot --headless --path . --script res://tools/build_xizane.gd` after changing the player mesh recipe. It reuses the shared palette, rig and bind poses. The eight body regions total 9,844 triangles. The default equipped player has 11,210 visible triangles across nine surfaces, including the coif, sword, shield and coat. The comparison table below describes the shared mannequin.

The hands use a closed grip at rest and two independent relative blend shapes, `RelaxLeft` and `RelaxRight`. Equipment slot changes set the blend weights on each player's Hands instance. The sword and shield still follow the same sockets. Check the fit of new handle shapes against the curled fingers.

## Courtyard clergy

The monk and priest in `actors/npc/clergy/` inherit the stationary humanoid. Their distinct clothing, hair and beards are artistic proposals. Rebuild both compressed meshes with `godot --headless --path . --script res://tools/build_clergy.gd`. The generator reuses the portrait and mesh helpers from the player builder. Each NPC combines the head and robe in one skinned surface and shares the relaxed hands, boots and palette. Their resting arm poses follow the chest and their idle animations run near Xizane. The ankle-length robes are weighted for stationary poses.

## Try it

Run the main scene, click to capture control, and use the existing movement controls. The initial loadout includes all four demonstration items.

| Key | Action |
|---|---|
| 1 | Remove or restore the selected headgear |
| 2 | Remove or restore the sword |
| 3 | Remove or restore the shield |
| 4 | Remove or restore the garment |
| Left Arrow / Right Arrow | Switch shield / sword design |
| 6 | Switch garment design |
| 8 | Switch mail coif / traveller's hat |
| F7 | Show the equipped weapon's part names |
| F8 | Switch English / Georgian |
| R | Reset position, camera, and movement animation; keep the current loadout |
| F3 | Show or hide the existing camera follow zone |

Equipment keys operate while player control is captured. The HUD reports the current loadout. The main scene restores saved item selections and equipped state when reopened. Standalone previews use their authored equipment defaults.

Walk, run, jump, turn, climb the ramp, and push against a wall. The movement cycle follows actual horizontal travel after collision handling, so pushing into a wall should blend toward idle. Orbit the camera to inspect the front and sides, then remove the garment to compare the underlying body regions. The three garment variants are the men's tunic, women's dress, and mail coat; headgear remains independently selectable.

The prototype demonstrates attachment and equipment changes. A confirmed hit on a raised shield can spend stamina. The light attack reads its sword tuning from the equipped definition.

## Composition and ownership

| Part | Responsibility |
|---|---|
| `data/item_definition.gd` | Shared item ID, English name and description keys, optional HUD icon, and extra properties |
| `items/equipment_item.gd` and `items/definitions/` | Equipment definitions that add slot, visual scene, body coverage, and anatomy IDs |
| `data/characters/xizane.tres` | Xizane's base attributes and starting equipment |
| `components/health_component.gd` | Per-instance health, damage, healing, and depletion |
| `components/stamina_component.gd` | Per-instance stamina capacity, spending, and delayed recovery |
| `components/character_movement_component.gd` | Acceleration, braking, air steering, gravity, jump timing, and collision movement |
| `components/player_stats_component.gd` | Xizane's attribute progression, guard and sprint rules, and vital components |
| `components/equipment_component.gd` | Per-actor equipped state, visual instances, swaps, and coverage updates |
| `actors/humanoid/humanoid_visual.tscn` | Reusable skeleton, body regions, sockets, and saved animation resources |
| `actors/humanoid/humanoid_visual.gd` | Animation parameters, garment compatibility, and body visibility |
| `actors/player/player.gd` | Movement, player input, and delivery of actual travel data to the visual |

The visual and equipment components do not read player input. A future NPC can use the same visual rig and item definitions while a different controller supplies motion and equipment decisions.

The actor owns the mutable loadout. Shared item, mesh, material, skin, and animation resources are treated as immutable. Changing one actor's outfit must not change another actor's outfit.

Edit **Appearance → Starting Equipment** in `data/characters/xizane.tres` to change Xizane's default outfit. The equipment component equips that list on startup. In the main scene, saved selections restore by item ID from the starting list and the authored variants. Actors without an assigned character definition use their scene's starting items.

To author another sword, duplicate a `WeaponDefinition` Resource in `items/definitions/`. Give it a unique `item_id`, set `slot` to `right_hand`, assign its model scene and HUD icon, and add it to `sword_variants` on the player scene. `part_ids` supplies the optional bilingual F7 labels.

Set `damage` in health points, `weight_kg` in kilograms, `reach_m` in meters from the grip, and `stamina_cost` in stamina points per attack. A `ShieldDefinition` also provides `defence` and `stability` fractions with an authored `guard_stamina_cost`. An `ArmorDefinition` provides a `protection` fraction, weight in kilograms, and material IDs. The new ratings and weights are provisional gameplay values for future combat tuning. The current guard uses the shield's stamina cost on a confirmed block.

`EnemyDefinition` extends `CharacterDefinition` with movement speed, detection and attack ranges, and attack cooldown for an enemy controller to read. Encounter placement and behavior belong to the enemy scene and controller.

## Placing equipment

Instance `items/world_pickups/equipment_pickup.tscn` and assign an equipment Resource. Position or rotate `VisualAnchor` for its pose in the world. Rigid items use the equipped model by default. Use `world_visual` for a standalone model, which is required for garments that need the rig when worn.

A controller calls `try_collect` with a callback that accepts the item or returns `false`. A successful transfer removes the world entity. The controller owns interaction, inventory, and persistence.

## Authoring a humanoid enemy

Use `actors/enemy/humanoid_enemy.tscn` and assign a resource using `data/enemy_definition.gd` with base health, movement speed, and starting equipment. The actor composes the shared humanoid rig, movement, health, equipment, and a passive body hurtbox. A controller calls `step(delta, direction)` each physics tick. Animation follows actual travel, and depleted health stops horizontal movement. Detection, targeting, and attack decisions belong to the controller.

## Reusing health

Add a `HealthComponent` child to an actor or object scene and set its `max_health` in the Inspector. It starts at full health. Pass accepted damage to `apply_damage(amount)` and restoration to `heal(amount)`. Connect `depleted` to the owning scene's response, such as a door breaking or an animal playing a death animation. The component also emits `changed` when its health or capacity changes.

Xizane's `PlayerStats` creates a health component and sets its capacity from `CharacterDefinition` and the current health level. The player handles shield impacts before passing damage to health. A capacity change preserves missing points and keeps a depleted component at zero until healed.

## Reusing stamina

Add a `StaminaComponent` child to a scene and set its capacity, regeneration rate, and regeneration delay in the Inspector. Call `spend(amount)` to attempt an action and `recover(delta)` on ticks when recovery is allowed. An accepted spend starts the delay. The owner decides when an action is allowed and when recovery runs.

Xizane's `PlayerStats` reads the stamina tuning from `CharacterDefinition` and applies player-specific rules for jump cost, sprint exhaustion, and shield impacts. The HUD reads current and maximum stamina through `PlayerStats`.

## Reusing movement

Add a `CharacterMovementComponent` child to a `CharacterBody3D` and set acceleration, braking, and jump timing on the child. Each physics tick, call `step` with a planar steering vector of length zero to one, a target speed, and any jump request. The controller can supply a callback to approve an eligible takeoff. After teleporting, call `reset_motion` to clear velocity and old floor contact.

Xizane's controller supplies camera-relative steering and chooses walking or sprinting speed. It checks stamina when the component requests takeoff and animates from the body's actual travel after collision.

## Rigid attachments and a deforming garment

The hat or mail coif uses the head socket, with one headpiece equipped at a time. The sword and shield use hand sockets. These are ordinary BoneAttachment3D nodes that copy bone transforms; they do not override the skeleton's pose. [1] The coif has no second skeleton and leaves the existing face visible.

Each rigid demonstration item is assembled into one visual mesh rather than giving every decorative part a script or physics body. A sword can retain blade/guard/grip/pommel as authoring concepts while rendering as one assembled object.

The tunic is a skinned mesh with bone weights and inverse bind transforms. It uses the same Skeleton3D as the body. MeshInstance3D explicitly references that skeleton and its Skin resource. A garment needs matching transforms and weights in addition to matching bone names. [2][3]

The original prototype tunic covers `torso`, `upper_arms`, and `upper_legs`. The current Khevsurian men's tunic and warrior mail coat cover `torso`, `upper_arms`, and `forearms`, retaining trousers behind their skirt openings. The women's dress also covers `upper_legs` and `lower_legs`. Equipping a garment hides those underlying regions; removing it restores them. The component recomputes the union of coverage from all equipped definitions after a change, avoiding conflicting visibility decisions when more clothing is added later.

An equipment replacement is prepared and checked before the current visual is removed. Invalid slots, missing scenes, and incompatible garment bindings are rejected without discarding the previous item.

## Animation

The saved rig includes basic idle, walk, run, and airborne animation. AnimationTree owns blending and playback; AnimationPlayer holds the authored clips. Godot recommends keeping playback under AnimationTree when the two are linked. [4]

The player supplies real horizontal speed, floor state, vertical speed, and the physics step duration after `move_and_slide()`. The visual advances the tree manually once for that update. This keeps the visual's motion tied to gameplay movement while allowing the same rig to be driven by another controller.

Xizane uses a 0.95 m/s easing band on the movement component. He accelerates gently from rest and eases into the target velocity. Braking into a reversal remains responsive. Blocking controls still stops movement immediately. The default band is zero for actors that use linear acceleration.

The player visual uses a critically damped blend driven by measured horizontal speed. Starting a sprint keeps the current step phase. The legs ease between idle, walk and run while the shoulders and arms finish their swing as the feet settle. Reset and teleport clear blend velocity. Run `godot --headless --fixed-fps 60 --script res://tests/xizane_transitions_smoke.gd` for starts, changes of pace and stops at multiple points in the stride.

Xizane’s inherited visual adds a player-only pose pass in `actors/player/appearance/xizane_motion.gd` after clip sampling and before guard and attack poses. Stride phase follows actual distance. A two-link leg solve uses the v1 thigh, shin and boot dimensions. `actors/player/appearance/boot_contact.gd` samples the heel, midsole and toe of each boot during grounded physics ticks. These six short rays share the player's collision mask and exclude the player. Each foot tilts to its local surface before the gait adds heel strike, toe roll and swing clearance. Both legs share one pelvis adjustment so the downhill boot can reach the slope. This affects only the rendered skeleton.

When climbing, Xizane shortens his stride, reduces hip bounce and shifts from heel strike toward forefoot contact. The ankle pivots around the toe during push-off. The boot moves backward relative to the body at the start and end of its swing to reduce sliding. The slope test checks ankle bend relative to the shin and toe movement during consecutive contact frames across 10° to 38° climbs.

During support, each ankle holds a horizontal world position while the pelvis shifts. The knee's bending plane rotates toward that target. The correction is limited to 6.5 cm sideways and 10.5 cm along the stride, then fades through toe-off. At touchdown the legs resolve contact on the first grounded tick while the upper body blends out of the jump. Run `godot --headless --fixed-fps 60 --script res://tests/xizane_footwork_smoke.gd` to check midsole contact on a stone, sliding across walk/run transitions and the first landing frame.

The probes reject steep faces and surfaces more than 22 cm from the expected slope. Missing support falls back to a neutral pose. Narrow ledges, rocks between samples and obstacles with no collision can still cause visible gaps or clipping. No probes run during jumps or for other actors. Run `godot --headless --path . --script res://tests/xizane_slope_smoke.gd` for ramp, split-level and teleport coverage.

Acceleration and turning drive torso lean. The leading leg follows the stride at takeoff, downward velocity changes the airborne pose, and landing compression scales with fall speed. Reset and teleport clear these values. NPCs use their existing clips. Run `godot --headless --path . --script res://tests/xizane_motion_smoke.gd` to check stride contact, boot clearance, landing recovery and pivot speed.

### Free camera orbit and movement turns

Orbiting the camera while standing leaves Xizane's facing and feet unchanged. Movement input remains camera-relative. He turns smoothly toward the actual direction of travel after collision, with a slower turn on the first steps. Releasing movement or pushing into an obstacle without travelling leaves his facing alone. Sword strikes follow his visible facing even when the camera is off to one side.

The hips shift forward on climbs and back on descents. The waist and chest share the lean, following a filtered incline so the torso eases over changes in the ground. Downhill, the leading foot lands closer to the hips, the knee bends to take the load and the head angles toward the trail. The contact solver still uses six rays.

During free movement on the ground, the player gains speed in the downhill direction. The bonus ramps up smoothly from 2° to 24° on a straight descent. At the default 25% cap, the target speeds are 4.0 m/s walking and 6.875 m/s sprinting. Turning across the slope reduces the bonus to zero. Level and uphill speeds, acceleration and stamina costs per second stay the same.

Run `godot --headless --fixed-fps 60 --script res://tests/xizane_balance_smoke.gd` to check full camera orbits in both directions, movement turns, foot contact, posture, weight transfer, walking and sprinting speeds, and stopping on slopes.

### Head direction and carried equipment

Xizane's visual owns `actors/player/appearance/upper_body_motion.gd`. The neck and head lead a movement turn by up to six degrees. Camera angles do not steer the head. While moving slowly Xizane can glance at the current visible interaction target. Set its local `gaze_offset` to aim above a prompt, for example at an NPC's face. This uses the existing target selection without additional visibility rays. The rig has fixed eyes.

Xizane's idle pose brings the elbows in and lets empty hands hang beside the upper thighs. The player adds 6.5 cm to the elbow offset and 1.2 cm to the wrist offset along local downward Y. A uniform 1.10 forearm scale is cancelled at each hand so the hands, grips and equipment keep their authored size. These are pose adjustments on the player instance. The shared rest skeleton, skin binds and NPCs are unchanged.

The shoulders lead the elbows through each stride. Empty hands curl slightly during sprints. Each arm blends independently into a carrying pose when its slot changes. The shield stays closer to the ribs and the sword arm lifts when the ground rises ahead or to the right. The upper body reads equipment weight when the slot changes. Guard takes priority over shield motion, and sword attacks take priority over sword motion. Reset and teleport clear the movement offsets. Stamina costs and combat collision are unchanged.

The upper-body smoke test checks the resting hand positions, alternating sprint swing, individual hand poses and grip scale. The slope test checks both sword tip offsets against the same collision ramps used for boot contact.

Run `godot --headless --fixed-fps 60 --script res://tests/xizane_upper_body_smoke.gd` to check gaze, equipment response, settling, guard, strikes and slot changes.

## Authoring convention

- One Godot unit represents one meter. Feet start at local Y = 0, up is +Y, and the character faces -Z.
- Xizane stands 1.75 m from boot soles to crown without headgear. His movement and damage capsules share this height and are centered 0.875 m above the soles.
- Body and garment geometry share the skeleton's coordinate system. Keep mesh and garment-container transforms at identity for this prototype.
- Preserve the bone hierarchy, rest transforms, skin bind mapping, and scale when making a compatible garment.
- Rigid items are authored around the relevant socket origin. Put grip or hat offsets in the item asset rather than in the movement controller.
- Give garments explicit coverage metadata. Do not hide the whole body merely because a tunic is equipped.
- Importing a future Blender `.glb` asset requires checking this convention after import, including its visible facing and rest-pose deformation. An arbitrary external rig is not automatically compatible.

The prototype rig identifier is `mountain_humanoid_v1`. Its 18 bones are `root`, `pelvis`, `spine`, `chest`, `neck`, `head`, plus left/right `upper_arm`, `forearm`, `hand`, `thigh`, `shin`, and `foot`. Bone names and rest positions in the generator are the source convention.

| Slot | Node | Item convention |
|---|---|---|
| `head` | `Skeleton3D/HeadSocket` | Head-bone origin; local +Y up |
| `right_hand` | `Skeleton3D/RightHandSocket` | Grip at origin; sword blade extends along local -Y |
| `left_hand` | `Skeleton3D/LeftHandSocket` | Grip at origin; carried shield face points along local -X |
| `garment` | `GarmentSocket` | Identity transform and actor-space skinned geometry |

`tools/build_humanoid.gd` is the source recipe for the current native Godot assets. It builds geometry, skin data, clips, and packed scenes offline and saves them into `actors/humanoid/`. The game loads those saved resources; it does not rebuild meshes each frame or on character spawn. ArrayMesh supports vertex, bone-index, and weight arrays used by this authoring step. [5]

To regenerate the prototype assets after deliberately changing the recipe:

```powershell
godot_console --headless --path . --script res://tools/build_humanoid.gd
godot_console --headless --path . --editor --import
```

Regeneration replaces the generated assets. Make intentional edits in the generator, or first preserve direct asset edits. Blender is not required to run this version of the project.

## Performance decisions

The prototype uses one skeleton per actor and a small set of coarse body regions. The body and original hat reuse the opaque vertex-color palette. Textured equipment uses external opaque materials; the warrior coat and coif share the same atlas and material. There is one mesh per item. Mail links, embroidery, and rivets are texture detail. Covered body regions are hidden. Equipment changes are event-driven, and neither the item definitions nor the equipment component need a frame callback. There are no extra equipment collision bodies, cloth solvers, or per-part physics constraints.

Measured from the saved assets (new defaults supersede the original all-palette outfit):

| Asset measure | Count |
|---|---:|
| Bones in the shared humanoid rig | 18 |
| Complete body, including regions hidden by clothing | 908 triangles |
| Original tunic / original shield, retained | 340 / 200 triangles |
| Hat / original retained sword | 168 / 100 triangles |
| Curved sword / straight sword | 476 / 446 triangles |
| Khevsurian men's tunic / women's dress | 1,072 / 1,144 triangles |
| Warrior mail coat / mail coif | 1,702 / 256 triangles |
| Riveted shield / dark shield | 484 / 356 triangles |
| Mannequin with mail coif, curved sword, riveted shield, mail coat | 3,554 triangles across 9 visible mesh surfaces |
| Comparison: original hat, curved sword, riveted shield, men's tunic | 2,836 triangles across 9 visible mesh surfaces |
| Same comparison loadout with women's dress | 2,684 triangles across 7 visible mesh surfaces |
| Shared Skin resources per rig | 1 |

The visible surface count is not a measured draw-call or frame-rate result; render passes and the rest of the scene also contribute. The palette, item materials, textures, and Skin are external resources so saved scenes reuse the same loaded objects instead of embedding separate copies in each item.

The shields' visible diameters are now 0.50 m and 0.42 m at the author's request. Their face profiles grow independently of the original 0.114 m hand grip, while the socket offset and triangle counts stay unchanged. Their wider moving silhouettes still need local inspection with the running animation and actual game camera.

Separate body regions cost more render submissions than a single combined body, but enable clothing coverage and reuse. This small fixed set is a deliberate prototype tradeoff. Later asset work should measure the complete dressed actor before adding more materials, outfit layers, skeleton modifiers, or independently rendered details.

No LOD system or finished-game performance guarantee is introduced by this milestone. The low-end target still requires an exported Windows build, representative art, and measurements on named hardware.

## Verification

The focused integration test is:

```powershell
godot_console --headless --path . --script res://tests/humanoid_smoke.gd
godot_console --headless --path . --script res://tests/khevsur_equipment_smoke.gd
```

It checks real asset bindings and animation/equipment behavior. The existing movement and camera suites remain regression checks. See the [validation record](prototype-validation.md) for the checks actually completed and their limitations.

The author's Windows play test should inspect feet, elbows, shoulders, tunic hem, sword clearance, shield placement, blend transitions, and outfit changes in the actual game renderer. CPU-deformed asset previews can reveal shape problems, but cannot establish Godot GPU skinning, in-game lighting, or MX330 performance.

## Primary documentation

1. BoneAttachment3D: https://docs.godotengine.org/en/stable/classes/class_boneattachment3d.html
2. MeshInstance3D skeleton and skin properties: https://docs.godotengine.org/en/stable/classes/class_meshinstance3d.html
3. Skeleton3D pose/rest conventions: https://docs.godotengine.org/en/stable/classes/class_skeleton3d.html
4. AnimationTree playback ownership: https://docs.godotengine.org/en/stable/classes/class_animationtree.html
5. ArrayMesh geometry and skin arrays: https://docs.godotengine.org/en/stable/tutorials/3d/procedural_geometry/arraymesh.html
