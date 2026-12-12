extends SceneTree
## Run with: godot --headless --path . --script res://tests/movement_smoke.gd
## Exercises the actual playable scene and collision course, without rendering.

const MAIN_SCENE := "res://scenes/main/main.tscn"
const Movement = preload("res://components/character_movement_component.gd")
const ACTIONS := [&"move_forward", &"move_backward", &"move_left", &"move_right", &"sprint", &"jump", &"reset_player"]
const RUN_TICKS := 36

var _player: CharacterBody3D
var _camera_rig: Node
var _spawn_position: Vector3
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_failures.append("Main scene could not be loaded.")
		_finish()
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	_player = scene.find_child("Xizane", true, false) as CharacterBody3D
	if _player == null:
		_failures.append("The playable main scene has no CharacterBody3D named Xizane.")
		_finish()
		return
	_camera_rig = _player.get_node_or_null("CameraRig")
	if not _player.has_method("reset_to_spawn") or _camera_rig == null or not _camera_rig.has_method("capture_mouse"):
		_failures.append("Player reset or camera input activation is unavailable.")
		_finish()
		return
	for action in ACTIONS:
		if not InputMap.has_action(action):
			_failures.append("Missing gameplay input action: %s" % action)
	if not _failures.is_empty():
		_finish()
		return
	_spawn_position = _player.global_position
	_camera_rig.call("capture_mouse")
	_check(await _wait_for_ground(90), "Xizane settles onto the actual course collision.")
	_check(_horizontal_distance(_player.global_position, _spawn_position) < 0.1, "Idle spawn does not drift horizontally.")

	var walk := await _measure_run(false, false)
	_check(walk["distance"] > 1.0, "Forward input produces meaningful world-space movement.")
	_check(walk["speed"] > 0.5, "Forward movement reaches a nonzero horizontal speed.")

	var sprint := await _measure_run(true, false)
	_check(sprint["distance"] > walk["distance"] * 1.2, "Sprint travels farther than walking over the same physics interval.")

	var diagonal := await _measure_run(false, true)
	_check(diagonal["speed"] <= walk["speed"] * 1.08, "Diagonal input does not provide an unintended speed boost.")
	_check(diagonal["speed"] >= walk["speed"] * 0.85, "Diagonal movement remains responsive.")
	_check(absf(diagonal["offset_x"]) > 0.3 and absf(diagonal["offset_z"]) > 0.3, "Diagonal input moves along both ground axes.")

	await _check_ground_response()
	var short_jump := await _check_jump(false)
	var full_jump := await _check_jump(true)
	_check(full_jump > short_jump + 0.2, "Holding jump produces a higher arc than tapping.")
	await _check_air_momentum()
	await _check_buffered_jump()
	await _check_ledge_jump()
	await _check_released_controls()
	await _check_ramp()
	await _check_wall()
	await _check_camera_retraction()
	await _check_fall_recovery()
	await _check_standalone_movement()
	print("Measured displacement over %d physics ticks: walk=%.2f m, sprint=%.2f m, diagonal=%.2f m" % [RUN_TICKS, walk["distance"], sprint["distance"], diagonal["distance"]])
	_finish()


func _check_standalone_movement() -> void:
	var fixture := Node3D.new()
	fixture.position = Vector3(200.0, 0.0, 200.0)
	var floor_body := StaticBody3D.new()
	floor_body.position.y = -0.25
	_add_box(floor_body, Vector3(12.0, 0.5, 12.0))
	fixture.add_child(floor_body)
	var body := CharacterBody3D.new()
	body.position.y = 0.5
	_add_box(body, Vector3(0.5, 0.5, 0.5))
	var movement := Movement.new()
	body.add_child(movement)
	fixture.add_child(body)
	root.add_child(fixture)
	var delta := 1.0 / Engine.physics_ticks_per_second
	for _tick in range(24):
		await physics_frame
		movement.step(delta, Vector3.ZERO, 0.0)
	_check(movement.is_grounded(), "A basic body with the shared movement component lands on its own floor.")
	for _tick in range(18):
		await physics_frame
		movement.step(delta, Vector3.RIGHT, 2.0)
	_check(body.position.x > 0.3, "An externally supplied direction moves a body with no player controller.")
	await physics_frame
	var jump_requests := [0]
	var deny_jump := func() -> bool:
		jump_requests[0] += 1
		return false
	var denied := not movement.step(delta, Vector3.ZERO, 0.0, true, true, false, deny_jump)
	_check(denied and jump_requests[0] == 1 and movement.is_grounded(), "A controller can reject a valid takeoff exactly once.")
	movement.reset_motion()
	_check(not movement.is_grounded(), "Reset invalidates the previous slide's floor contact.")
	await physics_frame
	movement.step(delta, Vector3.ZERO, 0.0)
	await physics_frame
	_check(movement.step(delta, Vector3.ZERO, 0.0, true, true) and body.velocity.y > 0.0,
		"A plain body can jump using commands without stamina or input dependencies.")
	movement.reset_motion()
	_check(body.velocity.is_zero_approx(), "Reset clears motion after takeoff.")
	fixture.queue_free()


