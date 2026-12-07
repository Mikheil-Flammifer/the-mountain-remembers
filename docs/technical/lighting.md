# Lighting and renderer options

Mtskheta and Jvari use the same directional sun orientation. The courtyard, the standalone church preview, and Jvari use two blended shadow splits, a depth bias of 0.05, blur of 2, and Soft Medium directional filtering. The cathedral's closed shadow caster still casts onto the courtyard while the photographed facade uses its baked shading, direct sun, and ambient fill.

The Kartli sky uses a seamless 2048 × 1024 painted cloud panorama. The sky shader draws the disk and halo at the direction of the scene's sun. AgX shoulder rolloff helps retain detail in the warm limestone. The lowland scenes use light ochre depth haze in the distance and clear air near the player. Jvari's haze is slightly lighter and drier.

![Godot views of the Kartli sky, courtyard and cathedral lighting](../previews/kartli_lighting.webp)

| Renderer | Antialiasing | Indirect light | Atmosphere |
| --- | --- | --- | --- |
| Compatibility, the normal F5 launch | 2× 3D MSAA | Painted bounce and the cathedral's static lightmap | Depth haze |
| Forward+ | SMAA, or 2× MSAA with `--msaa` | Half-resolution SSIL. Courtyard intensity 0.42, Jvari 0.32, cathedral interior 0.60 | Depth haze in Kartli, volumetric mist in the high-mountain lighting scene |

Forward+ is optional. Start it from the project directory with one of these commands.

```powershell
godot --path . --rendering-method forward_plus
godot --path . --rendering-method forward_plus -- --msaa
godot --path . --rendering-method forward_plus -- --sdfgi
```

`--sdfgi` adds lower-resolution, three-cascade SDFGI to the two outdoor scenes and reduces their SSIL strength. SDFGI follows the camera in open areas. VoxelGI would use a separate baked volume for each area. The interior uses a smaller, fixed lighting solution. MSAA and SMAA are alternate paths so that each launch runs one AA pass.

The cathedral has daylight through the drum, clerestory and apse, along with beeswax and oil-lamp light. An offline projected lightmap supplies soft window and candle bounce and contact shading on static flagstones and lower stone. One interior reflection probe captures local colors once per room instance for rough reflective materials. The reflection atlas is limited to four 128-pixel probe slots. The map is a compact texture evaluated by the masonry shader. Godot LightmapGI baking is a separate workflow. Daylight and flame account for the visible light sources.

The reusable `world/mountains/high_mountain_lighting.tscn` scene enables volumetric mist only on Forward+. Its cooler depth haze remains available on Compatibility. It is ready for a high-mountain level and adds no route to the current game.

Rebuild the sky and interior lightmap with `python tools/build_kartli_lighting_textures.py` using Pillow and NumPy. Run `node tools/build_svetitskhoveli_interior.mjs` after changes to the cathedral's lighting nodes.

Godot 4.7.2 rendered the courtyard and cathedral in Compatibility and software Vulkan. The SDFGI, alternate MSAA mode, and mountain fog were also checked through the Forward+ configuration. Target-PC performance remains a local measurement.
