"""Prepare the supplied Svetitskhoveli photogrammetry source for Godot.

Run in Blender 4.3+ (offline authoring only):
  blender --background --threads 2 --python tools/optimize_svetitskhoveli.py -- \
    --source /path/to/svetitskhoveli-cathedral-mtskheta-georgia.zip \
    --output /path/to/optimized --review

The recorded crop applies to this exact source revision, not arbitrary scans.
No source file is modified. Runtime files are saved separately by the Godot tool.
"""

import argparse
import hashlib
import io
import json
import math
import struct
import sys
import time
import zipfile
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Quaternion, Vector
from mathutils.bvhtree import BVHTree


SOURCE_SHA256 = "ce8b34d974988b62b3dad61d48d1218c02d685d06c803579a74effa4dd06698e"
# Ground normal estimated from the original compound, then checked in top/side views.
SOURCE_UP_BLENDER = Vector((-.5240997, .54270435, .65634708))
CROP_X = (1.85, 6.00)
CROP_Y = (1.38, 3.78)
# Conservative guard in the calibrated Godot X/Z frame. A fitted wall quad
# clipped recessed/protruding lower facade sections; this wider rectangle keeps
# every wall base while removing the distant bollards and broad paving apron.
FOUNDATION_POLYGONS_XZ = [
    [(-25.5, -16.5), (38.5, -16.5), (38.5, 16.5), (-25.5, 16.5)],
]
FOUNDATION_MARGIN_M = 0.0
LOW_APRON_HEIGHT_M = 4.0


def arguments():
    tail = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--height", default=50.0, type=float)
    parser.add_argument("--near", default=32000, type=int)
    parser.add_argument("--mid", default=9000, type=int)
    parser.add_argument("--far", default=2500, type=int)
    parser.add_argument("--atlas", default=2048, type=int)
    parser.add_argument("--review", action="store_true")
    return parser.parse_args(tail)


def extract_source(options):
    options.output.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(options.source) as archive:
        nested = archive.read("source/svet-gltf_glb.zip")
    with zipfile.ZipFile(io.BytesIO(nested)) as archive:
        data = archive.read("svet-gltf.glb")
    digest = hashlib.sha256(data).hexdigest()
    if digest != SOURCE_SHA256:
        raise ValueError("Source revision changed; inspect and update the crop deliberately.")
    source_path = options.output / "source-input.glb"
    source_path.write_bytes(data)
    json_length = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(data[20:20+json_length])
    image_view = gltf["bufferViews"][gltf["images"][0]["bufferView"]]
    binary_start = 20 + json_length + 8
    image_start = binary_start + image_view.get("byteOffset", 0)
    atlas_path = options.output / "source_atlas.jpeg"
    atlas_path.write_bytes(data[image_start:image_start+image_view["byteLength"]])
    return source_path, digest, atlas_path


def point_array(mesh):
    points = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
    mesh.vertices.foreach_get("co", points)
    return points.reshape((-1, 3))


def bounds(mesh):
    points = point_array(mesh)
    return [points.min(axis=0).tolist(), points.max(axis=0).tolist()]