func _add_box(body: PhysicsBody3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)


func _measure_run(sprinting: bool, diagonal: bool) -> Dictionary:
	await _reset_fixture()
	var start := _player.global_position
	Input.action_press(&"move_forward")
	if sprinting:
		Input.action_press(&"sprint")
	if diagonal:
		Input.action_press(&"move_right")
	await _physics_ticks(RUN_TICKS)
	var offset := _player.global_position - start
	var result := {
		"distance": Vector2(offset.x, offset.z).length(),
		"speed": Vector2(_player.velocity.x, _player.velocity.z).length(),
		"offset_x": offset.x,
		"offset_z": offset.z,
	}
	_release_actions()
	return result


func _check_ground_response() -> void:
	await _reset_fixture()
	Input.action_press(&"move_forward")
	await _physics_ticks(1)
	_check(_player.velocity.z < -0.1 and _player.velocity.z > -1.0, "Movement starts immediately with gradual acceleration.")
	await _physics_ticks(15)
	Input.action_release(&"move_forward")
	Input.action_press(&"move_backward")
	await _physics_ticks(1)
	_check(_player.velocity.z < 0.0, "A reversal brakes forward motion before moving backward.")
	await _physics_ticks(10)
	_check(_player.velocity.z > 0.5, "A reversal responds quickly.")
	Input.action_release(&"move_backward")
	await _physics_ticks(8)
	_check(absf(_player.velocity.z) < 0.01, "Releasing grounded movement brings the player to a full stop.")


func _check_jump(hold_jump: bool) -> float:
	await _reset_fixture()
	var stats := _player.get_node("PlayerStats")
	var stamina_before: float = stats.get("stamina")
	var ground_height := _player.global_position.y
	var peak_height := ground_height
	var left_ground := false
	var landed := false
	Input.action_press(&"jump")
	for tick in range(120):
		await _physics_ticks(1)
		peak_height = maxf(peak_height, _player.global_position.y)
		if not _player.is_on_floor() and not left_ground:
			left_ground = true
			_check(is_equal_approx(float(stats.get("stamina")), stamina_before - 15.0), "Ground jump consumes 15 stamina exactly once.")
		if not hold_jump and tick == 2:
			Input.action_release(&"jump")
		if left_ground and _player.is_on_floor():
			landed = true
			break
	Input.action_release(&"jump")
	_check(left_ground and peak_height - ground_height > 0.3, "Jump leaves the ground and produces visible height.")
	_check(landed and absf(_player.global_position.y - ground_height) < 0.15, "Jump returns to the same floor under gravity.")
	return peak_height - ground_height


func _check_air_momentum() -> void:
	await _reset_fixture()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _physics_ticks(20)
	Input.action_press(&"jump")
	await _physics_ticks(2)
	var takeoff_speed := _player.velocity.z
	_release_actions()
	await _physics_ticks(6)
	_check(not _player.is_on_floor() and takeoff_speed < -4.0, "A sprint jump leaves the ground at running speed.")
	_check(absf(_player.velocity.z - takeoff_speed) < 0.05, "Releasing movement in the air preserves takeoff momentum.")
	Input.action_press(&"move_right")
	await _physics_ticks(6)
	_check(not _player.is_on_floor() and _player.velocity.x > 0.2 and _player.velocity.z < -3.0, "Air steering adjusts the jump gradually.")
	_release_actions()


func _check_buffered_jump() -> void:
	await _reset_fixture()
	var stats := _player.get_node("PlayerStats")
	stats.call("update_stamina", 10.0, false, false)
	var before: float = stats.get("stamina")
	var floor_y := _player.global_position.y
	_player.call("place_at", _spawn_position + Vector3.UP, 0.0)
	for _tick in range(45):
		await _physics_ticks(1)
		if not _player.is_on_floor() and _player.global_position.y < floor_y + 0.20:
			break
	_check(not _player.is_on_floor() and _player.velocity.y < 0.0, "Buffer test presses jump just before landing.")
	Input.action_press(&"jump")
	await _physics_ticks(1)
	Input.action_release(&"jump")
	_check(float(stats.get("stamina")) >= before, "Buffering a jump in the air spends no stamina yet.")
	await _physics_ticks(7)
	_check(not _player.is_on_floor() and _player.velocity.y > 0.0, "A buffered tap jumps on landing.")
	_check(is_equal_approx(float(stats.get("stamina")), before - 15.0), "A buffered jump spends stamina once on takeoff.")


func _check_ledge_jump() -> void:
	await _reset_fixture()
	# The south edge of the course floor is open at Z = 16.
	_player.call("place_at", Vector3(0.0, 0.1, 15.0), 0.0)
	_check(await _wait_for_ground(60), "Ledge approach begins on the course floor.")
	Input.action_press(&"move_backward")
	for _tick in range(45):
		await _physics_ticks(1)
		if not _player.is_on_floor():
			break
	_check(not _player.is_on_floor(), "The player steps off the course edge before the jump input.")
	Input.action_press(&"jump")
	await _physics_ticks(2)
	_check(_player.velocity.y > 0.0 and not _player.is_on_floor(), "A jump just after leaving the ledge uses the grace window.")
	_release_actions()


