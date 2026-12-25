# The Mountain Remembers

A third-person narrative adventure inspired by Georgia, especially Mtskheta-Mtianeti and its mountain landscapes. Xizane's search for Samdzivari is the heart of the project.

**F5 opens the Mtskheta courtyard.** The west gate is on the left. A monk and a priest stand by the chapel on the right. They have no dialogue or quest yet. The [opening record](docs/story/opening-canon.md) describes the planned story. Xizane can explore the cathedral interior and the route to Jvari, use his equipment, and keep his saved inventory and checkpoint.

**F6 in `scenes/main/main.tscn` runs the separate development course.** It keeps the superseded wayfarer and sketch interaction, pickups and training props in a separate save. The main journal ignores old course discoveries and preserves their IDs. Press **F3** for diagnostics and **F8** to switch English and Georgian.

## Open and play

Use **Godot 4.7.2 standard edition** with GDScript and the **Compatibility** renderer. The starting viewport is 1280 x 720. The prototype uses saved native Godot meshes, materials, and animations and has no external plugin or asset dependencies.

On the author's Windows machine:

```powershell
Set-Location $env:TMR_PROJECT
git status --short
git pull --ff-only origin main
godot --editor --path . --rendering-method gl_compatibility
```

Close the running game and editor before pulling. If Git refuses because of local changes, preserve them and inspect the message before continuing. Press **F5** in Godot and click inside the game window if the cursor is free.

## Mtskheta and Jvari

F5 runs `scenes/main/mtskheta.tscn` with Xizane, the HUD, saved inventory and cathedral entrance. From the fresh spawn, leave by the west gate on the left and follow the ochre trail left around the enclosure. The Mtkvari passes south of the cathedral. Cross the timber bridge over the Aragvi upstream of the confluence and follow the climb to Jvari. Deep water returns Xizane to his last safe footing.

The rivers, bridge, bank elevations and walking trail are provisional game geometry. The [survey scene](tools/terrain/REGION.md) remains a separate F6 view of the original relief. Run `godot --headless --fixed-fps 10 --script res://tests/valley_walk.gd` to check the game route with movement input.

### Valley rendering

