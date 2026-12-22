extends SceneTree
## Check the side trips off the Jvari trail with real camera-relative movement.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := (load("res://scenes/main/mtskheta.tscn") as PackedScene).instantiate()
	var progress := game.get_node("StoryProgress")
	progress.load_on_ready = false
	progress.save_path = "user://west_gate_%s.json" % OS.get_process_id()
	root.add_child(game)
	current_scene = game
	for i in 25:
		await physics_frame
	var player := game.get_node("Xizane") as CharacterBody3D
	var rig := player.get_node("CameraRig") as Node3D
	var street := game.get_node("WestGate") as StaticBody3D
	var space := street.get_world_3d().direct_space_state
	var eye := Vector3(-117,62,-5)
	# The light well stays open between the supporting pillars. The roof
	# beside it and the closed house on the lane should both be solid.
	for point in [eye, eye + Vector3.RIGHT * 1.6, Vector3(-91,62,-15)]:
		var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 7, point)
		var hit := space.intersect_ray(ray)
		if (hit.get("collider") == street) != (point != eye):
			push_error("Unexpected roof collision at %s" % point)
			quit(1)
			return
	rig.capture_mouse()
	Input.action_press("move_forward")
	var route := [Vector2(-57,-5),Vector2(-76,-5),Vector2(-76,-10.8),Vector2(-76,-5),
		Vector2(-92,-5),Vector2(-92,2),Vector2(-92,-5),Vector2(-109,-5),
		Vector2(-115.7,-5),Vector2(-115.7,-7.3),Vector2(-115.7,-5),
		Vector2(-109,-5),Vector2(-108,6),Vector2(-113,17),Vector2(-120,17),
		Vector2(-113,17),Vector2(-111,28),Vector2(-103,28)]
	for goal: Vector2 in route:
		var ticks := 0
		while true:
			var delta := goal - Vector2(player.position.x, player.position.z)
			if delta.length() < .43:
				break
			if ticks >= 720:
				push_error("Stuck at %s walking to %s" % [player.position, goal])
				quit(1)
				return
			rig.rotation.y = atan2(-delta.x, -delta.y)
			ticks += 1
			await physics_frame
	Input.action_release("move_forward")
	await preload("res://tests/valley_test_cleanup.gd").unload(game)
	print("Verified west gate yards, hall entry and exit, roof opening and south lane.")
	quit(0)
