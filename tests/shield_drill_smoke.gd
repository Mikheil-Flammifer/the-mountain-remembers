extends SceneTree
## Exercise the authored F5 drill and recovery through normal player input.

const Main = preload("res://scenes/main/main.tscn")
const Player = preload("res://actors/player/player.gd")
const ShieldDefinition = preload("res://data/shield_definition.gd")
const APPROACH := Vector3(-9.75, 0.03, 5.45)
const REST_APPROACH := Vector3(-9.75, 0.03, 10.65)

var _scene: Node3D
var _player: Player
var _drill: Node3D
var _readout: Label3D
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var directory := "user://shield_drill_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_check(DirAccess.make_dir_recursive_absolute(directory) == OK, "The test save directory is writable.")
	_scene = Main.instantiate()
	_scene.get_node("StoryProgress").save_path = directory.path_join("journal.json")
	root.add_child(_scene)
	current_scene = _scene
	_player = _scene.get_node("Xizane")
	_drill = _scene.get_node("ShieldDrill")
	_readout = _drill.get_node("ShieldDrillReadout")
	_player.camera_rig.capture_mouse()
	_player.place_at(APPROACH, 0.0)
	await _ticks(15)
	var target := _player.interaction.get_current_target()
	_check(target == _drill.get_node("InteractionTarget"), "The courtyard drill can be selected at normal interaction range.")
	var shield := _player.equipment.get_equipped_item(&"left_hand") as ShieldDefinition
	_check(shield != null, "Xizane has a shield to test on a new run.")
	var expected_cost := shield.guard_stamina_cost if shield != null else 20.0
	var full_health := _player.stats.health
	var full_stamina := _player.stats.stamina
	_key(KEY_Q, true)
	await _ticks(60)
	_check(_drill.cue == &"ready" and _player.stats.stamina == full_stamina and _player.stats.health == full_health,
		"The partner waits for E, and holding a raised shield on its own costs nothing.")
	await _start_swing()
	_check(_readout.text.contains("Q") and _player.stats.stamina == full_stamina,
		"The wind-up displays the guard key before the strike spends stamina.")
	_check(await _wait_for_cue(&"blocked"), "Facing the partner with Q held blocks the practice strike.")
	_check(_player.stats.health == full_health and is_equal_approx(_player.stats.stamina, full_stamina - expected_cost),
		"One block preserves health and charges the equipped shield's stamina cost once.")
	var localization := root.get_node("Localization")
	var previous_locale: String = localization.current_locale
	localization.set_language("ka", false)
	await _ticks(2)
	_check(_readout.text == "დარტყმა მოიგერიე", "The visible drill result updates when the language changes.")
	localization.set_language(previous_locale, false)
	_key(KEY_Q, false)
	_check(await _wait_for_cue(&"ready"), "The partner returns to idle after one swing.")

	await _start_swing()
	_check(await _wait_for_cue(&"hit"), "A practice strike lands when the shield is lowered.")
	var damaged_health := _player.stats.health
	_check(damaged_health > 0.0 and damaged_health < full_health, "An unguarded practice strike reduces health.")
	_check(await _wait_for_cue(&"ready"), "The partner waits for a new interaction after an unblocked strike.")
	await _ticks(20)
	_check(_player.stats.health == damaged_health, "One interaction cannot land a second strike.")

	await _start_swing()
	_player.place_at(APPROACH + Vector3(0.0, 0.0, 2.0), 0.0)
	_check(await _wait_for_cue(&"missed"), "The committed swing misses when Xizane steps out of range.")
	_check(_player.stats.health == damaged_health, "A miss leaves health intact.")
	_player.place_at(APPROACH, 0.0)
	_check(await _wait_for_cue(&"ready"), "The practice prompt returns after a miss.")

	await _start_swing()
	var barrier := _place_barrier()
	_check(await _wait_for_cue(&"missed"), "A wall introduced during the wind-up blocks the impact.")
	_check(_player.stats.health == damaged_health, "An obstructed impact leaves health intact.")
	barrier.queue_free()
	_check(await _wait_for_cue(&"ready"), "The partner recovers after an obstructed strike.")

	await _start_swing()
	_key(KEY_J, true)
	await _ticks(2)
	_key(KEY_J, false)
	await _ticks(70)
	_check(_scene.get_node("StorySession").get_mode() == &"journal", "J opens the normal journal during a drill.")
	_check(_drill.cue == &"ready" and _player.stats.health == damaged_health,
		"Opening a modal cancels the pending strike without dealing damage.")
	_scene.get_node("StorySession").close_modal()
	await _ticks(6)
	_player.stats.health = 2.0
	await _start_swing()
	_check(await _wait_for_cue(&"hit") and _player.stats.health == 1.0, "Practice damage stops at 1 HP.")
	await _test_courtyard_rest()

	_scene.queue_free()
	await process_frame
	for file in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	DirAccess.remove_absolute(directory)
	for message in _failures:
		push_error(message)
	if _failures.is_empty():
		print("PASS: shield drill and rest point (physical input, guard, damage, modal controls, full recovery, and localized feedback).")
	quit(0 if _failures.is_empty() else 1)


