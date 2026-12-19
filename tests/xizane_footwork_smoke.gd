extends SceneTree
## Measure real bone positions against collision geometry in world space.
const PLAYER = preload("res://actors/player/player.tscn")
const Player = preload("res://actors/player/player.gd")
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ground := StaticBody3D.new()
	_box(ground, Vector3(40, 1, 50), Vector3.DOWN * .5)
	# A narrow raised stone under only the left midsole.
	_box(ground, Vector3(.15, .075, .09), Vector3(-.11, .0375, -.056))
	root.add_child(ground)
	var actor := PLAYER.instantiate() as Player
	actor.position.y = .24
	root.add_child(actor)
	actor.camera_rig.capture_mouse()
	await _ticks(48)
	var left := _foot(actor, 0) * Vector3(0, -.12, -.056)
	var right := _foot(actor, 1) * Vector3(0, -.12, -.056)
	print("Stone sole heights ", left.y, " / ", right.y)
	_check(absf(left.y - .075) < .008 and absf(right.y) < .008, "Independent midsole support")
	actor.place_at(Vector3(4, .1, 0), 0)
	await _ticks(30)
	Input.action_press("move_forward")
	await _ticks(20)
	var last := [Vector3.ZERO, Vector3.ZERO]
	var planted := [false, false]
	var pairs := 0
	var slip := 0.0
	for tick in 152:
		await physics_frame
		if tick == 50:
			Input.action_press("sprint")
		if tick == 100:
			Input.action_release("sprint")
		for side in 2:
			var pose := _foot(actor, side)
			var center := pose * Vector3(0, -.12, -.056)
			var flat := absf(center.y) < .002 and pose.basis.y.y > .99998
			if flat and planted[side]:
				slip += center.distance_to(last[side])
				pairs += 1
			last[side] = center
			planted[side] = flat
	Input.action_release("move_forward")
	print("Full sole pairs ", pairs, " mean world slip (mm) ", 1000.0 * slip / maxi(1, pairs))
	_check(pairs > 22 and slip / maxi(1, pairs) < .0015, "Planted boot slides during speed changes")
	await _ticks(48)
	Input.action_press("jump")
	await _ticks(5)
	Input.action_release("jump")
	var landed := false
	for tick in 90:
		await physics_frame
		if actor.movement.is_grounded():
			var low := INF
			for side in 2:
				var pose := _foot(actor, side)
				for z in [-.20, .088]:
					low = minf(low, (pose * Vector3(0, -.12, z)).y)
			print("Landing sole gap (mm) ", 1000.0 * low)
			_check(absf(low) < .012, "First grounded tick needs sole contact")
			landed = true
			break
	_check(landed, "Jump returned to floor")
	actor.queue_free()
	ground.queue_free()
	await physics_frame
	if not _failed:
		print("PASS: stone support, planted feet and landing")
	quit(1 if _failed else 0)


func _box(body: StaticBody3D, size: Vector3, center: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	collider.position = center
	body.add_child(collider)


func _foot(actor: Player, side: int) -> Transform3D:
	var rig := actor.visual_root.skeleton
	var index := rig.find_bone(&"left_foot" if side == 0 else &"right_foot")
	return rig.global_transform * rig.get_bone_global_pose(index)


func _ticks(count: int) -> void:
	for tick in count:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		push_error(message)
