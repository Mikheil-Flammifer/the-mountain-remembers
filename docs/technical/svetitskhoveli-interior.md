# Svetitskhoveli — walkable cathedral interior

## Player experience

Follow the worn path from the compound gate to the arched porch on the cathedral’s west façade. A localized marker identifies the main timber door at the back of the porch (exterior local X≈29.0, Z≈0.57). Face the door until the bilingual interaction prompt appears. Press the current Interact key (E by default). A short black fade hides a transition to a separate interior. Face the same inside door and interact again to return outdoors. The same Xizane, camera rig, equipment, journal and settings stay alive; entering does not award discoveries or invent a story event. R and fall recovery return to the original scene spawn and restore outdoor lighting. The F6 full preview supports the same interaction with a fallback prompt.

The doorway uses the existing range, grounded-state, screen and line-of-sight selection. No exterior collision hole is cut into the scan. The main StorySession still handles dialogue and journal; a scene-local portal controller handles non-dialogue targets. It owns the existing modal control gate during the fade, releases held controls, and cannot stack over settings or story panels. The inside door has matching arched timber leaves on the western wall. Indoor arrival faces down the nave toward the sanctuary. Outdoor return lands under the porch vault and faces out through the arch.

## Original interior art

The game room depicts a late-17th-century phase, after Queen Mariam Dadiani's restoration and the painting of the Life-Giving Pillar in the 1678–1688 period. The elongated three-nave plan, crossing piers and deep eastern apse guide the layout. [Erik Thunø, Medieval Black Sea Project](https://medievalblackseaproject.princeton.edu/svetitskhoveli-cathedral-erik-thuno/) · [Antony Eastmond, *Art on the Edge*](https://pure.courtauld.ac.uk/files/43511352/eastmond_2023_ArtB105_2_Jvari_draft.pdf#page=34)