func _start_swing() -> void:
	_player.interaction.refresh_target()
	_key(KEY_E, true)
	await _ticks(2)
	_key(KEY_E, false)
	_check(_drill.cue == &"windup", "E begins one visible wind-up.")


func _test_courtyard_rest() -> void:
	var rest_point := _scene.get_node("RestPoint")
	var feedback := rest_point.get_node("RestFeedback") as Label3D
	var progress := _scene.get_node("StoryProgress")
	var discoveries: PackedStringArray = progress.get_discoveries()
	var checkpoint: StringName = progress.get_saved_checkpoint()
	var loadout := _player.equipment.capture_loadout()
	await _tap(KEY_E)
	_check(_player.stats.health == 1.0 and not feedback.visible, "Resting requires approaching the seat.")
	_player.place_at(REST_APPROACH, 0.0)
	await _ticks(15)
	_check(_player.interaction.get_current_target() == rest_point.get_node("InteractionTarget"),
		"The seat supplies the normal Rest prompt within reach.")
	_check(_player.stats.spend_stamina(35.0), "The rest fixture has missing stamina as well as damage.")
	await _tap(KEY_J)
	await _tap(KEY_E)
	_check(_player.stats.health == 1.0 and not feedback.visible, "A journal modal blocks the rest interaction.")
	await _tap(KEY_J)
	await _ticks(6)
	_check(_player.stats.stamina < _player.stats.max_stamina(), "Stamina is still below capacity before resting.")
	await _tap(KEY_E)
	_check(_player.stats.health == _player.stats.max_health() and _player.stats.stamina == _player.stats.max_stamina(),
		"Pressing E at the seat after practice refills both vitals.")
	_check(feedback.visible and feedback.text == tr("Health and stamina restored"),
		"The scene shows a recovery result after refilling.")
	var localization := root.get_node("Localization")
	var previous_locale: String = localization.current_locale
	localization.set_language("ka", false)
	await _ticks(2)
	_check(feedback.text == "ჯანმრთელობა და გამძლეობა აღდგა", "The visible rest result switches to Georgian.")
	localization.set_language(previous_locale, false)
	await _tap(KEY_E)
	_check(feedback.text == tr("Health and stamina are full"), "Resting again reports that both vitals are full.")
	_check(_player.equipment.capture_loadout() == loadout and progress.get_discoveries() == discoveries
		and progress.get_saved_checkpoint() == checkpoint and not FileAccess.file_exists(progress.save_path),
		"Recovery uses live vitals without changing equipment, discoveries, checkpoint, or the save file.")


func _tap(code: Key) -> void:
	_key(code, true)
	await _ticks(2)
	_key(code, false)
	await _ticks(2)


func _wait_for_cue(expected: StringName) -> bool:
	for _tick in range(110):
		if _drill.cue == expected:
			return true
		await _ticks(1)
	return false


func _place_barrier() -> StaticBody3D:
	var barrier := StaticBody3D.new()
	barrier.position = Vector3(APPROACH.x, 1.0, 4.89)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 2.0, 0.08)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	barrier.add_child(collider)
	_scene.add_child(barrier)
	return barrier


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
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
