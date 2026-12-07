# Svetitskhoveli: optimized exterior landmark

> Earlier optimization record. The active asset now uses the unchanged historical-cleanup LODs and Living Fresco atlas with the new enclosure; see [the current implementation](svetitskhoveli-living-fresco.md). The measurements and original placement below describe the earlier version.

The author supplied **Svetitskhoveli Cathedral, Mtskheta, Georgia** by **bumbeishvili**, a downloadable Sketchfab photogrammetry model. This milestone crops and optimizes that scan into a reusable Godot landmark and connects an exterior inspection area to the prototype courtyard's north gate.

The cathedral is a contemporary exterior scan adapted to the game. It is not a reconstruction of the building at a particular medieval date. There is no playable church interior in this asset, and placing it in the prototype does not add new story events or resolve the opening's outstanding narrative decisions.

## Try it

Run the main scene with Godot **4.7.2**, using the **Compatibility** renderer. Walk toward **SVETITSKHOVELI / NORTH GATE** and continue through the opening to approach the cathedral. Walk around the exterior and orbit the camera to inspect the roofline, drum, façades, and collision boundaries.

**F9** opens the model credits while exploration controls are active; **F8** switches English and Georgian. The read-only credits panel does not pause or capture controls. Story panels temporarily hide it and restore its requested visibility afterward.

The placement scene is `world/mtskheta/svetitskhoveli_exterior.tscn`. It centers the reusable asset around **X = 0, Z = −70**, with its long axis along X; vertical placement fits the authored approach ground. The scan is calibrated to approximately **50 m tall**, with the original proportions retained. This is a game-scale calibration, not a survey. Georgia's official tourism site describes the cathedral as about 50 m tall. [1]

## Geometry and texture budget

| Representation | Triangles | Purpose |
|---|---:|---|
| Supplied complete scan | 2,977,420 | Offline reference only |
| Rectangular cathedral crop | 548,661 | Intermediate source crop |
| Retained church after low-ground cleanup | 496,352 | Offline simplification reference |
| Near | **31,996** | Exterior approach and close silhouette |
| Mid | **8,996** | Courtyard and middle-distance view |
| Far | **2,497** | Distant silhouette |

The original embedded GLB is **78,619,784 bytes**. It and the large intermediate files are excluded from the runtime project and Git. The native near mesh has about 1.1% of the complete source scan's triangle count, while retaining the cathedral's principal shapes.

The three compressed native mesh files occupy **912,880 bytes**; the shared WebP occupies **838,890 bytes**. Together these versioned files total **1,751,770 bytes (1.67 MiB)**, excluding small scene/metadata files. Godot's imported texture cache and exported package can have different sizes. These are storage measurements, not measured GPU memory usage.

The cleanup removes **52,309 low apron/debris triangles** outside a conservative base guard: local X from −25.5 to 38.5 m and Z from −16.5 to 16.5 m. Only faces whose vertices are all below 4 m and whose vertices and center are outside that guard are removed; higher architecture, the calibrated frame, and retained vertex positions stay unchanged. The wider guard preserves projecting wall bases that a tighter footprint clipped in an intermediate review. Detached bollards and distant paving islands are removed, while a small connected threshold/apron remains near the south doorway.

The source uses a **4096 × 4096 JPEG atlas** for the complete scan. The retained cathedral color is repacked into **one 2048 × 2048 opaque WebP atlas**. All three meshes share that texture and one `StandardMaterial3D`. Import enables mipmaps and VRAM compression. This single 2K landmark atlas covers a large building; equipment retains its separate 1000-pixel texture limits.

The runtime material uses back-face culling, roughness 1.0, metallic 0.0, and linear mipmapped filtering. It has no transparency, layered detail shader, parallax effect, or additional normal/roughness/metallic maps. Duplicate photographic vertex color is removed so it does not multiply and darken the image again. The atlas rebake transfers the source color without adding a new directional light bake.

