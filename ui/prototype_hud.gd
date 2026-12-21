extends CanvasLayer
## Low-frequency diagnostics and event-driven equipment status for the prototype.

const CameraController = preload("res://actors/player/third_person_camera.gd")
const CameraOverlay = preload("res://ui/camera_dead_zone_overlay.gd")
const InputLabels = preload("res://settings/input_labels.gd")
const Player = preload("res://actors/player/player.gd")
const PlayerHUD = preload("res://ui/player_hud.gd")
const PerformanceMonitor = preload("res://infrastructure/performance_monitor.gd")

@export_node_path("CharacterBody3D") var player_path: NodePath = ^"../Xizane"
@export var show_stats_by_default := true

@onready var fps_label: Label = %FpsLabel
@onready var performance_details: Label = %PerformanceDetails
@onready var mouse_status: Label = %MouseStatus
@onready var camera_overlay: CameraOverlay = %CameraDeadZoneOverlay
@onready var equipment_status: Label = %EquipmentStatus
@onready var player_hud: PlayerHUD = %PlayerHUD

var _equipment_component: EquipmentComponent
var _camera_controller: CameraController


func _ready() -> void:
	$Screen/TopMargin.visible = show_stats_by_default
	var settings := get_node_or_null("/root/GameSettings")
	if settings != null:
		settings.connect("bindings_changed", _refresh_binding_hints)
		settings.connect("menu_changed", _on_settings_menu_changed)
	_capture_static_sources($Screen)
	%LanguageButton.pressed.connect(_cycle_language)
	_refresh_translations()
	_resolve_actor.call_deferred()


func _resolve_actor() -> void:
	var player: Player
	if not player_path.is_empty():
		player = get_node_or_null(player_path) as Player
	if player != null:
		_camera_controller = player.camera_rig
		camera_overlay.set_camera_controller(_camera_controller)
		_equipment_component = player.equipment
		player_hud.set_actor(player.stats, _equipment_component, player.inventory)
	if is_instance_valid(_equipment_component):
		_equipment_component.equipment_changed.connect(_refresh_equipment)
	_refresh_equipment()


func _refresh_equipment() -> void:
	if not is_instance_valid(_equipment_component):
		equipment_status.text = tr("Equipment unavailable")
		return
	equipment_status.text = "%s · %s\n%s · %s" % [
		_equipped_name(&"head", tr("Headgear off")),
		_equipped_name(&"right_hand", tr("Weapon off")),
		_equipped_name(&"left_hand", tr("Shield off")),
		_equipped_name(&"garment", tr("Garment off")),
	]


func _equipped_name(slot: StringName, empty_label: String) -> String:
	var item := _equipment_component.get_equipped_item(slot)
	return tr(item.display_name) if item != null else empty_label


func _input(event: InputEvent) -> void:
	if is_instance_valid(_camera_controller) and _camera_controller.is_modal_blocked():
		return
	if event.is_action_pressed("toggle_camera_debug") and not event.is_echo():
		_set_debug_visible(not camera_overlay.visible)
		get_viewport().set_input_as_handled()


func _set_debug_visible(show_debug: bool) -> void:
	$Screen/TopMargin.visible = show_stats_by_default or show_debug
	camera_overlay.visible = show_debug
	$Screen/BottomMargin.visible = show_debug
	performance_details.visible = show_debug
	PerformanceMonitor.set_render_timing(get_viewport(), show_debug)
	if show_debug:
		_refresh_performance_details()


func _refresh_status() -> void:
	var current_fps := Engine.get_frames_per_second()
	fps_label.text = tr("%d FPS") % current_fps if current_fps > 0 else tr("-- FPS")
	if performance_details.visible:
		_refresh_performance_details()
	if is_instance_valid(_camera_controller) and _camera_controller.is_modal_blocked():
		var settings := get_node_or_null("/root/GameSettings")
		mouse_status.text = tr("Settings open  |  Apply or cancel to return") if settings != null and settings.call("is_menu_open") else tr("Story panel open  |  Close the panel to return to exploration")
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mouse_status.text = tr("Mouse captured  |  Esc releases cursor  |  %s returns to the start") % InputLabels.key_label(&"reset_player")
	else:
		mouse_status.text = tr("Click the game view to control Xizane  |  Movement pauses while the cursor is free")


