"""CPU-render the actual exported Godot exterior for geometry/texture review.

blender --background --threads 2 --python tools/render_svetitskhoveli_preview.py -- \
    --input .godot/svetitskhoveli_preview/exterior.glb --output /tmp/cathedral-preview

These images are offline inspections, not Godot screenshots or GPU benchmarks.
"""

import argparse
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def to_blender(point):
    return Vector((point[0], -point[2], point[1]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--samples", type=int, default=32)
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    options.output.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(options.input.resolve()))
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = options.samples
    scene.cycles.use_denoising = False
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.04
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.render.resolution_x = 1200
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"

    world = bpy.data.worlds.new("InspectionWorld")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.27, 0.33, 0.37, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.65
    scene.world = world
    sun_data = bpy.data.lights.new("InspectionSun", "SUN")
    sun_data.energy = 1.05
    sun_data.color = (1.0, 0.91, 0.78)
    sun_data.angle = 0.12
    sun = bpy.data.objects.new("InspectionSun", sun_data)
    scene.collection.objects.link(sun)
    # A simple warm daylight check, not a reproduction of Godot's renderer.
    sun.rotation_euler = Vector((0.5, 0.35, -1.0)).to_track_quat("-Z", "Y").to_euler()

    camera_data = bpy.data.cameras.new("InspectionCamera")
    camera_data.clip_end = 500.0
    camera = bpy.data.objects.new("InspectionCamera", camera_data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    views = [
        ("overview", (-85, 66, 28), (0, 17, -69), True),
        ("approach", (-43, 2.1, -37), (0, 20, -70), False),
    ]
    for name, position, target, orthographic in views:
        camera.location = to_blender(position)
        camera.rotation_euler = (to_blender(target) - camera.location).to_track_quat("-Z", "Y").to_euler()
        camera_data.type = "ORTHO" if orthographic else "PERSP"
        camera_data.ortho_scale = 128.0
        camera_data.lens = 28.0
        scene.render.filepath = str((options.output / (name + ".png")).resolve())
        bpy.ops.render.render(write_still=True)
    print("Saved two CPU views of the native Godot exterior; not an engine screenshot.")


if __name__ == "__main__":
    main()