This process preserves the source's useful photographed detail. It cannot recover sharp inscriptions or close stone detail where the original capture is blurred, occluded, or uneven. The scan also contains photographic lighting; it is not a newly authored set of neutral PBR textures.

## Saved Godot representation

The reusable scene is [`assets/environments/svetitskhoveli/svetitskhoveli.tscn`](../../assets/environments/svetitskhoveli/svetitskhoveli.tscn). Its `Visuals` container holds three `MeshInstance3D` children using compressed native `ArrayMesh` resources:

| File | Responsibility |
|---|---|
| `near.res`, `mid.res`, `far.res` | Saved static mesh geometry, one surface each |
| `material.tres` | Shared opaque material |
| `albedo.webp` and its `.import` | Shared 2K color atlas and import settings |
| `collision.tscn` | Authored primitive exterior collision proxy |
| `svetitskhoveli.tscn` | Reusable asset, distance ranges, and collision instance |

The game loads these saved resources. It does not run Blender, rebuild the scan, or simplify meshes at startup. The `.res` meshes and compact WebP are ordinary Git assets; the existing LFS rules for GLB, Blender, PNG, and other configured formats remain unchanged.

### Distance selection

Nominal visibility boundaries are **60 m** and **115 m**, with a **3 m hysteresis margin**. All three instances use the same `custom_aabb`, including a small padding, so their distance centers agree. These distances are measured from the **camera to the bounding-box center**, not from the player to the nearest wall. The center is elevated in a tall building, which matters when judging transitions from ground level.

The visibility fade mode is disabled for the Compatibility baseline. Hysteresis reduces repeated switching around a boundary; it does not add transparent cross-fading. The far representation stops casting dynamic shadows. Near and mid keep the normal shadow behavior.

This reduces submitted geometry with distance. It is not mesh streaming: the packed scene references all three meshes, and the common atlas remains loaded. One material surface per representation is also not a guarantee of one total draw call; shadows, render passes, and the rest of the scene contribute work.

### Collision and world integration

The collision proxy uses **five shapes on one static body**: three eight-point convex prisms follow the slightly angled main walls, narrower eastern annex, and long projecting south facade; two boxes cover the nave and tower. The south projection is fitted from wall samples spaced 0.5 m apart. The open apron beside the west end remains walkable. It blocks walking through the closed building and gives the camera a predictable obstacle. There is no collision body for each scanned fragment and no full-resolution scan triangle collision mesh.

The prototype places the asset **1.2 m below** its flat courtyard surface to embed the scan's uneven ground apron. The visual geometry and collision move together. This is a local ground-fitting choice; the source's building proportions are not flattened. Some captured steps, scaffolding, vegetation, and photographic shadows remain part of the source and need a later architectural art pass for a specific historical setting.

The exterior placement and approach ground are separate from the landmark asset. Repositioning the landmark elsewhere does not require copying the original scan or changing character movement. If the crop or scale is deliberately changed, recheck the collision footprint and the approach route with the player and camera.

## Provenance and measured records

- [Source metadata](../../assets/environments/svetitskhoveli/source_metadata.json) records the author, public API license evidence, original counts, and the uploaded archive's SHA-256.
- [Optimization report](../../assets/environments/svetitskhoveli/optimization_report.json) records the exact source GLB hash, crop, calibration, simplified counts, bounds, and sampled surface-distance comparisons.
- [Runtime metrics](../../assets/environments/svetitskhoveli/runtime_metrics.json) records saved resource sizes, texture size, shared bounds, and visibility settings.

The source GLB hash is checked by the Blender recipe before its fixed crop is applied. A different model revision needs a deliberate crop review. The sampled surface comparisons are repeatable, area-weighted probes; their reported maximum is a sampled result, not a proof of the maximum error anywhere on the mesh.

Source WebP and compressed resource file sizes describe disk storage. They do not establish GPU memory use, peak loading memory, or frame time. No Windows/MX330 FPS result or finished-game minimum specification is claimed. The local play test should inspect close façades, visible LOD changes, camera clearance, shadow quality, and frame-time stability at 1280 × 720.

