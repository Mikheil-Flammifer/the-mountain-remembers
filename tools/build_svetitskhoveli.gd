extends SceneTree
## Offline conversion of the optimized scan into compressed native Godot assets.
## -- <optimized-folder> --prepare-texture, editor import, then -- <optimized-folder>
## The game loads the saved resources; it does not run this tool or require Blender.

const DESTINATION := "res://assets/environments/svetitskhoveli/"
const TEXTURE_PATH := DESTINATION + "albedo.webp"
const MATERIAL_PATH := DESTINATION + "material.tres"
const COLLISION_PATH := DESTINATION + "collision.tscn"
const SOURCE_URL := "https://sketchfab.com/3d-models/svetitskhoveli-cathedral-mtskheta-georgia-22362072fe5d4bd08ea78e89df4b3e4c"
const LOD_NAMES := ["LODNear", "LODMid", "LODFar"]
const FILE_NAMES := ["near", "mid", "far"]
const RANGE_ENDS := [60.0, 115.0, 0.0]
const RANGE_MARGIN := 3.0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		push_error("Pass the optimized source folder after --; use --prepare-texture first, then editor import.")
		quit(1)
		return
	var source_folder: String = arguments[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINATION))
	if arguments.has("--prepare-texture"):
		_prepare_texture(source_folder)
		return
	var texture := load(TEXTURE_PATH) as Texture2D
	if texture == null or texture.get_size() != Vector2(2048, 2048):
		push_error("Prepare and import the 2048px landmark texture before building the scene.")
		quit(1)
		return
	var material := StandardMaterial3D.new()
	material.resource_name = "Svetitskhoveli photographed stone"
	material.albedo_texture = texture
	material.roughness = 1.0
	material.metallic = 0.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material.cull_mode = BaseMaterial3D.CULL_BACK
	material.vertex_color_use_as_albedo = false
	assert(ResourceSaver.save(material, MATERIAL_PATH, ResourceSaver.FLAG_CHANGE_PATH) == OK)
	material = load(MATERIAL_PATH) as StandardMaterial3D

	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(source_folder.path_join("cathedral_lods.glb"), state)
	if error != OK:
		push_error("Cannot read optimized GLB: %s" % error_string(error))
		quit(1)
		return
	var imported := document.generate_scene(state) as Node3D
	if imported == null:
		quit(1)
		return
	root.add_child(imported)
	var meshes: Array[ArrayMesh] = []
	var combined_bounds := AABB()
	var statistics: Array[Dictionary] = []
	for index in LOD_NAMES.size():
		var source := imported.find_child(LOD_NAMES[index], true, false) as MeshInstance3D
		assert(source != null and source.mesh.get_surface_count() == 1)
		var mesh := _copy_static_mesh(source, material)
		mesh.resource_name = "Svetitskhoveli " + FILE_NAMES[index]
		var path: String = DESTINATION + FILE_NAMES[index] + ".res"
		assert(ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS | ResourceSaver.FLAG_CHANGE_PATH) == OK)
		meshes.append(load(path) as ArrayMesh)
		combined_bounds = mesh.get_aabb() if index == 0 else combined_bounds.merge(mesh.get_aabb())
		var arrays := mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		statistics.append({"name": LOD_NAMES[index], "triangles": indices.size() / 3,
			"vertices": vertices.size(), "compressed_resource_bytes": FileAccess.get_file_as_bytes(path).size()})
	imported.queue_free()

	var landmark := Node3D.new()
	landmark.name = "Svetitskhoveli"
	landmark.set_meta("source_url", SOURCE_URL)
	landmark.set_meta("creator", "bumbeishvili")
	landmark.set_meta("license", "CC-BY-4.0")
	landmark.set_meta("scope", "Exterior scan adaptation; approximate game scale")
	var visuals := Node3D.new()
	visuals.name = "Visuals"
	landmark.add_child(visuals)
	visuals.owner = landmark
	# Distance ranges use AABB centers. Identical bounds keep each boundary aligned.
	combined_bounds = combined_bounds.grow(0.1)
	for index in meshes.size():
		var instance := MeshInstance3D.new()
		instance.name = LOD_NAMES[index]
		instance.mesh = meshes[index]
		instance.custom_aabb = combined_bounds
		instance.visibility_range_begin = 0.0 if index == 0 else RANGE_ENDS[index - 1]
		instance.visibility_range_end = RANGE_ENDS[index]
		instance.visibility_range_begin_margin = RANGE_MARGIN
		instance.visibility_range_end_margin = RANGE_MARGIN
		instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if index == 2:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visuals.add_child(instance)
		instance.owner = landmark
	var collisions := (load(COLLISION_PATH) as PackedScene).instantiate()
	landmark.add_child(collisions)
	collisions.owner = landmark
	var scene := PackedScene.new()
	assert(scene.pack(landmark) == OK)
	assert(ResourceSaver.save(scene, DESTINATION + "svetitskhoveli.tscn") == OK)
	landmark.free()
	var metrics := {"lods": statistics, "texture_resolution": 2048,
		"texture_source_bytes": FileAccess.get_file_as_bytes(TEXTURE_PATH).size(),
		"visibility_distances_m": [60, 115], "hysteresis_margin_m": RANGE_MARGIN,
		"bounds_position": [combined_bounds.position.x, combined_bounds.position.y, combined_bounds.position.z],
		"bounds_size": [combined_bounds.size.x, combined_bounds.size.y, combined_bounds.size.z]}
	var file := FileAccess.open(DESTINATION + "runtime_metrics.json", FileAccess.WRITE)
	assert(file != null)
	file.store_string(JSON.stringify(metrics, "\t") + "\n")
	file.close()
	print("Svetitskhoveli native resources: ", JSON.stringify(metrics))
	await process_frame
	quit(0)


