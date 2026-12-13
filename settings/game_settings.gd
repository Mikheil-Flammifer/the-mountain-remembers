extends Node
## Local player preferences, independent of story progress and language.
## InputMap remains the single source of gameplay input.

const Menu = preload("res://ui/settings_menu.gd")
const AudioService = preload("res://infrastructure/audio_service.gd")
const KEYBOARD_VERSION := 2
const ACTION_LABELS := {
	"move_forward": "Move forward",
	"move_backward": "Move backward",
	"move_left": "Move left",
	"move_right": "Move right",
	"sprint": "Run",
	"jump": "Jump",
	"interact": "Interact / continue dialogue",
	"open_journal": "Open / close journal",
	"reset_player": "Return to start",
	"toggle_hat": "Toggle headgear",
	"toggle_sword": "Toggle sword",
	"toggle_shield": "Toggle shield",
	"toggle_tunic": "Toggle garment",
	"cycle_shield": "Cycle shield style",
	"cycle_garment": "Cycle garment style",
	"cycle_sword": "Cycle sword style",
	"cycle_head": "Cycle headgear style",
	"guard_shield": "Hold shield guard",
	"light_attack": "Light sword attack",
	"open_inventory": "Open / close inventory",
	"use_quick_item": "Use quick item",
	"evade": "Evade",
}
const RESERVED_KEYS := [KEY_ESCAPE, KEY_F1, KEY_F3, KEY_F7, KEY_F8, KEY_F9]
const VOLUME_FIELDS := ["master_volume", "music_volume", "sfx_volume", "ambience_volume"]

signal bindings_changed
signal menu_changed(open: bool)
signal graphics_profile_changed

var settings_path: String = "user://game_settings.cfg"
var preferences: Dictionary = {}
var performance_graphics := true
var _defaults: Dictionary = {}
var _menu: Menu
var _camera: Node
var _menu_open := false