F5 and the Jvari preview load the same [baked valley](tools/terrain/REGION.md#playable-valley-bake). Godot can cull 20 terrain sections separately. The terrain retains one continuous collision surface. Inset occluders inside the cathedral and solid enclosure walls let the renderer skip fully hidden objects while leaving the gates clear.

### Early autumn rivers

From the timber bridge, look down through the green Aragvi for submerged stones. Look downstream for the gravel bar and the meeting with the wider, slower Mtkvari. The two rivers keep separate colours for a short distance after they meet. The [river guide](docs/technical/early-autumn-rivers.md) includes Godot views, gameplay dimensions and the checks for both channels.

### Autumn by the west gate

Walk straight through the west gate. On the right, duck under the grape arbor to find the wine press and covered qvevri. Look left for rugs on the balcony. Pass the cart and follow the lane straight into the open darbazi. Look up between the two pillars to see the sky above the hearth. Back outside, take the road south past the garden fences to rejoin the bridge route.

The [west gate settlement](docs/technical/west-gate.md) is a period-inspired game layout. The goods on the mats are scenery. There is no trading interface or merchant encounter yet.

### Valley audio

In F5, walk from the courtyard path over the limestone gate, then follow the dirt road to the timber bridge. Boot contacts trigger spatial sounds on **Effects**, with softer steps on grass and a longer stone echo in Svetitskhoveli. Each surface has four footstep recordings. The game skips the two most recently played clips. The paths, gravel and grass use approximate material boundaries on the shared terrain mesh.

**Ambience** controls both rivers, wind and the cathedral room tone. The Mtkvari has a lower wash and the Aragvi a brighter rush. The camera controls stereo direction while Xizane's distance and elevation control the level. Try orbiting on the bridge, then climbing toward Jvari.

Run `godot --headless --fixed-fps 60 --script res://tests/valley_audio_smoke.gd` to check contacts and transitions. The game ships with compressed Godot resources. No audio tools are needed to play.

For offline authoring, install NumPy, SciPy, FFmpeg and Godot. Run `python tools/build_valley_audio.py` for wind and cathedral room tone. To rebuild only the river loops, download the [credited stream recording](THIRD_PARTY_NOTICES.md#river-water) and run `python tools/build_valley_audio.py --rivers "path/to/stream.ogg"`. For the footsteps, put the [Kenney RPG Audio source clips](THIRD_PARTY_NOTICES.md#footsteps) in a directory outside the project and run `python tools/build_valley_audio.py --footsteps "path/to/kenney rpg audio"`. Each command leaves the other sounds unchanged.

## Game settings

Press **F1** in exploration (main scene or standalone Jvari/Svetitskhoveli preview). The menu includes window/fullscreen, VSync, FPS cap, separate camera X/Y inversion, camera and zoom sensitivity, master/music/effects/ambience volume, and physical-key reassignment for gameplay actions. Apply & save stores preferences in `user://game_settings.cfg`. Escape or Cancel discards unapplied changes; Reset to defaults is staged until applied. Existing dialogue and journal panels must be closed before opening settings. Fixed F1/Esc/F3/F7/F8/F9 shortcuts remain available as before outside settings. Dialogue choices stay on 1–3 independently of equipment keys. See [settings behavior and testing](docs/technical/game-settings.md).

## Player vitals and equipment HUD

Xizane starts with 100 health and 100 stamina. The upper-left meters show live values. Ground sprinting costs 10 stamina per second, a grounded jump costs 15, and a confirmed block costs 20 by default. Hold Q to raise the shield. Holding it without an impact is free. Stamina regenerates at 24 per second after a 0.85-second delay. The equipment icons reflect the equipped items. Use 2/3 to toggle weapons and shields and Left/Right Arrow to cycle their styles. F3 reveals the controls and camera debug zone. See [player vitals and progression](docs/technical/player-vitals.md).

## Controls (defaults)

| Input | Action |
|---|---|
| W / A / S / D | Move relative to the camera |
| Hold Shift | Run (uses stamina) |
| Hold Q | Raise equipped shield; stamina is spent only on a confirmed impact |
| F | Perform a light sword attack with an equipped sword |
| Space | Jump (hold for more height, uses stamina) |
| Move mouse | Orbit the camera |
| Mouse wheel | Zoom in or out |
| E | Interact with the prompted NPC/object; continue dialogue without choices |
| I | Open or close the equipment inventory |
| C | Use the item in the upper HUD slot |
| J | Open or close the journal |
| 1 / 2 / 3 during dialogue | Select the displayed dialogue choice |
| Enter / Tab / arrow keys | Activate or navigate dialogue/journal buttons |
| Escape | Close a story panel; otherwise release the cursor |
| Left-click in game | Capture the cursor and resume control |
| R | Return to the starting position and reset the camera |
| F3 | Show or hide the camera follow rectangle, focus dot and prototype controls |
| 1 / 2 / 3 / 4 while exploring | Toggle headgear / sword / shield / garment |
| Left Arrow / Right Arrow while exploring | Switch shield / sword design |
| 6 while exploring | Switch garment design |
| 8 while exploring | Switch between the mail coif and traveller's hat |
| F7 while exploring | Show or hide the equipped weapon's part names |
| F8, or the language button | Switch English / ქართული, including an open story panel |
| F9 while exploring | Show or hide asset credits, including the cathedral's source and license |

Controls are based on physical key positions. Leaving the game window releases control; click again after returning. Gravity still operates while movement input is released. Falling below the course automatically returns the character to the start.

## World lighting

The normal F5 launch uses Compatibility and the Kartli cloud panorama. **F1 → Display → Graphics → Performance** uses 80% 3D render scale. New preferences default to a 60 FPS cap. **Full quality** uses native resolution and 2× 3D MSAA in Compatibility. Run `godot --path . --rendering-method forward_plus` for the optional SMAA and SSIL path. See the [lighting guide](docs/technical/lighting.md) for the alternate AA setting, outdoor GI, and mountain fog.

## Jvari Monastery exterior

Open `world/mtskheta/jvari_exterior.tscn` and press **F6** to start on the Jvari overlook in the full valley. **R** returns you to the overlook. **F5** keeps the normal Svetitskhoveli start and checkpoint. To inspect the standalone gate, chapel and grounds, run `world/mtskheta/jvari_grounds_preview.tscn` with **F6**. See [the Jvari scene guide](docs/technical/jvari.md).

## Svetitskhoveli exterior and interior

From the compound gate, follow the worn courtyard path to the **arched porch on the cathedral’s west façade**. The Cathedral entrance marker is above the timber door at the back of the porch. Face it from within reach until **E · Enter Svetitskhoveli** appears; press your current Interact key. Explore the dim nave under two shafts of daylight from the dome windows. Pass the Jerusalem chapel and painted Life-Giving Pillar on your right. Under the dome, turn right to see the zodiac fresco below two windows. Candlelit icons and the carved stone templon frame the apse. The [historical notes and in-game views](docs/technical/svetitskhoveli-full-complex.md) cover the corrected western entrance, courtyard and late-17th-century setting. Return to the inside of the same doorway and press E when **Leave Svetitskhoveli** appears. R still returns to the original spawn and restores outdoor lighting. The interior is original, period-inspired game art rather than a scan. See [interior architecture and doorway](docs/technical/svetitskhoveli-interior.md).

Follow the **SVETITSKHOVELI / NORTH GATE** sign at the far end of the original courtyard. Walk through the stone arch, follow the worn paths and explore the planted enclosure around the cathedral. **R** returns to the original spawn; **F9** shows the attribution in either language.

![Living Fresco offline source-projection preview and actual enclosure mesh; not a Godot screenshot](docs/previews/svetitskhoveli_fresco.webp)

| Distance version | Triangles | Texture |
|---|---:|---|
| Near | 23,999 | Shared 2464 × 2464 Living Fresco atlas |
| Middle | 7,000 | Same atlas and material |
| Far | 2,199 | Same atlas and material |
| Enclosure | 608 | One 1024 × 1024 masonry texture |

The cathedral keeps its existing historical-cleanup geometry, LODs and collision. Its atlas was reprojected from the original 4096-pixel scan rather than simply enlarged: 20.3% greater linear resolution, warmer stone, clay roofs and softened photo noise. The new enclosing wall follows the scan's irregular footprint, with an authored open arch and simple collision. The earlier simpler wall remains available as a period-inspired alternative. At the author’s request, the active route now uses the full fortified complex described below; its later towers and battlements are an artistic interpretation of uncertain earlier forms, not a verified 16th–17th-century reconstruction. No cars, scanned streets, modern surroundings or scaffolding are added.

The original model is **Svetitskhoveli Cathedral, Mtskheta, Georgia** by **bumbeishvili**, adapted under **CC BY 4.0**. See [third-party notices](THIRD_PARTY_NOTICES.md), [the current style/enclosure notes](docs/technical/svetitskhoveli-living-fresco.md) and [Living Fresco art guide](docs/art/living-fresco.md). The offline preview uses a reprojected source crop plus the existing repair and actual enclosure mesh; it is not a rendered runtime LOD or a performance benchmark. Godot import, local traversal and hardware FPS still need testing.

## Equipment pickup on the F6 course

From the F6 course spawn, look ahead and right for the low stone stand. Face the straight sword and press **E** or your configured Interact key when **Pick up equipment** appears. Xizane takes and equips the sword. The placed sword stays collected after a successful save and restart.

## Inventory

Press **I** to see Xizane's starting and collected gear. Browse **Weapons**, **Shields**, **Garments**, **Helmets & hats**, or **Trousers**. **Items** lists carried objects outside the equipment categories. Select a card to inspect the item and equip it when available. Use **Tab** and the arrow keys to browse with the keyboard, and **I** or **Escape** to close.

Each first journal discovery on the F6 course awards a training point. Speak to the wayfarer and inspect the folded sketch to earn both points. In the inventory, open **Attributes** to spend a point on maximum health, sword damage, or maximum stamina. Saved levels and unused points carry over to the next session.

On the F6 course, the second low stone block near the sword stand holds a **field dressing**. Press **E** to carry it in **Items** and the upper HUD slot. Press **C** when injured to use it and recover up to 35 HP. The dressing is used once, and a used dressing stays gone after restarting.

## Sword practice on the F6 course

Walk forward-left from the course spawn to the wooden target. Stand within sword reach, face it, and press **F** with a sword equipped. The target's health readout shows damage. Change the attack key in **F1 → Keyboard**. Restart the scene to restore the target.

## Shield drill on the F6 course

The practice partner stands to the left of the wooden target. Get close, face the partner and press **E** when **Start shield drill** appears. When the partner winds up, hold **Q** with a shield equipped. A block uses stamina and protects health. Step back to make the swing miss. Each interaction starts one practice swing. The prompt and guard cue use your configured keys.

The low stone seat on the same side of the courtyard, closer to the starting edge, is a rest point. Face it and press **E** when **Rest** appears to refill health and stamina before another round.

## Draft story interaction on the F6 course

Walk diagonally forward-left (**W+A**) from the course start toward the **Wayfarer** label. Get close and face him until **E · Talk to wayfarer** appears. The camera frames both characters above the replies. **Esc** returns to your previous view. Ask about Samdzivari, then inspect the folded scrap on the stone bench beside him. You can inspect the note first instead; the conversation adapts to that discovery.

The current prototype wayfarer says that he saw **Samdzivari in Mtskheta**, but the author has explicitly replaced this premise: she was never in or near Mtskheta. The prototype dialogue, sketch and discoveries remain in the game for interaction testing until a separate narrative implementation pass. In the established opening, Xizane prepares for monastic life, dreams of Dali in his cell and fears temptation, then several days later hears Lelatuti's plea from a passing merchant who has never seen Samdzivari. Xizane sets out because he loves his sister. See [the opening story record](docs/story/opening-canon.md) and [the narrative design and endings](docs/story/narrative-design.md).

Press **J** to review discoveries. New discoveries save automatically and remain after restarting the game. Repeat conversations do not duplicate entries. Dialogue and the journal suspend movement, gear toggles, mouse orbit, and zoom; closing a panel restores the prior control state. If you switch away from the game, click to resume after closing the panel.

The main game saves journal discoveries, Xizane's equipment choices, and his checkpoint. Entering Svetitskhoveli unlocks the west porch as the next launch location. **R** still returns to the original courtyard spawn. **Reset journal** clears discoveries while keeping the loadout and checkpoint. **Retry save** retries saving after a temporary disk failure. See [dialogue, interactions, and persistence](docs/technical/story-interaction.md).

## Modular character and equipment

![Xizane in Godot with his head uncovered, in full mail, and jumping in the embroidered tunic](docs/previews/xizane.webp)

These are posed Godot renders under studio lighting. Press **1** to see his face, **2** and **3** to release each grip, **4** to see the underlying shirt and trousers, and **6** to compare the garments while moving.

The humanoid visual is separate from movement and camera code. It uses one skeleton for the body and garments, with bone sockets for rigid headgear, sword, and shield. A garment hides the body regions it covers, then restores them when removed. Item definitions are shared resources; each actor owns its own equipped state.

Idle, walk, run, and airborne animation blend from actual travel and floor state. Pressing against a wall should return the character toward idle. Equipment has no independent physics bodies, and the equipment component updates on changes rather than every frame. Xizane closes his fingers around equipped grips. Each hand relaxes independently when its item is removed.

The default equipment is a **mail coif, mail coat, curved sword, and riveted shield**. Keys 1–4 toggle the four slots while the cursor is captured. Left Arrow switches shields, Right Arrow switches swords, 6 cycles garments, and 8 switches headgear. Removing an item preserves its selected design. The main game restores those selections and their on/off states after restart. **R** returns to spawn with the current loadout. See [the rig, equipment, and authoring guide](docs/technical/modular-humanoid.md).

## Khevsurian equipment

![Actual generated equipment meshes; offline CPU render](docs/previews/khevsur_equipment.webp)

The shields, embroidered clothes, and warrior outfit are usable saved Godot 3D scenes with one mesh surface and material per item. Every color texture is exactly **1000 × 1000**. Shields are rigid left-hand attachments; garments deform through the existing 18-bone rig and hide their covered body regions. Decorative rivets, embroidery, and mail links live in the textures rather than separate moving objects. No cloth solver, extra physics body, or runtime mesh builder is added.

| Asset | Triangles | Design |
|---|---:|---|
| Riveted shield | 484 | Concentric iron plates, small boss; **50 cm diameter** |
| Dark shield | 356 | Dark iron and four curved plate shapes; **42 cm diameter** |
| Men's tunic | 1,072 | Dark wool, geometric bib/cuffs/hem, knee-length side openings |
| Women's dress | 1,144 | Decorated bib/cuffs/hem, ankle-length silhouette |
| Warrior mail coat | 1,702 | Knee-length mail with split skirt, woven cuffs and hem, leather strap and brass belt keepers |
| Mail coif | 256 | Separate open-face head covering with a small metal skullcap |

The shield faces are enlarged from the earlier 29 cm / 21 cm models at the author's request. Their original grips stay aligned with the hand, and their triangle counts and textures stay the same. The new dimensions are a gameplay choice.

![Warrior mail outfit and larger equipped shield; actual geometry rendered offline](docs/previews/khevsur_warrior.webp)

The **Khevsurian mail coat / ხევსურული ჯაჭვის პერანგი** adds a split knee-length mail silhouette and simple belt details. Its matching **Khevsurian mail coif / ხევსურული ჩაჩქანი** is a separate head attachment with an open face and a small metal skullcap. Both share one opaque 1000-pixel texture atlas and one material. The coat follows the existing skeleton; the coif follows the head socket. This keeps both pieces interchangeable without a cloth simulation or individual modeled rings. See [the warrior source and mesh budgets](docs/technical/khevsur-warrior-source.md).

These are Khevsurian-inspired adaptations based on the author's reference photographs, not dated reconstructions or finished male/female bodies. The galleries render the actual meshes offline. The warrior loadout is selected for asset inspection; it does not establish Xizane's outfit in the story's monastic opening. See [asset paths, budgets, source artwork, and validation](docs/technical/khevsur-equipment.md).

## Swords and bilingual text

![Two actual sword meshes with English and Georgian names](docs/previews/georgian_swords.webp)

| Weapon | Georgian name | Triangles |
|---|---|---:|
| Curved sword | მოხრილი ხმალი | 476 |
| Straight sword | სწორი მახვილი | 446 |

Both are rigid right-hand attachments with real blade/guard/grip/pommel geometry, one opaque material, and a **1000 × 1000** texture. Their editable source keeps component ranges while the game renders one joined mesh. **Right Arrow** switches swords and **2** removes/restores the chosen one. **F7** shows verified part labels for the equipped weapon; the double-edged straight sword does not list an unsharpened spine. This read-only overlay does not pause movement. Story panels temporarily hide it.

**F8** or the **English / ქართული** button switches the current interface, equipment names, dialogue, objectives, and journal. The language preference lives separately from journal progress. English is the first-launch default, and Georgian glyphs come from a bundled font. Item and discovery IDs stay the same in both languages. The wording is a first Georgian translation for author review. Other languages can be added as catalog columns without rewriting the game systems.

See [sword sources and build instructions](docs/technical/georgian-swords-source.md), [researched Georgian weapon terms](docs/technical/georgian-weapon-terms.md), and [the localization guide](localization/README.md).

## Camera follow zone

The camera now has a small **soft dead zone** around the center of the screen. Small sideways/upward changes within it leave the follow pivot still. Beyond its edge, the camera follows with damping; it does not automatically recenter Xizane whenever he stops. The tracked point is at his upper torso, not the edge of his mesh or his physics capsule.

Press **F3** to see the rectangle and focus dot. Turquoise means the dot is inside; amber means it is outside. Some overshoot is intentional while the camera catches up. In a freely rotating 3D view, forward/backward movement also needs distance following. Mouse orbit, zoom, and wall avoidance may therefore move the view even while the dot is inside the rectangle.

Initial settings are a rectangle **12% of the viewport width by 16% of its height**, follow response **10 per second**, and depth slack **0.35 m**. Tune these on `Xizane/CameraRig` in the Inspector. They are starting values for play testing, not a fixed production camera design. See [camera behavior and tuning](docs/technical/camera-follow.md).

## What to test locally

In F5, press R and approach the two clergy near the chapel. Press J and check that the journal has no draft sighting or sketch. Use **F6** with `scenes/main/main.tscn` open for the following course checks.

1. Walk forward from the spawn and run along the clear central path. Try diagonal movement and quick changes in direction.
2. Walk up and down the central ramp. Tap and hold Jump to compare heights. Try jumping just after stepping off the raised platform and pressing Jump again just before landing.
3. Try the low obstacles on the right. Higher obstacles intentionally require a different route; this controller does not automatically step up arbitrary ledges.
4. Walk through the doorway on the right and orbit the camera near its walls. The camera should pull inward when obstructed and extend again in open space.
5. Press Escape while moving, then click to resume. Test switching away from the game and returning.
6. Press R, and separately walk off the open edge behind the starting area to test recovery.
7. Press F3. Tap A/D, then hold them: the view should hold during small movements and begin following as the dot crosses an edge. Try a jump and the ramp, then orbit/zoom near the doorway and corners. Resize the game window and check that the overlay still follows the dot correctly.
8. Watch the limbs while walking, running, jumping, and pushing into a wall. Orbit around the character to inspect the mail coat, face opening, and larger shields. Use 1–4 to remove and restore each item, including while moving. Use Left Arrow, 6, Right Arrow, and 8 to try both shields, all three garments, both swords, and both headpieces; check shoulder and skirt deformation, shield clearance, and the long dress hem during running and jumping.
9. Approach the wayfarer, open with E, and close the greeting with Escape. No discovery should be awarded until you hear his account. Reopen and choose a reply. Movement, equipment keys, and camera orbit should stay blocked while reading.
10. Inspect the bench note, check J, then stop and restart the game. Both discoveries and the completed objective should remain. Try Reset journal, cancel once, then confirm if you want to test the note-first order.
11. Report dialogue readability, interaction reach, movement/animation feel, camera behavior, and the displayed FPS, including whether you were running inside the editor or an exported build.
12. Go through the north gate, walk around Svetitskhoveli, and orbit near the walls and projections. Check for visible ground gaps, collision that feels too far from the stone, and distracting distance changes. Try F9 and switch language with F8. Record FPS at the gate, close to a wall, and looking back from the far courtyard, with shadows and window size unchanged.

The HUD updates its FPS readout every half second. **F3** also shows frame and physics timing, viewport CPU and GPU render timing, engine and video memory, and visible draw calls. Unavailable counters show **—**. See [how to interpret the diagnostics](docs/technical/lighting.md#live-performance-diagnostics).

## Code layout

Core scripts depend only on Godot types and built-ins. Callers preload them where needed. Gameplay rules and runtime state belong to their feature modules.

| Path | Responsibility |
|---|---|
| `core/` | Game-independent utilities for exponential damping, persistent ID validation, and exclusive scene claims |
| `infrastructure/save_service.gd` | Versioned journal format, disk I/O, backups, and save protection |
| `infrastructure/scene_loader.gd` | Shared background scene requests and completion handling |
| `infrastructure/resource_cache.gd` | Bounded retention for recently released resources |
| `infrastructure/performance_monitor.gd` | On-demand engine and viewport performance readings |
| `infrastructure/audio_service.gd` | Runtime levels, muting, and fallback routing for the global audio buses |
| `infrastructure/event_bus.gd` | Scene-scoped notification of gameplay control locks |
| `data/item_definition.gd` | Shared item ID, name, description, icon, and properties |
| `data/shield_definition.gd` | Shared shield defence, weight, stability, and guard stamina cost |
| `data/armor_definition.gd` | Shared armor protection, weight, and material IDs |
| `data/weapon_definition.gd` | Shared weapon definition with authored damage, weight, reach, and attack stamina cost |
| `data/characters/xizane.tres` | Xizane's vitals, level gains, stamina tuning, and starting outfit |
| `data/enemy_definition.gd` | Shared character attributes and behavior settings for future enemy controllers |
| `data/quests/mtskheta_discoveries.tres` | Mtskheta journal objectives and their discovery requirements |
| `data/regions/` | Outdoor sky, ambient light, tonemapping, and fog for Mtskheta, Jvari, and the high mountains |
| `components/health_component.gd` | Instance health, damage, healing, and depletion for actors and destructible objects |
| `components/stamina_component.gd` | Instance stamina capacity, spending, and delayed recovery |
| `components/character_movement_component.gd` | Collision-aware ground movement, air steering, and timed jumps |
| `components/hitbox_component.gd` and `components/hurtbox_component.gd` | Explicit impact windows and per-receiver damage routing |
| `actors/player/player.tscn` | Player entity with a reusable humanoid rig, movement, vitals, equipment, and camera |
| `world/mtskheta/svetitskhoveli_exterior.tscn` | Cathedral placement, walkable prototype courtyard, and boundaries |
| `assets/environments/svetitskhoveli/` | Three saved meshes, shared atlas/material, collision, and source records |
| `tools/optimize_svetitskhoveli.py` / `tools/build_svetitskhoveli.gd` | Offline source crop, LOD/texture preparation, and native asset conversion |
| `ui/asset_credits.tscn` | Bilingual F9 source/license overlay |
| `actors/player/player.gd` | Collision-aware walking, running, jumping, turning, and recovery |
| `actors/humanoid/humanoid_visual.tscn` | Saved skeleton, body regions, sockets, and animation |
| `actors/humanoid/humanoid_visual.gd` | Locomotion blending and garment/coverage handling |
| `components/equipment_component.gd` | Per-actor loadout and event-driven visual swaps |
| `components/interaction_component.gd` | Cached nearby targets, selection, range/facing/line-of-sight checks |
| `components/player_stats_component.gd` | Player-specific attribute, stamina and guard rules composed from shared vitals |
| [`components/README.md`](components/README.md) | Component ownership, dependency rules and validation |
| `interaction/interactable.gd` | Reusable NPC/object interaction target |
| `actors/npc/stationary_humanoid.tscn` | Reusable stationary NPC with a shared rig, equipment, and optional interaction |
| `actors/npc/clergy/` | Courtyard monk and priest, baked meshes and resting poses |
| `actors/npc/wayfarer.tscn` | Wayfarer's outfit, label, and conversation on the stationary NPC scene |
| `actors/enemy/humanoid_enemy.tscn` | Humanoid enemy assembled from reusable movement, health, equipment, and hurtbox components |
| `items/world_pickups/equipment_pickup.tscn` | Placeable equipment with a shared definition and a single-use transfer |
| `interaction/equipment_pickup_target.gd` | Equipment pickups that use the existing Interact action |
| `gameplay/sword_attack.gd` | Light sword attack timing, stamina cost, reach, and hit confirmation |
| `scenes/story/story_corner.tscn` | Wayfarer, stone bench, and folded note |
| `data/dialogues/` | Authored conversations with editable nodes and choices |
| `world/terrain/valley.gd` | Assemble the playable valley and recover the player from deep water |
| `tools/terrain/bake_valley.gd` and `world/terrain/valley_bake.gd` | Bake and load the playable terrain, water, ground textures, scenery batches and collision |
| `world/terrain/terrain_grid.gd` and `region.gd` | Decode and sample the 16-bit survey, then build matching terrain and collision |
| `world/terrain/valley_layout.gd` and `valley_relief.gd` | River and route coordinates, slopes, channels and landmark foundations |
| `world/terrain/river_surface.gd` and `timber_bridge.gd` | Water surface and instanced bridge with solid rails and deck |
| `world/terrain/valley_planting.gd` and `scenery_batches.gd` | Habitat placement, instancing, distant trees, contact shading and obstacles |
| `story/story_session.gd` | Independent conversation state, repeat visits, choice requirements and line discoveries |
| `scenes/main/story_controller.gd` | Connect the StorySession scene node to input, controls, interaction, journal and UI |
| `gameplay/training_ledger.gd` | Training rewards, spending and previously earned points |
| `infrastructure/player_snapshot.gd` | Validated equipment, inventory, pickup and checkpoint data saved with the journal |
| `story/story_progress.gd` | Session discoveries, autosave timing, and journal status |
| `story/journal_catalog.tres` | Journal wording and the assigned quest definition |
| `ui/story_ui.tscn` | Interaction prompt, objective, dialogue, journal, and reset confirmation |
| `items/definitions/` | Shared headgear, sword, shield, and garment data |
| `tools/build_humanoid.gd` | Offline source recipe for the prototype character assets |
| `tools/build_khevsur_shields.gd` / `tools/build_khevsur_garments.gd` | Offline mesh/UV recipes for the four textured items |
| `tools/build_khevsur_warrior.gd` | Offline mail coat / coif recipe using one shared texture atlas |
| `assets/equipment/` | Shared 1000-pixel textures, import settings, and materials |
| `tools/build_georgian_swords.gd` | Offline source recipe and component ranges for both swords |
| `localization/` | English/Georgian catalogs, language settings, anatomy IDs, and bundled font |
| `ui/weapon_details.tscn` | Read-only F7 weapon-parts overlay |
| `actors/player/third_person_camera.gd` | Mouse capture, orbit, zoom, soft follow zone, and collision safety |
| `scenes/main/gameplay_base.tscn` | Player, gameplay systems, HUD and course geometry shared by the F5 and F6 scenes |
| `scenes/main/main.tscn` | F6 development course with its own lighting |
| `ui/prototype_hud.tscn` | Controls and sampled FPS display |
| `ui/camera_dead_zone_overlay.gd` | Optional F3 framing aid; no frame processing while hidden |
| `tests/movement_smoke.gd` | Headless integration checks using the actual player and course |
| `tests/camera_follow_smoke.gd` | Projection, follow, depth, reset, and corner-clearance checks |
| `tests/svetitskhoveli_smoke.gd` | Cathedral budgets, ground/gate traversal, collision, camera, reset, and bilingual credits |
| `tests/humanoid_smoke.gd` | Skin bindings, animation, attachments, equipment, and actor independence |
| `tests/story_smoke.gd` | Real input, dialogue branches, selection, modal controls, and journal integration |
| `tests/story_progress_smoke.gd` | Save/load, backups, invalid/future data, and write failures in isolated test folders |

World geometry and solid NPC bodies are on collision layer 1. The player occupies layer 2 and collides with layer 1; the camera also tests layer 1 and excludes the player explicitly. Interaction areas use layer 3 (mask value 4) and add no solid collision. The actor's visual facing is separate from its collision body and camera yaw.

Xizane has a custom face, hands, torso and limbs on the shared humanoid skeleton. NPCs keep the original body. Its native Godot resources are already generated and committed; running the game does not require Blender or running an asset generator. Eight textured equipment assets now provide a first art pass; final character bodies, polished animation, refined cloth deformation, and period-specific costume review remain future art work.

## Checks

From the repository root:

```powershell
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tests/movement_smoke.gd
godot_console --headless --path . --script res://tests/hitbox_smoke.gd
godot_console --headless --path . --script res://tests/sword_attack_smoke.gd
godot_console --headless --path . --script res://tests/enemy_entity_smoke.gd
godot_console --headless --path . --script res://tests/region_lighting_smoke.gd
godot_console --headless --path . --script res://tests/camera_follow_smoke.gd
godot_console --headless --path . --script res://tests/svetitskhoveli_smoke.gd
godot_console --headless --path . --script res://tests/svetitskhoveli_full_smoke.gd
godot_console --headless --path . --script res://tests/svetitskhoveli_interior_smoke.gd
godot_console --headless --path . --script res://tests/humanoid_smoke.gd
godot_console --headless --path . --script res://tests/khevsur_equipment_smoke.gd
godot_console --headless --path . --script res://tests/georgian_swords_smoke.gd
godot_console --headless --path . --script res://tests/localization_smoke.gd
godot_console --headless --path . --script res://tests/terrain_grid_smoke.gd
godot_console --headless --path . --script res://tests/valley_bake_smoke.gd
godot_console --headless --path . --script res://tests/cathedral_preview_smoke.gd
godot_console --headless --path . --script res://tests/story_session_smoke.gd
godot_console --headless --path . --script res://tests/story_progress_smoke.gd
godot_console --headless --path . --script res://tests/story_smoke.gd
```

On Linux, use `godot` in place of `godot_console`. The smoke check exercises real physics behavior in the course and exits nonzero on failure. It does not render a window or establish visual quality or target-hardware performance.

## Project decisions

- [Working agreement and pull instructions](docs/WORKFLOW.md)
- [Playable milestones](docs/ROADMAP.md)
- [Technical and visual design brief](docs/technical/visual-performance-brief.md)
- [Modular humanoid and equipment guide](docs/technical/modular-humanoid.md)
- [Khevsurian equipment assets](docs/technical/khevsur-equipment.md)
- [Svetitskhoveli exterior asset](docs/technical/svetitskhoveli.md)
- [Earlier Tripo shield exploration](docs/technical/tripo-shields.md)
- [Dialogue, interactions, and persistence](docs/technical/story-interaction.md)
- [Engine version](docs/technical/godot-version.txt)
- [Prototype validation and remaining local checks](docs/technical/prototype-validation.md)
- [Instructions for future development agents](AGENTS.md)

The visual direction uses modular characters, simple geometry where appropriate, selective simulation, authored lighting, and image-based distant scenery. Dark Souls II-class hardware is a reference for the original low-end target. The current playable cathedral route targets stable 60 FPS at 1280 × 720 on the development PC. See the [benchmark procedure](docs/technical/lighting.md).

Keep editable Blender and texture sources in `source_art/`, which Godot ignores. Export game-ready models as `.glb` into the runtime asset folders. Git LFS is configured for binary art/audio formats; `.godot/` and generated `builds/` are excluded from version control.

The seven small 1000-pixel WebP source textures are committed directly in Git and need no additional installation or download. The coat and coif share one atlas. Existing PNG, GLB, and Blender LFS rules remain in place for those formats.

## Jvari Monastery exterior

A separate, period-inspired exterior landmark is available in `res://world/mtskheta/jvari_grounds_preview.tscn`. Open it in Godot and press F6 to explore with Xizane, or instance `res://assets/environments/jvari/jvari.tscn` in another scene. The main game route remains unchanged. The model uses three distance meshes (15,415 / 3,634 / 631 triangles), a shared 2048-pixel atlas, and simple static collision. Press F9 for the original scan credit. See [Jvari model notes](docs/technical/jvari.md) for source, historical limitations and the local smoke check.

Jvari’s reconstructed walls, roof, octagonal drum and entrance follow the proportions of the supplied scan. [In-game views](docs/previews/jvari_exterior.webp) · [Regional art direction](docs/art/living-fresco.md).

## Svetitskhoveli — full fortified complex (active in main)

![Full Living Fresco complex, offline preview](docs/previews/svetitskhoveli_full.webp)

The reusable `assets/environments/svetitskhoveli_full/svetitskhoveli_full.tscn` instances the shared cathedral and adds a scan-calibrated full enclosure, six round tower interpretations, two rectangular projections, battlements, one open gatehouse, a small wall chapel and a medieval palace area. In F5, the chapel stands beside the west gate. The cathedral uses warm sandstone with a dark red frame around the eastern sanctuary window. For standalone inspection, open `world/mtskheta/svetitskhoveli_full_preview.tscn` and press F6. The simpler exterior is still available, and both exteriors use the shared cathedral atlas. The fortified appearance is an explicit artistic choice: the surviving walls were rebuilt in 1787, and uncertain earlier features are approximated. Modern scan objects are excluded. [Technical and historical notes](docs/technical/svetitskhoveli-full-complex.md).