def activate(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def crop_source(source):
    mesh = source.data
    assert all(p.loop_total == 3 for p in mesh.polygons)
    rotation = Quaternion((0, 0, 1), -math.pi / 4) @ SOURCE_UP_BLENDER.rotation_difference(Vector((0, 0, 1)))
    matrix = np.array(rotation.to_matrix(), dtype=np.float64)
    coordinates = point_array(mesh).astype(np.float64) @ matrix.T
    loop_vertices = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", loop_vertices)
    triangles = loop_vertices.reshape((-1, 3))
    in_crop = ((coordinates[:, 0] >= CROP_X[0]) & (coordinates[:, 0] <= CROP_X[1]) &
               (coordinates[:, 1] >= CROP_Y[0]) & (coordinates[:, 1] <= CROP_Y[1]))
    keep = in_crop[triangles].all(axis=1)
    triangles = triangles[keep]
    used, remapped = np.unique(triangles, return_inverse=True)
    uvs = np.empty(len(mesh.loops) * 2, dtype=np.float32)
    mesh.uv_layers.active.data.foreach_get("uv", uvs)
    uvs = uvs.reshape((-1, 3, 2))[keep]
    cropped = bpy.data.meshes.new("CathedralSourceCrop")
    cropped.vertices.add(len(used))
    cropped.vertices.foreach_set("co", coordinates[used].astype(np.float32).ravel())
    cropped.loops.add(remapped.size)
    cropped.loops.foreach_set("vertex_index", remapped.astype(np.int32).ravel())
    cropped.polygons.add(len(triangles))
    cropped.polygons.foreach_set("loop_start", np.arange(len(triangles), dtype=np.int32) * 3)
    cropped.polygons.foreach_set("loop_total", np.full(len(triangles), 3, dtype=np.int32))
    cropped.uv_layers.new(name="SourceUV").data.foreach_set("uv", uvs.ravel())
    cropped.update(calc_edges=True)
    obj = bpy.data.objects.new("CathedralSourceCrop", cropped)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(source.data.materials[0].copy())
    # Welding geometric seams preserves the face-corner UVs. It prevents cracks
    # during collapse; the source has many duplicated positions around UV seams.
    bm = bmesh.new()
    bm.from_mesh(cropped)
    before_vertices = len(bm.verts)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.00001)
    bmesh.ops.dissolve_degenerate(bm, edges=list(bm.edges), dist=0.000001)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bm.to_mesh(cropped)
    bm.free()
    cropped.update()
    return obj, {"crop_x": CROP_X, "crop_y": CROP_Y, "blender_rotation_wxyz": list(rotation),
                 "vertices_before_weld": before_vertices, "vertices_after_weld": len(cropped.vertices)}


def configure_photo_material(obj, atlas_path):
    material = obj.data.materials[0]
    nodes = material.node_tree.nodes
    texture = next(n for n in nodes if n.type == "TEX_IMAGE")
    # Explicit extraction avoids an embedded-image repack losing its pixel buffer
    # when Blender has no source filename for the imported glTF image.
    texture.image = bpy.data.images.load(str(atlas_path), check_existing=True)
    assert tuple(texture.image.size) == (4096, 4096)
    # Image decoding is lazy: ask for a pixel before testing has_data.
    assert len(texture.image.pixels) == 4096 * 4096 * 4 and texture.image.has_data
    uv = nodes.new("ShaderNodeUVMap")
    uv.uv_map = "SourceUV"
    material.node_tree.links.new(uv.outputs["UV"], texture.inputs["Vector"])
    bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    material.node_tree.links.new(texture.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 1.0
    bsdf.inputs["Metallic"].default_value = 0.0
    return material, texture


def in_foundation(points_xz):
    """Test guard interiors and an optional rounded edge margin, vectorized."""
    retained = np.zeros(len(points_xz), dtype=bool)
    for polygon in FOUNDATION_POLYGONS_XZ:
        inside = np.zeros(len(points_xz), dtype=bool)
        edge_distance_squared = np.full(len(points_xz), np.inf)
        for index, first in enumerate(polygon):
            a = np.array(first, dtype=np.float64)
            b = np.array(polygon[(index + 1) % len(polygon)], dtype=np.float64)
            segment = b - a
            relative = points_xz - a
            t = np.clip(relative @ segment / (segment @ segment), 0.0, 1.0)
            distance = relative - t[:, None] * segment
            edge_distance_squared = np.minimum(edge_distance_squared, (distance * distance).sum(axis=1))
            if segment[1] != 0:
                crosses = (a[1] > points_xz[:, 1]) != (b[1] > points_xz[:, 1])
                crossing_x = a[0] + (points_xz[:, 1] - a[1]) * segment[0] / segment[1]
                inside ^= crosses & (points_xz[:, 0] < crossing_x)
        retained |= inside | (edge_distance_squared <= FOUNDATION_MARGIN_M ** 2)
    return retained


def remove_low_apron(obj):
    """Delete only low faces wholly outside the retained foundation footprint.

    This runs after calibration, so cleanup never changes the shared scale or
    origin used by the game collision and placement. No retained vertex moves.
    """
    mesh = obj.data
    positions = point_array(mesh)
    indices = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", indices)
    triangles = indices.reshape((-1, 3))
    # Blender Z-up exports to Godot (x, z, -y).
    projected = positions[:, [0, 1]].astype(np.float64)
    projected[:, 1] *= -1
    retained_vertices = in_foundation(projected)
    retained_centers = in_foundation(projected[triangles].mean(axis=1))
    low = (positions[triangles, 2] < LOW_APRON_HEIGHT_M).all(axis=1)
    remove = low & ~retained_vertices[triangles].any(axis=1) & ~retained_centers
    before = len(mesh.polygons)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[index] for index in np.flatnonzero(remove)], context="FACES")
    loose_vertices = [vertex for vertex in bm.verts if not vertex.link_faces]
    if loose_vertices:
        bmesh.ops.delete(bm, geom=loose_vertices, context="VERTS")
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    result = {"triangles_before_cleanup": before, "triangles_removed": before - len(mesh.polygons),
              "triangles_after_cleanup": len(mesh.polygons), "maximum_face_height_m": LOW_APRON_HEIGHT_M,
              "foundation_margin_m": FOUNDATION_MARGIN_M, "retained_polygons_godot_xz": FOUNDATION_POLYGONS_XZ,
              "rule": "Delete faces only when all vertices are below 4 m and all vertices plus centroid are outside the expanded foundation polygons; preserve higher architecture and retain the calibrated frame."}
    print("LOW_APRON_CLEANUP", result, flush=True)
    return result


