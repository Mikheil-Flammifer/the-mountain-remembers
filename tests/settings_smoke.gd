extends SceneTree
## Isolated preferences and actual main-scene input integration.
const MAIN = preload("res://scenes/main/main.tscn")
const InputLabels = preload("res://settings/input_labels.gd")

var _failures: Array[String] = []
var _settings: Node
var _camera: Node3D
var _scene: Node
var _dir: String


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_settings = root.get_node_or_null("GameSettings")
	if _settings == null:
		push_error("GameSettings autoload missing")
		quit(1)
		return
	_dir = "user://settings_smoke_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	_check(DirAccess.make_dir_recursive_absolute(_dir) == OK, "Isolated settings directory")
	_settings.set("settings_path", _dir.path_join("game.cfg"))
	var defaults: Dictionary = _settings.call("get_defaults")
	_check(defaults["bindings"].size() == 22 and defaults["bindings"]["light_attack"] == KEY_F
		and defaults["bindings"]["open_inventory"] == KEY_I and defaults["bindings"]["use_quick_item"] == KEY_C
		and defaults["bindings"]["evade"] == KEY_V,
		"All gameplay actions have default keys, including the evasive step")
	_check(defaults["bindings"]["cycle_shield"] == KEY_LEFT and defaults["bindings"]["cycle_sword"] == KEY_RIGHT, "Arrow keys select shield and sword")
	_check_equipment_binding_upgrade(defaults)
	_check(_settings.call("load_preferences") == ERR_FILE_NOT_FOUND, "Missing preferences use defaults")
	_check(defaults["max_fps"] == 60 and defaults["graphics_profile"] == "performance",
		"New preferences default to Performance and 60 FPS")
	_check(is_equal_approx(root.scaling_3d_scale, 0.80), "Performance renders 3D at 80% scale")
	_scene = MAIN.instantiate()
	_scene.get_node("StoryProgress").save_path = _dir.path_join("story.json")
	root.add_child(_scene)
	current_scene = _scene
	_camera = _scene.get_node("Xizane/CameraRig")
	_camera.call("capture_mouse")
	await process_frame
	var weapon_panel := _scene.get_node("WeaponDetails/Panel") as PanelContainer
	var credits_panel := _scene.get_node("AssetCredits/Panel") as PanelContainer
	await _tap(KEY_F7)
	await _tap(KEY_F9)
	_check(weapon_panel.visible and credits_panel.visible, "F7 and F9 open their panels during exploration")
	await _tap(KEY_F1)
	_check(_settings.call("is_menu_open") and _camera.call("is_modal_blocked"), "F1 opens modal settings")
	_check(not _camera.call("is_control_active"), "Settings blocks gameplay")
	_check(not weapon_panel.visible and not credits_panel.visible, "Settings hides the active exploration panels")
	await _tap(KEY_F7)
	await _tap(KEY_F9)
	await _tap(KEY_J)
	_check(_scene.get_node("StorySession").call("get_mode") == &"", "Journal cannot overlap settings")
	var menu := _settings.get_node("SettingsMenu")
	menu.call("_begin_capture", "move_forward")
	await _tap(KEY_UP)
	_check(InputLabels.key_label(&"move_forward") == "W", "Draft binding does not change gameplay before Apply")
	await _tap(KEY_ESCAPE)
	_check(not _settings.call("is_menu_open"), "Escape cancels settings")
	await physics_frame
	await physics_frame
	_check(_camera.call("is_control_active"), "Closing restores prior control")
	_check(weapon_panel.visible and credits_panel.visible, "Closing restores both panels despite hotkeys pressed while settings was open")
	await _tap(KEY_F7)
	await _tap(KEY_F9)
	_check(not FileAccess.file_exists(_dir.path_join("game.cfg")), "Cancel never writes settings")

	await _tap(KEY_F1)
	menu.call("_begin_capture", "move_forward")
	await _tap(KEY_A)
	var draft: Dictionary = menu.get("_draft")
	_check(draft["bindings"]["move_forward"] == KEY_A and draft["bindings"]["move_left"] == KEY_W, "Duplicate key swaps owners")
	_check(not _settings.call("assign_key", draft, "jump", KEY_F1), "Reserved key rejected")
	draft["invert_x"] = true
	draft["invert_y"] = false
	draft["camera_speed"] = 2.0
	draft["zoom_speed"] = 1.5
	draft["master_volume"] = 0.5
	draft["music_volume"] = 0.0
	draft["sfx_volume"] = 0.25
	draft["ambience_volume"] = 0.75
	draft["graphics_profile"] = "quality"
	var original_bus_count := AudioServer.bus_count
	var ambience_bus := AudioServer.get_bus_index(&"Ambience")
	if ambience_bus >= 0:
		AudioServer.remove_bus(ambience_bus)
	menu.call("_apply")
	_check(not _settings.call("is_menu_open"), "Apply closes settings")
	_check(is_equal_approx(root.scaling_3d_scale, 1.0), "Full quality restores native 3D scale")
	_check(InputLabels.key_label(&"move_forward") == "A" and InputLabels.key_label(&"move_left") == "W", "Real InputMap reflects swapped keys")
	_check(_settings.call("camera_motion_scale") == Vector2(-2, 2), "Independent camera inversion and speed")
	_check(is_equal_approx(float(_settings.call("camera_zoom_scale")), 1.5), "Zoom speed applied")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master")), linear_to_db(0.5)), "Master bus volume applied")
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Zero music volume mutes bus")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")), linear_to_db(0.25)), "Effects volume is independent of music")
	ambience_bus = AudioServer.get_bus_index(&"Ambience")
	_check(ambience_bus >= 0 and AudioServer.bus_count == original_bus_count, "Applying audio preferences restores a missing bus")
	if ambience_bus >= 0:
		_check(AudioServer.get_bus_send(ambience_bus) == &"Master", "The restored ambience bus sends to Master")
		_check(is_equal_approx(AudioServer.get_bus_volume_db(ambience_bus), linear_to_db(0.75)), "The restored bus receives the saved ambience level")
	await physics_frame
	await physics_frame
	var yaw_before := _camera.rotation.y
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(20, 0)
	_camera.call("_unhandled_input", motion)
	_check(is_equal_approx(wrapf(_camera.rotation.y - yaw_before, -PI, PI), 20.0 * float(_camera.get("mouse_sensitivity")) * 2.0), "Actual mouse orbit uses inversion and sensitivity")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_A
	key.keycode = KEY_A
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await process_frame
	_check(Input.is_action_pressed("move_forward") and not Input.is_action_pressed("move_left"), "Real key triggers only rebound movement")
	key = InputEventKey.new()
	key.physical_keycode = KEY_A
	key.keycode = KEY_A
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await process_frame
	_check(_settings.call("load_preferences") == OK, "Saved preferences reload")
	var reloaded: Dictionary = _settings.call("get_preferences")
	_check(reloaded == draft, "Saved camera, audio and bindings round-trip")
	_check(AudioServer.bus_count == original_bus_count, "Reloading settings does not duplicate audio buses")
	var story := _scene.get_node("StorySession")
	_check(story.call("open_journal"), "Story journal still opens")
	await _tap(KEY_F1)
	_check(not _settings.call("is_menu_open") and story.call("get_mode") == &"journal", "Settings cannot replace journal")
	story.call("close_modal")
	await _check_control_claims()
	_check(_settings.call("apply_and_save", defaults) == OK, "Restore default settings")
	_check(InputLabels.key_label(&"move_forward") == "W" and InputLabels.key_label(&"move_left") == "A", "Defaults restore controls")
	_check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Defaults restore audio")
	current_scene = null
	_scene.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(filename))
	DirAccess.remove_absolute(_dir)
	if _failures.is_empty():
		print("PASS: settings (modal ownership and capture, staged/canceled bindings, swaps, persistence, camera orbit, audio buses, defaults).")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: " + failure)
		quit(1)


