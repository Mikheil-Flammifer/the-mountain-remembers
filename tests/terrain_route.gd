extends SceneTree

func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	var terrain = load("res://world/terrain/mtskheta_jvari.tscn").instantiate()
	root.add_child(terrain)
	await physics_frame
	await physics_frame
	var camera = terrain.get_node("Survey")
	var arrays = terrain.get_node("Relief").mesh.surface_get_arrays(0)
	var space = terrain.get_world_3d().direct_space_state
	var length: float = camera.route.get_baked_length()
	for name in ["Svetitskhoveli", "Jvari"]:
		var site: Node3D = terrain.get_node(name)
		var expected := Vector2(8.2662, 11.1296) if name == "Svetitskhoveli" else Vector2(1068.9911, 379.7737)
		var half_size := Vector2(74, 90) if name == "Svetitskhoveli" else Vector2(12, 10)
		if Vector2(site.position.x, site.position.z).distance_to(expected) > 0.01 or site.find_children("*", "MeshInstance3D", true, false).is_empty():
			push_error("Missing or misplaced landmark: " + name)
			quit(1)
			return
		for x in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				var ground: Vector3 = terrain.surface(expected + half_size * Vector2(x, z))
				if absf(ground.y - site.position.y) > 0.01:
					push_error("Uneven ground at " + name)
					quit(1)
					return
	for key in [KEY_1, KEY_2, KEY_SPACE, KEY_R]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		camera._unhandled_input(event)
		if key in [KEY_1, KEY_2]:
			var landmark: Node3D = terrain.get_node("Svetitskhoveli" if key == KEY_1 else "Jvari")
			var focus := landmark.position + Vector3.UP * (17.0 if key == KEY_1 else 7.0)
			if camera.global_basis.z.dot(camera.position.direction_to(focus)) > -0.999:
				push_error("Survey camera misses landmark")
				quit(1)
				return
		if not camera.position.is_finite() or (not camera.overview and camera.environment == null):
			push_error("Invalid survey view")
			quit(1)
			return
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	print("Normals ", normals.size(), " ", normals[100])
	for n in normals:
		if n.y < 0.5:
			push_error("Invalid normal")
			quit(1)
			return
	for step in range(ceili(length)+1):
		var point: Vector3 = terrain.surface(camera.route.sample_baked(minf(step, length)))
		var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 5, point + Vector3.DOWN * 5)
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty() or hit.position.distance_to(point) > 0.02:
			push_error("Terrain collision mismatch at %s" % point)
			quit(1)
			return
		if step == 0 or step == ceili(length):
			print("Endpoint altitude ", 400 + point.y)
	print("Route verified over ", length, " metres")
	terrain.queue_free()
	quit(0)
