extends SceneTree
## Run after the editor imports the three glTF files.
var _failed := false

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		_failed = true

func _run() -> void:
	var scene := load("res://assets/environments/jvari/jvari.tscn") as PackedScene
	if scene == null:
		push_error("Jvari scene failed to load")
		quit(1)
		return
	var landmark := scene.instantiate()
	root.add_child(landmark)
	await process_frame
	var names := ["LODNear", "LODMid", "LODFar"]
	var limits := [29025, 8474, 2334]
	var begins := [0.0, 50.0, 95.0]
	var ends := [50.0, 95.0, 0.0]
	for i in range(names.size()):
		var band := landmark.get_node(names[i])
		var meshes: Array[Node] = band.find_children("*", "MeshInstance3D", true, false)
		if band is MeshInstance3D:
			meshes.append(band)
		_check(meshes.size() == 1, "%s should contain exactly one mesh" % names[i])
		for node in meshes:
			var instance := node as MeshInstance3D
			var mesh := instance.mesh
			if mesh == null:
				_check(false, "%s missing mesh" % names[i])
				continue
			var triangles := 0
			for surface in range(mesh.get_surface_count()):
				var arrays := mesh.surface_get_arrays(surface)
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				triangles += int((indices.size() if not indices.is_empty() else vertices.size()) / 3.0)
			_check(triangles > 0 and triangles <= limits[i], "%s triangle budget exceeded: %d" % [names[i], triangles])
			_check(mesh.get_surface_count() == 1, "%s should use one surface" % names[i])
			_check(is_equal_approx(instance.visibility_range_begin, begins[i]) and is_equal_approx(instance.visibility_range_end, ends[i]), "%s wrong distance band" % names[i])
			var material := instance.material_override as StandardMaterial3D
			_check(material != null and material.albedo_texture != null, "%s missing atlas material" % names[i])
			if material != null and material.albedo_texture != null:
				_check(material.albedo_texture.resource_path == "res://assets/environments/jvari/living_fresco.webp", "%s should use the Living Fresco atlas" % names[i])
				_check(material.albedo_texture.get_width() == 2048 and material.albedo_texture.get_height() == 2048, "%s atlas size changed" % names[i])
	_check(landmark.get_node("Collision").get_child_count() == 3, "Expected three collision proxies")
	_check(load("res://world/mtskheta/jvari_exterior.tscn") is PackedScene, "Preview scene failed to load")
	landmark.queue_free()
	if not _failed:
		print("Jvari smoke checks passed")
	quit(1 if _failed else 0)
