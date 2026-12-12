"""Render exported Godot equipment with Blender CPU Cycles for asset inspection.

Usage:
  blender --background --threads 2 --python tools/render_equipment_preview.py -- \
      --input poses.json --output renders --samples 16 --resolution 512

The input contains CPU-skinned/world-space vertices from the actual Godot assets.
This produces offline geometry checks, not screenshots or GPU benchmarks of Godot.
"""

import argparse
import json
import re
import sys
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector


def arguments():
    tail = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--samples", type=int, default=16)
    parser.add_argument("--resolution", type=int, default=512)
    parser.add_argument("--views", nargs="+", choices=("front", "three_quarter", "shield_side", "back"), default=("front", "three_quarter"))
    parser.add_argument("--pose-prefix", default="", help="Render only pose labels starting with this prefix")
    parser.add_argument("--gallery", action="store_true", help="Render the shield/garment overview")
    parser.add_argument("--swords", action="store_true", help="Render the two swords with English/Georgian names")
    parser.add_argument("--warrior", action="store_true", help="Render the complete warrior outfit with both shield sizes")
    parser.add_argument("--hud-icons", action="store_true", help="Render transparent WebP portraits for the equipment HUD")
    parser.add_argument("--inventory-icons", action="store_true", help="Render transparent WebP portraits of garments and headgear")
    return parser.parse_args(tail)


def godot_to_blender(value):
    # A proper rotation, not a reflection: +Y up becomes +Z, and -Z front becomes +Y.
    return Vector((float(value[0]), -float(value[2]), float(value[1])))


def material_for(mesh_name, source, colored):
    material = bpy.data.materials.new(mesh_name + "_material")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    base = source.get("base_color", (0.55, 0.55, 0.55, 1.0))
    if len(base) == 3:
        base = list(base) + [1.0]
    bsdf.inputs["Base Color"].default_value = base
    bsdf.inputs["Roughness"].default_value = float(source.get("roughness", 0.8))
    bsdf.inputs["Metallic"].default_value = float(source.get("metallic", 0.0))
    if source.get("texture"):
        texture = nodes.new("ShaderNodeTexImage")
        texture.image = bpy.data.images.load(source["texture"], check_existing=True)
        texture.interpolation = "Linear"
        color_output = texture.outputs["Color"]
        if colored and source.get("vertex_color", False):
            vertex_color = nodes.new("ShaderNodeVertexColor")
            vertex_color.layer_name = "inspection_color"
            multiply = nodes.new("ShaderNodeMixRGB")
            multiply.blend_type = "MULTIPLY"
            multiply.inputs[0].default_value = 1.0
            material.node_tree.links.new(color_output, multiply.inputs[1])
            material.node_tree.links.new(vertex_color.outputs["Color"], multiply.inputs[2])
            color_output = multiply.outputs[0]
        material.node_tree.links.new(color_output, bsdf.inputs["Base Color"])
    elif colored and source.get("vertex_color", True):
        vertex_color = nodes.new("ShaderNodeVertexColor")
        vertex_color.layer_name = "inspection_color"
        material.node_tree.links.new(vertex_color.outputs["Color"], bsdf.inputs["Base Color"])
    return material


def create_mesh(source, origin, collection):
    name = source.get("name", "Mesh")
    vertices = [tuple(godot_to_blender(value) - origin) for value in source["vertices"]]
    # Godot exposes clockwise front faces; Blender uses counterclockwise fronts.
    triangles = [(int(face[0]), int(face[2]), int(face[1])) for face in source["triangles"]]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], triangles)
    mesh.update()
    colors = source.get("colors", [])
    if colors:
        if len(colors) != len(vertices):
            raise ValueError(f"{name}: {len(colors)} colors for {len(vertices)} vertices")
        attribute = mesh.color_attributes.new(name="inspection_color", type="FLOAT_COLOR", domain="CORNER")
        for loop in mesh.loops:
            color = colors[loop.vertex_index]
            attribute.data[loop.index].color = color if len(color) == 4 else list(color) + [1.0]
    uvs = source.get("uvs", [])
    if uvs:
        if len(uvs) != len(vertices):
            raise ValueError(f"{name}: incompatible UV count")
        layer = mesh.uv_layers.new(name="UVMap")
        for loop in mesh.loops:
            uv = uvs[loop.vertex_index]
            layer.data[loop.index].uv = (uv[0], 1.0 - uv[1])
    normals = source.get("normals", [])
    if normals:
        if len(normals) != len(vertices):
            raise ValueError(f"{name}: {len(normals)} normals for {len(vertices)} vertices")
        for polygon in mesh.polygons:
            polygon.use_smooth = True
        mesh.normals_split_custom_set_from_vertices([tuple(godot_to_blender(value).normalized()) for value in normals])
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    obj.data.materials.append(material_for(name, source.get("material", {}), bool(colors)))
    return obj