def decimate(source, name, target):
    obj = source.copy()
    obj.data = source.data.copy()
    obj.name = name
    obj.hide_render = False
    bpy.context.scene.collection.objects.link(obj)
    activate(obj)
    modifier = obj.modifiers.new("QuadricCollapse", "DECIMATE")
    modifier.ratio = min(1.0, target / len(obj.data.polygons))
    modifier.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.validate(clean_customdata=False)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def bake_atlas(obj, options):
    material = obj.data.materials[0].copy()
    obj.data.materials[0] = material
    nodes, links = material.node_tree.nodes, material.node_tree.links
    texture = next(n for n in nodes if n.type == "TEX_IMAGE")
    output = next(n for n in nodes if n.type == "OUTPUT_MATERIAL")
    emission = nodes.new("ShaderNodeEmission")
    links.new(texture.outputs["Color"], emission.inputs["Color"])
    links.new(emission.outputs["Emission"], output.inputs["Surface"])
    obj.data.uv_layers.new(name="GameUV")
    obj.data.uv_layers.active = obj.data.uv_layers["GameUV"]
    obj.data.uv_layers["GameUV"].active_render = True
    activate(obj)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.006, area_weight=.2)
    bpy.ops.object.mode_set(mode="OBJECT")
    image = bpy.data.images.new("SvetitskhoveliGameAlbedo", width=options.atlas, height=options.atlas, alpha=False)
    target = nodes.new("ShaderNodeTexImage")
    target.image = image
    nodes.active = target
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    scene.cycles.use_denoising = False
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.render.bake.margin = 12
    bpy.ops.object.bake(type="EMIT", use_clear=True, margin=12)
    image.filepath_raw = str(options.output / "cathedral_albedo.png")
    image.file_format = "PNG"
    image.save()
    # Blender's native WebP writer keeps the rebuild free of Pillow/CLI extras.
    image.filepath_raw = str(options.output / "cathedral_albedo.webp")
    image.file_format = "WEBP"
    image.save()
    # Only the packed game UV and photographic atlas are needed by the LODs.
    obj.data.uv_layers.remove(obj.data.uv_layers["SourceUV"])
    obj.data.uv_layers.active_index = 0
    obj.data.uv_layers[0].active_render = True
    obj.data.validate(clean_customdata=False)
    obj.data.update()
    nodes.clear()
    output = nodes.new("ShaderNodeOutputMaterial")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 1.0
    target = nodes.new("ShaderNodeTexImage")
    target.image = image
    links.new(target.outputs["Color"], bsdf.inputs["Base Color"])
    links.new(bsdf.outputs["BSDF"], output.inputs["Surface"])
    return image


