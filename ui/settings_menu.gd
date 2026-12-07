extends CanvasLayer
## Lightweight, bilingual settings overlay. Values are staged until Apply.
## The settings manager owns persistence, bindings and the camera modal gate.

const GOLD := Color(0.88, 0.75, 0.5)
const PAPER := Color(0.94, 0.91, 0.84)
const MUTED := Color(0.73, 0.79, 0.76)

var _manager: Node
var _screen: Control
var _tabs: TabContainer
var _status: Label
var _apply_button: Button
var _draft: Dictionary = {}
var _defaults: Dictionary = {}
var _binding_buttons: Dictionary = {}
var _waiting: String = ""
var _ignored_release: int = 0


func _ready() -> void:
	layer = 100


func open(manager: Node, values: Dictionary, defaults: Dictionary) -> void:
	_manager = manager
	_draft = values.duplicate(true)
	_defaults = defaults.duplicate(true)
	_build(0)


func close() -> void:
	_waiting = ""
	_ignored_release = 0
	_remove_screen()
	_manager = null


func _remove_screen() -> void:
	if is_instance_valid(_screen):
		var focus := _screen.get_viewport().gui_get_focus_owner()
		if focus != null and _screen.is_ancestor_of(focus):
			focus.release_focus()
		remove_child(_screen)
		_screen.queue_free()
		_screen = null
	_binding_buttons.clear()