def make_area_light(name, position, energy, size, target):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = position
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()
    return obj


def setup_scene(options):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = max(1, options.samples)
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.08
    # Denoising is unnecessary for shape checks and can require optional runtime support.
    scene.cycles.use_denoising = False
    scene.render.resolution_x = options.resolution
    scene.render.resolution_y = options.resolution
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = False
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    scene.view_settings.gamma = 1.0

    world = bpy.data.worlds.new("InspectionWorld")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.24, 0.27, 0.3, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.5
    scene.world = world

    camera_data = bpy.data.cameras.new("InspectionCamera")
    camera_data.type = "ORTHO"
    camera_data.clip_start = 0.01
    camera_data.clip_end = 100.0
    camera = bpy.data.objects.new("InspectionCamera", camera_data)
    scene.collection.objects.link(camera)
    scene.camera = camera

    make_area_light("Key", (3.0, 4.0, 5.5), 450.0, 4.0, (0.0, 0.0, 0.9))
    make_area_light("Fill", (-3.0, 2.0, 3.0), 160.0, 3.5, (0.0, 0.0, 0.9))
    make_area_light("Rim", (1.0, -3.0, 4.0), 250.0, 3.0, (0.0, 0.0, 1.0))
    bpy.ops.mesh.primitive_plane_add(size=200.0, location=(0.0, 0.0, -0.015))
    floor = bpy.context.object
    floor.name = "InspectionFloor"
    floor.data.materials.append(material_for("Floor", {"base_color": (0.23, 0.25, 0.27, 1.0), "roughness": 1.0}, False))
    return scene, camera


def pose_origin(pose):
    if "origin" in pose:
        return godot_to_blender(pose["origin"])
    points = [godot_to_blender(point) for mesh in pose["meshes"] for point in mesh["vertices"]]
    if not points:
        return Vector((0.0, 0.0, 0.0))
    low = Vector(tuple(min(point[axis] for point in points) for axis in range(3)))
    high = Vector(tuple(max(point[axis] for point in points) for axis in range(3)))
    return Vector(((low.x + high.x) * 0.5, (low.y + high.y) * 0.5, low.z))



