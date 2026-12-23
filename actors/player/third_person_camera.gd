extends Node3D
## Mouse orbit, a soft screen-space follow zone, and camera collision.
## Only this component owns mouse capture; movement consults is_control_active().

signal control_state_changed(active: bool)

const Damping = preload("res://core/damping.gd")
const ExclusiveGate = preload("res://core/exclusive_gate.gd")
const EventBus = preload("res://infrastructure/event_bus.gd")

@export_range(0.0005, 0.01, 0.0001) var mouse_sensitivity: float = 0.0025
@export_range(-85.0, -10.0) var minimum_pitch_degrees: float = -65.0
@export_range(0.0, 75.0) var maximum_pitch_degrees: float = 35.0
@export_range(1.0, 5.0) var minimum_distance: float = 2.0
@export_range(4.0, 12.0) var maximum_distance: float = 7.0
@export_range(0.1, 1.0) var zoom_step: float = 0.4

@export_group("Camera Follow")
@export var dead_zone_enabled: bool = true
## Full width and height as fractions of the viewport, not half-extents.
@export var dead_zone_size: Vector2 = Vector2(0.12, 0.16)
@export_range(1.0, 30.0, 0.5) var follow_response: float = 10.0
## Depth movement needs its own limit, even when the focus remains on screen.
@export_range(0.0, 1.5, 0.05) var depth_slack: float = 0.35
@export_range(1.0, 20.0, 0.5) var teleport_snap_distance: float = 3.0

@onready var pitch_pivot: Node3D = $Pitch
@onready var spring_arm: SpringArm3D = $Pitch/SpringArm3D
@onready var camera: Camera3D = $Pitch/SpringArm3D/Camera3D

var events := EventBus.new()
var overhead_view_enabled := false
var _settings: Node
var _controls_enabled: bool = false
var _window_focused: bool = true
var _headless: bool = false
var _modal_gate := ExclusiveGate.new()
var _resume_after_modal: bool = false
var _resume_capture_frame: int = -1
var _initial_yaw: float
var _initial_pitch: float
var _initial_distance: float
var _initial_fov: float
var _zoom_distance: float
var _lens_scale := 1.0
var _follow_target: Node3D
var _focus_offset: Vector3
var _previous_focus: Vector3
var _anchor_query := PhysicsShapeQueryParameters3D.new()
var _visibility_query := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_modal_gate.released.connect(_on_modal_gate_released)
	_headless = DisplayServer.get_name() == "headless"
	_settings = get_node_or_null("/root/GameSettings")
	_follow_target = get_parent() as Node3D
	_focus_offset = position
	# Keep scene ownership, but stop inheriting every movement of the body.
	var initial_transform := global_transform
	top_level = true
	global_transform = initial_transform
	_initial_yaw = rotation.y
	_initial_pitch = pitch_pivot.rotation.x
	_initial_distance = spring_arm.spring_length
	_initial_fov = camera.fov
	_zoom_distance = _initial_distance
	_previous_focus = get_focus_position()
	# Move the character, update its follow pivot, then sweep the spring arm.
	process_physics_priority = _follow_target.process_physics_priority + 1
	spring_arm.process_physics_priority = process_physics_priority + 1
	var anchor_shape := SphereShape3D.new()
	anchor_shape.radius = 0.18
	_anchor_query.shape = anchor_shape
	_anchor_query.margin = 0.02
	_anchor_query.collision_mask = spring_arm.collision_mask
	_visibility_query.collision_mask = spring_arm.collision_mask
	_visibility_query.hit_from_inside = true
	var body := get_parent() as PhysicsBody3D
	if body != null:
		spring_arm.add_excluded_object(body.get_rid())
		_anchor_query.exclude = [body.get_rid()]
		_visibility_query.exclude = [body.get_rid()]
	get_window().focus_exited.connect(_on_focus_exited)
	get_window().focus_entered.connect(_on_focus_entered)
	if not _headless:
		_window_focused = get_window().has_focus()
		capture_mouse()


