# Prototype validation

Checked December 7, 2026, using `4.7.2.stable.official.ed1daf0bf` in the Linux development environment.

## Automated checks performed

- Headless editor import: completed with exit 0.
- Player and camera GDScript parsing: completed with exit 0.
- Main scene startup for 120 iterations: completed with exit 0.
- Actual-course movement integration check: completed with exit 0.
- Camera follow integration check: completed with exit 0.
- Humanoid integration check: completed with exit 0, including real skin/animation data, equipment lifecycle, shared resources, and independent actors.
- Story persistence smoke: completed with exit 0, using isolated save folders.
- Story interaction integration smoke: completed with exit 0, including real key events, both discovery orders, modal control handoff, journal reload, and reset confirmation.
- A synthetic F3 input/resize check confirmed overlay toggling, camera-reference resolution, unchanged mouse capture, and disabled frame processing while hidden.
- Git whitespace/diff check: clean.

Final integration command:

```sh
godot --headless --path . --script res://tests/movement_smoke.gd
```

Output:

```text
Camera sphere sweep: blocked=2.27 m, clear=4.50 m, intended=4.50 m
Measured displacement over 36 physics ticks: walk=1.66 m, sprint=2.51 m, diagonal=1.66 m
PASS: movement integration smoke (spawn, walk, sprint, diagonal speed, jump/landing, released controls, ramp, wall, camera sweep, fall recovery).
```

The equal-interval distances include acceleration from rest. They are behavioral checks, not a hardware performance benchmark.

Camera follow command:

```sh
godot --headless --path . --script res://tests/camera_follow_smoke.gd
```

Camera measurements:

```text
Camera corner route: max lag=0.89 m, shortest arm=3.30 m, sphere overlaps=0, blocked views=0
Camera rapid orbit: initial arm=0.57 m, sphere overlaps=0, blocked views=0
Camera follow: inside drift=0.00000 m, lateral follow=0.89 m, settled excess=0.01 px, remaining depth=0.350 m
PASS: camera follow smoke (in-zone hold, damped lateral/vertical follow, depth slack, reset/teleport, corner clearance, rapid orbit).
```

The camera test holds the player's movement script still and applies controlled transform changes while the real camera and physics world continue processing. Lateral follow is measured after a 1.5 m target displacement; the camera moves 0.89 m and retains the rest as framing slack. The corner route uses 85 small movement steps around the actual courtyard's camera walls. These measurements verify the requested hold/follow distinction and the tested collision route, not every possible level/camera combination.

The rapid-orbit case starts with a compressed arm, advances the player by nine 0.08 m steps, and injects a 45-degree mouse turn. Checking only the previous arm distance originally permitted one frame of wall occlusion as the arm extended; checking the requested full boom fixed that reproduction. The regression checks both camera clearance and the final focus-to-camera sightline on each of six subsequent ticks.

## What this verifies

The actual main scene instantiates correctly. The player settles on its collision floor, moves with the configured input actions, runs faster than it walks, and does not gain diagonal speed. Jumping leaves the floor and lands. Releasing controls disables movement, jump, and reset input. The player walks up the authored ramp, is blocked by the north wall, and recovers from falling below the course. The camera's sphere sweep retracts near an obstruction and extends again when the obstruction is removed.

Small lateral/vertical changes within the follow rectangle hold the camera pivot still. Larger changes trigger damped following and settle near the rectangle's edge. Independent depth following converges to its configured allowance. Reset and large teleports recenter the detached pivot. Along the tested corner route, the camera's clearance sphere has no world overlaps and the focus-to-camera ray remains clear.

## What still needs the author's Windows play test

The checks above do not render frames. They do not verify perceived mouse sensitivity, camera composition, clipping of every visible corner, HUD appearance, focus behavior in Godot's embedded game window, or performance on the author's GeForce MX330.

Run the prototype at 1280 x 720. Test the controls, doorway, ramp, camera near walls, Escape/click, window focus, and reset. Use F3 to inspect short movements within the follow rectangle, longer runs beyond it, jumps, camera orbit, and zoom. Check camera extension after leaving an obstruction and overlay alignment after resizing the window. Report camera feel and the FPS sample together with the run mode (editor or exported game). A representative art scene and an exported build are needed before setting minimum hardware requirements.

## Modular humanoid checks

Command:

```sh
godot --headless --path . --script res://tests/humanoid_smoke.gd
```

Final output:

```text
Humanoid motion: walk=3.20 m/s, run=5.50 m/s, maximum leg rotation change=0.502 rad
Humanoid skin checks: vertices=3744, tunic multi-weight vertices=984, maximum rest error=0.000024 m, animated tunic displacement=0.197 m
PASS: humanoid integration smoke (shared rig, bind/weight data, deformation, locomotion, wall idle, airborne, attachments, coverage, equipment lifecycle, actor independence).
```

The suite inspects the actual 18-bone rig, shared Skin and material object identities, valid bind indices and weights, and CPU reconstruction of the rest pose. It exercises movement-driven limb animation, wall contact returning toward idle, airborne blending during a real jump, and the rigid sockets following their bones. The measured tunic displacement demonstrates actual skeletal deformation rather than a rigid attachment.

Equipment checks perform three remove/re-equip cycles for each of the four actions, for 24 input-driven changes. They verify coverage restoration, stable node and physics-body counts, removal of previous visual instances, absence of per-item processing, and input gating while the cursor is released. Invalid item/garment replacements retain the existing outfit. A second actor shares definitions and source resources while retaining independent equipment, body visibility, and animation state.

The complete source geometry contains 1,716 triangles; the default dressed actor shows 1,444 triangles across 9 mesh surfaces after hiding the tunic's covered body regions. These are asset counts, not a GPU benchmark or a guarantee of final-game frame rate. See [the character guide](modular-humanoid.md) for the asset breakdown.

The original movement and camera suites were rerun after character integration and still pass with the recorded movement, camera-follow, corner-clearance, and rapid-orbit results above.

### Offline asset geometry review

CPU-skinned geometry from the actual saved scene was exported for five poses: idle, walk, run, airborne, and idle with equipment removed. Front and three-quarter views were inspected in Blender 4.3.2 using CPU Cycles. This caught a tunic-hem clipping problem during motion. The lower-panel weights were changed to follow their own thigh; refreshed walk/run/airborne front views confirmed that the protruding leg patch was removed. The exported poses contain no degenerate triangles or triangle/normal direction mismatches.

A separate 64-sample-per-clip flat-floor probe found the sword remained above the ground, with about 5.4 cm minimum clearance during running. The interpolated running feet can dip about 2 mm below the reference floor. Terrain-aware foot placement is not implemented.

These offline previews inspect geometry and sampled deformation. They are not Godot screenshots, a visual review of every frame or outfit combination, or an MX330 benchmark. Check garment clearance, foot contact on slopes, animation transitions, equipment placement, and HUD layout in the author's Windows game before treating the character as production-ready.

## First story interaction checks

The next milestone adds a wayfarer, bench note, authored conversation graph, objectives, and a persistent discovery journal to the same main scene. The new narrative is marked Story draft throughout the UI. The original movement, camera, and humanoid suites were rerun after integration and passed with the measurements above unchanged.

Commands:

```sh
godot --headless --path . --script res://tests/story_progress_smoke.gd
godot --headless --path . --script res://tests/story_smoke.gd
```

The persistence suite uses real files in uniquely named temporary `user://` directories. It checks missing-file startup; autosave and reload; idempotent discoveries; both discovery orders; preserved unknown IDs; malformed, future-version, invalid, and oversized data; previous-file backups; explicit reset archives; transient write failures and successful retry; and a failed backup leaving the original file intact. It removes only its test folders and never reads or writes the player's normal journal.

The integrated suite instantiates the actual main scene with an isolated save path. Physical E/J/Escape and numbered-choice input exercises the wayfarer and note, cancellation before learning the account, conditional and repeat branches, either discovery order, objective changes, journal contents, scene destruction/recreation with retained discoveries, and reset confirmation/cancellation. A target moved out of reach and a new wall placed across a cached prompt are rejected immediately when interaction is requested.

Modal checks cover movement, jump, reset, all four equipment actions, mouse orbit, zoom, continued gravity, restoration of prior capture, and focus loss. A closing numbered dialogue choice originally could toggle the sword because Godot's `is_action_just_pressed()` edge survived `action_release()` in that physics interval. Deferring capture until the player has skipped the next physics step fixes the reproduction. Permanent regressions check physical **2** closing the greeting without removing the sword and **Space** activating the focused journal Close button without causing a gameplay jump.

A separate headless UI geometry probe checked modal bounds at **1280 × 720** and **960 × 540**, initial button focus, choice indices, stale-button rejection, long journal scrolling, reset/cancel and retry signals, and prompt restoration. It caught and fixed a transient text-wrapping layout expansion. These checks inspect runtime layout dimensions and event behavior, not rendered pixels.