def text_label(body, position, size, color=(0.84, 0.86, 0.84, 1.0)):
    import math
    data = bpy.data.curves.new("Label", "FONT")
    data.body = body
    if any("\u10a0" <= char <= "\u10ff" for char in body):
        font_path = Path(__file__).resolve().parents[1] / "localization/fonts/NotoSansGeorgian-Regular.ttf"
        data.font = bpy.data.fonts.load(str(font_path), check_existing=True)
    data.align_x = "CENTER"
    data.size = size
    obj = bpy.data.objects.new("Label", data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = position
    obj.rotation_euler = (math.pi / 2.0, 0.0, math.pi)
    material = bpy.data.materials.new("LabelMaterial")
    material.use_nodes = True
    material.node_tree.nodes.clear()
    emission = material.node_tree.nodes.new("ShaderNodeEmission")
    emission.inputs["Color"].default_value = color
    output = material.node_tree.nodes.new("ShaderNodeOutputMaterial")
    material.node_tree.links.new(emission.outputs[0], output.inputs["Surface"])
    data.materials.append(material)
    return obj


def gallery(options, poses, scene, camera):
    import math
    by_label = {pose["label"]: pose for pose in poses}
    layout = [
        ("khevsur_shield_riveted", "RIVETED SHIELD / 50 CM", -0.69, 2.13, 1.30),
        ("khevsur_shield_dark", "DARK SHIELD / 42 CM", 0.69, 2.13, 1.30),
        ("khevsur_male_tunic_idle", "MEN'S TUNIC", -0.69, 0.05, 1.0),
        ("khevsur_female_dress_idle", "WOMEN'S DRESS", 0.69, 0.05, 1.0),
    ]
    for label, caption, x, z, scale in layout:
        pose = by_label[label]
        collection = bpy.data.collections.new(label)
        scene.collection.children.link(collection)
        for source in pose["meshes"]:
            # Clothing is shown on its own. Pose review mode retains the body.
            if "_idle" in label and not source["name"].startswith("EquippedVisual/"):
                continue
            obj = create_mesh(source, Vector((0.0, 0.0, 0.0)), collection)
            obj.scale = (scale,) * 3
            obj.rotation_euler.z = math.radians(-8 if x < 0 else 8)
            obj.location.x = -x  # Camera views from +Y: keep captions aligned.
            obj.location.z = z
        label_z = 1.66 if "shield" in label else -0.045
        text_label(caption, (-x, 0.45, label_z), 0.065)
    text_label("THE MOUNTAIN REMEMBERS", (0.0, 0.45, 2.77), 0.091)
    text_label("KHEVSURIAN EQUIPMENT / FIRST ASSET PASS", (0.0, 0.45, 2.64), 0.049)
    text_label("Actual 3D assets - offline CPU render - shields enlarged for detail", (0.0, 0.45, -0.20), 0.037)
    text_label("1000 x 1000 textures / one material per item", (0.0, 0.45, -0.27), 0.041)
    target = Vector((0.0, 0.0, 1.23))
    camera.location = target + Vector((0.0, 8.0, 0.0))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.ortho_scale = 3.35
    # A background plane gives the studio sheet a restrained, even backdrop.
    bpy.ops.mesh.primitive_plane_add(size=200.0, location=(0.0, -0.8, 1.2), rotation=(math.pi / 2.0, 0.0, 0.0))
    bpy.context.object.data.materials.append(material_for("Backdrop", {"base_color": (0.035, 0.05, 0.06, 1.0), "roughness": 1.0}, False))
    bpy.data.objects.get("InspectionFloor").hide_render = True
    path = options.output / "khevsur_equipment.png"
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print("VALIDATION_GALLERY " + str(path), flush=True)


def swords_gallery(options, poses, scene, camera):
    import math
    by_label = {pose["label"]: pose for pose in poses}
    layout = [
        ("georgian_curved_sword", "CURVED SWORD", "მოხრილი ხმალი", 0.40),
        ("georgian_straight_sword", "STRAIGHT SWORD", "სწორი მახვილი", -0.40),
    ]
    for label, en, ka, x in layout:
        count = sum(len(mesh["triangles"]) for mesh in by_label[label]["meshes"])
        collection = bpy.data.collections.new(label)
        scene.collection.children.link(collection)
        for source in by_label[label]["meshes"]:
            obj = create_mesh(source, Vector((0.0, 0.0, 0.0)), collection)
            obj.scale = (1.75,) * 3
            obj.rotation_euler.z = math.radians(9.0 if x > 0 else -9.0)
            obj.location = (x, 0.0, 1.62)
        text_label(en, (x, 0.35, 0.13), 0.055)
        text_label(ka, (x, 0.35, 0.035), 0.047)
        text_label(f"{count} TRIANGLES / 1 MATERIAL", (x, 0.35, -0.048), 0.031)
    text_label("THE MOUNTAIN REMEMBERS", (0.0, 0.35, 2.06), 0.061)
    text_label("GEORGIAN-INSPIRED SWORDS / ხმალი და მახვილი", (0.0, 0.35, 1.96), 0.034)
    text_label("Actual 3D assets / offline CPU render / 1000 x 1000 textures", (0.0, 0.35, -0.17), 0.029)
    target = Vector((0.0, 0.0, 0.94))
    camera.location = target + Vector((0.0, 8.0, 0.05))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.ortho_scale = 2.45
    bpy.ops.mesh.primitive_plane_add(size=200.0, location=(0.0, -0.8, 1.2), rotation=(math.pi / 2.0, 0.0, 0.0))
    bpy.context.object.data.materials.append(material_for("Backdrop", {"base_color": (0.035, 0.05, 0.06, 1.0), "roughness": 1.0}, False))
    bpy.data.objects.get("InspectionFloor").hide_render = True
    path = options.output / "georgian_swords.png"
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print("VALIDATION_GALLERY " + str(path), flush=True)


def warrior_gallery(options, poses, scene, camera):
    import math
    by_label = {pose["label"]: pose for pose in poses}
    for label, x, caption in [
        ("warrior_riveted_idle", 0.70, "RIVETED SHIELD / 50 CM"),
        ("warrior_dark_idle", -0.70, "DARK SHIELD / 42 CM"),
    ]:
        collection = bpy.data.collections.new(label)
        scene.collection.children.link(collection)
        for source in by_label[label]["meshes"]:
            obj = create_mesh(source, Vector((0.0, 0.0, 0.0)), collection)
            obj.rotation_euler.z = math.radians(-35.0)
            obj.location.x = x
        text_label(caption, (x, 0.55, -0.10), 0.046)
    text_label("THE MOUNTAIN REMEMBERS", (0.0, 0.55, 2.20), 0.080)
    text_label("WARRIOR MAIL COAT + OPEN-FACE COIF", (0.0, 0.55, 2.08), 0.049)
    text_label("ჯაჭვის პერანგი და ჩაჩქანი", (0.0, 0.55, 1.96), 0.047)
    text_label("Actual equipped Godot meshes / offline CPU render", (0.0, 0.55, -0.24), 0.038)
    text_label("Shared 1000 x 1000 mail atlas / existing 18-bone rig", (0.0, 0.55, -0.32), 0.034)
    target = Vector((0.0, 0.0, 0.96))
    camera.location = target + Vector((0.0, 8.0, 0.0))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.ortho_scale = 2.95
    bpy.ops.mesh.primitive_plane_add(size=200.0, location=(0.0, -0.8, 1.2), rotation=(math.pi / 2.0, 0.0, 0.0))
    bpy.context.object.data.materials.append(material_for("Backdrop", {"base_color": (0.035, 0.05, 0.06, 1.0), "roughness": 1.0}, False))
    bpy.data.objects.get("InspectionFloor").hide_render = True
    path = options.output / "khevsur_warrior.png"
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print("VALIDATION_GALLERY " + str(path), flush=True)


def item_icons(options, poses, scene, camera, views, circular_frame):
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "WEBP"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.quality = 96
    scene.view_settings.view_transform = "AgX"
    bpy.data.objects["InspectionFloor"].hide_render = True
    by_label = {pose["label"]: pose for pose in poses}
    for name, angle, roll in views:
        collection = bpy.data.collections.new(name)
        scene.collection.children.link(collection)
        meshes = by_label[name]["meshes"]
        # The older matte vertex palette needs less exposure than the textured equipment.
        vertex_palette = all(source["material"]["vertex_color"] and not source["material"]["texture"] for source in meshes)
        scene.view_settings.exposure = -1.35 if vertex_palette else 0.0
        for source in meshes:
            create_mesh(source, Vector((0, 0, 0)), collection)

        rotation = Vector(angle).to_track_quat("Z", "Y") @ Quaternion((0, 0, 1), roll)
        points = [rotation.inverted() @ vertex.co for obj in collection.objects for vertex in obj.data.vertices]
        low = Vector(tuple(min(point[axis] for point in points) for axis in range(3)))
        high = Vector(tuple(max(point[axis] for point in points) for axis in range(3)))
        center = (low + high) / 2
        target = rotation @ center
        camera.location = target + rotation @ Vector((0, 0, 5))
        camera.rotation_euler = rotation.to_euler()
        if circular_frame:
            # Fit the blade and boss inside the HUD's circular well.
            radius = max((point.xy - center.xy).length for point in points)
            camera.data.ortho_scale = radius * 2.1
        else:
            camera.data.ortho_scale = max(high.x - low.x, high.y - low.y) * 1.13

        for light, offset, energy, size, color in [
            ("Key", (1.55, 2.2, 2.6), 310, 2.6, (1.0, 0.9, 0.76)),
            ("Fill", (-1.3, 2.0, -0.2), 135, 2.3, (0.77, 0.88, 1.0)),
            ("Rim", (-0.6, -1.5, 1.5), 220, 1.5, (1.0, 0.91, 0.8)),
        ]:
            lamp = bpy.data.objects[light]
            lamp.location = target + Vector(offset)
            lamp.rotation_euler = (target - lamp.location).to_track_quat("-Z", "Y").to_euler()
            lamp.data.energy = energy
            lamp.data.size = size
            lamp.data.color = color

        scene.render.filepath = str(options.output / f"{name}.webp")
        bpy.ops.render.render(write_still=True)
        for obj in list(collection.objects):
            bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.collections.remove(collection)


def main():
    options = arguments()
    payload = json.loads(options.input.read_text(encoding="utf-8"))
    poses = payload.get("poses", [])
    if not poses:
        raise ValueError("Input has no poses")
    options.output.mkdir(parents=True, exist_ok=True)
    scene, camera = setup_scene(options)
    if options.hud_icons:
        item_icons(options, poses, scene, camera, [
            ("khevsur_shield_riveted", (1.2, 5.0, 0.75), 0.08),
            ("khevsur_shield_dark", (1.1, 5.0, 0.55), 0.08),
            ("georgian_curved_sword", (0.48, 5.0, 0.15), -2.28),
            ("georgian_straight_sword", (0.55, 5.0, 0.1), -2.28),
        ], circular_frame=True)
        return
    if options.inventory_icons:
        item_icons(options, poses, scene, camera, [
            ("khevsur_warrior_mail", (1.5, 5.0, 0.55), 0.0),
            ("khevsur_mail_coif", (2.0, 5.0, 0.70), 0.0),
            ("khevsur_male_tunic", (1.2, 5.0, 0.65), 0.0),
            ("khevsur_female_dress", (1.0, 5.0, 0.45), 0.0),
            ("traveller_hat", (1.8, 5.0, 2.4), 0.0),
            ("traveller_tunic", (1.4, 5.0, 0.60), 0.0),
        ], circular_frame=False)
        return
    if options.gallery:
        gallery(options, poses, scene, camera)
        return
    if options.swords:
        swords_gallery(options, poses, scene, camera)
        return
    if options.warrior:
        warrior_gallery(options, poses, scene, camera)
        return
    if options.pose_prefix:
        poses = [pose for pose in poses if pose["label"].startswith(options.pose_prefix)]
        if not poses:
            raise ValueError("No poses match --pose-prefix")
    origins = [pose_origin(pose) for pose in poses]
    all_points = [godot_to_blender(point) - origin for pose, origin in zip(poses, origins) for mesh in pose["meshes"] for point in mesh["vertices"]]
    low = Vector(tuple(min(point[axis] for point in all_points) for axis in range(3)))
    high = Vector(tuple(max(point[axis] for point in all_points) for axis in range(3)))
    height = max(high.z - low.z, 0.1)
    target = Vector((0.0, 0.0, (high.z + low.z) * 0.5))
    camera.data.ortho_scale = max(height * 1.22, (high.x - low.x) * 1.3, (high.y - low.y) * 1.3)
    index = {"purpose": "Offline CPU geometry inspection; not a Godot game screenshot or benchmark", "source": str(options.input), "samples": options.samples, "resolution": options.resolution, "images": []}

    for pose, origin in zip(poses, origins):
        label = str(pose.get("label", "pose"))
        name = re.sub(r"[^A-Za-z0-9_-]+", "_", label).strip("_") or "pose"
        collection = bpy.data.collections.new("Pose_" + name)
        scene.collection.children.link(collection)
        for source in pose["meshes"]:
            create_mesh(source, origin, collection)
        for view in options.views:
            offset = {"front": Vector((0.0, 5.0, 0.15)), "back": Vector((0.0, -5.0, 0.15)), "three_quarter": Vector((3.8, 5.0, 1.1)), "shield_side": Vector((-3.8, 5.0, 1.1))}[view]
            camera.location = target + offset
            camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
            path = options.output / f"{name}__{view}.png"
            scene.render.filepath = str(path)
            bpy.ops.render.render(write_still=True)
            index["images"].append({"pose": label, "view": view, "path": str(path)})
            print("VALIDATION_RENDER " + str(path), flush=True)
        for obj in list(collection.objects):
            mesh = obj.data
            materials = list(mesh.materials)
            bpy.data.objects.remove(obj, do_unlink=True)
            bpy.data.meshes.remove(mesh)
            for material in materials:
                if material.users == 0:
                    bpy.data.materials.remove(material)
        bpy.data.collections.remove(collection)
    (options.output / "index.json").write_text(json.dumps(index, indent=2), encoding="utf-8")
    print("VALIDATION_RENDER_COMPLETE " + str(options.output / "index.json"), flush=True)


if __name__ == "__main__":
    main()