## Rebuild the native assets

Ordinary play needs no rebuild or Blender installation. For a deliberate asset rebuild, retain the original downloaded ZIP and use Blender for the offline optimization, followed by the project's Godot version. The working directory contains the large extracted scan, intermediate GLBs, texture bake, and optional CPU review renders; keep it outside Git.

Example PowerShell commands, from the repository root:

```powershell
Set-Location $env:TMR_PROJECT

$TmrCathedralSource = Join-Path $env:USERPROFILE "Downloads\svetitskhoveli-cathedral-mtskheta-georgia.zip"
$TmrCathedralWork = Join-Path $env:TEMP "tmr-svetitskhoveli-build"

blender --background --threads 2 --python .\tools\optimize_svetitskhoveli.py -- --source "$TmrCathedralSource" --output "$TmrCathedralWork" --height 50 --near 32000 --mid 9000 --far 2500 --atlas 2048 --review
if ($LASTEXITCODE -ne 0) { throw "Cathedral optimization failed." }

godot_console --headless --path . --script res://tools/build_svetitskhoveli.gd -- "$TmrCathedralWork" --prepare-texture
if ($LASTEXITCODE -ne 0) { throw "Cathedral texture preparation failed." }

godot_console --headless --path . --editor --import
if ($LASTEXITCODE -ne 0) { throw "Godot import failed." }

godot_console --headless --path . --script res://tools/build_svetitskhoveli.gd -- "$TmrCathedralWork"
if ($LASTEXITCODE -ne 0) { throw "Cathedral native asset generation failed." }

Copy-Item (Join-Path $TmrCathedralWork "optimization_report.json") .\assets\environments\svetitskhoveli\optimization_report.json

godot_console --headless --path . --editor --import
```

Set `$TmrCathedralSource` to the ZIP's actual location. The `--review` option additionally renders the retained reference and LODs from front/back inspection cameras; it is optional and increases offline authoring time. The native builder reuses the authored `collision.tscn`, so keep that file when regenerating the visual resources. On Linux, use the corresponding paths and `godot` command.

Review the resulting meshes, atlas, collision, and metrics before committing a rebuild. CPU renders and headless checks help detect geometry/resource problems; they do not substitute for appearance and performance in the actual game renderer.

To render overview and approach views from the actual saved Godot exterior:

```powershell
godot_console --headless --path . --script res://tools/export_svetitskhoveli_preview.gd
blender --background --threads 2 --python .\tools\render_svetitskhoveli_preview.py -- --input .godot/svetitskhoveli_preview/exterior.glb --output .godot/svetitskhoveli_preview/renders --samples 32
```

These offline CPU renders and their intermediate GLB stay under the ignored `.godot/` folder.

## Attribution

The original model is **Svetitskhoveli Cathedral, Mtskheta, Georgia** by **bumbeishvili**, licensed under **CC BY 4.0**. The public Sketchfab API explicitly identifies that license and permits commercial use with credit. The author/source links, license link, and modification notice are preserved in [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md), the asset metadata, and the exported game's F9 credits panel. [2][3]

The retained photo scan and derived assets remain attributed to the original creator; this does not assign the cathedral's license to unrelated game code or original art. The adaptation does not imply the creator's endorsement.

### Primary sources

1. Georgia Travel, approximate height and landmark context: https://georgia.travel/9-amazing-sights-in-mtskheta-mtianeti
2. Original model: https://sketchfab.com/3d-models/svetitskhoveli-cathedral-mtskheta-georgia-22362072fe5d4bd08ea78e89df4b3e4c ; public metadata: https://api.sketchfab.com/v3/models/22362072fe5d4bd08ea78e89df4b3e4c
3. Creative Commons Attribution 4.0 International: https://creativecommons.org/licenses/by/4.0/
