extends SceneTree
## Exercises training through the playable scene and an isolated journal save.

const MAIN = preload("res://scenes/main/main.tscn")
const PlayerStats = preload("res://components/player_stats_component.gd")
const NOTE_APPROACH := Vector3(-6.65, 0.03, 5.65)
const NPC_APPROACH := Vector3(-4.8, 0.03, 5.1)

var _failures: Array[String] = []
var _test_root: String
var _scene: Node3D
var _player: CharacterBody3D
var _stats: PlayerStats
var _camera: Node3D
var _interaction: Node
var _session: Node
var _progress: Node
var _inventory: CanvasLayer
var _story_ui: CanvasLayer


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_test_root = ProjectSettings.globalize_path("user://attribute_training_smoke_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(_test_root) != OK:
		push_error("Cannot create the isolated attribute training save directory.")
		quit(1)
		return
	await _create_scene()
	_check(_progress.get_training_points() == 0 and _stats.health_level == 1 and _stats.strength_level == 1
		and _stats.endurance_level == 1, "A new game starts at level one with zero training points.")
	await _tap_key(KEY_J)
	await _tap_key(KEY_I)
	_check(_session.get_mode() == &"journal" and not _inventory.is_open() and not root.disable_3d,
		"Inventory cannot open over the journal or suspend its viewport.")
	await _tap_key(KEY_ESCAPE)
	await _inspect_note()
	_check(_progress.get_training_points() == 1, "Reading the actual note awards one training point.")
	await _train_health()
	await _restart_scene()
	_check(_progress.has_discovery(&"folded_note") and _progress.get_training_points() == 0
		and _progress.get_training_levels().get("health") == 2 and _stats.health_level == 2 and _stats.max_health() == 115.0,
		"Restart restores the paid Health level, maximum HP, and spent point.")

	await _hear_witness()
	_check(_progress.get_training_points() == 1, "The witness awards one separate training point.")
	await _reset_journal()
	_check(_progress.get_discoveries().is_empty() and _progress.get_training_points() == 1
		and _stats.health_level == 2 and _stats.max_health() == 115.0,
		"Journal reset clears discoveries and keeps the paid Health level and unused point.")
	await _restart_scene()
	_check(_progress.get_discoveries().is_empty() and _progress.get_training_points() == 1 and _stats.max_health() == 115.0,
		"A restart after reset preserves both paid training and the unused point.")
	await _inspect_note()
	await _hear_witness()
	_check(_progress.get_training_points() == 1, "Rediscovering both clues leaves exactly the unused point.")
	await _train_strength()
	await _destroy_scene()
	for filename in DirAccess.get_files_at(_test_root):
		DirAccess.remove_absolute(_test_root.path_join(filename))
	_check(DirAccess.remove_absolute(_test_root) == OK, "The smoke cleans up its isolated saves and backups.")
	for failure in _failures:
		push_error("FAIL: " + failure)
	if _failures.is_empty():
		print("PASS: attribute training (real discoveries, inventory modal and upgrade buttons, save reload, journal reset, and one-time awards).")
	quit(0 if _failures.is_empty() else 1)


func _train_health() -> void:
	_stats.apply_damage(25.0)
	var changes := [0]
	var training_changes := [0]
	var on_vitals_changed := func() -> void: changes[0] += 1
	var on_training_changed := func() -> void: training_changes[0] += 1
	_stats.changed.connect(on_vitals_changed)
	_progress.training_changed.connect(on_training_changed)
	var panel := await _open_attributes()
	if panel == null:
		_stats.changed.disconnect(on_vitals_changed)
		_progress.training_changed.disconnect(on_training_changed)
		return
	var health := panel.find_child("UpgradeHealth", true, false) as Button
	var endurance := panel.find_child("UpgradeEndurance", true, false) as Button
	var points := panel.find_child("PointsLabel", true, false) as Label
	_check(health != null and not health.disabled and points != null, "Health can be trained when a point is available.")
	var available_text := points.text if points != null else ""
	await _click(health)
	_check(_progress.get_training_points() == 0 and _stats.health_level == 2 and _stats.max_health() == 115.0
		and _stats.health == 90.0 and changes[0] > 0 and training_changes[0] == 1,
		"Training Health spends the point and updates max HP while preserving missing HP and notifying the HUD.")
	_check(points != null and points.text != available_text and endurance != null and endurance.disabled,
		"The point display refreshes and the other upgrades become disabled.")
	await _click(endurance)
	_check(_progress.get_training_points() == 0 and _stats.endurance_level == 1 and _stats.max_stamina() == 100.0
		and training_changes[0] == 1,
		"Clicking a disabled Endurance upgrade with zero points does not train.")
	_stats.changed.disconnect(on_vitals_changed)
	_progress.training_changed.disconnect(on_training_changed)
	await _close_inventory()


func _train_strength() -> void:
	var panel := await _open_attributes()
	if panel == null:
		return
	var strength := panel.find_child("UpgradeStrength", true, false) as Button
	_check(strength != null and not strength.disabled, "The unused point is available in the Attributes tab after journal reset.")
	await _click(strength)
	_check(_progress.get_training_points() == 0 and _stats.strength_level == 2
		and is_equal_approx(_stats.strength_multiplier(), 1.10) and _stats.health_level == 2,
		"The retained point buys one Strength level without changing Health.")
	await _close_inventory()


func _open_attributes() -> Control:
	await _tap_key(KEY_I)
	_check(_inventory.is_open() and _camera.is_modal_blocked() and root.disable_3d,
		"Physical I opens the inventory with camera controls and world rendering suspended.")
	var attributes := _inventory.get_node_or_null("%AttributesButton") as Button
	var panel := _inventory.get_node_or_null("%TrainingPanel") as Control
	await _click(attributes)
	if panel == null or not panel.is_visible_in_tree() or not _inventory.is_showing_attributes():
		_check(false, "The Attributes button opens the training view.")
		await _close_inventory()
		return null
	await _tap_key(KEY_J)
	_check(panel.is_visible_in_tree() and _session.get_mode().is_empty() and _camera.is_modal_blocked() and root.disable_3d,
		"Attributes uses the inventory modal and does not overlap the journal.")
	return panel


func _close_inventory() -> void:
	await _tap_key(KEY_ESCAPE)
	_check(not _inventory.is_open() and not _camera.is_modal_blocked() and _camera.is_control_active() and not root.disable_3d,
		"Escape restores movement, camera control, and world rendering.")


func _inspect_note() -> void:
	await _approach(NOTE_APPROACH, &"folded_note")
	await _tap_key(KEY_E)
	_check(_session.get_current_node_id() == &"inspect" and _progress.has_discovery(&"folded_note"),
		"Physical E at the note reveals its discovery.")
	await _tap_key(KEY_ESCAPE)


func _hear_witness() -> void:
	await _approach(NPC_APPROACH, &"wayfarer")
	await _tap_key(KEY_E)
	await _tap_key(KEY_1)
	_check(_session.get_current_node_id() == &"account" and _progress.has_discovery(&"witness_lead"),
		"Choosing the witness's account awards that discovery.")
	await _tap_key(KEY_ESCAPE)


func _reset_journal() -> void:
	await _tap_key(KEY_J)
	var reset := _story_ui.get_node("%ResetJournalButton") as Button
	var dialog := _story_ui.get("reset_confirmation") as ConfirmationDialog
	reset.pressed.emit()
	await _ticks(2)
	_check(_session.get_mode() == &"journal" and dialog.visible, "Reset uses the existing journal confirmation.")
	dialog.get_ok_button().pressed.emit()
	await _ticks(2)
	await _tap_key(KEY_ESCAPE)


func _create_scene() -> void:
	_scene = MAIN.instantiate()
	_progress = _scene.get_node("StoryProgress")
	_progress.save_path = _test_root.path_join("journal.json")
	root.add_child(_scene)
	current_scene = _scene
	_player = _scene.get_node("Xizane")
	_stats = _player.get_node("PlayerStats")
	_camera = _player.get_node("CameraRig")
	_interaction = _player.get_node("InteractionComponent")
	_session = _scene.get_node("StorySession")
	_inventory = _scene.get_node("InventoryPanel")
	_story_ui = _scene.get_node("StoryUI")
	_camera.capture_mouse()
	await _ticks(12)


func _destroy_scene() -> void:
	current_scene = null
	_scene.queue_free()
	await process_frame
	await process_frame


func _restart_scene() -> void:
	await _destroy_scene()
	await _create_scene()


func _approach(position: Vector3, expected_target: StringName) -> void:
	_player.place_at(position, 0.0)
	await _ticks(12)
	_interaction.refresh_target()
	var target: Node = _interaction.get_current_target()
	_check(target != null and target.get("interaction_id") == expected_target, "The expected clue is in reach and line of sight.")


func _click(button: Button) -> void:
	if button == null or not button.is_visible_in_tree():
		_check(false, "A training control is missing or hidden.")
		return
	var center := button.get_global_transform_with_canvas() * (button.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		event.position = center
		event.global_position = center
		root.push_input(event, true)
		await _ticks(1)


func _tap_key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _ticks(2)


func _ticks(count: int) -> void:
	for _tick in count:
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