def surface_error(reference, candidate, scale, samples=6000):
    vertices = point_array(reference.data)
    indices = np.empty(len(reference.data.loops), dtype=np.int32)
    reference.data.loops.foreach_get("vertex_index", indices)
    faces = indices.reshape((-1, 3))
    a, b, c = vertices[faces[:, 0]], vertices[faces[:, 1]], vertices[faces[:, 2]]
    areas = np.linalg.norm(np.cross(b-a, c-a), axis=1).astype(np.float64)
    rng = np.random.default_rng(421)
    selected = rng.choice(len(faces), samples, p=areas/areas.sum())
    ab = rng.random((samples, 2)); ab[ab.sum(axis=1) > 1] = 1-ab[ab.sum(axis=1) > 1]
    points = a[selected] + ab[:, :1]*(b[selected]-a[selected]) + ab[:, 1:]*(c[selected]-a[selected])
    depsgraph = bpy.context.evaluated_depsgraph_get()
    tree = BVHTree.FromObject(candidate, depsgraph)
    distances = np.array([tree.find_nearest(Vector(p))[3] for p in points])
    return {"samples": samples, "method": "seeded area-weighted reference surface points to simplified surface; not a maximum-error proof",
            "median_m": float(np.median(distances)), "p95_m": float(np.quantile(distances,.95)),
            "p99_m": float(np.quantile(distances,.99)), "sample_max_m": float(distances.max())}


