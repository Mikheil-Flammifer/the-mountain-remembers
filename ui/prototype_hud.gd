extends CanvasLayer
## Low-frequency diagnostics for the movement prototype, not a hardware benchmark.

const CameraController = preload("res://actors/player/third_person_camera.gd")
const CameraOverlay = preload("res://ui/camera_dead_zone_overlay.gd")

@onready var fps_label: Label = %FpsLabel
@onready var mouse_status: Label = %MouseStatus
@onready var camera_overlay: CameraOverlay = %CameraDeadZoneOverlay


func _ready() -> void:
	_refresh_status()
	_resolve_camera.call_deferred()


func _resolve_camera() -> void:
	var scene := get_tree().current_scene
	if scene != null:
		var controller := scene.get_node_or_null("Xizane/CameraRig") as CameraController
		camera_overlay.set_camera_controller(controller)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera_debug") and not event.is_echo():
		camera_overlay.visible = not camera_overlay.visible
		get_viewport().set_input_as_handled()


func _refresh_status() -> void:
	var current_fps := Engine.get_frames_per_second()
	fps_label.text = "%d FPS" % current_fps if current_fps > 0 else "-- FPS"
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mouse_status.text = "Mouse captured  |  Esc releases cursor  |  R returns to the start"
	else:
		mouse_status.text = "Click the game view to control Xizane  |  Movement pauses while the cursor is free"