func _copy_static_mesh(source: MeshInstance3D, material: Material) -> ArrayMesh:
	var arrays := source.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	assert(not vertices.is_empty() and normals.size() == vertices.size() and uv.size() == vertices.size())
	var transform := source.global_transform
	var normal_basis := transform.basis.inverse().transposed()
	for vertex in vertices.size():
		vertices[vertex] = transform * vertices[vertex]
		normals[vertex] = (normal_basis * normals[vertex]).normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	# The diffuse atlas already contains the retained photo color. There is no
	# normal map, animation, or second color multiplication to store/process.
	arrays[Mesh.ARRAY_TANGENT] = null
	arrays[Mesh.ARRAY_COLOR] = null
	arrays[Mesh.ARRAY_TEX_UV2] = null
	arrays[Mesh.ARRAY_BONES] = null
	arrays[Mesh.ARRAY_WEIGHTS] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


func _prepare_texture(folder: String) -> void:
	var image_path := folder.path_join("cathedral_albedo.webp")
	if not FileAccess.file_exists(image_path):
		image_path = folder.path_join("cathedral_albedo.png")
	var source := Image.load_from_file(image_path)
	assert(source != null and source.get_size() == Vector2i(2048, 2048))
	if image_path.get_extension().to_lower() == "webp" and source.detect_alpha() == Image.ALPHA_NONE:
		# Keep the already-compressed source without a second lossy encode.
		assert(DirAccess.copy_absolute(image_path, ProjectSettings.globalize_path(TEXTURE_PATH)) == OK)
	else:
		source.convert(Image.FORMAT_RGB8)
		assert(source.save_webp(ProjectSettings.globalize_path(TEXTURE_PATH), true, 0.90) == OK)
	var config := ConfigFile.new()
	var import_path := TEXTURE_PATH + ".import"
	if FileAccess.file_exists(import_path):
		config.load(import_path)
	config.set_value("remap", "importer", "texture")
	config.set_value("remap", "type", "CompressedTexture2D")
	if not config.has_section_key("remap", "uid"):
		config.set_value("remap", "uid", ResourceUID.id_to_text(ResourceUID.create_id()))
	var cached_path := "res://.godot/imported/albedo.webp-%s.s3tc.ctex" % TEXTURE_PATH.md5_text()
	config.set_value("remap", "path.s3tc", cached_path)
	config.set_value("remap", "metadata", {"imported_formats": ["s3tc_bptc"], "vram_texture": true})
	config.set_value("deps", "source_file", TEXTURE_PATH)
	config.set_value("deps", "dest_files", [cached_path])
	var parameters := {"compress/mode": 2, "compress/high_quality": false, "compress/lossy_quality": 0.7,
		"compress/normal_map": 0, "mipmaps/generate": true, "mipmaps/limit": -1,
		"process/size_limit": 2048, "process/fix_alpha_border": false, "detect_3d/compress_to": 1}
	for parameter in parameters:
		config.set_value("params", parameter, parameters[parameter])
	assert(config.save(import_path) == OK)
	print("Prepared 2048px opaque texture. Run the editor import before building native meshes.")
	quit(0)