func _refresh_performance_details() -> void:
	var readings := PerformanceMonitor.sample(get_viewport())
	var lines := PackedStringArray([
		tr("Frame %s  ·  Physics %s") % [_format_ms(readings.frame_ms), _format_ms(readings.physics_ms)],
		tr("CPU render %s  ·  GPU %s") % [_format_ms(readings.render_cpu_ms), _format_ms(readings.render_gpu_ms)],
		tr("Engine mem %s  ·  Video mem %s") % [_format_memory(readings.engine_memory_bytes), _format_memory(readings.video_memory_bytes)],
		tr("Visible draws %s") % ("—" if readings.visible_draw_calls == null else str(int(readings.visible_draw_calls))),
	])
	performance_details.text = "\n".join(lines)


func _format_ms(value: Variant) -> String:
	return "—" if value == null else tr("%.1f ms") % value


func _format_memory(bytes: Variant) -> String:
	return "—" if bytes == null else tr("%.1f MiB") % (bytes / 1048576.0)


func _cycle_language() -> void:
	var localization := get_node_or_null("/root/Localization")
	if localization != null:
		localization.call("cycle_language")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_translations()


func _capture_static_sources(node: Node) -> void:
	if (node is Label or node is Button) and not node in [fps_label, performance_details, mouse_status, equipment_status]:
		node.set_meta("translation_source", str(node.get("text")))
	for child in node.get_children():
		_capture_static_sources(child)


func _translate_source_controls(node: Node) -> void:
	if node.has_meta("translation_source"):
		node.set("text", tr(str(node.get_meta("translation_source"))))
	for child in node.get_children():
		_translate_source_controls(child)


func _refresh_translations() -> void:
	_translate_source_controls($Screen)
	_refresh_binding_hints()
	%LanguageButton.tooltip_text = tr("Switch language [F8]")
	_refresh_status()
	_refresh_equipment()


func _refresh_binding_hints() -> void:
	player_hud.queue_redraw()
	var move_keys := PackedStringArray()
	for action in [&"move_forward", &"move_left", &"move_backward", &"move_right"]:
		move_keys.append(InputLabels.key_label(action))
	var controls: Label = $Screen/BottomMargin/ControlsPanel/ControlRows/Controls
	controls.text = tr("%s Move   %s Run   %s Jump   Mouse Look   Wheel Zoom   %s Interact   %s Journal   F1 Settings   F3 Camera zone") % [
		"/".join(move_keys), InputLabels.key_label(&"sprint"), InputLabels.key_label(&"jump"),
		InputLabels.key_label(&"interact"), InputLabels.key_label(&"open_journal")
	]
	var gear: Label = $Screen/BottomMargin/ControlsPanel/ControlRows/EquipmentRow/EquipmentControls
	gear.text = tr("Toggle: %s Headgear   %s Sword   %s Shield   %s Garment\nStyle: %s Shield   %s Garment   %s Sword   %s Headgear\nF7 Weapon parts   F9 Credits") % [
		InputLabels.key_label(&"toggle_hat"), InputLabels.key_label(&"toggle_sword"),
		InputLabels.key_label(&"toggle_shield"), InputLabels.key_label(&"toggle_tunic"),
		InputLabels.key_label(&"cycle_shield"), InputLabels.key_label(&"cycle_garment"),
		InputLabels.key_label(&"cycle_sword"), InputLabels.key_label(&"cycle_head")
	]
	_refresh_status()


func _on_story_mode_changed(mode: StringName) -> void:
	visible = mode != &"dialogue"


func _on_settings_menu_changed(_open: bool) -> void:
	_refresh_status()


func _exit_tree() -> void:
	if is_instance_valid(performance_details) and performance_details.visible:
		PerformanceMonitor.set_render_timing(get_viewport(), false)
