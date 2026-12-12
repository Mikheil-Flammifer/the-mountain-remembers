# Lighting and renderer options

Mtskheta and Jvari use the same directional sun orientation. The courtyard, the standalone church preview, and Jvari use two blended shadow splits, a depth bias of 0.05, and blur of 2. Performance uses Soft Low directional filtering. Full quality uses Soft Medium. The cathedral's closed shadow caster still casts onto the courtyard while the photographed facade uses its baked shading, direct sun, and ambient fill.

The Kartli sky uses a seamless 2048 × 1024 painted cloud panorama. The sky shader draws the disk and halo at the direction of the scene's sun. AgX shoulder rolloff helps retain detail in the warm limestone. The lowland scenes use light ochre depth haze in the distance and clear air near the player. Jvari's haze is slightly lighter and drier.

![Godot views of the Kartli sky, courtyard and cathedral lighting](../previews/kartli_lighting.webp)

| Renderer | Antialiasing | Indirect light | Atmosphere |
| --- | --- | --- | --- |
| Compatibility, the normal F5 launch | Full quality uses 2× 3D MSAA | Painted bounce and the cathedral's static lightmap | Depth haze |
| Forward+ | SMAA, or 2× MSAA with `--msaa` | Half-resolution SSIL. Courtyard intensity 0.42, Jvari 0.32, cathedral interior 0.25 | Depth haze in Kartli, volumetric mist in the high-mountain lighting scene |

Set the graphics profile in F1. Performance renders 3D at 80% of each window dimension, reducing the internal pixel count by 36%. Text and menus render at full resolution. New preferences start with a 60 FPS cap. Full quality renders natively. Existing saved caps are kept.

Forward+ is optional. Start it from the project directory with one of these commands.

```powershell
godot --path . --rendering-method forward_plus
godot --path . --rendering-method forward_plus -- --msaa
godot --path . --rendering-method forward_plus -- --sdfgi
```

`--sdfgi` adds lower-resolution, three-cascade SDFGI to the two outdoor scenes and reduces their SSIL strength. SDFGI follows the camera in open areas. VoxelGI would use a separate baked volume for each area. The interior uses a smaller, fixed lighting solution. MSAA and SMAA are alternate paths so that each launch runs one AA pass.

Inside the cathedral, low ambient fill keeps the aisles dark. Two daylight shafts from recessed drum windows cross the nave and terminate in light patches on the floor. Depth clipping keeps the beams behind architecture and the player in the Compatibility renderer. Candlelight and reduced baked bounce make the lower masonry and flagstones readable. Full quality captures local colors once per room instance for rough reflective materials. Performance relies on the lightmap for stone bounce. The reflection atlas is limited to four 128-pixel probe slots. The map is a compact texture evaluated by the masonry shader. Godot LightmapGI baking is a separate workflow. Daylight and flame account for the visible light sources.

The reusable `world/mountains/high_mountain_lighting.tscn` scene enables volumetric mist only on Forward+. Its cooler depth haze remains available on Compatibility. It is ready for a high-mountain level and adds no route to the current game.

## Authoring a region environment

Open a resource under `data/regions/` in the Inspector to edit its sky, ambient light, tonemapping, or depth haze. Each `RegionDefinition` extends Godot's `Environment` directly, so it can be assigned to the `Environment` field of a `WorldEnvironment` node and previewed in the editor. The main courtyard and the standalone Svetitskhoveli preview share the Mtskheta resource. Jvari and the high-mountain lighting scene each use their own.

Duplicate an existing definition to tune another outdoor area. With `region_lighting.gd` attached to the `WorldEnvironment` node, enable `enable_forward_plus_volumetric_fog` to use the authored volumetric mist on Forward+. Compatibility uses the definition's depth haze. Each scene's `Sun` node controls direct light and shadows.

Rebuild the sky and interior lightmap with `python tools/build_kartli_lighting_textures.py` using Pillow and NumPy. Run `node tools/build_svetitskhoveli_interior.mjs` after changes to the cathedral's lighting nodes.

Godot 4.7.2 rendered the courtyard and cathedral in Compatibility and software Vulkan. The SDFGI, alternate MSAA mode, and mountain fog were also checked through the Forward+ configuration. Target-PC performance remains a local measurement.

## Live performance diagnostics

Press **F3** to expand the FPS panel. Its additional counters refresh every half second. Frame and physics time come from separate engine monitors. CPU render and GPU time describe the active viewport. The draw count is for its visible render pass.

Engine memory reports Godot's tracked allocations in debug builds. Video memory reports the renderer's tracked allocations. A dash marks an unavailable or not-yet-sampled counter. Render timing collection runs while the panel is open. Use the benchmark below to compare sustained frame times across the same viewpoints.

## Cathedral benchmark

Run this from an imported project to measure the eastern gate, courtyard, south wall and nave in a 1280 × 720 window. The benchmark disables the FPS cap, asks the driver to disable VSync, then prints median and 95th-percentile frame times and draw counts. Add `--quality` after `--` to measure Full quality. A sustained 60 FPS requires frames near or below 16.7 ms.

```powershell
godot_console --path . --rendering-method gl_compatibility --script res://tools/benchmark_svetitskhoveli.gd -- --frames=120
```

Godot 4.7.2 software-rendering comparison on Mesa llvmpipe with 24 measured frames per view at 1280 × 720. All runs use Compatibility and the same fixed cameras. The previous build is `b0d8dd6`. These frame times measure software rendering in the cloud. The MX330 still needs its own run.

| View | Previous median / p95 | Performance median / p95 | Full quality median / p95 |
| --- | ---: | ---: | ---: |
| Eastern gate | 229.64 / 259.82 ms | 139.04 / 154.06 ms | 225.03 / 242.38 ms |
| Courtyard | 168.70 / 176.08 ms | 139.80 / 162.23 ms | 168.43 / 181.24 ms |
| South wall | 199.56 / 228.38 ms | 126.00 / 154.54 ms | 197.50 / 226.18 ms |
| Nave | 272.18 / 324.65 ms | 87.41 / 91.01 ms | 271.17 / 326.46 ms |