def review(objects, options):
    scene = bpy.context.scene
    scene.render.engine="CYCLES";scene.cycles.device="CPU";scene.cycles.samples=12;scene.cycles.use_denoising=False
    scene.render.resolution_x=800;scene.render.resolution_y=800;scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG";scene.view_settings.view_transform="Standard";scene.view_settings.look="None"
    world=bpy.data.worlds.new("InspectionWorld");world.use_nodes=True
    world.node_tree.nodes["Background"].inputs["Color"].default_value=(.45,.45,.45,1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value=.8;scene.world=world
    camera_data=bpy.data.cameras.new("InspectionCamera");camera_data.type="ORTHO";camera_data.ortho_scale=100
    camera=bpy.data.objects.new("InspectionCamera",camera_data);scene.collection.objects.link(camera);scene.camera=camera
    light_data=bpy.data.lights.new("Sun","SUN");light_data.energy=1.1
    light=bpy.data.objects.new("Sun",light_data);scene.collection.objects.link(light);light.rotation_euler=(.4,-.3,.5)
    for obj in objects:
        for other in objects: other.hide_render = other != obj
        for name,offset in [("front",(-120,-120,85)),("back",(120,120,85))]:
            center=Vector((0,0,22))
            camera.location=center+Vector(offset)
            camera.rotation_euler=(center-camera.location).to_track_quat("-Z","Y").to_euler()
            scene.render.filepath=str(options.output/f"{obj.name}_{name}.png")
            bpy.ops.render.render(write_still=True)
            print("REVIEW",scene.render.filepath,flush=True)
    # Check the actual integration condition too: a flat floor occludes the
    # scan apron while the landmark is embedded by 1.2 m. A floating overview
    # alone can hide accidentally clipped wall bases.
    near = next(obj for obj in objects if obj.name == "LODNear")
    for obj in objects: obj.hide_render = obj != near
    near.location.z = -1.2
    bpy.ops.mesh.primitive_plane_add(size=220, location=(0, 0, 0))
    floor = bpy.context.object
    floor.name = "InspectionGround"
    material = bpy.data.materials.new("InspectionGroundMaterial")
    material.diffuse_color = (.22, .25, .20, 1)
    floor.data.materials.append(material)
    for name, position, target, size in [
        ("embedded_front", (-95, -115, 67), (0, 0, 20), 95),
        ("embedded_south_base", (-15, -68, 9), (-15, -8, 5), 38),
    ]:
        camera_data.ortho_scale = size
        camera.location = Vector(position)
        camera.rotation_euler = (Vector(target) - camera.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(options.output / f"LODNear_{name}.png")
        bpy.ops.render.render(write_still=True)
        print("REVIEW", scene.render.filepath, flush=True)
    near.location.z = 0


def main():
    options=arguments(); started=time.monotonic()
    source_path,digest,atlas_path=extract_source(options)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source_path))
    source=next(o for o in bpy.context.scene.objects if o.type=="MESH")
    activate(source);bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    source_triangles=len(source.data.polygons)
    crop,metadata=crop_source(source)
    configure_photo_material(crop,atlas_path)
    bpy.data.objects.remove(source,do_unlink=True)
    # Calibrate the landmark to an approximate 50m height, not survey accuracy.
    points=point_array(crop.data)
    low=points.min(0); high=points.max(0)
    center=np.array([(low[0]+high[0])*.5,(low[1]+high[1])*.5,low[2]])
    scale=options.height/(high[2]-low[2])
    points=(points-center)*scale
    crop.data.vertices.foreach_set("co",points.astype(np.float32).ravel());crop.data.update()
    calibration_bounds = bounds(crop.data)
    metadata["low_apron_cleanup"] = remove_low_apron(crop)
    crop.name="source_crop";crop.hide_render=True
    print("CROPPED",len(crop.data.polygons),"BOUNDS",bounds(crop.data),flush=True)
    near=decimate(crop,"LODNear",options.near)
    bake_atlas(near,options)
    mid=decimate(near,"LODMid",options.mid)
    far=decimate(near,"LODFar",options.far)
    lods=[near,mid,far]
    # Collapse can place extrema a few centimetres outside the source bounds.
    # Clamp those extrema to the shared source envelope without recentering LODs.
    source_bounds = bounds(crop.data)
    for obj in lods:
        positions=np.clip(point_array(obj.data), source_bounds[0], source_bounds[1])
        obj.data.vertices.foreach_set("co",positions.astype(np.float32).ravel())
        obj.data.update()
    report={"source_sha256":digest,"source_glb_bytes":source_path.stat().st_size,
            "source_declared_triangles":2977420,"source_imported_triangles":source_triangles,
            "cropped_triangles":len(crop.data.polygons),"source_atlas":4096,"game_atlas":options.atlas,
            "crop":metadata,"calibration_height_m":options.height,"source_to_meters":float(scale),
            "source_crop_center_before_scale":center.tolist(),"calibration_bounds_before_cleanup_blender_z_up":calibration_bounds,
            "bounds_blender_z_up":bounds(crop.data),
            "vertex_colors":"Removed duplicate photographic vertex colors; retained source image color rebaked without new directional lighting.","lods":{}}
    for obj in lods:
        activate(obj)
        label=obj.name.removeprefix("LOD").lower()
        path=options.output/(label+".glb")
        bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True,
                                  export_materials="NONE",export_texcoords=True,export_normals=True,export_vertex_color="NONE")
        report["lods"][label]={"triangles":len(obj.data.polygons),"vertices":len(obj.data.vertices),
                                  "bounds_blender_z_up":bounds(obj.data),"glb_bytes":path.stat().st_size,
                                  "surface_error":surface_error(crop,obj,scale)}
        print("LOD",label,report["lods"][label],flush=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in lods: obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(options.output/"cathedral_lods.glb"),export_format="GLB",use_selection=True,
                              export_materials="NONE",export_texcoords=True,export_normals=True,export_vertex_color="NONE")
    bpy.ops.wm.save_as_mainfile(filepath=str(options.output/"optimized-review.blend"))
    if options.review:review([crop]+lods,options)
    report["elapsed_seconds"]=round(time.monotonic()-started,2)
    (options.output/"optimization_report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("OPTIMIZATION_COMPLETE",options.output,flush=True)


if __name__=="__main__":
    main()
