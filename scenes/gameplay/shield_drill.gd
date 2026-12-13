extends "res://actors/npc/stationary_humanoid.gd"
## One stationary practice swing requested through the normal interaction route.

signal cue_changed(cue_name: StringName)

const Player = preload("res://actors/player/player.gd")
const Interactable = preload("res://interaction/interactable.gd")
const WINDUP_TIME := 0.90
const SWING_TIME := 0.14
const RECOVERY_TIME := 0.65
const PRACTICE_DAMAGE := 12.0
const REACH := 1.8
const MAX_HEIGHT_DIFFERENCE := 0.65
const SWING_HALF_ANGLE := 55.0
const STRIKE_HEIGHT := Vector3(0.0, 1.05, 0.0)

enum Phase {IDLE, WINDUP, SWING, RECOVERY}

@onready var _target: Interactable = $InteractionTarget

var cue: StringName = &"ready"
var _trainee: Player
var _phase := Phase.IDLE
var _elapsed := 0.0
var _windup_time := WINDUP_TIME
var _recovery_time := RECOVERY_TIME
var _aim := Vector3.ZERO
var _sight_query := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_sight_query.collision_mask = 1
	_sight_query.collide_with_areas = false
	_sight_query.hit_from_inside = true
	_bind_player.call_deferred()


func _bind_player() -> void:
	if not player_path.is_empty():
		super._resolve_player()
		_trainee = _player as Player
	if not is_instance_valid(_trainee):
		_target.enabled = false
		set_physics_process(false)
		return
	# Read current guard, position, and health after the trainee's own step.
	process_physics_priority = _trainee.process_physics_priority + 1
	_trainee.interaction.interacted.connect(_on_interacted)
	_trainee.camera_rig.control_state_changed.connect(_on_controls_changed)
	_trainee.returned_to_spawn.connect(_cancel_drill)
	_sight_query.exclude = [get_rid(), _trainee.get_rid()]


func _on_interacted(target: Interactable) -> void:
	if target == _target:
		_begin_swing()


func _begin_swing(
	windup_cue: StringName = &"windup",
	windup_time: float = WINDUP_TIME,
	recovery_time: float = RECOVERY_TIME,
) -> bool:
	if _phase != Phase.IDLE or not _can_practice():
		return false
	if _trainee.stats.health <= 1.0:
		_set_cue(&"rest")
		return false
	var offset := _trainee.global_position - global_position
	_aim = Vector3(offset.x, 0.0, offset.z).normalized()
	if _aim.is_zero_approx():
		return false
	var local_aim := global_basis.inverse() * _aim
	_visual.rotation.y = atan2(-local_aim.x, -local_aim.z)
	_phase = Phase.WINDUP
	_elapsed = 0.0
	_windup_time = windup_time
	_recovery_time = recovery_time
	_target.enabled = false
	_trainee.interaction.refresh_target()
	_set_cue(windup_cue)
	return true


func _physics_process(delta: float) -> void:
	if _phase == Phase.IDLE:
		if _has_trainee():
			super._physics_process(delta)
		return
	if not _can_practice():
		_cancel_drill()
		return

	_elapsed += delta
	match _phase:
		Phase.WINDUP:
			if _elapsed >= _windup_time:
				_phase = Phase.SWING
				_elapsed = 0.0
		Phase.SWING:
			if _elapsed >= SWING_TIME:
				_phase = Phase.RECOVERY
				_elapsed = 0.0
				var outcome := _resolve_impact()
				if _phase == Phase.RECOVERY:
					_set_cue(outcome)
		Phase.RECOVERY:
			if _elapsed >= _recovery_time:
				_finish_swing()
				return

	_visual.set_motion_state(0.0, true, 0.0, delta)
	match _phase:
		Phase.WINDUP:
			var raise_time := 0.22 * (_windup_time / WINDUP_TIME)
			_visual.apply_sword_attack_pose(Vector2(0.0, minf(_elapsed / raise_time, 1.0)))
		Phase.SWING:
			_visual.apply_sword_attack_pose(Vector2(_elapsed / SWING_TIME, 1.0))
		Phase.RECOVERY:
			_visual.apply_sword_attack_pose(Vector2(1.0, maxf(1.0 - _elapsed / 0.32, 0.0)))


func _resolve_impact() -> StringName:
	return _apply_impact(PRACTICE_DAMAGE)


func _apply_impact(damage: float, guard_cost: Variant = null) -> StringName:
	var offset := _trainee.global_position - global_position
	var horizontal := Vector3(offset.x, 0.0, offset.z)
	if absf(offset.y) > MAX_HEIGHT_DIFFERENCE or horizontal.length_squared() > REACH * REACH \
		or _aim.dot(horizontal.normalized()) < cos(deg_to_rad(SWING_HALF_ANGLE)):
		return &"missed"
	_sight_query.from = global_position + STRIKE_HEIGHT
	_sight_query.to = _trainee.global_position + STRIKE_HEIGHT
	if not get_world_3d().direct_space_state.intersect_ray(_sight_query).is_empty():
		return &"missed"
	var practice_damage := minf(damage, _trainee.stats.health - 1.0)
	if practice_damage <= 0.0:
		return &"rest"
	return &"blocked" if _trainee.receive_attack_from(practice_damage, global_position, guard_cost) else &"hit"


func _has_trainee() -> bool:
	return is_instance_valid(_trainee) and _trainee.is_inside_tree() and not _trainee.is_queued_for_deletion()


func _can_practice() -> bool:
	return _has_trainee() and _trainee.camera_rig.is_control_active()


func _on_controls_changed(active: bool) -> void:
	if not active:
		_cancel_drill()


func _finish_swing() -> void:
	_cancel_drill()


func _cancel_drill() -> void:
	if _phase == Phase.IDLE:
		return
	_reset_strike()
	_target.enabled = _has_trainee()
	_set_cue(&"ready")
	if _target.enabled:
		_trainee.interaction.refresh_target()


func _reset_strike() -> void:
	_phase = Phase.IDLE
	_elapsed = 0.0
	_aim = Vector3.ZERO
	_visual.reset_motion()


func _set_cue(value: StringName) -> void:
	if cue != value:
		cue = value
		cue_changed.emit(cue)