func _check_fall_recovery() -> void:
	await _reset_fixture()
	_player.global_position = Vector3(_spawn_position.x + 4.0, -30.0, _spawn_position.z)
	_player.velocity = Vector3(0.0, -10.0, 0.0)
	_player.reset_physics_interpolation()
	await _physics_ticks(3)
	var recovered := await _wait_for_ground(90)
	_check(recovered and _horizontal_distance(_player.global_position, _spawn_position) < 0.15, "Falling out of the course returns Xizane to the authored spawn.")
	_check(absf(_player.global_position.y - _spawn_position.y) < 0.3, "Fall recovery restores the original ground level.")


func _check_ramp() -> void:
	await _reset_fixture()
	_player.global_position = Vector3(0.0, 0.1, -1.0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _physics_ticks(3)
	_check(await _wait_for_ground(60), "Ramp approach begins on the course floor.")
	Input.action_press(&"move_forward")
	await _physics_ticks(150)
	Input.action_release(&"move_forward")
	_check(_player.global_position.y > 1.7 and _player.global_position.z < -7.5, "Walking climbs the actual sloped ramp to its raised platform.")
	_check(_player.is_on_floor(), "Xizane remains grounded at the top of the ramp.")


func _check_released_controls() -> void:
	await _reset_fixture()
	Input.action_press(&"move_forward")
	await _physics_ticks(18)
	_camera_rig.call("release_mouse")
	var stopped_at := _player.global_position
	Input.action_press(&"jump")
	Input.action_press(&"reset_player")
	await _physics_ticks(3)
	_check(_horizontal_distance(_player.global_position, stopped_at) < 0.03, "Releasing controls stops horizontal movement despite held inputs.")
	_check(absf(_player.global_position.y - stopped_at.y) < 0.1, "Jump and reset inputs are inactive while controls are released.")
	_release_actions()
	_camera_rig.call("capture_mouse")


func _check_wall() -> void:
	await _reset_fixture()
	_player.global_position = Vector3(-9.0, 0.1, -21.0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _physics_ticks(3)
	_check(await _wait_for_ground(60), "Wall approach begins on the course floor.")
	Input.action_press(&"move_forward")
	await _physics_ticks(60)
	Input.action_release(&"move_forward")
	_check(_player.global_position.z < -22.5, "Xizane reaches the north boundary wall.")
	_check(_player.is_on_wall() and _player.global_position.z > -23.3, "The actual wall blocks the player capsule under continued forward input.")


func _check_camera_retraction() -> void:
	await _reset_fixture()
	_player.global_position = Vector3(-9.0, 0.1, -21.0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _physics_ticks(3)
	var arm := _player.get_node_or_null("CameraRig/Pitch/SpringArm3D") as SpringArm3D
	if arm == null:
		_failures.append("The player camera has no SpringArm3D collision arm.")
		return
	# This verifies the sphere sweep, not rendered camera framing or clipping.
	var rig := _camera_rig as Node3D
	rig.rotation.y = PI
	await _physics_ticks(4)
	var blocked_length := arm.get_hit_length()
	_check(blocked_length > 0.0 and blocked_length < arm.spring_length - 0.1, "Camera spring-arm physics retracts before the north wall.")
	rig.rotation.y = 0.0
	await _physics_ticks(4)
	var clear_length := arm.get_hit_length()
	_check(absf(clear_length - arm.spring_length) < 0.05, "Camera spring-arm physics restores its intended distance when unobstructed.")
	print("Camera sphere sweep: blocked=%.2f m, clear=%.2f m, intended=%.2f m" % [blocked_length, clear_length, arm.spring_length])


func _reset_fixture() -> void:
	_release_actions()
	_player.call("reset_to_spawn")
	_camera_rig.call("capture_mouse")
	# Allow the teleported body's floor/contact state to refresh before input.
	await _physics_ticks(3)
	_check(await _wait_for_ground(90), "Scenario reset reaches grounded spawn.")


func _wait_for_ground(max_ticks: int) -> bool:
	for _tick in range(max_ticks):
		await _physics_ticks(1)
		if _player.is_on_floor():
			return true
	return false


func _physics_ticks(count: int) -> void:
	for _tick in range(count):
		await physics_frame
		# physics_frame fires before _physics_process; inspect after it completes.
		await process_frame


func _horizontal_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _release_actions() -> void:
	for action in ACTIONS:
		Input.action_release(action)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish() -> void:
	_release_actions()
	if _failures.is_empty():
		print("PASS: movement integration smoke (spawn, walk, sprint, diagonal speed, braking/reversal, jump arcs and timing, air momentum, released controls, ramp, wall, camera sweep, fall recovery).")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
		quit(1)
