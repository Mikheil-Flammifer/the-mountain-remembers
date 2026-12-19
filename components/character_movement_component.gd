class_name CharacterMovementComponent
extends Node
## Collision-aware movement for a parent CharacterBody3D. The caller supplies intent each physics tick.

@export_range(1.0, 40.0) var ground_acceleration: float = 22.0
@export_range(1.0, 50.0) var ground_braking: float = 32.0
## Speed range (m/s) for softer starts and stops. Zero preserves linear response.
@export_range(0.0, 2.0, 0.05) var ground_ease_band: float = 0.0
@export_range(0.0, 20.0) var air_acceleration: float = 6.0
@export_range(1.0, 10.0) var jump_speed: float = 5.0
@export_range(0.0, 0.25, 0.01) var ledge_jump_grace: float = 0.10
@export_range(0.0, 0.25, 0.01) var jump_buffer_time: float = 0.12
@export_range(1.0, 3.0, 0.05) var released_jump_gravity: float = 1.85
@export_range(1.0, 3.0, 0.05) var falling_gravity: float = 1.45

@onready var _body := get_parent() as CharacterBody3D

var _ledge_grace_left: float = 0.0
var _jump_buffer_left: float = 0.0
enum State { IDLE, WALKING, RUNNING, JUMPING, FALLING, LANDING }
var state := State.FALLING


func is_grounded() -> bool:
	return state != State.JUMPING and state != State.FALLING


## Reports whether this tick launched a jump. An optional callback can deny an eligible takeoff.
func step(
	delta: float,
	direction: Vector3,
	speed: float,
	movement_enabled: bool = true,
	jump_pressed: bool = false,
	jump_held: bool = false,
	allow_jump: Callable = Callable(),
	running: bool = false
) -> bool:
	if _body == null:
		return false
	var was_grounded := is_grounded()
	_update_horizontal_velocity(direction, speed, movement_enabled, was_grounded, delta)
	var jumped := _update_jump(movement_enabled, was_grounded, jump_pressed, jump_held, allow_jump, delta)
	_body.move_and_slide()
	_resolve_state(was_grounded, running)
	if movement_enabled and was_grounded and not is_grounded() and not jumped:
		_ledge_grace_left = ledge_jump_grace
	return jumped


## Resolve after collision so pushing against a wall never counts as running.
func _resolve_state(was_grounded: bool, running: bool) -> void:
	if not _body.is_on_floor():
		state = State.JUMPING if _body.velocity.y > 0.0 else State.FALLING
	elif not was_grounded:
		state = State.LANDING
	else:
		var travel := _body.get_real_velocity()
		if Vector2(travel.x, travel.z).length_squared() <= 0.01:
			state = State.IDLE
		else:
			state = State.RUNNING if running else State.WALKING


func reset_motion() -> void:
	if _body != null:
		_body.velocity = Vector3.ZERO
	_ledge_grace_left = 0.0
	_jump_buffer_left = 0.0
	# A teleport can leave the last slide's floor result cached on the body.
	state = State.FALLING


func _update_horizontal_velocity(direction: Vector3, speed: float, movement_enabled: bool, grounded: bool, delta: float) -> void:
	if not movement_enabled:
		_body.velocity.x = 0.0
		_body.velocity.z = 0.0
		return

	var horizontal := Vector2(_body.velocity.x, _body.velocity.z)
	var steering := Vector2(direction.x, direction.z)
	var target := steering * speed
	if grounded:
		var slowing := steering.is_zero_approx() or horizontal.dot(target) < 0.0 or horizontal.length_squared() > target.length_squared()
		var rate := ground_braking if slowing else ground_acceleration
		if ground_ease_band > 0.0:
			# Ease out of rest and into the requested velocity. Keep a minimum
			# response for short taps and cross zero promptly on reversals.
			var remaining := horizontal.distance_to(target)
			var edge := remaining if slowing else minf(horizontal.length(), remaining)
			rate *= lerpf(.45, 1.0, smoothstep(0.0, ground_ease_band, edge))
		horizontal = horizontal.move_toward(target, rate * delta)
	elif not steering.is_zero_approx():
		# Carry takeoff speed and allow limited steering from the same momentum.
		target = steering.normalized() * maxf(horizontal.length(), target.length())
		horizontal = horizontal.move_toward(target, air_acceleration * delta)

	_body.velocity.x = horizontal.x
	_body.velocity.z = horizontal.y


func _update_jump(movement_enabled: bool, grounded: bool, jump_pressed: bool, jump_held: bool, allow_jump: Callable, delta: float) -> bool:
	if not movement_enabled or grounded:
		_ledge_grace_left = 0.0
	if not movement_enabled:
		_jump_buffer_left = 0.0

	var wants_jump := movement_enabled and jump_pressed
	if wants_jump:
		_jump_buffer_left = jump_buffer_time
	if (wants_jump or _jump_buffer_left > 0.0) and (grounded or _ledge_grace_left > 0.0):
		_jump_buffer_left = 0.0
		if allow_jump.is_null() or (allow_jump.is_valid() and allow_jump.call()):
			_ledge_grace_left = 0.0
			_body.velocity.y = jump_speed
			return true

	_jump_buffer_left = maxf(0.0, _jump_buffer_left - delta)
	_ledge_grace_left = maxf(0.0, _ledge_grace_left - delta)
	if grounded:
		_body.velocity.y = maxf(_body.velocity.y, 0.0)
	else:
		var vertical_gravity := falling_gravity
		if _body.velocity.y > 0.0:
			vertical_gravity = 1.0 if movement_enabled and jump_held else released_jump_gravity
		var gravity := _body.get_gravity()
		_body.velocity += Vector3(gravity.x, gravity.y * vertical_gravity, gravity.z) * delta
		_body.velocity.y = maxf(_body.velocity.y, -35.0)
	return false