The combined editor import and main-scene startup complete without errors. Source script UID files are included. The author should now check dialogue readability, prompt placement/reach, mouse handoff around the confirmation popup, and save persistence after a full Windows restart of the game. This milestone adds no target-hardware performance claim; the author's prior “good” feedback is qualitative and contains no FPS or frame-time measurement.

### Author's opening correction

After the author confirmed a sighting of Samdzivari in Mtskheta, the account, repeat greeting, note-first branch, journal entry, and final objective were corrected. The story integration suite passed again on Godot 4.7.2, including assertions that all three witness branches name Samdzivari and Mtskheta. The discovery IDs and graph structure are unchanged, so existing journals use the corrected text. The monastic preparation, Dali vision, and merchant carrying Lelatuti's words are recorded in [the opening story record](../story/opening-canon.md); those opening scenes are not yet implemented.

The author's Tripo shield canvas was inspected, but its 3D viewer could not create a WebGL context in the browser. No downloaded model was available for import or equipment validation. [The shield handoff record](tripo-shields.md) records the source and the outstanding GLB files; no new shield-performance result is claimed.

## Six textured assets and English/Georgian interface

At the author's subsequent request, six new assets were created directly from the supplied photographic/style references: two shields, two garments, and two swords. They are original game adaptations rather than imported Tripo models. All six color textures are exactly **1000 × 1000**, with mipmaps and VRAM compression configured. Each item has one mesh surface and one material. The six WebP source textures total **995,478 bytes** on disk; that is not a GPU memory measurement.

| Asset | Final triangles |
|---|---:|
| Riveted shield | 484 |
| Dark shield | 356 |
| Men's tunic | 596 |
| Women's dress | 636 |
| Curved sword | 476 |
| Straight sword | 446 |

The default actor with the hat, curved sword, riveted shield, and men's tunic has **2,360 visible triangles across 9 mesh surfaces**, after coverage hiding. Switching to the women's dress gives **2,176 triangles across 7 surfaces**. These replace the earlier prototype-outfit counts for the current player loadout.

### Equipment and pose checks

The final equipment test validates vertex/index/normal/UV arrays, texture resolution and decoded mipmaps, shared immutable resources, per-actor state, no extra equipment physics or processing, and real 5/6 input. Both garments reconstruct their rest geometry with the existing shared 18-bone Skin and deform during sampled animation. Maximum sampled displacements are 0.358 m and 0.635 m, respectively.

The humanoid suite passes with 4,512 inspected skin vertices, 1,602 multi-weight tunic vertices, maximum rest error 0.000024 m, and 0.229 m animated tunic displacement. The existing movement, camera, story integration, and persistence suites also pass. Story input checks now include the equipment variant keys and F7 while a modal is open.

The new sword suite validates both real meshes, anatomy IDs, sharing, right-hand socket transforms, 7 cycling, 2 removal/restoration, and independent actor state. Tiny tip-cap facets were replaced with true blade points instead of weakening the geometry check. Sampled minimum vertex heights above the flat test floor are:

| Pose | Curved sword | Straight sword |
|---|---:|---:|
| Idle | 0.1975 m | 0.1936 m |
| Walk | 0.1752 m | 0.1689 m |
| Run | 0.1089 m | 0.1034 m |
| Airborne pose | 0.2164 m | 0.2069 m |

These samples verify placement on the current rig; they do not guarantee terrain clearance or implement attack/block collision.

CPU-skinned garment meshes were rendered in Blender from the actual Godot animation, UVs, and materials. Walking, running, and airborne samples revealed open shoulder rings and a small men's trouser protrusion. Skinned shoulder caps and revised upper-skirt weights corrected those issues. Refreshed running/airborne views confirmed the sampled fixes. The weapon/gallery previews likewise render the saved meshes, including multiplication of vertex tints with albedo textures.

### Language checks

The localization suite passes **126 catalog entries**, format-placeholder checks, and **33 Georgian letters** through the configured UI font chain. The built-in font lacked Georgian glyphs, so Noto Sans Georgian is bundled with its OFL notice.

Physical F8 switches language; physical F7 and 7 update the part panel and current sword. The straight double-edged sword omits an unsharpened-spine label. Open dialogue and journal text translate in place without replacing choice controls, moving the dialogue position, granting discoveries again, or modifying the saved journal bytes. Story modals block equipment changes while retaining F8. The tests use isolated language settings and journal paths, preserve unrelated configuration entries, and verify preference reload and rejection of unsupported locale codes.

