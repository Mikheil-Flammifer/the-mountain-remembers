# Svetitskhoveli — walkable cathedral interior

## Player experience

Follow the worn path from the compound gate to the arched porch on the cathedral’s west façade. A localized marker identifies the main timber door at the back of the porch (exterior local X≈29.0, Z≈0.57). Face the door until the bilingual interaction prompt appears. Press the current Interact key (E by default). A short black fade hides a transition to a separate interior. Face the same inside door and interact again to return outdoors. The same Xizane, camera rig, equipment, journal and settings stay alive; entering does not award discoveries or invent a story event. R and fall recovery return to the original scene spawn and restore outdoor lighting. The F6 full preview supports the same interaction with a fallback prompt.

The doorway uses the existing range, grounded-state, screen and line-of-sight selection. No exterior collision hole is cut into the scan. The main StorySession still handles dialogue and journal; a scene-local portal controller handles non-dialogue targets. It owns the existing modal control gate during the fade, releases held controls, and cannot stack over settings or story panels. The inside door has matching arched timber leaves on the western wall. Indoor arrival faces down the nave toward the sanctuary. Outdoor return lands under the porch vault and faces out through the arch.

## Original interior art

The game room depicts a late-17th-century phase, after Queen Mariam Dadiani's restoration and the painting of the Life-Giving Pillar in the 1678–1688 period. The elongated three-nave plan, crossing piers and deep eastern apse guide the layout. [Erik Thunø, Medieval Black Sea Project](https://medievalblackseaproject.princeton.edu/svetitskhoveli-cathedral-erik-thuno/) · [Antony Eastmond, *Art on the Edge*](https://pure.courtauld.ac.uk/files/43511352/eastmond_2023_ArtB105_2_Jvari_draft.pdf#page=34)

