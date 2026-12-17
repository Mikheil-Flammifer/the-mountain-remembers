# Playable terrain mask · route study 01

![Proposed routes and true mask inset](preview.webp)

Offline planning data for [Xizane's journey](../../docs/story/narrative-design.md). The .gdignore keeps the authoring assets outside Godot's import pipeline. No change to the main scene. Use the GeoTIFF for generation, never the colour preview.

## Reading playable.tif

Single-band UInt16, north up, EPSG:32638, 3232 × 3680. The grid covers exactly the original DEM extent, at eight mask cells per elevation sample in each direction. Each mask cell spans about 31.73 m. The source remains signed 16-bit with about 254 m between samples. The finer grid describes boundaries only.

| Value | Use |
| --- | --- |
| 65535 | Reserve for detailed terrain, including high passes |
| 1–65534 | Four-cell transition outside the core for blending scenery |
| 0 | Background candidate, skip detailed terrain |

Use the TIFF affine transform for alignment. Read as unsigned 16-bit before dividing by 65535. Keep height separate. Never multiply elevations by the mask. For Godot, crop offline per region and build local meshes around a nearby origin with east as +X and north as −Z. Check camera sight lines before replacing nearby slopes with panorama layers.

## Editing and rebuilding

Edit routes.json. Each named anchor gives longitude, latitude and core radius in metres. Each route gives a type, core radius in metres and ordered anchor names or intermediate longitude/latitude pairs. All routes contribute to one mask. Follow the direct Shepherd–Trace segment to bypass the optional Cucqira loop. The tower and cave approach are surface reservations only. Anatori is a geographical reference for the fictional burial area.

Run from this directory with Python 3, GDAL Python bindings, NumPy and SciPy.

    python build.py /path/to/V4_1_45.18_42.26.tif

The input is the original extracted tile from 850389547736.zip, JAXA ALOS World 3D – 30m (AW3D30) v4.1 via TouchTerrain. The script checks its hash, favours lower grades between authoring points, checks four-way connectivity and verifies the saved raster. The illustration is a snapshot of revision 01. Rebuilding updates only playable.tif.

All placements and widths are provisional. Approximate geographic anchors include [Datvisjvari](https://commons.wikimedia.org/wiki/Category:Datvisjvari). These lines do not establish historic roads or safe hiking paths. The source includes modern terrain around Zhinvali. Reconstruct the older river valley, check crossings, cliffs and grades using finer local data, and design switchbacks before building collision. Core widths reserve terrain for exploration and scenery, not literal trail widths or a navigation mesh.
