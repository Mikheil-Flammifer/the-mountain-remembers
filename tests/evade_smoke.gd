extends SceneTree
## Exercises physical evade input on the authored courtyard, with an isolated journal.

const MAIN = preload("res://scenes/main/main.tscn")
const Player = preload("res://actors/player/player.gd")
const DRILL_APPROACH := Vector3(-9.75, 0.03, 5.45)
const CLEAR_GROUND := Vector3(0.0, 0.03, 9.6)
const EVADE_COST := 22.0
const EVADE_SPEED := 8.5

var _scene: Node3D
var _player: Player
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var directory := ProjectSettings.globalize_path("user://evade_smoke_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		push_error("Cannot create the isolated evade save directory.")
		quit(1)
		return
	_scene = MAIN.instantiate()
	var progress := _scene.get_node("StoryProgress")
	progress.save_path = directory.path_join("journal.json")
	root.add_child(_scene)
	current_scene = _scene
	_player = _scene.get_node("Xizane")
	_player.camera_rig.capture_mouse()
	await _check_drill_retreat()
	await _check_committed_direction()
	await _check_rejected_inputs()
	await _check_wall()
	_check(not FileAccess.file_exists(progress.save_path), "Evading and practice damage do not save story progress.")
	current_scene = null
	_scene.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(filename))
	DirAccess.remove_absolute(directory)
	for failure in _failures:
		push_error("FAIL: " + failure)
	if _failures.is_empty():
		print("PASS: evade (physical V, real drill miss, fixed direction, one stamina spend, no invulnerability, action gates, and course collision).")
	quit(0 if _failures.is_empty() else 1)


func _check_drill_retreat() -> void:
	await _position_player(DRILL_APPROACH)
	var drill := _scene.get_node("ShieldDrill")
	_player.interaction.refresh_target()
	_check(_player.interaction.get_current_target() == drill.get_node("InteractionTarget"), "The actual drill can be selected from the approach.")
	var before := _player.global_position
	var health := _player.stats.health
	var stamina := _player.stats.stamina
	_key(KEY_E, true)
	await _ticks(2)
	_key(KEY_E, false)
	_check(drill.get("cue") == &"windup", "Physical E starts the authored drill's wind-up.")
	_key(KEY_V, true)
	await _ticks(2)
	_check(_player.is_evading() and is_equal_approx(_player.stats.stamina, stamina - EVADE_COST), "Physical V starts one step and charges 22 stamina.")
	_check(absf(_player.velocity.z - EVADE_SPEED) <= 0.15, "Without movement input, V moves camera-backward at 8.5 m/s.")
	var elapsed := 2
	while _player.is_evading() and elapsed < 24:
		await _ticks(1)
		elapsed += 1
	var end := _player.global_position
	var duration := float(elapsed) / Engine.physics_ticks_per_second
	_check(not _player.is_evading() and absf(duration - 0.24) < 0.055,
		"The step completes in about 0.24 seconds.")
	_check(end.z - before.z > 1.65 and end.z - before.z < 2.35 and absf(end.x - before.x) < 0.08,
		"The retreat stays camera-backward and covers the expected distance.")
	await _ticks(12)
	_check(_planar_distance(_player.global_position, end) < 0.07 and _planar_velocity() < 0.08,
		"Holding V after the step adds no repeat or residual drift.")
	_check(is_equal_approx(_player.stats.stamina, stamina - EVADE_COST), "Holding V spends no second stamina charge.")
	for _tick in range(80):
		if drill.get("cue") in [&"missed", &"hit", &"blocked"]:
			break
		await _ticks(1)
	_key(KEY_V, false)
	_check(drill.get("cue") == &"missed" and _player.stats.health == health,
		"The committed practice swing plays through and misses the retreating player.")
	_check(_planar_distance(_player.global_position, end) < 0.07, "V remains single-use for the entire held press.")


