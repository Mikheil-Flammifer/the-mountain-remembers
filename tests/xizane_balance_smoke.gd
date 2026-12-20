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
		await _pivot(actor, ground.global_basis.y, 1.0)
		await _pivot(actor, ground.global_basis.y, -1.0)
		await _walk(actor, slope)
		if slope == 0.0:
			await _interrupt(actor)
		actor.queue_free()
		ground.queue_free()
		await physics_frame
	if not _failed:
		print("PASS: standing steps, head lead, weight transfer and grade response")
	quit(1 if _failed else 0)


func _pivot(actor: Player, normal: Vector3, sign_yaw: float) -> void:
	var start := actor.position
	var rig := actor.visual_root.skeleton
	var yaw := actor.visual_root.rotation.y
	actor.camera_rig.rotation.y = yaw + sign_yaw * .5
	await _ticks(10)
	_check(absf(angle_difference(yaw, actor.visual_root.rotation.y)) < .001, "Small camera movement rotated the player")
	actor.camera_rig.rotation.y = yaw + sign_yaw * PI * .5
	var peak := [0.0, 0.0]
	var support_gap := 0.0
	var slide := 0.0
	var previous := [Vector3.ZERO, Vector3.ZERO]
	var planted := [false, false]
	var weighted := [false, false]
	var led := false
	for tick in 64:
		await physics_frame
		var chest := _bone(rig, &"chest").basis.get_euler().y
		var head := _bone(rig, &"head").basis.get_euler().y
		var hips := _bone(rig, &"pelvis")
		if sign_yaw * angle_difference(chest, head) > .04 and sign_yaw * angle_difference(hips.basis.get_euler().y, chest) > .035:
			led = true
		var nearest := INF
		for side in 2:
			var pose := _bone(rig, &"left_foot" if side == 0 else &"right_foot")
			var center := pose * Vector3(0, -.12, -.056)
			var gap := normal.dot(center)
			nearest = minf(nearest, gap)
			peak[side] = maxf(peak[side], gap)
			var loaded := absf(gap) < .001
			if loaded and planted[side]:
				slide = maxf(slide, center.distance_to(previous[side]))
			previous[side] = center
			planted[side] = loaded
			var shift := rig.get_bone_global_pose(rig.find_bone(&"pelvis")).origin.x
			if gap > .035 and shift * (1.0 if side == 0 else -1.0) > .022:
				weighted[side] = true
		support_gap = maxf(support_gap, absf(nearest))
	print("Turn ", sign_yaw, " lift ", peak, " worst support gap ", support_gap, " slide ", slide)
	_check(led, "Head and shoulders must lead hip rotation")
	_check(weighted[0] and weighted[1], "Weight must move off the swinging leg")
	_check(peak[0] > .04 and peak[1] > .04 and support_gap < .004, "Alternate feet with one boot grounded")
	_check(slide < .004, "Support foot slips during pivot")
	_check(actor.position.distance_to(start) < .003, "Stationary turn displaced collision body")
	_check(absf(angle_difference(actor.visual_root.rotation.y, actor.camera_rig.rotation.y)) < .01, "Turn did not finish")


func _walk(actor: Player, slope: float) -> void:
	Input.action_press("move_forward")
	await _ticks(28)
	var rig := actor.visual_root.skeleton
	var hips := rig.get_bone_global_pose(rig.find_bone(&"pelvis")).origin
	var pitch := rig.get_bone_global_pose(rig.find_bone(&"chest")).basis.get_euler().x
	print("Slope ", slope, " pelvis ", hips, " chest pitch ", pitch)
	if slope > 0:
		_check(hips.z < -.01 and pitch < -.13, "Uphill posture needs forward weight")
	elif slope < 0:
		_check(hips.z > .015 and pitch > .015, "Downhill posture needs braking stance")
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
	Input.action_release("move_forward")


func _interrupt(actor: Player) -> void:
	actor.place_at(Vector3.UP * .02, 0.0)
	await _ticks(25)
	actor.camera_rig.rotation.y = 1.5
	await _ticks(8)
	var partial := actor.visual_root.rotation.y
	_check(partial > .01, "Turn should be in progress")
	actor.camera_rig.release_mouse()
	await _ticks(16)
	_check(absf(actor.visual_root.rotation.y - partial) < .001, "Released controls continued turning")
	actor.camera_rig.capture_mouse()
	await _ticks(16)
	_check(absf(actor.visual_root.rotation.y - partial) < .001, "Old turn resumed on recapture")
	actor.camera_rig.rotation.y = -1.4
	await _ticks(8)
	var origin := actor.position
	Input.action_press("move_forward")
	await _ticks(12)
	Input.action_release("move_forward")
	_check(actor.position.distance_to(origin) > .1, "Turn blocked new movement")
	await _ticks(36)
	actor.camera_rig.rotation.y = .6
	await _ticks(8)
	actor.place_at(Vector3.UP * .02, -2.2)
	await _ticks(30)
	_check(absf(angle_difference(actor.visual_root.rotation.y, -2.2)) < .001, "Turn persisted after teleport")


func _bone(rig: Skeleton3D, bone: StringName) -> Transform3D:
	return rig.global_transform * rig.get_bone_global_pose(rig.find_bone(bone))


func _ticks(count: int) -> void:
	for tick in count:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		_failed = true
