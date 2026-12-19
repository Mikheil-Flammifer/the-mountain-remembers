extends SceneTree
## Exercise starts, pace changes, stops at different gait phases and interruptions.
const PLAYER = preload("res://actors/player/player.tscn")
const Player = preload("res://actors/player/player.gd")
var _actor: Player
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10, 1, 60)
	collider.shape = box
	collider.position.y = -.5
	floor_body.add_child(collider)
	root.add_child(floor_body)
	_actor = PLAYER.instantiate()
	_actor.position.y = .1
	root.add_child(_actor)
	_actor.camera_rig.capture_mouse()
	await _ticks(24)
	Input.action_press("move_forward")
	var speeds := PackedFloat32Array()
	for tick in 18:
		await physics_frame
		speeds.append(-_actor.velocity.z)
	print("Start speeds ", speeds)
	_check(speeds[0] > .1 and speeds[0] < .27, "Immediate, softened first step")
	_check(speeds[4] - speeds[3] > speeds[0], "Build acceleration after starting")
	_check(is_equal_approx(speeds[-1], _actor.walk_speed), "Reach walk speed")
	Input.action_press("sprint")
	await _ticks(32)
	_check(is_equal_approx(-_actor.velocity.z, _actor.sprint_speed), "Reach sprint speed")
	var previous := _actor.visual_root.locomotion_blend
	Input.action_release("sprint")
	for tick in 28:
		await physics_frame
		var blend := _actor.visual_root.locomotion_blend
		_check(blend <= previous + .002 and blend >= _actor.walk_speed - .002, "Smooth return to walking")
		previous = blend
	Input.action_release("move_forward")
	await _ticks(36)
	for sprint in [false, true]:
		var max_gap := 0.0
		var max_distance := 0.0
		for offset in [0, 4, 8, 12, 16]:
			_actor.place_at(Vector3.UP * .05, 0.0)
			await _ticks(12)
			Input.action_press("move_forward")
			if sprint:
				Input.action_press("sprint")
			await _ticks(38 + offset)
			var start := _actor.position
			Input.action_release("move_forward")
			Input.action_release("sprint")
			for tick in 16:
				await physics_frame
				if _actor.velocity.is_zero_approx():
					break
			_check(absf(_actor.velocity.z) < .001, "Braking reaches zero")
			var stop := _actor.position
			max_distance = maxf(max_distance, start.distance_to(stop))
			await _ticks(6)
			var rig := _actor.visual_root.skeleton
			for foot in [&"left_foot", &"right_foot"]:
				var pose := rig.global_transform * rig.get_bone_global_pose(rig.find_bone(foot))
				for z in [-.20, .088]:
					max_gap = maxf(max_gap, absf((pose * Vector3(0, -.12, z)).y))
			await _ticks(14)
			_check(stop.distance_to(_actor.position) < .001, "No drift after stopping")
			_check(_actor.visual_root.locomotion_blend < .025, "Settle to idle")
		print("Sprint=", sprint, " max stopping distance ", max_distance, " max sole gap after 100 ms ", max_gap)
		_check(max_distance < (.53 if sprint else .20), "Keep stops responsive")
		_check(max_gap < .01, "Settle both soles within 100 ms")
	Input.action_press("move_forward")
	await _ticks(18)
	_actor.reset_to_spawn()
	Input.action_release("move_forward")
	_check(_actor.velocity.is_zero_approx() and _actor.visual_root.locomotion_blend == 0.0, "Reset clears both speeds")
	await _ticks(2)
	_check(_actor.visual_root.locomotion_blend == 0.0, "Reset clears residual blend velocity")
	if not _failed:
		print("PASS: acceleration, sprint changes, braking, foot settling and reset")
	quit(1 if _failed else 0)


func _ticks(count: int) -> void:
	for tick in count:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		_failed = true
