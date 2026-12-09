# Svetitskhoveli — walkable cathedral interior

## Player experience

Follow the worn path from the compound gate to the arched porch on the cathedral’s west façade. A localized marker identifies the main timber door at the back of the porch (exterior local X≈29.0, Z≈0.57). Face the door until the bilingual interaction prompt appears. Press the current Interact key (E by default). A short black fade hides a transition to a separate interior. Face the same inside door and interact again to return outdoors. The same Xizane, camera rig, equipment, journal and settings stay alive; entering does not award discoveries or invent a story event. R and fall recovery return to the original scene spawn and restore outdoor lighting. The F6 full preview supports the same interaction with a fallback prompt.

The doorway uses the existing range, grounded-state, screen and line-of-sight selection. No exterior collision hole is cut into the scan. The main StorySession still handles dialogue and journal; a scene-local portal controller handles non-dialogue targets. It owns the existing modal control gate during the fade, releases held controls, and cannot stack over settings or story panels. The inside door has matching arched timber leaves on the western wall. Indoor arrival faces down the nave toward the sanctuary. Outdoor return lands under the porch vault and faces out through the arch.

## Original interior art

Svetitskhoveli's elongated three-nave plan, four crossing piers and deep eastern apse inform the room. The existing central Christ fresco sits over the apse window. Mary holds the Christ Child and turns toward the adjacent Apostle on the left. St. John the Baptist stands on the right. Six Apostles continue outward on each side. Michael and Gabriel flank the Christ fresco higher up, with a cherub and a seraph on fiery wheels above them. The new paintings follow the descriptions of the sanctuary, with original artwork made for the game. The nave and aisle walls expose dressed limestone and patches of limewash. Muted red and ochre bands trace the aisle spring course. The painted Life-Giving Pillar shrine stands on the south side of the nave. Its four images occupy the final two cells in the existing sanctuary atlas. See the [late-17th-century sources and interpretation](svetitskhoveli-full-complex.md#source-and-history).

The sanctuary is visible through a low stone templon with carved slabs, slender columns and a painted epistyle. The beam carries the Deesis at its center and six Apostles on either side. The two low royal doors carry Gabriel and Mary in the Annunciation above two church hierarchs. The templon and placement of the individual figures are artistic interpretations for the game's 16th–17th-century setting. [Atinati, *Svetitskhoveli Cathedral*](https://www.atinati.com/news/64a7236089f23d0038776c70) · [Enjoy Georgia, *Svetitskhoveli Cathedral*](https://www.enjoy-georgia.com/en/georgia/mtskheta-mtianeti/svetitskhoveli-cathedral.html)

Three brass votive stands sit beside the nave and in a side aisle. Thin beeswax tapers of different heights stand directly in textured sand, including a few spent stubs. A small suspended oil lamp replaces the large chandelier. Daylight at the clerestory, drum and apse gives the room depth, and the trays cast small pools of warm light. There are no modeled electric fixtures, ropes, tourist barriers or signs in the room. The exact historical interior varied with restorations and the 1656 earthquake.

![Godot Compatibility renderer preview of the apse and carved stone templon](../previews/svetitskhoveli_interior.webp)

Architectural reference is Erik Thunø's [Svetitskhoveli Cathedral entry in the Medieval Black Sea Project](https://medievalblackseaproject.princeton.edu/svetitskhoveli-cathedral-erik-thuno/). The reused exterior scan remains attributed to bumbeishvili under CC BY 4.0.

## Runtime design

The room uses eleven merged mesh instances, 24,171 authored triangles, 38 simple box collision proxies and eight non-shadow-casting lights with fixed positions, including a focused clerestory spot. A projected lightmap adds baked bounce on the flagstones and lower masonry, and Full quality enables one static room reflection capture for rough reflective surfaces. One shared shader varies the solid flame meshes. There are no particles, per-candle light nodes or runtime mesh builds. The room starts loading in the background within 18 m of the western doorway and is instanced beyond the exterior camera’s far range on entry. Exiting frees the instance and retains the loaded scene for revisits. The camera gets a local Environment override and the outdoor sun is temporarily hidden during the visit.

Rebuild the generated geometry, scene and report with `node tools/build_svetitskhoveli_interior.mjs`. Run `python tools/refine_svetitskhoveli_surfaces.py` with Pillow and NumPy to recreate the three tiled surface textures. The Christ fresco ships as `apse_fresco.webp`. The new wall and templon paintings share `sanctuary_icons.webp`, assembled offline with `tools/build_svetitskhoveli_icon_atlas.py`.

Godot 4.7.2 Compatibility was used to review rendered views of the nave, apse, templon and royal doors. The interior, full-complex and story smoke tests passed. The wider exterior check passes the course-to-gate walk and still reports the pre-existing Georgian credits-layout failure. Windows/MX330 FPS remains unmeasured. See [renderer and lighting settings](lighting.md). Run:

```powershell
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tests/svetitskhoveli_interior_smoke.gd
godot_console --headless --path . --script res://tests/story_smoke.gd
```

Then F5: explore the courtyard, use the western porch door, walk the nave and side aisles, orbit and zoom near a pier, return outside, re-enter, test R indoors, and check F1/J, F8 and the remapped Interact key. Confirm no change to journal or loadout and record local FPS.