func _ready() -> void:
	# Capture project defaults before changing InputMap. Non-key bindings are
	# retained when a keyboard action is changed.
	var bindings := {}
	for action: String in ACTION_LABELS:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				bindings[action] = int(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
				break
	_defaults = {
		"fullscreen": false,
		"vsync": true,
		"max_fps": 60,
		"graphics_profile": "performance",
		"invert_x": false,
		"invert_y": false,
		"camera_speed": 1.0,
		"zoom_speed": 1.0,
		"master_volume": 1.0,
		"music_volume": 1.0,
		"sfx_volume": 1.0,
		"ambience_volume": 1.0,
		"bindings": bindings,
	}
	preferences = _defaults.duplicate(true)
	# Headless integration tests use the project controls, not a player's saved
	# bindings. A settings test explicitly loads its own isolated fixture.
	if DisplayServer.get_name() != "headless":
		load_preferences()
	else:
		_apply_runtime()
	_menu = Menu.new()
	_menu.name = "SettingsMenu"
	add_child(_menu)


func get_action_labels() -> Dictionary:
	return ACTION_LABELS.duplicate()


func get_defaults() -> Dictionary:
	return _defaults.duplicate(true)


func get_preferences() -> Dictionary:
	return preferences.duplicate(true)


func is_menu_open() -> bool:
	return _menu_open


func camera_motion_scale() -> Vector2:
	var speed := float(preferences.get("camera_speed", 1.0))
	return Vector2(
		-speed if preferences.get("invert_x", false) else speed,
		-speed if preferences.get("invert_y", false) else speed
	)


func camera_zoom_scale() -> float:
	return float(preferences.get("zoom_speed", 1.0))


func is_bindable_key(code: int) -> bool:
	return code > 0 and not RESERVED_KEYS.has(code) and not OS.get_keycode_string(code).is_empty()


func assign_key(draft: Dictionary, action: String, code: int) -> bool:
	if not ACTION_LABELS.has(action) or not is_bindable_key(code):
		return false
	var bindings: Dictionary = draft.get("bindings", {})
	if not bindings.has(action):
		return false
	var previous := int(bindings[action])
	# Swap the existing owner rather than leaving an action unbound or causing
	# two gameplay actions to trigger from the same physical key.
	for other: String in ACTION_LABELS:
		if other != action and int(bindings.get(other, 0)) == code:
			bindings[other] = previous
			break
	bindings[action] = code
	return true


func load_preferences() -> Error:
	var config := ConfigFile.new()
	var result := config.load(settings_path)
	var loaded := get_defaults()
	if result == OK:
		for field in _defaults:
			if field != "bindings":
				loaded[field] = config.get_value("game", field, _defaults[field])
		for action: String in ACTION_LABELS:
			loaded["bindings"][action] = config.get_value("keyboard", action, _defaults["bindings"][action])
		# Upgrade the former equipment defaults in existing preference files.
		# Preserve customized bindings and keys already owned by another action.
		if int(config.get_value("game", "keyboard_version", 1)) < KEYBOARD_VERSION:
			var previous_bindings := {"cycle_shield": KEY_5, "cycle_sword": KEY_7}
			for action in previous_bindings:
				var replacement: int = _defaults["bindings"][action]
				if loaded["bindings"][action] == previous_bindings[action] and not loaded["bindings"].values().has(replacement):
					loaded["bindings"][action] = replacement
		# Preserve bindings in older saves when introducing an action whose
		# default key is already in use.
		var bindings: Dictionary = loaded["bindings"]
		for action: String in ["guard_shield", "light_attack", "open_inventory", "use_quick_item", "evade"]:
			if config.has_section_key("keyboard", action):
				continue
			var occupied := bindings.values()
			occupied.erase(bindings[action])
			if occupied.has(bindings[action]):
				for key in range(KEY_A, KEY_Z + 1):
					if not occupied.has(key):
						bindings[action] = key
						break
	elif result != ERR_FILE_NOT_FOUND:
		push_warning("Game preferences could not be read; using defaults. The file will not be overwritten.")
	preferences = _sanitize(loaded)
	_apply_runtime()
	return result


func apply_and_save(draft: Dictionary) -> Error:
	var clean := _sanitize(draft)
	var config := ConfigFile.new()
	var result := config.load(settings_path)
	if result != OK and result != ERR_FILE_NOT_FOUND:
		return result
	for field in clean:
		if field != "bindings":
			config.set_value("game", field, clean[field])
	for action: String in ACTION_LABELS:
		config.set_value("keyboard", action, clean["bindings"][action])
	config.set_value("game", "keyboard_version", KEYBOARD_VERSION)
	result = config.save(settings_path)
	if result != OK:
		return result
	preferences = clean
	_apply_runtime()
	return OK


func _sanitize(values: Dictionary) -> Dictionary:
	var clean := get_defaults()
	for field in ["fullscreen", "vsync", "invert_x", "invert_y"]:
		var value: Variant = values.get(field, clean[field])
		if value is bool:
			clean[field] = value
	var fps: Variant = values.get("max_fps", clean["max_fps"])
	if fps is int and [0, 30, 60, 120].has(fps):
		clean["max_fps"] = fps
	var profile: Variant = values.get("graphics_profile", clean["graphics_profile"])
	if profile is String and profile in ["performance", "quality"]:
		clean["graphics_profile"] = profile
	for field in ["camera_speed", "zoom_speed"]:
		clean[field] = _finite_number(values.get(field, 1.0), 1.0, 0.25, 3.0)
	for field in VOLUME_FIELDS:
		clean[field] = _finite_number(values.get(field, 1.0), 1.0, 0.0, 1.0)
	var raw: Variant = values.get("bindings", {})
	if raw is Dictionary:
		var candidate := {}
		var used := {}
		for action: String in ACTION_LABELS:
			var code: Variant = raw.get(action, clean["bindings"][action])
			if not code is int or not is_bindable_key(code) or used.has(code):
				# Recover the whole keyboard layout so a partial/invalid save
				# can never introduce duplicate keys or missing actions.
				return clean
			used[code] = true
			candidate[action] = code
		clean["bindings"] = candidate
	return clean


func _finite_number(value: Variant, fallback: float, minimum: float, maximum: float) -> float:
	if not (value is float or value is int):
		return fallback
	var number := float(value)
	return clampf(number, minimum, maximum) if is_finite(number) else fallback


func _apply_runtime() -> void:
	apply_graphics_profile(preferences["graphics_profile"])
	_apply_bindings()
	AudioService.apply_mix(preferences.master_volume, preferences.music_volume, preferences.sfx_volume, preferences.ambience_volume)
	if DisplayServer.get_name() != "headless":
		Engine.max_fps = int(preferences["max_fps"])
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if preferences["vsync"] else DisplayServer.VSYNC_DISABLED)
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if preferences["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)


func apply_graphics_profile(profile: String) -> void:
	performance_graphics = profile == "performance"
	var viewport := get_tree().root
	var rendering_method := RenderingServer.get_current_rendering_method()
	var forward_plus := rendering_method == "forward_plus"
	var smaa := forward_plus and "--msaa" not in OS.get_cmdline_user_args()
	var use_msaa := not smaa and (forward_plus or not performance_graphics)
	viewport.scaling_3d_scale = 0.80 if performance_graphics else 1.0
	viewport.msaa_3d = Viewport.MSAA_2X if use_msaa else Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if smaa else Viewport.SCREEN_SPACE_AA_DISABLED
	if rendering_method == "gl_compatibility":
		var atlas_size := int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size"))
		var atlas_16_bits := bool(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/16_bits"))
		RenderingServer.directional_shadow_atlas_set_size(mini(atlas_size, 2048) if performance_graphics else atlas_size, atlas_16_bits)
	var shadows := RenderingServer.SHADOW_QUALITY_SOFT_LOW if performance_graphics else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
	RenderingServer.directional_soft_shadow_filter_set_quality(shadows)
	graphics_profile_changed.emit()


func _apply_bindings() -> void:
	for action: String in ACTION_LABELS:
		Input.action_release(action)
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				InputMap.action_erase_event(action, event)
		var key := InputEventKey.new()
		key.physical_keycode = int(preferences["bindings"][action])
		InputMap.action_add_event(action, key)
		Input.action_release(action)
	bindings_changed.emit()


func open_menu() -> bool:
	if _menu_open:
		return false
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var camera := scene.get_node_or_null("Xizane/CameraRig")
	if camera == null or not camera.has_method("try_block_controls") or not camera.call("try_block_controls", self):
		return false
	_camera = camera
	_menu_open = true
	_menu.open(self, get_preferences(), get_defaults())
	menu_changed.emit(true)
	return true


func close_menu() -> void:
	if not _menu_open:
		return
	_menu.close()
	_menu_open = false
	if is_instance_valid(_camera):
		_camera.call("release_control_block", self)
	_camera = null
	menu_changed.emit(false)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if _menu_open and _menu.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_echo():
		return
	if event.is_action_pressed("open_settings"):
		if _menu_open:
			close_menu()
		else:
			open_menu()
		get_viewport().set_input_as_handled()
	elif _menu_open and event.is_action_pressed("release_mouse"):
		close_menu()
		get_viewport().set_input_as_handled()
