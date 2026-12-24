# Mtskheta at grape harvest

![Looking back toward Svetitskhoveli from the lane](../previews/west_gate_lane.webp)

These are fixed-camera Godot 4.7.2 Compatibility captures of the F5 environment with the HUD hidden. The lane starts outside the west gate. Nine homes sit on a small terrace around the turn in the Jvari trail. Keep the gatehouse visible above the roofs on the return walk.

## The walk

Follow the grape clusters on the right into the wine yard. Only the necks and covers of the qvevri rise above the earth. A timber crushing trough stands across the arbor. The next household has a clay oven, stacked firewood and fruit drying on the roof. Across the road the taller house has a screened balcony and rugs.

![Grape arbor, qvevri and timber press](../previews/west_gate_vintage.webp)

Continue past the cart, baskets and pottery to enter the open darbazi without a scene transition. The ring of hearth stones sits under an opening in seven stepped timber courses. Two decorated dedabodzi flank the hearth. Walk back through the doorway and turn right for the orchard lane and the trail to the river.

![Hearth, pillars and the open crown](../previews/west_gate_darbazi.webp)

The eight other houses are exteriors. The cart, mats and small goods are static scenery. Only major obstacles have collision. This pass adds no household NPCs, livestock, trading mechanics or story events.

## Historical scope

The author's brief sets the visual reference around 1700 in eastern Georgia. The [Georgia Travel overview of traditional houses](https://georgia.travel/georgian-traditions-and-rituals/georgian-traditional-houses) describes regional hall houses, the hearth, pillar and crown. [UNESCO's account of qvevri winemaking](https://ich.unesco.org/en/RL/ancient-georgian-traditional-qvevri-wine-making-method-00870) describes the buried vessels. The game interprets those forms freely. The plots, specific crops, timber joints, ornament and household furnishings are artistic choices. The loose roadside display imagines occasional trading near the church. There is no claim of a documented market at this location. The merchant scene remains unstaged.

## Authoring and checks

The offline builder uses local +Z for each frontage and the valley's X/Z coordinates for placement. The scene root is at the 61 m terrace level. Five batched meshes share a 1024 × 1024 material atlas and one static collision body. The bake stores ground footprints for the contact map. The valley adds instanced garden plants and stamps the lanes into the same terrain map as the bridge route. Keep the reserved area and paths in `world/terrain/valley_layout.gd` aligned with the plots when moving houses.

The saved scene runs without Python or Blender. To rebuild from the project root with Python, NumPy, SciPy, Pillow and Godot 4.7.2, run the following commands in order.

```powershell
python tools/build_harvest_atlas.py
godot --headless --import
godot --headless --script res://tools/build_west_gate.gd
godot --rendering-method gl_compatibility --script res://tools/terrain/bake_valley.gd
godot --headless --fixed-fps 10 --script res://tests/west_gate_walk.gd
godot --headless --fixed-fps 10 --script res://tests/valley_walk.gd
```

The first walk checks the opening in the crown and drives Xizane through the yards and hall. The second follows the full trail to Jvari. Neither measures rendered frame time.