func _physics_process(delta: float) -> void:
	# Run after the player has skipped at least one physics step. action_release
	# clears held state, but a closing choice can still be just_pressed this tick.
	if _resume_capture_frame >= 0 and Engine.get_physics_frames() >= _resume_capture_frame:
		_resume_capture_frame = -1
		capture_mouse()
	var focus := get_focus_position()
	var teleported := focus.distance_squared_to(_previous_focus) > teleport_snap_distance * teleport_snap_distance
	_previous_focus = focus
	if not dead_zone_enabled or teleported:
		global_position = focus
		if teleported:
			reset_physics_interpolation()
		return

	var camera_transform := camera.get_camera_transform()
	var view_depth := -(camera_transform.affine_inverse() * focus).z
	var zone := get_dead_zone_rect()
	if view_depth <= camera.near or not camera.get_viewport().get_visible_rect().has_area():
		global_position = focus
		return

	# Only the part beyond the box requests lateral/vertical following. The
	# damping deliberately permits a small overshoot while the view catches up.
	var screen_point := camera.unproject_position(focus)
	var boundary_screen := screen_point.clamp(zone.position, zone.end)
	var correction := Vector3.ZERO
	if not screen_point.is_equal_approx(boundary_screen):
		correction = focus - camera.project_position(boundary_screen, view_depth)

	# A screen rectangle alone cannot handle walking straight towards/away from
	# a 3D camera. Limit that lag independently of zoom and arm collision.
	var depth_axis := camera_transform.basis.z.normalized()
	var depth_error := (focus - global_position).dot(depth_axis)
	correction += depth_axis * (depth_error - clampf(depth_error, -depth_slack, depth_slack))
	var candidate := global_position + correction * Damping.weight(follow_response, delta)
	global_position = _safe_anchor(focus, candidate)


func get_focus_position() -> Vector3:
	return _follow_target.global_transform * _focus_offset


func get_focus_screen_position() -> Vector2:
	var focus := get_focus_position()
	if camera.is_position_behind(focus):
		return Vector2(-10000.0, -10000.0)
	return camera.unproject_position(focus)


func get_dead_zone_rect() -> Rect2:
	var viewport_rect := camera.get_viewport().get_visible_rect()
	var fraction := dead_zone_size.clamp(Vector2.ZERO, Vector2(0.8, 0.8))
	var zone_size := viewport_rect.size * fraction
	# Follow the boom pivot when the hillside lifts the camera. Otherwise
	# following the screen centre pulls the boom back into the terrain.
	var center := viewport_rect.get_center()
	if not is_zero_approx(camera.rotation.x) and not camera.is_position_behind(global_position):
		center.y = camera.unproject_position(global_position).y
	return Rect2(center - zone_size * 0.5, zone_size)


func _safe_anchor(focus: Vector3, candidate: Vector3) -> Vector3:
	var offset := candidate - focus
	if offset.length_squared() < 0.000001:
		return candidate
	var space := get_world_3d().direct_space_state
	_anchor_query.transform = Transform3D(Basis.IDENTITY, focus)
	_anchor_query.motion = offset
	# cast_motion ignores an overlap at its origin. In that exceptional case,
	# discard lag and let the arm resolve the camera from the player's focus.
	if not space.intersect_shape(_anchor_query, 1).is_empty():
		return focus
	var travel := space.cast_motion(_anchor_query)
	if travel[0] < 1.0:
		candidate = focus + offset * maxf(0.0, travel[0] - 0.02 / offset.length())

	# Two clear legs around a corner do not guarantee a clear line of sight.
	# Check the requested full boom: the arm may extend AFTER this component.
	# Using its previous hit length would miss occlusion on the extension tick.
	_visibility_query.from = focus
	_visibility_query.to = candidate + spring_arm.global_basis.z.normalized() * spring_arm.spring_length
	if not space.intersect_ray(_visibility_query).is_empty():
		return focus
	return candidate


## A longer lens brings distant scenery closer. Extend the boom by the same
## factor to preserve the actor's framing and leave the user's zoom independent.
func set_lens_scale(factor: float) -> void:
	_lens_scale = maxf(1.0, factor)
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_initial_fov) * 0.5) / _lens_scale))
	spring_arm.spring_length = _zoom_distance * _lens_scale