func _check_control_claims() -> void:
	await physics_frame
	await physics_frame
	var first := Node.new()
	var second := Node.new()
	_scene.add_child(first)
	_scene.add_child(second)
	Input.action_press(&"guard_shield")
	_check(_camera.call("try_block_controls", first), "A free gate grants control to the first owner")
	_check(_camera.call("is_modal_blocked") and not _camera.call("is_control_active"), "A claim suspends gameplay")
	_check(not Input.is_action_pressed(&"guard_shield"), "Opening clears a held shield input")
	_check(not _camera.call("try_block_controls", second), "A second owner cannot claim the gate")
	_check(not _camera.call("release_control_block", second) and _camera.call("is_modal_blocked"), "Only the current owner can release the claim")
	Input.action_press(&"guard_shield")
	_check(_camera.call("release_control_block", first), "The current owner can release the claim")
	_check(not Input.is_action_pressed(&"guard_shield"), "Closing clears a held shield input")
	_check(not _camera.call("is_control_active"), "Control capture waits for a physics step")
	_check(_camera.call("try_block_controls", second), "Another owner can reopen in the same frame")
	first.free()
	_check(_camera.call("is_modal_blocked"), "A former owner's exit cannot release the active claim")
	second.free()
	_check(not _camera.call("is_modal_blocked") and not _camera.call("is_control_active"), "The active owner's exit releases the gate and defers recapture")
	await physics_frame
	await physics_frame
	_check(_camera.call("is_control_active"), "Reopening while capture is pending preserves eventual recapture")