Original AI-assisted frescoes follow the documented groupings. The south transept wall carries one panoramic composition for Psalms 148–150. Christ and the zodiac share the painted field with angels, animals, ships, musicians and dancers. Mariam and Otia are on the east face of the southwest pier, Alexander I and the Catholicos are on the north face, and the Virgin blessing a young ruler is on the northwest pier. [Mtskheta heritage documentation, p. 93](https://colorsandstones.eu/wp-content/uploads/2024/01/mcxetis-informacia.pdf#page=61) · [Mariam Didebulidze, *Murals of Svetitskhoveli Cathedral*](https://www.atinati.com/news/64a7236089f23d0038776c70)

The Trinity appears above the north arch and as a distinct painting on the Life-Giving Pillar. Exposed limestone surrounds the individual registers and runs through the empty bays, vaults and pendentives. The lowered dome carries a weathered half-length Pantocrator surrounded by the symbols of the Evangelists. [Mariam Didebulidze, *Murals of Svetitskhoveli Cathedral*](https://www.atinati.com/news/64a7236089f23d0038776c70)

The Pillar shrine's two levels carry narrative paintings below and a deep-blue Pantocrator with gold-winged cherubs overhead. Prophets line the openings and saints face out toward the nave and aisles. The symbolic Holy Sepulchre chapel stands against the south wall with a dark arched entrance, paired lights, a windowed stone drum and a conical roof. A hollow stone baptismal font sits to the right as the player enters from the west. [Kandeli, Svetitskhoveli](https://kandeli.ge/tadzrebi/en/svetitskhoveli.html) The font profile and chapel dimensions are approximations. Two-tier galleries shade the western aisles. The gallery dimensions and joinery are conjectural. Their upper floors are scenery and the ground-floor aisles remain walkable. [UNESCO nomination dossier](https://whc.unesco.org/document/154073#page=2) · [*The Caucasus: Georgia on the Crossroads*, p. 117](https://dspace.nplg.gov.ge/bitstream/1234/152995/3/The_Caucasus_Georgia_On_The_Crossroads_2011.pdf#page=117)

## Crossing dome

![Looking up from the crossing in Godot and a closer view from above the chandelier](../previews/svetitskhoveli_dome.webp)

Stand between the four central piers, face the altar and move the mouse up to see the dome. Inside the cathedral the camera can tilt all the way overhead. After 10 degrees of upward orbit the spring arm stops descending and the lens continues to tilt. This keeps the boom clear of the floor at normal walking height. The outdoor orbit limit returns on exit or reset.

The half-length Pantocrator, four winged Evangelist symbols and cherubs on fiery wheels follow [Mariam Didebulidze’s account and photographs](https://www.atinati.com/news/64a7236089f23d0038776c70). The [Georgian Fresco Archive’s first dome view](https://www.frescoarchive.ge/en/landmarks/dcf44d45-8125-42eb-8471-9996c4572c06) shows extensive losses at the crown and better surviving red wings below. The game keeps more of the face and book visible for the earlier setting. The precise order of the symbols, colours and degree of wear are interpretive. The ochre band has no reconstructed inscription.

The second tile in the top row of the Mural atlas contains the complete circle. The ten dome bands share the texture between a plan projection and equal angular steps, leaving room for the wheels along the steep rim. Stone above each of the twelve window arches joins its ten curved segments to four facets at the base of the dome.

## Sanctuary, throne and memorials

![Godot view of the central window, curved sanctuary and both bema walls](../previews/svetitskhoveli_bema.webp)

The sanctuary retains the white-haired **Ancient of Days** interpretation of Christ. [Mariam Didebulidze](https://www.atinati.com/news/64a7236089f23d0038776c70) reports this identification from earlier descriptions and dates the extensive repainting to the late 19th century. The [Georgian Fresco Archive](https://www.frescoarchive.ge/en/landmarks/dcf44d45-8125-42eb-8471-9996c4572c06) documents the surviving arrangement. The face, colours, exposed plaster and losses in the [game painting](../../assets/environments/svetitskhoveli_interior/sanctuary_christ.webp) are interpretive. The painting uses a subdued blue field, pale robes, a warm cross halo and red wings. The worn edges leave the central face and the open Gospel readable from the nave.

![John with his scroll on the left and the Virgin holding the Child on the right](../previews/svetitskhoveli_registers.webp)

Facing east, John the Forerunner stands beside a small tree on the left of the window. On the right, Mary turns toward the closest apostle as the Child extends a book. The [Georgian Fresco Archive](https://www.frescoarchive.ge/en/landmarks/dcf44d45-8125-42eb-8471-9996c4572c06) shows this arrangement in the sanctuary overview and details of the second register. Its photographs also show the changing ground colour behind the figures, the cube pattern overhead and the ornamental band below. The [Georgian account](https://ekaterinetsatsalashvili.blogspot.com/p/blog-page_8807.html) describes a book offered to an apostle. [Atinati](https://www.atinati.com/news/64a7236089f23d0038776c70) discusses the gesture in relation to Communion.

In the game three apostles stand on either side of the curved apse alongside John and Mary. Three more continue onto each side wall. Above them, two archangels with staffs and orbs flank the altar. Four angels turn inward across the vault. These are original game paintings. The individual faces, apostle order, framing, gestures and distribution of wear are interpretations. The archive photographs served as visual references only.

[Earlier study of the upper apse before the lower row changed](../previews/svetitskhoveli_apse.webp) · [Earlier in-game views before the revised apse, Pillar and throne](../previews/svetitskhoveli_sanctuary.webp)

In the interior scene, east is −Z and south is +X. Walk down the central aisle for the view through the low templon. It is a conjectural early screen. The modern iconostasis is omitted. The closed royal doors still mark the boundary of the sanctuary.

- The seating follows the [architectural account at Atinati](https://www.atinati.com/news/5f66f74f0264ac003879f510). The game distributes seventeen arched seats as thirteen around the curve of the apse and two along each straight return. The middle seat is taller. The altar has a Gospel, standing cross and lamps.
- St Nicholas occupies the north chapel and St Elias the south. Both have painted apses, a small altar and lamps. A stone well stands in St Elias. The routes on both sides of the well stay open.
- The painted conch interprets the earlier white-haired Christ described in [Mariam Didebulidze’s account](https://www.atinati.com/news/64a7236089f23d0038776c70?lang=en). The enthroned Christ holds an open Gospel between angels and fiery wheels. The fresco follows the entire curve from the register above the window to the crown. Christ and the Samaritan Woman appear south of the west window.
- The New Testament Trinity fills the north face of the Life-Giving Pillar. The tall painted canopy and adjacent lower stone throne have open arches and separate four-sided roofs informed by the supplied photographs.
- The southwest pier retains the single portrait of Mariam with Otia. Accounts differ on its placement. The paired memorials near the southeast pier recall them. The third slab recalls Tamar. Their positions, carved crosses and dimensions are artistic choices. No speculative Georgian or Arabic epitaphs have been added. The lost royal portrait series is left unresolved.

### Movable furnishings around 1700

![The kankeli, folding icon, altar textile, preparation table, cross and reserved seat in Godot](../previews/svetitskhoveli_kankeli.webp)

These are artistic choices based on the author's notes. We have no inventory establishing the arrangement of the cathedral around 1700. The later church regulations and nineteenth-century photographs do not settle it.

- Face east to see the Virgin and Child on the left of the kankeli and Christ on the right. Oil lamps hang above the ledge beside thin beeswax tapers. A partly drawn embroidered curtain hangs behind the Annunciation doors. The existing Deesis and apostles remain above them. The north aisle stand carries the Crucifixion.
- A silver-faced wood cross stands to the left of the approach and an open book rests on a sloped desk to the right. The metalwork takes its cue from the Georgian examples discussed by [Michele Bacci](https://www.romanicodigital.com/sites/default/files/2022-04/C37-12_Michele%20Bacci.pdf#page=17). The location, height and decoration are conjectural.
- A Lamentation cloth fronts the altar. A small image of Christ adorns the altar cross above the Gospel. The north preparation table holds a chalice, a paten with a Dormition cover and a censer. The two sanctuary close-ups use an inspection camera. The closed doors still prevent player entry.
- Beside the Pillar, a folding icon depicts the miracle between St Nino and King Mirian. The design uses 17 × 36 cm for the central panel, an interpretation of the supplied measurements. A related [silver reliquary, figure 3](https://artsmediajournal.tafu.edu.ge/wp-content/uploads/2026/09/N16_artstud_009_Ketevan-Ochkhikidze.pdf#page=19) is dated to the eighteenth century. Its earlier presence and any identification with the folding icon remain uncertain.
- A timber seat with a canopy beside the northeastern pier represents a possible royal place. The existing stone throne remains beside the Pillar. One bench follows the north wall. Three small candles stand by a memorial slab. The nave stays open.

`tools/svetitskhoveli_furnishings.mjs` builds the fittings with the shared room builder. `kankeli.webp` and `embroidery.webp` are original AI-assisted game textures. The UV rectangles in the module refer to their 1254 × 1254 source grids. Rebuild the room and regenerate the lighting atlas when moving the votives or furniture.

### Colour and age by location

The references describe visible colours. They do not establish pigment chemistry. The following notes guide later work on the other murals.

- **Life-Giving Pillar.** Grigol Guljavarashvili’s paintings of 1678–1688 would be relatively new in this setting. Use distinct red, green, light blue and gold accents against deep blue, grey and muted yellow-grey. Keep fine details legible up close, as in manuscript illumination. [Georgian description of the paintings](https://ekaterinetsatsalashvili.blogspot.com/p/blog-page_8807.html) · [Didebulidze on the Pillar](https://www.atinati.com/news/64a7236089f23d0038776c70)
- **Canopy interior.** Give the prophets a deep, luminous blue ground and the cherubs gold wings. Didebulidze distinguishes the canopy painters from the Pillar artist, relates their treatment to Mount Athos and notes a possible 19th-century repaint. [Atinati](https://www.atinati.com/news/64a7236089f23d0038776c70)
- **Wall fragments.** The description of St Christopher and an unidentified female martyr suggests a dry, faded surface with ash blue, pale violet, reddish brown and dark blue. Use this as a local reference. The south-wall Psalms scene has its own darker range with deep red accents. [Georgian account of the individual registers](https://ekaterinetsatsalashvili.blogspot.com/p/blog-page_8807.html)

Nineteenth-century whitewashing and conservation work in the 1950s–70s changed what survives. Keep those events out of the earlier game interior. Judge wear by the age of each painting in the depicted period. [Conservation history](https://www.atinati.com/news/64a7236089f23d0038776c70)

### Life-Giving Pillar

![West, south and east faces of the Life-Giving Pillar in Godot](../previews/svetitskhoveli_pillar.webp)

The three narrative faces have two rows each. Read each pair from left to right. The thin red dividers, blue-grey grounds, and the positions of the Resurrection and Crucifixion follow [Didebulidze’s photographs of the west and south faces](https://www.atinati.com/news/64a7236089f23d0038776c70). The Crucifixion includes the two men from Mtskheta holding Christ’s tunic.

| Face | Upper pair | Lower pair |
| --- | --- | --- |
| West | Resurrection, Crucifixion | Raising of the Pillar, fall of the idol of Armazi |
| South | Mirian’s conversion while hunting, royal return from the hunt | Mirian and Nana venerating the Pillar, healing of Nana |
| East | Mirian before the cathedral, meeting with the clergy | Nino praying at Armazi, healing of Prince Rev |

These are the game’s readings of the scenes. [Georgian Fresco Archive photographs 61, 63–65 and 70–77](https://www.frescoarchive.ge/en/landmarks/dcf44d45-8125-42eb-8471-9996c4572c06) guided the details. Image 65 shows the church immediately left of the encounter with the clergy. The [Mtskheta heritage inventory, p. 93](https://colorsandstones.eu/wp-content/uploads/2024/01/mcxetis-informacia.pdf#page=61) lists that pair in the opposite order. The inventory also informed the two healings. Didebulidze gives other identifications in the cycle, including Sudji and Shakhri Khatun. The heavily worn lower panels leave the exact assignments uncertain.

Seven Godot 4.7.2 Compatibility views covered all four faces, the approach, the southwest corner and the east aisle. The throne partly obscures the east face from the aisle. The right-hand preview uses an orthographic camera in the gap behind the throne.

### Canopy over the Life-Giving Pillar

![West approach from the floor and a close view looking up at the canopy ceiling](../previews/svetitskhoveli_canopy.webp)

The [Georgian Fresco Archive, images 53–58, 62, 66–67 and 69](https://www.frescoarchive.ge/en/landmarks/dcf44d45-8125-42eb-8471-9996c4572c06) guided the gold robe, diamond border, crowned saints and healing scenes. The [west view and account by Mariam Didebulidze](https://www.atinati.com/news/64a7236089f23d0038776c70) show how the deep blue and gilded wings distinguish the inside from the outer paintings. The game interprets the figure count, order and state of preservation. Unverified Georgian inscriptions are omitted and scrolls are blank.

The 2048 × 2048 [period fresco atlas](../../assets/environments/svetitskhoveli_interior/period_frescoes.webp) uses four tiles for the canopy. Slot 4 holds Christ Pantocrator and four cherubs. Slot 5 holds eight prophets for the inner uprights and another eight for the arch undersides. Slot 2 holds eight outer saints and slot 15 holds eight narrative scenes. These last two replace unused paintings. The builder maps the scenes flat against the wall and clips the corners at the arch.

Thirteen Godot 4.7.2 Compatibility views covered the approach, each arch, the ceiling and the corners. The left preview shows the west arch from floor level. The right uses a close inspection camera above the solid Pillar. The throne partly obscures the eastern approach. The smoke test checks the painted surfaces and clear openings on all four sides.

### Catholicos’ throne and the donor portrait

![Mariam and Otia with the east face of the throne, the north opening and the ceiling in Godot](../previews/svetitskhoveli_throne.webp)

The [Georgian Fresco Archive, photographs 91–99](https://www.frescoarchive.ge/en/landmarks/dcf44d45-8125-42eb-8471-9996c4572c06) guided the portrait of Queen Mariam Dadiani and Prince Otia. The queen wears a long gold brocade mantle. Otia holds up a flower below the semicircle of the Virgin and Child. The game keeps the portrait on the east face of the southwest pier, beside the throne. The figures occupy a 1.4 × 2.15 m field. These dimensions fit the game’s pier and are approximate.

The throne ceiling follows the archive’s red and white diamond border, pale mantle and gold halo. The [account by Mariam Didebulidze](https://www.atinati.com/news/64a7236089f23d0038776c70) describes the relationship between the throne and the nearby canopy. The game reuses prophets, saints and arch geometry from the canopy, with a distinct Pantocrator, four gold-winged cherubs and painted gold scrollwork for the throne. The east opening has the Annunciation, an angel and four Evangelists. Jacob’s Ladder occupies the left post of the north opening. The other three subjects follow the [Orthodox Encyclopedia’s catalogue](https://www.pravenc.ru/text/2662044.html). Their positions are interpretive. Moses receiving the tablets faces north, and Isaac blessing Jacob and the sacrifice of Abraham face west. No inscriptions have been reconstructed.

The donor portrait and throne panels share the first tile of `period_frescoes.webp`. The ceiling keeps its existing slot in `sanctuary_cycle.webp`. The smoke test checks the donor portrait, Jacob’s Ladder, Gabriel and Mary, and coverage of the ceiling. The view from directly under the ceiling uses an inspection camera above the seat.

### North arch opposite the Life-Giving Pillar

![Four Godot views of St Christopher, the two columns of scenes, the arch between the kings and the unidentified martyr](../previews/svetitskhoveli_north_arch.webp)

Walk across the nave from the Pillar. Between the two north piers, look back toward the entrance for St Christopher and toward the altar for the unnamed female martyr. The Virgin blessing the young ruler is on the east face of the northwest crossing pier. The [Georgian description](https://ekaterinetsatsalashvili.blogspot.com/p/blog-page_8807.html) identifies these subjects and describes the subdued colours. The [photograph and location note for St Christopher](https://www.travelgeorgia.ru/795/) informed his animal profile, raised palm, cross and ochre cloak. The game interprets the lower robes, the female martyr’s appearance and her exact position.

Step back into the nave and look up. Solomon and David face each other across a band of martyr medallions. The [cathedral guide](https://orthodoxy.ge/eklesiebi/svetitskhoveli/svetitskhoveli.htm) describes the kings, the martyrs and the four scenes on the west support. The [Georgian account of the north arch](https://turebi.ucoz.com/blog/svet_39_itskhoveli/2010-09-14-5) places Solomon to the west and David to the east and describes Mary, the archangel and Isaiah around the reclining Christ. The sixteen portraits, their order, the height of the kings and the fit to the game’s stonework are artistic choices. No names or scroll text have been supplied.

The two columns follow the curve of the vault in the game. Read downward from Christ among the Teachers through the Healing of the Paralytic and the Unsleeping Eye to Constantine and Helena. On the right, the Annunciation sits above the Hospitality of Abraham, Council of the Apostles and Trinity. See the [Orthodox Encyclopedia on the western arm](https://www.pravenc.ru/text/2662044.html). The preview combines two views from the floor with two elevated inspection views.

### Saints along the nave

![View from the west door between the two warrior saints](../previews/svetitskhoveli_saints_entrance.webp)

George and Theodore frame the approach. Michael and Gabriel face each other across the nave. Look up at the two eastern supports of the dome for Peter and Paul. These placements draw on other Georgian churches. See [all six views and their precedents](../art/svetitskhoveli-saints.md).

### Southern crossing piers

![The angel and Christ on the southwest pier beside the Life-Giving Pillar](../previews/svetitskhoveli_crossing_angel.webp)

Walk past the Life-Giving Pillar on the right of the nave. Look up for the painted vine on the arch. The angel faces the entrance, the saints with the chalice face the nave and the Virgin and Child appear above Queen Mariam and Otia. Continue toward the sanctuary to see the six-winged figure, two medallions and church on the southeast pier. See the [five Godot views, historical sources and placement decisions](../art/svetitskhoveli-crossing.md).

### Chapel frescoes

![St Nicholas on the left and the Prophet Elijah on the right, seen from inside the two chapels in Godot](../previews/svetitskhoveli_chapel_patrons.webp)

The [architectural account at Atinati](https://www.atinati.com/news/5f66f74f0264ac003879f510?lang=en) identifies the north chapel as St Nicholas and the south chapel with the well as St Elias (Elijah). The two large portraits behind the small altars are original interpretations for the game. The sources establish the dedications but leave the exact appearance of these paintings uncertain.

On the left, St Nicholas raises his hand in blessing and holds a Gospel. His white omophorion bears dark crosses, following [the traditional episcopal portrait](https://www.iconmuseum.org/british-museum-icons/st-nicholas/). On the right, Elijah wears a rough mantle and turns toward [a raven bringing bread](https://www.oca.org/readings/daily/2035/07/20/1). Both paintings use muted blue-grey plaster, worn ochre halos and local losses at the edges. John the Forerunner remains beside the central sanctuary window.

Both chapels have bare limestone side walls. The portraits follow all sixteen sections of each curved apse, with stars filling the half-domes above. The earlier Second Coming remains unused in tile 3 of the period atlas. [Earlier chapel study](../previews/svetitskhoveli_chapel_frescoes.webp)

### Zodiac and Psalms on the south transept

Stand under the dome facing the altar and turn right. The entire composition is visible below the pair of windows on the far wall. The [Georgian inventory](https://ekaterinetsatsalashvili.blogspot.com/p/blog-page_8807.html) places the painting on the south wall of the southern arm. The [2002 interview published by Orthodoxy.ge](https://orthodoxy.ge/apologetika/zodiako_interviu.htm) gives **8 × 5 m** for the whole painting, including the zodiac as one detail.

![Every Living Soul Praises the Lord on the south wall in Godot](../previews/svetitskhoveli_psalms.webp)

For *Every Living Soul Praises the Lord* (Psalms 148–150), the [Georgian Fresco Archive, images 79–89](https://www.frescoarchive.ge/en/landmarks/dcf44d45-8125-42eb-8471-9996c4572c06) guided the broad composition. Angels and an outer zodiac band surround the seated Christ. Ships and a many-headed creature fill the sea on the left. Mountains and animals run below the wheel, with worshippers and musicians to the right. A vine band separates the procession below. The original game painting interprets the individual figures, zodiac details and colours. It fills in much of the upper right and lower procession where the surviving painting has losses, to suggest the earlier period.

The [south wall photograph](https://michaelturner.squarespace.com/blog/2014/5/27/svetitskhoveli-cathedral) shows the wheel under the masonry between two windows. In the game the fresco runs from Z = −6 to +2 and from 1.68 to 6.68 m above the floor. The lower edge, window spacing and roughly 2.8 m wheel diameter are estimates fitted to the existing game art. The wheel takes up more of the composition than in the surviving painting.

The [scaled plan, figure 52, p. 86](https://rustaveli.org.ge/res/docs/067cd6f7539612d9b0fed3c7523fa5d17bf098e5.pdf#page=86) puts the side door west of the transept and the small chapel farther west. The model follows that order, with a shorter south gallery to clear the chapel roof. Their exact positions are adapted to the game’s aisle. The south door remains scenery.

Twelve Godot 4.7.2 Compatibility views covered the two chapels, the south arm, the passage and the relocated furnishings. The preview pairs a standing view near the crossing with a raised inspection view. The smoke test checks the mural’s dimensions and orientation, the clear approach, both chapels’ side walls and the Pillar panels.

The murals are original game paintings. The pattern of damage, the dome rise of 4.8 m, and the spacing of the painted registers are artistic approximations. The game does not assign an unknown artist or identify the unsigned young prince.

Three brass trays hold beeswax tapers of different lengths in sand. Lit candles have warm wax near the wick, with spent stubs among them. Two bronze chandeliers, a small oil lamp, and icon stands complement the localized candle and vigil lighting. The dim nave is crossed by two slanting shafts from recessed dome windows, with warm light patches on the floor beneath them.

![Earlier Godot study before the sanctuary and throne update](../previews/svetitskhoveli_interior.webp)

Architectural reference is Erik Thunø's [Svetitskhoveli Cathedral entry in the Medieval Black Sea Project](https://medievalblackseaproject.princeton.edu/svetitskhoveli-cathedral-erik-thuno/). The reused exterior scan remains attributed to bumbeishvili under CC BY 4.0.

## Runtime design

The main game saves the west porch checkpoint once entry completes. Restarting resumes outside at the same grounded marker used by the exit. Re-entering the cathedral with that checkpoint already saved skips the write.

The portal uses `SceneLoader.request_scene()` on approach and at the doorway. The loader shares pending requests for the same path. The portal holds the result while Xizane is near the door, inside, or in transition. After Xizane leaves the area, one recently released scene stays available for up to 12 seconds. The cache then drops its reference, so Godot can reclaim resources that have no other users. If a load fails, the fade clears and controls return outdoors. The next interaction can retry.

On a cold approach the portal reads the room's direct WebP dependencies. The loader starts one threaded texture request at a time and holds each result until the packed scene loads. This spreads GPU uploads across frames. A cached room skips staging. Closing the game drains the active read without starting the rest of the queue. The sanctuary cycle uses GPU compression and mipmaps at its original dimensions. The baked lighting atlas stays lossless without mipmaps.

### Courtyard loading check

Godot 4.7.2 Compatibility, Windows 10, i7-1065G7, GeForce MX330 driver 511.69, 8 GB RAM, 1280 × 720 Performance. These were uncapped project runs with VSync disabled. A stationary F5 camera at the west porch approach faced the cathedral. The test enabled the preload area with Xizane at (-29, 61.1, 10), timed process frames until 12 frames after completion and expired the room cache between trials.

| Three loads per version | Before (`71bdfcf`) | Staged and compressed (`826f75c`) |
| --- | --- | --- |
| Longest frame in each trial (ms) | 57.42, 71.70, 71.70 | 21.46, 18.10, 26.06 |
| 95th percentile in each trial (ms) | 9.51, 14.66, 8.27 | 18.96, 17.81, 13.97 |
| Additional renderer memory on repeat loads | 32.54 MiB | 23.55 MiB |

The largest pauses fell, with more frames carrying some upload cost. Some still exceeded 16.7 ms. A separate 3.5-second sample in the working project recorded a 69.65 ms peak before and 21.70 ms after. These checks cover approach loading only. They exclude doorway fade, first indoor draw and exported-build performance.

With the crossing paintings added, the same approach test recorded peak frame times of 20.85, 19.07 and 18.82 ms and 95th percentiles of 18.04, 14.73 and 15.90 ms. The renderer reported 24.55 MiB of additional memory in each trial, about 1 MiB more than before the new paintings. The cache expired between trials.

With the six additional saints, peak frame times in the same check were 17.78, 19.57 and 18.75 ms. The corresponding 95th percentiles were 14.57, 13.51 and 15.31 ms. Renderer memory increased by 25.56 MiB during each load, 1.01 MiB above the previous measurement. The cache expired between trials.

### Room assets

The room uses twenty-two architectural meshes and 82 simple box collision proxies. The generated geometry totals 48,126 triangles including the light shafts. The frescoes, stone and floor share a baked lighting atlas from floor to dome. The chapel lamps cast pools of warm light against the darker aisles. Eight localized omni lights and two spots serve the window and candle pools. The two compact beam meshes share a depth-tested transparency shader for the Compatibility renderer. A dim directional light aligned with the shafts gives Xizane a shadow within 10 m of the camera. Full quality adds one static room reflection capture. The shared wax shader uses the taper height and lit state from its UVs. The three-dimensional flames and their depth-tested halos share one mesh and shader. Each tray has one light.

The room starts loading in the background within 18 m of the western doorway. The valley camera's 2,600 m range reaches outdoor scenery from inside the room. After a successful load, the portal hides the scene's visible top-level 3D nodes except Xizane, then adds the interior and overrides the camera environment. This covers the sun, landscape, towns and generated scenery batches in one pass at entry. The player, camera range, UI and audio remain active. Exiting, resetting or recovering from a fall frees the room and restores only the nodes the portal hid.

Rebuild the generated geometry, scene and report with `node tools/build_svetitskhoveli_interior.mjs`. Run `python tools/refine_svetitskhoveli_surfaces.py` with Pillow and NumPy to recreate the three tiled surface textures. The original `apse_fresco.webp` is retained for reference. The Conch material uses the separate mipmapped 1536 × 1024 `sanctuary_christ.webp`. The builder projects it from a central aisle viewpoint and adjusts the outer edges for the angel ranks. The UVs are fixed in `conch.obj`. The 1,200 triangles came from History, so the split adds one opaque material without changing geometry or collision.

The History material uses [`psalms_and_pillar.webp`](../../assets/environments/svetitskhoveli_interior/psalms_and_pillar.webp), a 1536 × 2048 mipmapped texture. The upper 1024 rows hold the Psalms scene. Three adjoining quads keep the wheel round. A fourth maps the procession uniformly below the vine border. Below a four-pixel gap, each 340-pixel strip holds four consecutive scenes from one Pillar face, in west, south, east order. The smoke test checks all twelve placements. The north Trinity stays on the Mural material. The older `apse_and_pillar.jpg` remains in the project for reference.

The Registers material uses [`sanctuary_registers.webp`](../../assets/environments/svetitskhoveli_interior/sanctuary_registers.webp), a single opaque mipmapped texture measuring 1536 × 2048. The upper half contains the two rows of figures. The lower half contains the four angels across the top and a pair of full-length archangels underneath. The builder wraps each apostle row around the corner between figures and uses its lower ornament around the window opening. The previous isolated figures and the earlier blue vault panels remain unused in their source sheets.

The Mural material uses [`sanctuary_cycle.webp`](../../assets/environments/svetitskhoveli_interior/sanctuary_cycle.webp) (2258 × 1254). The top left row holds the Pillar Trinity, dome, west wall and throne paintings. Two 627 × 940 regions below it hold the chapel patrons. Their proportions are restored when mapped across the curved walls. The rightmost 1004 pixels hold the north arch paintings. The first 604 columns contain the two saints over the Unsleeping Eye. The remaining 400 contain the kings above a four-by-four grid of medallions. The interior smoke test checks the figures, all sixteen medallions, both curved apses and the bare stone in St Nicholas.

The AI-assisted artwork is the source texture. The offline builder uses named UV assignments in `tools/svetitskhoveli_sanctuary.mjs` and checks that each subject appears once. That module also builds the seating, chapels, altar decoration, throne and memorial slabs. Existing paintings and galleries use `tools/svetitskhoveli_period_art.mjs`. The templon and canopy trim share `sanctuary_icons.webp`. Rebuilding the geometry preserves the textures and updates `interior_report.json`.

The sanctuary was inspected in six Godot 4.7.2 Compatibility views covering the window, both sides of the altar, the vault and the central approach. The interior smoke test checks the placement of John and Mary, coverage on both walls and the vault, the open window, traversal and the return checkpoint. Frame rate remains unmeasured. See [renderer and lighting settings](lighting.md). Run these checks after import.

```powershell
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tests/scene_loader_smoke.gd
godot_console --headless --path . --script res://tests/svetitskhoveli_interior_smoke.gd
godot_console --headless --path . --script res://tests/story_smoke.gd
```

Then F5: explore the courtyard, use the western porch door, walk the nave and side aisles, orbit and zoom near a pier, return outside, re-enter, test R indoors, and check F1/J, F8 and the remapped Interact key. Confirm no change to journal or loadout and record local FPS.
