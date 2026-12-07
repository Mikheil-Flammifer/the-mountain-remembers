extends Control
## Optional framing aid. It draws only while visible and never intercepts the mouse.

const CameraController = preload("res://actors/player/third_person_camera.gd")
const HELD_COLOR := Color(0.35, 0.9, 0.8, 0.95)
const FOLLOW_COLOR := Color(1.0, 0.72, 0.3, 0.95)
const DISABLED_COLOR := Color(0.65, 0.68, 0.7, 0.8)

var _camera_controller: CameraController


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_update_processing)
	_update_processing()


func set_camera_controller(controller: CameraController) -> void:
	_camera_controller = controller
	if is_visible_in_tree():
		queue_redraw()


func _update_processing() -> void:
	set_process(is_visible_in_tree())
	if is_visible_in_tree():
		queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_camera_controller):
		return

	# The camera returns viewport coordinates. Convert them to this Control's
	# drawing coordinates so the diagnostic follows UI scaling and resizing.
	var viewport_to_local := get_global_transform_with_canvas().affine_inverse()
	var zone: Rect2 = viewport_to_local * _camera_controller.get_dead_zone_rect()
	var focus: Vector2 = viewport_to_local * _camera_controller.get_focus_screen_position()
	var color := HELD_COLOR if zone.has_point(focus) else FOLLOW_COLOR
	var label := tr("Camera follow zone")
	if not _camera_controller.dead_zone_enabled:
		color = DISABLED_COLOR
		label = tr("Camera follow zone disabled")

	draw_rect(zone, Color(color, 0.055), true)
	draw_rect(zone, color, false, 1.5, true)
	if Rect2(Vector2.ZERO, size).has_point(focus):
		draw_circle(focus, 6.0, Color(0.04, 0.06, 0.065, 0.9), true, -1.0, true)
		draw_circle(focus, 3.5, color, true, -1.0, true)

	var label_position := zone.position + Vector2(0.0, -10.0)
	var font := ThemeDB.fallback_font
	draw_string_outline(font, label_position, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, 3, Color(0.04, 0.06, 0.065, 0.9))
	draw_string(font, label_position, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, color)