func _check_equipment_binding_upgrade(defaults: Dictionary) -> void:
	var config := ConfigFile.new()
	for action in defaults["bindings"]:
		config.set_value("keyboard", action, defaults["bindings"][action])
	config.set_value("keyboard", "cycle_shield", KEY_5)
	config.set_value("keyboard", "cycle_sword", KEY_7)
	var path := _dir.path_join("game.cfg")
	_check(config.save(path) == OK, "Write earlier default bindings")
	_check(_settings.call("load_preferences") == OK, "Read earlier preferences")
	var bindings: Dictionary = _settings.call("get_preferences")["bindings"]
	_check(bindings["cycle_shield"] == KEY_LEFT and bindings["cycle_sword"] == KEY_RIGHT, "Earlier default bindings upgrade to arrow keys")
	var saved := ConfigFile.new()
	saved.load(path)
	_check(saved.get_value("keyboard", "cycle_shield") == KEY_5, "Loading preferences does not write the file")

	config.set_value("keyboard", "cycle_shield", KEY_K)
	config.set_value("keyboard", "cycle_sword", KEY_L)
	config.save(path)
	_settings.call("load_preferences")
	bindings = _settings.call("get_preferences")["bindings"]
	_check(bindings["cycle_shield"] == KEY_K and bindings["cycle_sword"] == KEY_L, "Customized equipment bindings survive the upgrade")

	config.set_value("keyboard", "cycle_shield", KEY_5)
	config.set_value("keyboard", "cycle_sword", KEY_7)
	config.set_value("keyboard", "move_forward", KEY_LEFT)
	config.save(path)
	_settings.call("load_preferences")
	bindings = _settings.call("get_preferences")["bindings"]
	_check(bindings["move_forward"] == KEY_LEFT and bindings["cycle_shield"] == KEY_5 and bindings["cycle_sword"] == KEY_RIGHT, "Migration preserves an occupied arrow key")

	config.erase_section_key("keyboard", "light_attack")
	config.erase_section_key("keyboard", "open_inventory")
	config.erase_section_key("keyboard", "use_quick_item")
	config.erase_section_key("keyboard", "evade")
	config.set_value("keyboard", "move_forward", KEY_F)
	config.set_value("keyboard", "move_left", KEY_I)
	config.set_value("keyboard", "move_right", KEY_C)
	config.set_value("keyboard", "move_backward", KEY_V)
	config.save(path)
	_settings.call("load_preferences")
	bindings = _settings.call("get_preferences")["bindings"]
	_check(bindings["move_forward"] == KEY_F and bindings["light_attack"] != KEY_F,
		"An older custom F binding stays assigned when the sword attack is added.")
	_check(bindings["move_left"] == KEY_I and bindings["open_inventory"] != KEY_I,
		"An older custom I binding stays assigned when the inventory is added.")
	_check(bindings["move_right"] == KEY_C and bindings["use_quick_item"] != KEY_C,
		"An older custom C binding stays assigned when the quick item is added.")
	_check(bindings["move_backward"] == KEY_V and bindings["evade"] != KEY_V,
		"An older custom V binding stays assigned when the evasive step is added.")

	var rebound := defaults.duplicate(true)
	rebound["bindings"]["cycle_shield"] = KEY_5
	rebound["bindings"]["cycle_sword"] = KEY_7
	_check(_settings.call("apply_and_save", rebound) == OK, "Save deliberate numeric equipment bindings")
	_settings.call("load_preferences")
	bindings = _settings.call("get_preferences")["bindings"]
	_check(bindings["cycle_shield"] == KEY_5 and bindings["cycle_sword"] == KEY_7, "Current custom bindings remain stable after restart")
	DirAccess.remove_absolute(path)


func _tap(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures.append(description)
