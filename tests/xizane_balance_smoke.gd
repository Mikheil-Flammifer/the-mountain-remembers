extends SceneTree
## World-space foot, hip and upper-body checks on the actual player rig.
const PLAYER = preload("res://actors/player/player.tscn")
const Player = preload("res://actors/player/player.gd")
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for slope in [0.0, 24.0, -24.0]:
		var ground := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(32, 1, 32)
		collider.shape = box
		collider.position.y = -.5
		ground.add_child(collider)
		ground.rotation_degrees.x = slope
		root.add_child(ground)
		var actor := PLAYER.instantiate() as Player
		actor.position.y = .25
		root.add_child(actor)
		actor.camera_rig.capture_mouse()
		await _ticks(48)
		await _orbit(actor, ground.global_basis.y, 1.0)
		await _orbit(actor, ground.global_basis.y, -1.0)
		await _walk(actor, slope)
		if slope == 0.0:
			await _movement_turn(actor)
		actor.queue_free()
		ground.queue_free()
		await physics_frame
	if not _failed:
		print("PASS: free camera orbit, movement-only facing, weight transfer and grade response")
	quit(1 if _failed else 0)


func _orbit(actor: Player, normal: Vector3, sign_yaw: float) -> void:
	var start := actor.position
	var rig := actor.visual_root.skeleton
	var yaw := actor.visual_root.rotation.y
	var feet := [_bone(rig, &"left_foot"), _bone(rig, &"right_foot")]
	var worst := 0.0
	for tick in 96:
		actor.camera_rig.rotation.y = yaw + sign_yaw * TAU * minf(1.0, tick / 72.0)
		await physics_frame
		_check(absf(angle_difference(yaw, actor.visual_root.rotation.y)) < .001, "Camera orbit changed idle facing")
		for side in 2:
			var pose := _bone(rig, &"left_foot" if side == 0 else &"right_foot")
			worst = maxf(worst, pose.origin.distance_to(feet[side].origin))
			var center := pose * Vector3(0, -.12, -.056)
			_check(absf(normal.dot(center)) < .004, "Camera orbit lifted a boot")
	_check(worst < .002 and actor.position.distance_to(start) < .002, "Camera orbit moved the stance")


func _walk(actor: Player, slope: float) -> void:
	Input.action_press("move_forward")
	await _ticks(28)
	var rig := actor.visual_root.skeleton
	var hips := rig.get_bone_global_pose(rig.find_bone(&"pelvis")).origin
	var pitch := rig.get_bone_global_pose(rig.find_bone(&"chest")).basis.get_euler().x
	var waist := rig.get_bone_pose_rotation(rig.find_bone(&"spine")).get_euler().x
	print("Slope ", slope, " pelvis ", hips, " chest pitch ", pitch)
	if slope > 0:
		_check(hips.z < -.01 and waist < -.12 and pitch < -.22, "Uphill posture needs forward weight")
	elif slope < 0:
		_check(hips.z > .015 and waist > .07 and pitch > .085, "Downhill posture needs braking stance")
	else:
		var loaded := [false, false]
		for tick in 40:
			await physics_frame
			var lateral := rig.get_bone_global_pose(rig.find_bone(&"pelvis")).origin.x
			for side in 2:
				var pose := _bone(rig, &"left_foot" if side == 0 else &"right_foot")
				var center := pose * Vector3(0, -.12, -.056)
				if absf(center.y) < .002 and lateral * (-1.0 if side == 0 else 1.0) > .028:
					loaded[side] = true
		_check(loaded[0] and loaded[1], "Walking must load both supporting legs")
	await _check_speed(actor, slope, actor.walk_speed)
	Input.action_press("sprint")
	await _ticks(30)
	await _check_speed(actor, slope, actor.sprint_speed)
	pitch = rig.get_bone_global_pose(rig.find_bone(&"chest")).basis.get_euler().x
	if slope != 0.0:
		_check(pitch < -.30 if slope > 0 else pitch > .035, "Sprint lost the slope lean")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _ticks(30)
	var stopped := actor.position
	await _ticks(12)
	_check(actor.position.distance_to(stopped) < .002, "Player slid after stopping")


func _check_speed(actor: Player, slope: float, base_speed: float) -> void:
	# Measure along the surface, including the vertical distance traveled.
	var start := actor.position
	await _ticks(24)
	var speed := start.distance_to(actor.position) * Engine.physics_ticks_per_second / 24.0
	var expected := base_speed * (1.25 if slope < 0 else 1.0)
	_check(absf(speed - expected) < .10, "Slope %s expected %s m/s, measured %s" % [slope, expected, speed])


func _movement_turn(actor: Player) -> void:
	actor.place_at(Vector3.UP * .02, 0.0)
	await _ticks(25)
	actor.camera_rig.rotation.y = PI * .5
	await _ticks(65)
	_check(absf(actor.visual_root.rotation.y) < .001, "Idle camera turn changed facing")
	Input.action_press("move_forward")
	var last := 0.0
	for tick in 32:
		await physics_frame
		var yaw := actor.visual_root.rotation.y
		_check(absf(angle_difference(last, yaw)) < deg_to_rad(10.01), "Movement turn snapped")
		last = yaw
	_check(absf(angle_difference(last, PI * .5)) < .02, "Player did not face actual travel")
	Input.action_release("move_forward")
	actor.camera_rig.rotation.y = -1.4
	await _ticks(52)
	_check(absf(angle_difference(last, actor.visual_root.rotation.y)) < .001, "Facing changed after release")
	actor._turn_toward_travel(Vector3.ZERO, 0.0, Vector3.BACK, 1.0 / 60.0)
	_check(absf(angle_difference(last, actor.visual_root.rotation.y)) < .001, "Blocked movement turned the player")
	actor.place_at(Vector3.UP * .02, -2.2)
	await _ticks(30)
	_check(absf(angle_difference(actor.visual_root.rotation.y, -2.2)) < .001, "Teleport facing was lost")


func _bone(rig: Skeleton3D, bone: StringName) -> Transform3D:
	return rig.global_transform * rig.get_bone_global_pose(rig.find_bone(bone))


func _ticks(count: int) -> void:
	for tick in count:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		_failed = true
