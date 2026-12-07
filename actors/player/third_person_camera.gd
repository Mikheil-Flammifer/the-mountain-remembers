extends Node3D
## Mouse orbit and collision for the prototype's third-person camera.
## Only this component owns mouse capture; movement consults is_control_active().

signal control_state_changed(active: bool)

@export_range(0.0005, 0.01, 0.0001) var mouse_sensitivity: float = 0.0025
@export_range(-85.0, -10.0) var minimum_pitch_degrees: float = -65.0
@export_range(0.0, 75.0) var maximum_pitch_degrees: float = 35.0
@export_range(1.0, 5.0) var minimum_distance: float = 2.0
@export_range(4.0, 12.0) var maximum_distance: float = 7.0
@export_range(0.1, 1.0) var zoom_step: float = 0.4

@onready var pitch_pivot: Node3D = $Pitch
@onready var spring_arm: SpringArm3D = $Pitch/SpringArm3D

var _controls_enabled: bool = false
var _window_focused: bool = true
var _headless: bool = false
var _initial_yaw: float
var _initial_pitch: float
var _initial_distance: float


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_initial_yaw = rotation.y
	_initial_pitch = pitch_pivot.rotation.x
	_initial_distance = spring_arm.spring_length
	var body := get_parent() as PhysicsBody3D
	if body != null:
		spring_arm.add_excluded_object(body.get_rid())
	get_window().focus_exited.connect(_on_focus_exited)
	get_window().focus_entered.connect(_on_focus_entered)
	if not _headless:
		_window_focused = get_window().has_focus()
		capture_mouse()


func _input(event: InputEvent) -> void:
	# Escape remains available even if another Control handles keyboard events.
	if event.is_action_pressed("release_mouse"):
		release_mouse()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and not is_control_active():
			capture_mouse()
			get_viewport().set_input_as_handled()
			return
		if is_control_active():
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				spring_arm.spring_length = maxf(minimum_distance, spring_arm.spring_length - zoom_step)
				get_viewport().set_input_as_handled()
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				spring_arm.spring_length = minf(maximum_distance, spring_arm.spring_length + zoom_step)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and is_control_active():
		# screen_relative avoids sensitivity changing with viewport/UI stretch.
		rotation.y = wrapf(rotation.y - event.screen_relative.x * mouse_sensitivity, -PI, PI)
		pitch_pivot.rotation.x = clampf(
			pitch_pivot.rotation.x - event.screen_relative.y * mouse_sensitivity,
			deg_to_rad(minimum_pitch_degrees),
			deg_to_rad(maximum_pitch_degrees)
		)
		get_viewport().set_input_as_handled()


func capture_mouse() -> void:
	if not _window_focused:
		return
	_controls_enabled = true
	# Headless callers may drive synthetic input without a window or mouse.
	if not _headless:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	control_state_changed.emit(is_control_active())


func release_mouse() -> void:
	_controls_enabled = false
	if not _headless:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	control_state_changed.emit(false)


func is_control_active() -> bool:
	return _controls_enabled and _window_focused and (
		_headless or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	)


func movement_direction(input_vector: Vector2) -> Vector3:
	# Camera pitch must not reduce movement speed or push the actor into the floor.
	var forward := -global_basis.z
	var right := global_basis.x
	forward.y = 0.0
	right.y = 0.0
	return right.normalized() * input_vector.x - forward.normalized() * input_vector.y


func reset_view() -> void:
	rotation.y = _initial_yaw
	pitch_pivot.rotation.x = _initial_pitch
	spring_arm.spring_length = _initial_distance
	reset_physics_interpolation()


func _on_focus_exited() -> void:
	_window_focused = false
	release_mouse()
	# Prevent held controls from sticking when the application regains focus.
	for action in [&"move_forward", &"move_backward", &"move_left", &"move_right", &"sprint", &"jump", &"reset_player"]:
		Input.action_release(action)


func _on_focus_entered() -> void:
	_window_focused = true
	# An explicit click resumes play, so returning to the window cannot move Xizane.


func _exit_tree() -> void:
	if not _headless:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