func _check_committed_direction() -> void:
	await _position_player(CLEAR_GROUND)
	var before := _player.global_position
	_key(KEY_D, true)
	_key(KEY_V, true)
	await _ticks(2)
	_check(_player.is_evading() and _player.velocity.x > 8.0, "Holding D with V starts a rightward step.")
	var health := _player.stats.health
	_player.receive_hit(6.0)
	_check(_player.stats.health == health - 6.0, "An ordinary hit can deal damage during the evasive step.")
	_key(KEY_D, false)
	_key(KEY_S, true)
	await _ticks(6)
	_key(KEY_S, false)
	_key(KEY_V, false)
	_check(_player.is_evading() and _player.velocity.x > 8.0 and absf(_player.velocity.z) < 0.12,
		"Changing the movement key during the step does not change its committed direction.")
	await _ticks(18)
	_check(not _player.is_evading() and _player.global_position.x - before.x > 1.65
		and absf(_player.global_position.z - before.z) < 0.12, "The locked rightward step finishes without steering or lingering motion.")


func _check_rejected_inputs() -> void:
	await _position_player(CLEAR_GROUND)
	var stamina := _player.stats.stamina
	_key(KEY_Q, true)
	await _ticks(2)
	_check(_player.stats.guarding, "The shipped shield enters guard through Q.")
	await _tap(KEY_V)
	_check(not _player.is_evading() and _player.stats.stamina == stamina, "Guarding rejects V without spending stamina.")
	_key(KEY_Q, false)
	await _tap(KEY_J)
	var story := _scene.get_node("StorySession")
	_check(story.get_mode() == &"journal" and _player.camera_rig.is_modal_blocked(), "Physical J claims the actual gameplay gate.")
	await _tap(KEY_V)
	_check(not _player.is_evading() and _player.stats.stamina == stamina, "The journal blocks an evade request without spending stamina.")
	await _tap(KEY_ESCAPE)
	_check(story.get_mode().is_empty() and _player.camera_rig.is_control_active(), "The journal still closes and restores controls.")

	_player.place_at(CLEAR_GROUND + Vector3.UP * 2.0, 0.0)
	await _ticks(2)
	_check(not _player.is_on_floor(), "The airborne fixture stays above the ground.")
	await _tap(KEY_V)
	_check(not _player.is_evading() and _player.stats.stamina == stamina, "An airborne attempt spends no stamina.")

	await _position_player(CLEAR_GROUND)
	_check(_player.stats.spend_stamina(_player.stats.stamina - 10.0), "The fixture can lower stamina below the step cost.")
	await _tap(KEY_V)
	_check(not _player.is_evading() and _player.stats.stamina == 10.0, "Insufficient stamina rejects V without draining the remainder.")


func _check_wall() -> void:
	var wall := _scene.get_node("Course/WestBoundary") as StaticBody3D
	var collision := wall.get_node("Collision") as CollisionShape3D
	var shape := collision.shape as BoxShape3D
	var inner_face := collision.global_position.x + shape.size.x * 0.5
	await _position_player(Vector3(inner_face + 0.9, 0.03, -2.0))
	var start_x := _player.global_position.x
	_key(KEY_A, true)
	_key(KEY_V, true)
	await _ticks(2)
	_check(_player.is_evading(), "The step is accepted before reaching the authored wall.")
	_key(KEY_A, false)
	_key(KEY_V, false)
	await _ticks(20)
	_check(not _player.is_evading() and _player.global_position.x < start_x - 0.25
		and _player.global_position.x >= inner_face + 0.26 and _planar_velocity() < 0.08,
		"The authored wall stops the quick step, with capsule clearance and no residual velocity.")


func _position_player(position: Vector3) -> void:
	_player.place_at(position, 0.0)
	_player.stats.stamina = _player.stats.max_stamina()
	await _ticks(14)
	_check(_player.is_on_floor(), "The player is grounded at the test position.")


func _planar_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _planar_velocity() -> float:
	return Vector2(_player.velocity.x, _player.velocity.z).length()


func _tap(code: Key) -> void:
	_key(code, true)
	await _ticks(2)
	_key(code, false)
	await _ticks(2)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for _tick in count:
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
