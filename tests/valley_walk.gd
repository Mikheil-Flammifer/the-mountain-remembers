extends SceneTree
## Headless F5 traversal. Run with --fixed-fps 10 to batch physics steps.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	if path != "res://scenes/main/mtskheta.tscn":
		_fail("Unexpected F5 scene: " + path)
		return
	var game := (load(path) as PackedScene).instantiate()
	var progress := game.get_node("StoryProgress")
	progress.load_on_ready = false
	progress.save_path = "user://valley_walk_%s.json" % OS.get_process_id()
	root.add_child(game)
	current_scene = game
	for i in 25:
		await physics_frame
	var actor := game.get_node("Xizane") as CharacterBody3D
	var rig := actor.get_node("CameraRig") as Node3D
	if not actor.is_on_floor() or not actor.is_ancestor_of(root.get_camera_3d()):
		_fail("Expected grounded player and active third-person camera")
		return
	var spawn := actor.position
	for point in [Vector2(35, 218), Vector2(400, 70), Vector2(604, 493)]:
		if game.surface(point).y >= game.WATER:
			_fail("Missing riverbed at %s" % point)
			return
	actor.place_at(Vector3(35, game.WATER - 2, 218), 0.0)
	for i in 10:
		await physics_frame
	if actor.position.distance_to(spawn) > 0.5:
		_fail("Deep water recovery failed")
		return
	rig.capture_mouse()
	Input.action_press("move_forward")
	for goal in game.PATH:
		var frames := 0
		while true:
			var offset: Vector2 = goal - Vector2(actor.position.x, actor.position.z)
			if offset.length() < 0.7:
				break
			frames += 1
			if frames > 6000:
				_fail("Blocked on approach to %s at %s" % [goal, actor.position])
				return
			rig.rotation.y = atan2(-offset.x, -offset.y)
			await physics_frame
	Input.action_release("move_forward")
	if actor.position.distance_to(game.get_node("Jvari").position) > 25.0:
		_fail("Trail missed Jvari")
		return
	await preload("res://tests/valley_test_cleanup.gd").unload(game)
	print("Verified F5 spawn, deep water recovery and traversal from Svetitskhoveli to Jvari.")
	quit(0)


func _fail(message: String) -> void:
	Input.action_release("move_forward")
	push_error(message)
	quit(1)
