extends SceneTree
## Runs the real main scene, physical input, and the placed practice target.

const MAIN = preload("res://scenes/main/main.tscn")
const CURVED = preload("res://items/definitions/georgian_curved_sword.tres")
const Health = preload("res://components/health_component.gd")

var _scene: Node3D
var _player: CharacterBody3D
var _health: Health
var _stats: Node
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var test_dir := "user://sword_attack_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_check(DirAccess.make_dir_recursive_absolute(test_dir) == OK, "The isolated test directory is writable.")
	_scene = MAIN.instantiate()
	_scene.get_node("StoryProgress").save_path = test_dir.path_join("journal.json")
	root.add_child(_scene)
	current_scene = _scene
	_player = _scene.get_node("Xizane")
	_player.get_node("CameraRig").capture_mouse()
	_health = _scene.get_node("PracticeTarget/HealthComponent")
	_stats = _player.get_node("PlayerStats")
	await _approach(5.33)
	var journal := _scene.get_node("StorySession")
	_check(journal.open_journal(), "Journal opens over the attack test.")
	await _swing()
	_check(_health.current_health == 60.0 and _stats.stamina == 100.0, "The journal prevents both hits and stamina spending.")
	journal.close_modal()
	await _ticks(6)
	_set_attack(true)
	await _ticks(2)
	_set_attack(false)
	_check(journal.open_journal(), "Opening the journal interrupts a swing in progress.")
	await _ticks(20)
	_check(_health.current_health == 60.0, "An interrupted wind-up cannot deal damage after the modal opens.")
	journal.close_modal()
	await _ticks(6)

	_stats.stamina = 1.0
	await _swing()
	_check(_health.current_health == 60.0, "Without enough stamina there is no attack.")
	_stats.stamina = 100.0
	await _approach(6.7)
	await _swing()
	_check(_health.current_health == 60.0, "A sword cannot reach the target from too far away.")

	await _approach(5.33)
	var barrier := _make_barrier()
	_scene.add_child(barrier)
	await _ticks(4)
	await _swing()
	_check(_health.current_health == 60.0, "A wall blocks the sword's hit.")
	barrier.queue_free()
	await _ticks(4)

	_stats.stamina = 100.0
	# Looking to the side must not redirect a strike away from the target.
	_player.get_node("CameraRig").rotation.y = PI * .5
	_set_attack(true)
	await _ticks(3)
	_check(is_equal_approx(_stats.stamina, 100.0 - CURVED.stamina_cost), "Starting a swing spends the equipped sword's stamina cost.")
	await _ticks(42)
	_set_attack(false)
	await _ticks(3)
	var expected := 60.0 - CURVED.damage
	_check(is_equal_approx(_health.current_health, expected), "Holding the key hits the target exactly once with authored sword damage.")
	_check(_scene.get_node("PracticeTarget/HealthReadout").text == "%d / 60" % ceili(expected), "The F5 practice target shows damage in its readout.")

	var equipment := _player.get_node("EquipmentComponent")
	equipment.unequip(&"right_hand")
	_stats.stamina = 100.0
	await _swing()
	_check(is_equal_approx(_health.current_health, expected) and _stats.stamina == 100.0,
		"An unequipped sword cannot hit or spend stamina.")
	_scene.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(test_dir):
		DirAccess.remove_absolute(test_dir.path_join(filename))
	DirAccess.remove_absolute(test_dir)
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("PASS: sword attack (F5 target, stamina cost, range, obstructions, single impact, journal gate, and equipment).")
	quit(0 if _failures.is_empty() else 1)


func _approach(z: float) -> void:
	_player.place_at(Vector3(-2.0, 0.03, z), 0.0)
	await _ticks(15)


func _make_barrier() -> StaticBody3D:
	var barrier := StaticBody3D.new()
	barrier.position = Vector3(-2.0, 1.0, 4.93)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 2.0, 0.08)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	barrier.add_child(collider)
	return barrier


func _swing() -> void:
	_set_attack(true)
	await _ticks(2)
	_set_attack(false)
	await _ticks(40)


func _set_attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F
	event.keycode = KEY_F
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for _tick in range(count):
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