Two early wording mismatches came from compiled translations predating the last CSV edit. Refreshing the source modification time and reimporting rebuilt the catalog; the complete lookup checks then passed. Source CSVs and import settings are committed, while generated translation caches remain ignored. A fresh index-only checkout was imported and passed the complete localization suite. Its initial scan logged missing generated `.translation` resources before the CSV import created them; the subsequent game/test startup loaded them successfully. This initial import is required before running headless tests from a new checkout.

### Local acceptance still needed

The saved artifacts and CPU checks are not Godot GPU screenshots or a benchmark of the author's MX330. Check material appearance, the long dress during wide strides/jumps, shield grip, sword clearance on slopes, Georgian wording, and the F7/F8 interface in the Windows game. The shared body and movement clips remain development art; the equipment does not add combat mechanics.

## Warrior mail outfit and larger shields

The next author-requested asset pass adds a mail coat and separate open-face coif, based on the two supplied warrior reference photographs. The riveted shield grows from 0.29 m to **0.50 m** in diameter; the dark shield grows from 0.21 m to **0.42 m**. These are gameplay dimensions chosen for readability. Both shields retain their existing 0.114 m grip, attachment offset, textures, and triangle counts.

The new default preview outfit is the mail coat, coif, curved sword, and riveted shield. It is an equipment inspection choice, not a change to the story's opening canon. **6** cycles all three garments; **8** switches the coif and traveller's hat; **1** removes/restores the selected headgear. Head and garment choices remain independent. Both new display names appear in English and Georgian.

### Saved assets and budgets

| Measure | Verified value |
|---|---:|
| Mail coat | 626 triangles, 1 mesh surface |
| Coif and low cap | 256 triangles, 1 mesh surface |
| Shared mail atlas | 1000 × 1000 RGB WebP, 358,242 source bytes |
| New default dressed actor after coverage hiding | 2,478 triangles across 9 visible surfaces |
| All eight textured items | 7 source textures, 1,353,720 bytes total |

The two new items share one external opaque material and texture. The coat uses the existing 18-bone Skin; the coif follows the head socket. Mail links are texture detail. No additional skeleton, cloth solver, collision body, or per-item process callback was introduced. Source bytes and surface counts are not GPU memory or frame-time measurements.

### Checks completed on Godot 4.7.2

The final complete editor import exits 0 without warning/error lines. The initial art import ran before the generated scenes existed and reported those temporary missing references; the generator subsequently produced both saved scenes, and the complete import and actual main-scene suites below load them successfully.

All four relevant integration suites passed with exit 0 and no warning/error lines:

```sh
godot --headless --path . --script res://tests/khevsur_equipment_smoke.gd
godot --headless --path . --script res://tests/humanoid_smoke.gd
godot --headless --path . --script res://tests/story_smoke.gd
godot --headless --path . --script res://tests/localization_smoke.gd
```

The equipment suite measures both actual enlarged shield faces and their unchanged hand grips. It checks the shared mail atlas, opaque mipmapped textures, one surface per item, valid geometry, all named skin binds, normalized weights, and actor independence. Front-facing triangle-intersection probes to both eyes and the nose confirm that the coif leaves the face open. The coat keeps the head, hands, trousers, and boots visible while covering torso and arms.

Physical 6/8 inputs exercise all three garments and both headpieces, including wrapping, held keys, remove/restore memory, released controls, and control recapture. The story suite also blocks 8 while the journal is open. The humanoid suite verifies existing movement and animation with the new default outfit: walking 3.20 m/s, running 5.50 m/s, and maximum inverse-bind reconstruction error 0.000024 m. The coat's maximum sampled walk/run/airborne vertex displacement is 0.376 m.

The localization suite checks **130 catalog entries** and **33 Georgian letters**, plus the new coat/coif names in the real HUD after F8. Language and story tests keep their writes in isolated test folders.

A separate headless layout probe examined 24 combinations at 1280 × 720: both languages, three garments, two headpieces, and captured/released control. The three-line equipment hint and two-line item summary fit their containers. The controls panel occupies y551–696; the interaction prompt ends at y546, leaving a 5-pixel gap. No clipped lines or overlap were found in those cases. This is a layout measurement, not a rendered GPU screenshot.

### Actual geometry review