func _build(tab_index: int) -> void:
	_remove_screen()
	_waiting = ""
	_ignored_release = 0
	_screen = Control.new()
	_screen.name = "Screen"
	add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.034, 0.036, 0.84)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_screen.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.name = "SettingsPanel"
	_screen.add_child(panel)
	panel.set_anchor_and_offset(SIDE_LEFT, 0.10, 0)
	panel.set_anchor_and_offset(SIDE_RIGHT, 0.90, 0)
	panel.set_anchor_and_offset(SIDE_TOP, 0.065, 0)
	panel.set_anchor_and_offset(SIDE_BOTTOM, 0.935, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.065, 0.085, 0.09, 0.98)
	style.border_color = Color(0.67, 0.53, 0.33)
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	panel.add_child(body)
	body.add_child(_label(tr("THE MOUNTAIN REMEMBERS"), 15, GOLD))
	body.add_child(_label(tr("Game settings"), 30, PAPER))
	var subtitle := _label(tr("Changes take effect when you apply and save. Escape cancels."), 16, MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(subtitle)
	_tabs = TabContainer.new()
	_tabs.name = "Categories"
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_size_override("font_size", 19)
	body.add_child(_tabs)
	var display := _page(tr("Display"))
	_check_row(display, "Fullscreen", "fullscreen")
	_check_row(display, "Vertical sync (VSync)", "vsync")
	_fps_row(display)
	_graphics_row(display)
	var display_note := _label(tr("Fullscreen is intended for a standalone game window."), 15, MUTED)
	display_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	display.add_child(display_note)
	var camera := _page(tr("Camera"))
	_check_row(camera, "Invert horizontal camera (X)", "invert_x")
	_check_row(camera, "Invert vertical camera (Y)", "invert_y")
	_slider_row(camera, "Camera sensitivity", "camera_speed", 0.25, 3.0)
	_slider_row(camera, "Zoom speed", "zoom_speed", 0.25, 3.0)
	var audio := _page(tr("Audio"))
	_slider_row(audio, "Master volume", "master_volume", 0.0, 1.0)
	_slider_row(audio, "Music volume", "music_volume", 0.0, 1.0)
	_slider_row(audio, "Sound effects volume", "sfx_volume", 0.0, 1.0)
	_slider_row(audio, "Ambient volume", "ambience_volume", 0.0, 1.0)
	var keyboard := _page(tr("Keyboard"))
	var key_note := _label(tr("Select a key, then press a new key. Occupied keys are swapped."), 16, MUTED)
	key_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keyboard.add_child(key_note)
	var reserved := _label(tr("Fixed shortcuts: F1 settings, Esc back, F3 camera zone, F7 weapon parts, F8 language, F9 credits."), 15, MUTED)
	reserved.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keyboard.add_child(reserved)
	var labels: Dictionary = _manager.call("get_action_labels")
	for action: String in labels:
		var row := _row(keyboard, tr(labels[action]))
		var binding := Button.new()
		binding.name = action
		binding.custom_minimum_size = Vector2(168, 34)
		binding.pressed.connect(_begin_capture.bind(action))
		row.add_child(binding)
		_binding_buttons[action] = binding
	_refresh_bindings()

	_status = _label("", 15, GOLD)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.y = 24
	body.add_child(_status)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	body.add_child(footer)
	var reset := _button(tr("Reset to defaults"))
	footer.add_child(reset)
	reset.pressed.connect(_reset)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var cancel := _button(tr("Cancel"))
	footer.add_child(cancel)
	cancel.pressed.connect(_cancel)
	_apply_button = _button(tr("Apply & save"))
	_apply_button.add_theme_color_override("font_color", GOLD)
	footer.add_child(_apply_button)
	_apply_button.pressed.connect(_apply)
	_tabs.current_tab = clampi(tab_index, 0, _tabs.get_tab_count() - 1)
	_tabs.tab_changed.connect(_on_tab_changed)
	_apply_button.grab_focus()


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 40
	button.add_theme_font_size_override("font_size", 18)
	return button


func _page(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	_tabs.set_tab_title(_tabs.get_tab_count() - 1, title)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	margin.add_child(rows)
	return rows


func _row(parent: VBoxContainer, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size.y = 38
	parent.add_child(row)
	var label := _label(title, 18, PAPER)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


func _check_row(parent: VBoxContainer, title: String, field: String) -> void:
	var row := _row(parent, tr(title))
	var toggle := CheckButton.new()
	toggle.button_pressed = bool(_draft[field])
	toggle.text = tr("On") if toggle.button_pressed else tr("Off")
	toggle.custom_minimum_size.x = 150
	row.add_child(toggle)
	toggle.toggled.connect(func(value: bool) -> void:
		_draft[field] = value
		toggle.text = tr("On") if value else tr("Off")
	)


func _slider_row(parent: VBoxContainer, title: String, field: String, minimum: float, maximum: float) -> void:
	var row := _row(parent, tr(title))
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 0.05
	slider.value = float(_draft[field])
	slider.custom_minimum_size.x = 200
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	var value_label := _label("%d%%" % roundi(slider.value * 100), 18, GOLD)
	value_label.custom_minimum_size.x = 70
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float) -> void:
		_draft[field] = value
		value_label.text = "%d%%" % roundi(value * 100)
	)


func _fps_row(parent: VBoxContainer) -> void:
	var row := _row(parent, tr("Frame rate limit"))
	var options := OptionButton.new()
	options.custom_minimum_size.x = 168
	for limit: int in [0, 30, 60, 120]:
		options.add_item(tr("Unlimited") if limit == 0 else "%d FPS" % limit, limit)
		if limit == int(_draft["max_fps"]):
			options.select(options.item_count - 1)
	row.add_child(options)
	options.item_selected.connect(func(index: int) -> void:
		_draft["max_fps"] = options.get_item_id(index)
	)


func _graphics_row(parent: VBoxContainer) -> void:
	var row := _row(parent, tr("Graphics"))
	var options := OptionButton.new()
	options.custom_minimum_size.x = 168
	options.add_item(tr("Performance"))
	options.add_item(tr("Full quality"))
	options.select(0 if _draft["graphics_profile"] == "performance" else 1)
	row.add_child(options)
	options.item_selected.connect(func(index: int) -> void:
		_draft["graphics_profile"] = "performance" if index == 0 else "quality"
	)


func _refresh_bindings() -> void:
	for action: String in _binding_buttons:
		var button: Button = _binding_buttons[action]
		button.text = tr("Press a key…") if action == _waiting else OS.get_keycode_string(int(_draft["bindings"][action]))


func _begin_capture(action: String) -> void:
	_waiting = action
	_ignored_release = 0
	_status.text = tr("Press a new key, or Escape to cancel.")
	_apply_button.disabled = true
	var button: Button = _binding_buttons[action]
	button.release_focus()
	_refresh_bindings()


func _end_capture() -> void:
	_waiting = ""
	_apply_button.disabled = false
	_refresh_bindings()


func handle_key(event: InputEventKey) -> bool:
	var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if not event.pressed and code == _ignored_release and _ignored_release != 0:
		_ignored_release = 0
		return true
	if _waiting.is_empty():
		return false
	if not event.pressed or event.is_echo():
		return true
	_ignored_release = code
	if code == KEY_ESCAPE:
		_end_capture()
		_status.text = tr("Key change canceled.")
	elif _manager.call("assign_key", _draft, _waiting, code):
		_end_capture()
		_status.text = tr("Key assigned. Apply and save to use it.")
	else:
		_status.text = tr("That key is reserved. Choose another key.")
	return true


func _on_tab_changed(_index: int) -> void:
	if not _waiting.is_empty():
		_end_capture()
	_status.text = ""


func _reset() -> void:
	var tab := _tabs.current_tab
	_draft = _defaults.duplicate(true)
	_build(tab)
	_status.text = tr("Defaults selected. Apply and save to use them.")


func _cancel() -> void:
	_manager.call("close_menu")


func _apply() -> void:
	var result: Error = _manager.call("apply_and_save", _draft)
	if result == OK:
		_manager.call("close_menu")
	else:
		_status.text = tr("Could not save settings. Your previous settings are unchanged.")
