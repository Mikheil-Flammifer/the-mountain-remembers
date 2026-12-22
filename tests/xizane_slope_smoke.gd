extends SceneTree
## Walk the real player over collision ramps and measure the soles in world space.
const PLAYER := preload("res://actors/player/player.tscn")
const Player = preload("res://actors/player/player.gd")

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for angles in [Vector2(10, 0), Vector2(19, 0), Vector2(-19, 0), Vector2(0, 16),
			Vector2(24, -9), Vector2(-24, 9), Vector2(32, 0), Vector2(-32, 0), Vector2(38, 0)]:
		await _ramp(angles)
	await _split_ground()
	if not _failed:
		print("PASS: Xizane uphill, downhill and cross-slope foot contact.")
	quit(1 if _failed else 0)


func _ramp(angles: Vector2) -> void:
	var floor_body := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(24, 1, 35)
	var collider := CollisionShape3D.new()
	collider.shape = box
	collider.position.y = -.5
	floor_body.add_child(collider)
	floor_body.rotation_degrees = Vector3(angles.x, 0, angles.y)
	root.add_child(floor_body)
	var normal := floor_body.global_basis.y
	var actor := PLAYER.instantiate() as Player
	actor.position = Vector3.UP * .25
	root.add_child(actor)
	actor.camera_rig.capture_mouse()
	var skel := actor.visual_root.skeleton
	var feet := [skel.find_bone(&"left_foot"), skel.find_bone(&"right_foot")]
	var hand := skel.find_bone(&"right_hand")
	var blade_clearance := INF
	for tick in 45:
		await physics_frame
	for foot in feet:
		var pose := skel.global_transform * skel.get_bone_global_pose(foot)
		_check(pose.basis.y.dot(normal) > .998, "Boot failed to bank at rest on %s" % angles)
		_check(absf(_gap(pose, normal)) < .012, "Idle contact off plane on %s" % angles)
	var start := actor.position
	var contacts := [0, 0]
	var max_flex := 0.0
	var previous_toes := [Vector3.ZERO, Vector3.ZERO]
	var planted := [false, false]
	var toe_travel := 0.0
	var toe_pairs := 0
	var worst := 0.0
	var peak := 0.0
	Input.action_press("move_forward")
	for tick in 145:
		await physics_frame
		# Tip offsets from the two sword meshes in tools/build_georgian_swords.gd.
		var grip := skel.global_transform * skel.get_bone_global_pose(hand)
		blade_clearance = minf(blade_clearance, normal.dot(grip * Vector3(0, -.794, 0)))
		blade_clearance = minf(blade_clearance, normal.dot(grip * Vector3(.112, -.794, 0)))
		if tick == 75:
			Input.action_press("sprint")
		if tick < 20:
			continue
		for side in 2:
			var pose := skel.global_transform * skel.get_bone_global_pose(feet[side])
			var gap := _gap(pose, normal)
			worst = minf(worst, gap)
			peak = maxf(peak, gap)
			if absf(gap) < .015:
				contacts[side] += 1
			if angles.x > 0.0:
				# Measure the boot relative to the shin, independent of ramp pitch.
				var flex := skel.get_bone_pose_rotation(feet[side]).get_euler().x
				max_flex = maxf(max_flex, flex)
				var toe := pose * Vector3(0, -.12, -.20)
				var touching := absf(normal.dot(toe)) < .001
				if touching and planted[side]:
					toe_travel += toe.distance_to(previous_toes[side])
					toe_pairs += 1
				previous_toes[side] = toe
				planted[side] = touching
	Input.action_release("sprint")
	Input.action_release("move_forward")
	print("Ramp ", angles, " travel ",actor.position - start," contacts ", contacts, " deepest ", worst, " swing ", peak)
	_check(start.z - actor.position.z > 5.0, "Did not traverse ramp")
	_check(contacts[0] >= 27 and contacts[1] >= 27, "Missing boot contact on %s" % angles)
	_check(worst >= -.012 and peak > .06, "Invalid boot clearance on %s" % angles)
	_check(blade_clearance > 0.0, "Sword tip below ramp on %s by %.3f m" % [angles, -blade_clearance])
	if angles.x > 0.0:
		var slip := toe_travel / maxi(1, toe_pairs)
		print("Uphill ankle flex (degrees) ", rad_to_deg(max_flex), " toe pairs ", toe_pairs, " mean slip (mm) ", slip * 1000.0)
		_check(max_flex < deg_to_rad(48.0), "Excessive uphill ankle bend on %s" % angles)
		_check(toe_pairs > 30 and slip < .002, "Uphill toe slides during heel lift on %s" % angles)
	actor.queue_free()
	floor_body.queue_free()
	await physics_frame


# Two horizontal treads under a single capsule. The floor normal alone
# cannot tell the rig which ankle must be lower.
func _split_ground() -> void:
	var floor_body := StaticBody3D.new()
	for side in [-1, 1]:
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2, 1, 5)
		collider.shape = box
		collider.position = Vector3(side, -.5 if side < 0 else -.61, 0)
		floor_body.add_child(collider)
	root.add_child(floor_body)
	var actor := PLAYER.instantiate() as Player
	actor.position = Vector3(-.03, .20, 0.0)
	root.add_child(actor)
	for tick in 45:
		await physics_frame
	var skel := actor.visual_root.skeleton
	for foot in [&"left_foot", &"right_foot"]:
		var pose := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(foot))
		var expected := 0.0 if foot == &"left_foot" else -.11
		_check(absf(_gap(pose, Vector3.UP) - expected) < .012, "Separate tread contact failed on %s" % foot)
	actor.place_at(Vector3(-1, .04, 0), PI)
	for tick in 25:
		await physics_frame
	for foot in [&"left_foot", &"right_foot"]:
		var pose := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(foot))
		_check(absf(_gap(pose, Vector3.UP)) < .012, "Stale platform offset after teleport")
	actor.queue_free()
	floor_body.queue_free()
	await physics_frame


func _gap(pose: Transform3D, normal: Vector3) -> float:
	var toe := pose * Vector3(0, -.12, -.20)
	var heel := pose * Vector3(0, -.12, .088)
	return minf(normal.dot(toe), normal.dot(heel))


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		_failed = true
