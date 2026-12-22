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

![View downstream over the Aragvi stones](../previews/aragvi_shallows.webp)

## Along the south bank of the settlement

The Mtkvari carries longer, quieter swells. Its tan shallows give way to muted brown water over the deeper bed. From Jvari, follow the grey-green plume of the Aragvi downstream from the confluence.

![The broader Mtkvari with a silty near shore](../previews/mtkvari_autumn.webp)

![The brown Mtkvari on the left meeting the grey-green Aragvi on the right](../previews/river_confluence.webp)

## Implementation and checks

The F5 valley and its Jvari preview share the same geometry. The riverbed uses the same terrain triangles for rendering, placement and collision. The shader reads depth and river identity in UV, and downstream velocity in UV2. Two staggered samples move the surface texture in metres per second. The velocity affects appearance only. Xizane can wade on shallow ground. The existing recovery rule returns him to safe footing when his feet go more than one metre below water.

Run the following from the project root with Godot 4.7.2 after import.

```powershell
godot --headless --script res://tests/river_profiles.gd
godot --headless --fixed-fps 10 --script res://tests/valley_walk.gd
godot --headless --fixed-fps 60 --script res://tests/valley_audio_smoke.gd
godot --headless --fixed-fps 60 --script res://tests/jvari_smoke.gd
```

The profile check measures three ordinary cross sections per river at quarter-metre intervals, plus selected pools, side channels and current vectors. The images above are fixed-camera Compatibility captures with the HUD hidden.
