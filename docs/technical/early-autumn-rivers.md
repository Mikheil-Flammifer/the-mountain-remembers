# The Mtskheta rivers in early autumn

![The Aragvi passing the bridge and joining the Mtkvari](../previews/aragvi_crossing.webp)

The author's estimates guide this playable landscape. The bends, channels, gravel bars and pools are artistic placements. These dimensions describe the game and carry no claim about historical or present-day river conditions.

| Early autumn target | Aragvi | Mtkvari |
| --- | --- | --- |
| Main channel width | 20–40 m plus side streams | 50–100 m |
| Usual depth | 0.5–1 m | 1.5–3 m |
| Shallows | 0.2–0.5 m | 0.5–1 m |
| Pools | 1.5–2 m | 4 m or more |
| Surface drift | 0.8–1.5 m/s | 0.6–1.2 m/s |

The width ranges refer to individual reaches. Where branches meet, a line across the water can span several channels. The shoreline itself tapers to zero depth.

## From the bridge

The 80 m timber deck spans the Aragvi and its sloped approaches. Separate branches split around gravel bars upstream and downstream. Look for the short bright ripples near rocks and the gravel showing through the grey-green water. The audio emitter follows the nearest branch.

On the Aragvi and its side streams, rounded cobbles and flattened stones sit among smaller gravel. The light and dark greys, chalky whites and occasional rusty browns suggest the author's mix of slate, sandstone, limestone and volcanic rock.

![Mixed shingle where the Aragvi runs past the timber bridge](../previews/aragvi_shallows.webp)

## Along the south bank of the settlement

The Mtkvari carries longer, quieter swells. Its tan shallows give way to muted brown water over the deeper bed. From Jvari, follow the grey-green plume of the Aragvi downstream from the confluence.

Here the smaller, smoother pebbles lie in patches of damp sand and mud. The dark grey and brown palette suggests volcanic rock and sandstone beneath a coating of silt. Both banks use the author's estimates as visual references.

![Small dark pebbles and silt at the edge of the Mtkvari](../previews/mtkvari_autumn.webp)

![The brown Mtkvari on the left meeting the grey-green Aragvi on the right](../previews/river_confluence.webp)

## Implementation and checks

The F5 valley and its Jvari preview share the same geometry. The riverbed uses the same terrain triangles for rendering, placement and collision. The shader reads depth and river identity in UV, and downstream velocity in UV2. Two staggered samples move the surface texture in metres per second. The velocity affects appearance only. Xizane can wade on shallow ground. The existing recovery rule returns him to safe footing when his feet go more than one metre below water.

The ground mesh carries the Aragvi sediment weight in vertex alpha. The terrain shader and rock batches use the same blend across the confluence. A tiled gravel texture supplies the smallest stones. Nearby cobbles share a mesh in 32 m cells and have no collision. The thin wash over the last few centimetres of depth lets the wet bank show through.

The [valley bake](../../tools/terrain/REGION.md#playable-valley-bake) stores each grid corner used by the water surface once, including dry corners of partially submerged cells. The shader skips foam beyond its 98 m fade and near-surface detail beyond 235 m. It retains distant ripples where they affect the mixing seam and keeps the broad eddies at every distance.

Run the following from the project root with Godot 4.7.2 after import. The stone test uses the Compatibility renderer to read instance transforms, check placement against the bed and compare cobble sizes. Running that test headless checks the batches and materials only.

```powershell
godot --headless --script res://tests/river_profiles.gd
godot --rendering-method gl_compatibility --fixed-fps 60 --script res://tests/minankari_stones.gd
godot --headless --fixed-fps 10 --script res://tests/valley_walk.gd
godot --headless --fixed-fps 60 --script res://tests/valley_audio_smoke.gd
godot --headless --fixed-fps 60 --script res://tests/jvari_smoke.gd
```

The profile check measures three ordinary cross sections per river at quarter-metre intervals, plus selected pools, side channels and current vectors. The images above are fixed-camera Compatibility captures with the HUD hidden.
