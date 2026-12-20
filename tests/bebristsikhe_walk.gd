extends SceneTree
## Run headless with --fixed-fps 10 after importing the project.

var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func _run() -> void:
	var scene := preload("res://world/mtskheta/bebristsikhe_exterior.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 25:
		await physics_frame
	var player := scene.get_node("Xizane") as CharacterBody3D
	var rig := player.get_node("CameraRig") as Node3D
	var start := player.position
	var fort := scene.get_node("Bebristsikhe") as Node3D
	_check(player.is_on_floor() and start.distance_to(Vector3.BACK * 48) < .25,
		"Preview must start outside the lower gate")
	_check(root.get_camera_3d().is_position_in_frustum(Vector3.UP * 8), "Camera faces away")
	var close: MeshInstance3D = fort.get_node("Masonry/Citadel")
	var far: MeshInstance3D = fort.get_node("Masonry/Skyline")
	_check(close.material_override == far.material_override and close.material_override != null,
		"Missing shared masonry")
	_check(close.visibility_range_end == far.visibility_range_begin and close.custom_aabb == far.custom_aabb,
		"Distance bands disagree")
	for mesh in [close, far]:
		_check(mesh.custom_aabb.encloses(mesh.mesh.get_aabb()), "Culling bounds clip fortress")
		_check(mesh.mesh.get_surface_count() == 1, "Expected one surface per band")
	_check(far.mesh.get_faces().size() < 6000, "Distant model exceeds 2000 triangles")
	var space := player.get_world_3d().direct_space_state
	for z: float in [10.8,26.0]:
		var center := Vector3(0, 4.3 if z < 15 else 1.5, z)
		for x: float in [0.0, 2.75]:
			var p := center + Vector3.RIGHT*x
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.BACK*2, p + Vector3.FORWARD*2, 1))
			_check(hit.is_empty() == (x == 0.0), "Invalid opening or pier at %s" % p)
	rig.capture_mouse()
	Input.action_press("move_forward")
	for i in 25 * Engine.physics_ticks_per_second:
		if player.position.z <= .35:
			break
		await physics_frame
	Input.action_release("move_forward")
	for i in 25:
		await physics_frame
	_check(player.is_on_floor() and player.position.distance_to(Vector3.UP * 3.07) < 1.0,
		"Expected player in upper court, got %s" % player.position)
	Input.action_press("reset_player")
	for i in 2:
		await physics_frame
	Input.action_release("reset_player")
	for i in 20:
		await physics_frame
	_check(player.position.distance_to(start)<.25, "Reset must return to F6 start")
	scene.queue_free()
	await process_frame
	if not failed:
		print("PASS Bebristsikhe LODs, standalone spawn, both gates, upper court and reset")
	quit(1 if failed else 0)
