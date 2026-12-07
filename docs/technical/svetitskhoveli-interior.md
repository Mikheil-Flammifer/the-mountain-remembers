# Svetitskhoveli — walkable cathedral interior

## Player experience

The original fortified compound and scan stay intact. Approach the western facade on the opposite side of the church from the compound's main eastern approach (exterior local X=-26.9, Z=0). A small localized marker identifies the gameplay entrance. Face the door until the bilingual interaction prompt appears. Press the current Interact key (E by default). A short black fade hides a transition to a separate interior. Face the same inside door and interact again to return outdoors. The same Xizane, camera rig, equipment, journal and settings stay alive; entering does not award discoveries or invent a story event. R and fall recovery return to the original scene spawn and restore outdoor lighting. The F6 full preview supports the same interaction with a fallback prompt.

The doorway uses the existing range, grounded-state, screen and line-of-sight selection. No exterior collision hole is cut into the scan. The main StorySession still handles dialogue and journal; a scene-local portal controller handles non-dialogue targets. It owns the existing modal control gate during the fade, releases held controls, and cannot stack over settings or story panels. Indoor arrival is more than 2.7 m from the exit to avoid immediate re-entry. The west entrance is a gameplay placement near the scan's western facade, not a measured doorway point.

## Original interior art

Svetitskhoveli has an elongated three-nave plan, a dome on four piers and a deep eastern apse. The medieval western nave was altered during restoration, and the 1656 earthquake damaged the dome, which was later restored. Because the story's exact year is not fixed, the new scene is a Living Fresco / Golden Kartli artistic interpretation: six piers (four crossing supports and two western supports), high transverse arches, long barrel-vaulted nave, lower side aisles, a windowed drum, domical cap, curved apse, sanctuary screen, anonymous burial slabs and candle furniture. The paint texture is original simplified icon-inspired and ornamental artwork, not reproductions of dated historic frescoes; it does not assert a specific iconostasis or tomb arrangement in the intended year. The sanctuary rail is a physical low barrier; the public nave and aisles are walkable. No modern fixtures are modeled. The real exterior scan is not used as interior evidence.

Architectural reference: Erik Thunø, [Svetitskhoveli Cathedral, Medieval Black Sea Project (Princeton University)](https://medievalblackseaproject.princeton.edu/svetitskhoveli-cathedral-erik-thuno/). Source exterior attribution remains bumbeishvili, CC BY 4.0. The interior geometry and painted SVG are original project art; warm masonry uses the previously authored full-complex stone texture.

## Runtime design

`res://assets/environments/svetitskhoveli_interior/interior.tscn` contains eight merged static material meshes, 16,640 triangles, 37 simple box collision proxies, seven non-shadow-casting static-position OmniLight3D fixtures, and no per-object scripts. Window panes and candles are emissive meshes; no particle systems, transparent beams, dynamic shadow maps or runtime mesh generation are used. The interior is loaded on entry, instanced beyond the exterior camera's far range, and freed on exit. The camera gets a local Environment override; the outdoor sun is temporarily hidden, not deleted. The exterior remains loaded, so this is not full streaming or proof of a performance target. The generated OBJ files and SVG ship with the game. Rebuild the OBJ geometry, scene and collision report together using `node tools/build_svetitskhoveli_interior.mjs`.

Static checks validate the generated mesh geometry, finite coordinates, UV and triangle indices, triangle budgets and scene dependencies. Local Godot import, rendering, actual camera clearance, collision and FPS remain required. Run:

```powershell
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tests/svetitskhoveli_interior_smoke.gd
godot_console --headless --path . --script res://tests/story_smoke.gd
```

Then F5: explore the courtyard, use the west door, walk the nave and side aisles, orbit and zoom near a pier, return outside, re-enter, test R indoors, and check F1/J, F8 and the remapped Interact key. Confirm no change to journal or loadout and record local FPS.
