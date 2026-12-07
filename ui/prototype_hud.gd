extends CanvasLayer
## Low-frequency diagnostics for the movement prototype, not a hardware benchmark.

@onready var fps_label: Label = %FpsLabel
@onready var mouse_status: Label = %MouseStatus


func _ready() -> void:
	_refresh_status()


func _refresh_status() -> void:
	var current_fps := Engine.get_frames_per_second()
	fps_label.text = "%d FPS" % current_fps if current_fps > 0 else "-- FPS"
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mouse_status.text = "Mouse captured  |  Esc releases cursor  |  R returns to the start"
	else:
		mouse_status.text = "Click the game view to control Xizane  |  Movement pauses while the cursor is free"