Original AI-assisted frescoes follow the documented groupings. The two walls of the south chapel carry the Psalms composition with Christ and the zodiac and the accompanying Second Coming scene. Mariam and Otia are on the east face of the southwest pier, Alexander I and the Catholicos are on the north face, and the Virgin blessing a young ruler is on the northwest pier. [Mtskheta heritage documentation, p. 93](https://colorsandstones.eu/wp-content/uploads/2024/01/mcxetis-informacia.pdf#page=61) · [Mariam Didebulidze, *Murals of Svetitskhoveli Cathedral*](https://www.atinati.com/news/64a7236089f23d0038776c70)

The western north wall carries the arch group and other separate paintings of the Annunciation, Council of the Apostles, Hospitality of Abraham, Trinity, Christ among the Teachers, Healing of the Paralytic, and Constantine and Helena. The game adapts their spacing to its bays. The Trinity also appears on the Life-Giving Pillar as a distinct painting, in keeping with the documented program. Exposed limestone surrounds the individual registers and runs through the empty bays, vaults and pendentives. The lowered dome carries a weathered half-length Pantocrator surrounded by the symbols of the Evangelists. [Mariam Didebulidze, *Murals of Svetitskhoveli Cathedral*](https://www.atinati.com/news/64a7236089f23d0038776c70)

The Pillar shrine's two levels carry narrative paintings below and a deep-blue Pantocrator with gold-winged cherubs overhead. Three distinct upright paintings around the canopy use individual figures from the original triptych. The south arm houses a modeled Jerusalem chapel, with its recessed arched opening and an icon stand close by. Two-tier galleries shade the western aisles. The gallery dimensions and joinery are conjectural. Their upper floors are scenery and the ground-floor aisles remain walkable. [UNESCO nomination dossier](https://whc.unesco.org/document/154073#page=2) · [*The Caucasus: Georgia on the Crossroads*, p. 117](https://dspace.nplg.gov.ge/bitstream/1234/152995/3/The_Caucasus_Georgia_On_The_Crossroads_2011.pdf#page=117)

## Sanctuary, throne and memorials

![In-game views of the conch, Pillar, seats, St Elias chapel, dome and throne](../previews/svetitskhoveli_sanctuary.webp)

In the interior scene, east is −Z and south is +X. Walk down the central aisle for the view through the low templon. It is a conjectural early screen. The modern iconostasis is omitted. The closed royal doors still mark the boundary of the sanctuary.

- The seating follows the [architectural account at Atinati](https://www.atinati.com/news/5f66f74f0264ac003879f510). The game distributes seventeen arched seats as thirteen around the curve of the apse and two along each straight return. The middle seat is taller. The altar has a Gospel, standing cross and lamps.
- St Nicholas occupies the north chapel and St Elias the south. Both have painted apses, a small altar and lamps. A stone well stands in St Elias. The routes on both sides of the well stay open.
- The painted conch interprets the earlier white-haired Christ described in [Mariam Didebulidze’s account](https://www.atinati.com/news/64a7236089f23d0038776c70?lang=en). The figure holds an open Gospel between fiery wheels. The lower register retains the Apostles, Virgin and Forerunner. Two pairs of angels face inward on the bema vault and two archangels flank the bema. Christ and the Samaritan Woman appear south of the west window.
- The west face of the Life-Giving Pillar shows the Crucifixion, Resurrection, lifting of the wooden pillar and Mirian on the hunt. The southern panels show royal prayer and fire. The northern panel depicts the Trinity and the east combines Nino, the church and a donor. This selection leaves the disputed total number of scenes open. The stone throne beside the Pillar has a painted canopy and a separate dome-like cover.
- The southwest pier retains the single portrait of Mariam with Otia. Accounts differ on its placement. The paired memorials near the southeast pier recall them. The third slab recalls Tamar. Their positions, carved crosses and dimensions are artistic choices. No speculative Georgian or Arabic epitaphs have been added. The lost royal portrait series is left unresolved.

### Chapel frescoes

![In-game chapel views with St Elias in the left column and St Nicholas in the right column](../previews/svetitskhoveli_chapel_frescoes.webp)

Facing the altar from the nave, St Elias is on the right. The Second Coming fills its inner left wall and the zodiac occupies the outer right wall, with bands of stars and vines to preserve the circular design. In St Nicholas on the left, the rescue of sailors fills the outer left wall and the rescue of three innocent men fills the inner right wall. These two scenes and their placement are artistic choices for the game.

Both patrons follow all sixteen sections of their curved walls from the stone base to the spring of the arch. The half-domes use the star pattern from the existing ornament strip. The side paintings stop at the openings, stone ledges and windows.

The murals are original game paintings. The pattern of damage, the dome rise of 4.8 m, and the spacing of the painted registers are artistic approximations. The game does not assign an unknown artist or identify the unsigned young prince.

Three brass trays hold beeswax tapers in sand. Two bronze chandeliers, a small oil lamp, and icon stands complement the localized candle and vigil lighting. The dim nave is crossed by two slanting shafts from recessed dome windows, with warm light patches on the floor beneath them.

![Earlier Godot study before the sanctuary and throne update](../previews/svetitskhoveli_interior.webp)

Architectural reference is Erik Thunø's [Svetitskhoveli Cathedral entry in the Medieval Black Sea Project](https://medievalblackseaproject.princeton.edu/svetitskhoveli-cathedral-erik-thuno/). The reused exterior scan remains attributed to bumbeishvili under CC BY 4.0.

## Runtime design

The main game saves the west porch checkpoint once entry completes. Restarting resumes outside at the same grounded marker used by the exit. Re-entering the cathedral with that checkpoint already saved skips the write.

The portal uses `SceneLoader.request_scene()` on approach and at the doorway. The loader shares pending requests for the same path. The portal holds the result while Xizane is near the door, inside, or in transition. After Xizane leaves the area, one recently released scene stays available for up to 12 seconds. The cache then drops its reference, so Godot can reclaim resources that have no other users. If a load fails, the fade clears and controls return outdoors. The next interaction can retry.

The room uses thirteen merged architectural meshes and 78 simple box collision proxies. The generated geometry totals 37,805 triangles including the light shafts. Both chapel lamps use local pools of warm color in the existing stone shader. Eight localized omni lights and two spots serve the window and candle pools. The two compact beam meshes share a depth-tested transparency shader for the Compatibility renderer. The floor and lower masonry retain a reduced baked bounce, and Full quality adds one static room reflection capture. The candles use one shared flame shader. The room starts loading in the background within 18 m of the western doorway and is instanced beyond the exterior camera’s far range on entry. Exiting frees the instance. The camera gets a local Environment override and the outdoor sun is temporarily hidden during the visit.

Rebuild the generated geometry, scene and report with `node tools/build_svetitskhoveli_interior.mjs`. Run `python tools/refine_svetitskhoveli_surfaces.py` with Pillow and NumPy to recreate the three tiled surface textures. The original `apse_fresco.webp` is retained for reference. The Mural material uses `sanctuary_cycle.webp` (2258 × 1254). Its left square holds the original 4 × 4 cycle. Its 1004-pixel right column holds the St Nicholas paintings, sailors above and the three men below. The shrine, chapel, vault, dome and west wall share this atlas. The AI-assisted artwork is the source texture. The offline builder uses named UV assignments in `tools/svetitskhoveli_sanctuary.mjs` and checks that each subject appears once. That module also builds the seating, chapels, altar decoration, throne and memorial slabs. Existing paintings and galleries use `tools/svetitskhoveli_period_art.mjs`. The Apostles and templon share `sanctuary_icons.webp`. Rebuilding the geometry preserves the textures and updates `interior_report.json`.

The updated room was checked in Godot 4.8 Compatibility on software rendering. Windows/MX330 FPS remains unmeasured. See [renderer and lighting settings](lighting.md). Run these checks after import.

```powershell
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tests/scene_loader_smoke.gd
godot_console --headless --path . --script res://tests/svetitskhoveli_interior_smoke.gd
godot_console --headless --path . --script res://tests/story_smoke.gd
```

Then F5: explore the courtyard, use the western porch door, walk the nave and side aisles, orbit and zoom near a pier, return outside, re-enter, test R indoors, and check F1/J, F8 and the remapped Interact key. Confirm no change to journal or loadout and record local FPS.