func _input(event: InputEvent) -> void:
	if is_modal_blocked():
		return
	# Escape remains available even if another Control handles keyboard events.
	if event.is_action_pressed("release_mouse"):
		release_mouse()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if is_modal_blocked():
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and not is_control_active():
			capture_mouse()
			get_viewport().set_input_as_handled()
			return
		if is_control_active():
			var zoom_multiplier: float = _settings.call("camera_zoom_scale") if is_instance_valid(_settings) else 1.0
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var direction := -1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
				var step := direction * zoom_step * zoom_multiplier
				_zoom_distance = clampf(_zoom_distance + step, minimum_distance, maximum_distance)
				spring_arm.spring_length = _zoom_distance * _lens_scale
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and is_control_active():
		# screen_relative avoids sensitivity changing with viewport/UI stretch.
		var motion_scale: Vector2 = _settings.call("camera_motion_scale") if is_instance_valid(_settings) else Vector2.ONE
		rotation.y = wrapf(rotation.y - event.screen_relative.x * mouse_sensitivity * motion_scale.x, -PI, PI)
		var pitch: float = pitch_pivot.rotation.x - event.screen_relative.y * mouse_sensitivity * motion_scale.y
		if overhead_view_enabled:
			# Stop lowering the boom before it hits the nave floor. Continue
			# tilting just the lens so the player can see the entire vault.
			pitch = clampf(pitch + camera.rotation.x, deg_to_rad(minimum_pitch_degrees), PI / 2)
			pitch_pivot.rotation.x = minf(pitch, deg_to_rad(10.0))
			camera.rotation.x = pitch - pitch_pivot.rotation.x
		else:
			pitch_pivot.rotation.x = clampf(pitch, deg_to_rad(minimum_pitch_degrees), deg_to_rad(maximum_pitch_degrees))
		get_viewport().set_input_as_handled()


func capture_mouse() -> void:
	if not _window_focused or is_modal_blocked() or _resume_capture_frame >= 0:
		return
	_controls_enabled = true
	# Headless callers may drive synthetic input without a window or mouse.
	if not _headless:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	control_state_changed.emit(is_control_active())


func release_mouse() -> void:
	_controls_enabled = false
	_resume_capture_frame = -1
	if not _headless:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	control_state_changed.emit(false)


func is_control_active() -> bool:
	return not is_modal_blocked() and _controls_enabled and _window_focused and (
		_headless or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	)


func is_modal_blocked() -> bool:
	return _modal_gate.is_held()


func try_block_controls(requester: Node) -> bool:
	var resume := is_control_active() or _resume_capture_frame >= 0
	if not _modal_gate.try_acquire(requester):
		return false
	_resume_after_modal = resume
	_release_gameplay_actions()
	release_mouse()
	events.modal_controls_changed.emit(true)
	return true


func release_control_block(requester: Node) -> bool:
	return _modal_gate.release(requester)


func _on_modal_gate_released() -> void:
	_release_gameplay_actions()
	var resume := _resume_after_modal
	_resume_after_modal = false
	if resume and _window_focused:
		_resume_capture_frame = Engine.get_physics_frames() + 1
	else:
		control_state_changed.emit(false)
	events.modal_controls_changed.emit(false)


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
	if overhead_view_enabled:
		camera.rotation.x = 0.0
	_zoom_distance = _initial_distance
	spring_arm.spring_length = _zoom_distance * _lens_scale
	global_position = get_focus_position()
	_previous_focus = global_position
	reset_physics_interpolation()


func _on_focus_exited() -> void:
	_window_focused = false
	_resume_after_modal = false
	release_mouse()
	_release_gameplay_actions()


func _release_gameplay_actions() -> void:
	# Prevent held controls from sticking when the application regains focus.
	# Input polling is independent of GUI event handling, including choice keys.
	for action in [&"move_forward", &"move_backward", &"move_left", &"move_right", &"sprint", &"jump", &"guard_shield", &"light_attack", &"reset_player", &"toggle_hat", &"toggle_sword", &"toggle_shield", &"toggle_tunic", &"cycle_shield", &"cycle_garment", &"cycle_sword", &"cycle_head", &"interact", &"open_journal", &"open_inventory", &"use_quick_item"]:
		Input.action_release(action)


func _on_focus_entered() -> void:
	_window_focused = true
	# An explicit click resumes play, so returning to the window cannot move Xizane.


func _exit_tree() -> void:
	_resume_after_modal = false
	_resume_capture_frame = -1
	_modal_gate.reset()
	if not _headless:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
