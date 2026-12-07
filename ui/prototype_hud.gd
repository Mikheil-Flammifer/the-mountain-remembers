extends CanvasLayer
## Low-frequency diagnostics and event-driven equipment status for the prototype.

const CameraController = preload("res://actors/player/third_person_camera.gd")
const CameraOverlay = preload("res://ui/camera_dead_zone_overlay.gd")

@onready var fps_label: Label = %FpsLabel
@onready var mouse_status: Label = %MouseStatus
@onready var camera_overlay: CameraOverlay = %CameraDeadZoneOverlay
@onready var equipment_status: Label = %EquipmentStatus

var _equipment_component: Node
var _camera_controller: CameraController


func _ready() -> void:
	_refresh_status()
	_resolve_actor.call_deferred()


func _resolve_actor() -> void:
	var scene := get_tree().current_scene
	if scene != null:
		_camera_controller = scene.get_node_or_null("Xizane/CameraRig") as CameraController
		camera_overlay.set_camera_controller(_camera_controller)
		_equipment_component = scene.get_node_or_null("Xizane/EquipmentComponent")
	if is_instance_valid(_equipment_component):
		_equipment_component.connect("equipment_changed", _refresh_equipment)
		_refresh_equipment()
	else:
		equipment_status.text = "Equipment unavailable"


func _refresh_equipment() -> void:
	if is_instance_valid(_equipment_component):
		equipment_status.text = str(_equipment_component.call("get_summary"))


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera_debug") and not event.is_echo():
		camera_overlay.visible = not camera_overlay.visible
		get_viewport().set_input_as_handled()


func _refresh_status() -> void:
	var current_fps := Engine.get_frames_per_second()
	fps_label.text = "%d FPS" % current_fps if current_fps > 0 else "-- FPS"
	if is_instance_valid(_camera_controller) and _camera_controller.is_modal_blocked():
		mouse_status.text = "Story panel open  |  Close the panel to return to exploration"
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mouse_status.text = "Mouse captured  |  Esc releases cursor  |  R returns to the start"
	else:
		mouse_status.text = "Click the game view to control Xizane  |  Movement pauses while the cursor is free"
