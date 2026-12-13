extends "res://scenes/gameplay/shield_drill.gd"
## An opt-in stationary bout using the shield drill's telegraphed swings.

const Health = preload("res://components/health_component.gd")
const Hurtbox = preload("res://components/hurtbox_component.gd")
const BOUT_RANGE := 4.5
const WINDUP_RANGE := 2.1
const HEAVY_WINDUP_TIME := 1.35
const HEAVY_RECOVERY_TIME := 1.05
const HEAVY_DAMAGE := 22.0
const HEAVY_GUARD_COST := 34

@onready var _health: Health = $HealthComponent
@onready var _hurtbox: Hurtbox = $BodyHurtbox

var _bout_active := false
var _interrupt_left := 0.0
var _heavy_swing := false
var _next_swing_heavy := false


func _ready() -> void:
	_hurtbox.set_damage_handler(_receive_strike)
	_health.depleted.connect(_on_partner_depleted)
	super._ready()


func is_bout_active() -> bool:
	return _bout_active


func _on_interacted(target: Interactable) -> void:
	if target != _target or _bout_active or not _can_practice():
		return
	if _trainee.stats.health <= 1.0:
		_set_cue(&"rest")
		return
	_health.current_health = _health.max_health
	_next_swing_heavy = false
	_bout_active = true
	_hurtbox.set_deferred(&"monitorable", true)
	_target.enabled = false
	_trainee.interaction.refresh_target()
	_set_cue(&"active")


func _physics_process(delta: float) -> void:
	if _bout_active:
		if not _can_practice() or global_position.distance_squared_to(_trainee.global_position) > BOUT_RANGE * BOUT_RANGE:
			_end_bout(&"ended")
			return
		if _trainee.stats.health <= 1.0:
			_end_bout(&"lost")
			return
		_interrupt_left = maxf(0.0, _interrupt_left - delta)
		if _phase == Phase.IDLE and _interrupt_left == 0.0:
			var offset := _trainee.global_position - global_position
			if absf(offset.y) <= MAX_HEIGHT_DIFFERENCE and Vector2(offset.x, offset.z).length_squared() <= WINDUP_RANGE * WINDUP_RANGE:
				_begin_next_swing()
			else:
				_set_cue(&"approach")
	super._physics_process(delta)


func _begin_next_swing() -> void:
	_heavy_swing = _next_swing_heavy
	var started := _begin_swing(&"heavy_windup", HEAVY_WINDUP_TIME, HEAVY_RECOVERY_TIME) \
		if _heavy_swing else _begin_swing()
	if started:
		_next_swing_heavy = not _heavy_swing


func _resolve_impact() -> StringName:
	var outcome := _apply_impact(HEAVY_DAMAGE, HEAVY_GUARD_COST) if _heavy_swing else super._resolve_impact()
	if _bout_active and _trainee.stats.health <= 1.0:
		_end_bout(&"lost")
	return outcome


func _finish_swing() -> void:
	_reset_strike()


func _cancel_drill() -> void:
	_end_bout(&"ended")


func _receive_strike(damage: float) -> bool:
	if not _bout_active or not _can_practice() or _trainee.stats.health <= 1.0 or _health.current_health <= 0.0:
		return false
	_health.apply_damage(damage)
	if _bout_active and _phase == Phase.WINDUP and not _heavy_swing:
		_reset_strike()
		_interrupt_left = RECOVERY_TIME
		_set_cue(&"interrupted")
	return true


func _on_partner_depleted() -> void:
	_end_bout(&"won")


func _end_bout(outcome: StringName) -> void:
	if not _bout_active:
		return
	_bout_active = false
	_interrupt_left = 0.0
	_hurtbox.set_deferred(&"monitorable", false)
	_reset_strike()
	_target.enabled = _has_trainee()
	_set_cue(outcome)
	if _target.enabled:
		_trainee.interaction.refresh_target()