The preview exporter now includes the mail coat and complete equipped warrior with both shields. Actual Godot pose data was CPU-skinned and rendered in Blender 4.3.2. Front, shield-side, and back views of idle, walking, running, and airborne samples with the larger riveted shield were checked. The hood/collar overlap, exposed face, closed shoulders, split hem, and shield position showed no obvious new clipping in those samples. The gallery compares both shield sizes on the same outfit at equal scale.

The committed [warrior preview](../previews/khevsur_warrior.webp) and refreshed [equipment sheet](../previews/khevsur_equipment.webp) render the saved meshes and textures. The source generator and native scenes are committed together; ordinary play requires no Blender or rebuild step.

The body and animation remain prototypes. Coif motion is rigid to the head; the coat uses skeletal deformation rather than cloth dynamics. Check final lighting, moving material detail, slope clearance, and appearance in Godot on the author's Windows machine. No MX330 frame rate or finished-game minimum specification was measured in this pass.

## Svetitskhoveli exterior integration

The supplied CC BY 4.0 photographic cathedral is adapted into three saved static meshes, one shared opaque 2048-pixel atlas, and five simple collision shapes on one static body. The original movement course now has a six-meter north gate leading into a separate exterior courtyard. The camera far plane is 220 m; the existing light and 55 m directional shadow distance remain in place.

The exact triangle counts, compressed mesh sizes, texture source bytes, and shared visibility bounds are recorded in [runtime_metrics.json](../../assets/environments/svetitskhoveli/runtime_metrics.json). The original source, retained geometry, sampled simplification errors, and crop are recorded in [optimization_report.json](../../assets/environments/svetitskhoveli/optimization_report.json). These disk sizes and geometry budgets are not measurements of GPU memory or frame time.

### Headless integration checks

The complete editor import passes with exit 0 and no warning/error lines. Six relevant Godot 4.7.2 suites pass:

```sh
godot --headless --path . --script res://tests/svetitskhoveli_smoke.gd
godot --headless --path . --script res://tests/movement_smoke.gd
godot --headless --path . --script res://tests/camera_follow_smoke.gd
godot --headless --path . --script res://tests/humanoid_smoke.gd
godot --headless --path . --script res://tests/story_smoke.gd
godot --headless --path . --script res://tests/localization_smoke.gd
```

The new cathedral suite loads the real main scene. It checks decreasing LOD costs, valid geometry/UVs/normals, shared material and mipmapped VRAM-compressed texture, aligned bounds and visibility thresholds, and simple fitted collision without a scan triangle shape. The actual player crosses the new gate, stops against the facade, and walks along the side corridor. Camera orbit and sightline checks at those locations remain clear. R returns to the original spawn.

Physical F9/F8/J/Escape inputs verify that credits open in exploration, refresh between English and Georgian, hide during story panels, and restore without disrupting cursor capture. Creator identity, full source/license URLs, and the modification notice remain visible. The Georgian credits panel fits a 650 × 297 rectangle at (24, 150) within the 1280 × 720 viewport. The localization suite now checks 140 catalog entries and 33 Georgian letters. Test saves and language preferences use isolated paths, and landmark exploration creates no story discoveries.

The existing movement/camera routes still pass, including the retained western part of the north wall, ramp, old doorway, and corners. The camera suite records zero sphere overlaps and blocked views on its corner and rapid-orbit routes. The humanoid suite still measures walking at 3.20 m/s and running at 5.50 m/s with the existing outfit.

### Resource and visual review

Dependency inspection confirms that all three native meshes refer to the committed shared material, which refers to the committed atlas. The game needs no source ZIP, intermediate GLB, scratch path, Blender installation, or runtime builder. All LODs remain loaded; distance selection saves rendering work rather than streaming mesh memory.

The source and optimized meshes were compared in CPU-rendered front/back views. A second inspection exports the actual saved Godot meshes and courtyard through `tools/export_svetitskhoveli_preview.gd` and renders them with `tools/render_svetitskhoveli_preview.py`. That review identified overlapping path faces and detached low scan debris. A tight intermediate cleanup also cut one projecting wall base; the final source recipe uses a conservative guard to preserve it. Ground-level embedded renders confirm that the broad missing strips are restored. The collision proxy now follows the entire long projection, with four measured source sections checked within 25 cm in the integration suite.

The preserved photographic detail contains fixed lighting, blurred close surfaces, and rough scaffolding at one end. There is no modeled interior or dated medieval reconstruction. The surrounding courtyard remains a blockout. Native LOD drawing, transition visibility, moving shadows, and Windows/MX330 performance still require a graphical play test; headless checks and offline CPU images do not establish those results.
