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
	var limits := [16000, 4000, 800]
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
			_check(instance.custom_aabb.encloses(mesh.get_aabb()), "%s outside shared visibility bounds" % names[i])
			_check(mesh.get_aabb().position.y < 0.0 and mesh.get_aabb().end.y > 19.8,
				"%s missing foundation or roof cross" % names[i])
			var triangles := 0
			for surface in range(mesh.get_surface_count()):
				var arrays := mesh.surface_get_arrays(surface)
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				_check(uv.size() == vertices.size(), "%s incomplete atlas mapping" % names[i])
				for coord in uv:
					if coord.x < 0 or coord.x > 1 or coord.y < 0 or coord.y > 1:
						_check(false, "%s has UVs outside the sheet" % names[i])
						break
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
	landmark.queue_free()
	await process_frame
	await _check_exterior()
	if not _failed:
		print("Jvari smoke checks passed")
	quit(1 if _failed else 0)


func _check_exterior() -> void:
	var scene := load("res://world/mtskheta/jvari_exterior.tscn") as PackedScene
	_check(scene != null, "Jvari exterior failed to load")
	if scene == null:
		return
	var exterior := scene.instantiate()
	root.add_child(exterior)
	current_scene = exterior
	_check(not exterior.get_node("JvariGrounds/RecessedChurchThreshold").visible, "Legacy scan repair hidden")
	var player := exterior.get_node("Xizane") as CharacterBody3D
	var camera_rig := player.get_node("CameraRig")
	var camera := camera_rig.get_node("Pitch/SpringArm3D/Camera3D") as Camera3D
	_check(camera.far > 450.0, "The exterior camera should cover the far valley")
	camera_rig.call("capture_mouse")
	await _physics_ticks(50)
	var base := player.global_position
	_check(player.is_on_floor() and base.y < -3.0, "Xizane should start grounded at the foot of the approach")

	var space := player.get_world_3d().direct_space_state
	var gate := Vector3(3.2, 0.8, 21.0)
	_check(space.intersect_ray(PhysicsRayQueryParameters3D.create(gate + Vector3.BACK * 3,
		gate + Vector3.FORWARD * 3, 1)).is_empty(), "The gate's open passage should have no blocking shape")
	var pier := gate + Vector3.RIGHT * 2.47
	_check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(pier + Vector3.BACK * 3,
		pier + Vector3.FORWARD * 3, 1)).is_empty(), "The gate piers should block traversal")

	Input.action_press(&"move_forward")
	await _physics_ticks(527)
	Input.action_release(&"move_forward")
	await _physics_ticks(15)
	var court := player.global_position
	_check(court.z < 19.0 and court.z > 11.0 and court.y > base.y + 3.0 and player.is_on_floor(),
		"Xizane should walk continuously uphill through the arch into the forecourt, got %s" % court)

	var overlook := Vector3(-20.0, 0.0, 4.0)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(overlook + Vector3.UP * 5,
		overlook + Vector3.DOWN * 4, 1))
	_check(not hit.is_empty(), "The overlook should have a walkable floor")
	player.position.y = -26.0
	await _physics_ticks(50)
	_check(player.is_on_floor() and player.global_position.distance_to(base) < 0.2,
		"Falling off the hill should recover to the approach")
	exterior.queue_free()


func _physics_ticks(count: int) -> void:
	for i in range(count):
		await physics_frame
	await process_frame
