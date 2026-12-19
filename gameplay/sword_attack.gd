extends Node3D
## One committed light strike using the equipped sword's tuning.

const Hitbox = preload("res://components/hitbox_component.gd")
const Hurtbox = preload("res://components/hurtbox_component.gd")
const WeaponDefinition = preload("res://data/weapon_definition.gd")
const PlayerStats = preload("res://components/player_stats_component.gd")
const GRIP_FORWARD := 0.30
const GRIP_HEIGHT := 1.05
const SWEEP_WIDTH := 0.78
const SWEEP_HEIGHT := 0.70

enum Phase {IDLE, WINDUP, ACTIVE, RECOVERY}

@onready var _hitbox: Hitbox = $Hitbox
@onready var _sweep_shape: BoxShape3D = $Hitbox/CollisionShape3D.shape as BoxShape3D

var _phase := Phase.IDLE
var _elapsed := 0.0
var _source: CharacterBody3D
var _weapon: WeaponDefinition
var _damage := 0.0
var _sight_query := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_hitbox.set_deferred("monitoring", false)
	_sight_query.collision_mask = 1
	_sight_query.collide_with_areas = false
	_sight_query.hit_from_inside = true


func is_attacking() -> bool:
	return _phase != Phase.IDLE


func is_recovering() -> bool:
	return _phase == Phase.RECOVERY


func try_start(source: CharacterBody3D, weapon: WeaponDefinition, stats: PlayerStats, direction: Vector3) -> bool:
	if is_attacking() or weapon == null or not weapon.has_valid_timing() or weapon.damage <= 0.0 or stats.health <= 0.0:
		return false
	var damage := weapon.damage * stats.strength_multiplier()
	var strike_size := Vector3(SWEEP_WIDTH, SWEEP_HEIGHT, weapon.reach_m)
	if not is_finite(damage) or damage <= 0.0 or not strike_size.is_finite() or strike_size.z <= 0.0:
		return false
	if not is_finite(weapon.stamina_cost) or weapon.stamina_cost < 0.0 or weapon.stamina_cost > stats.stamina:
		return false
	var forward := Vector3(direction.x, 0.0, direction.z)
	if not forward.is_finite() or forward.is_zero_approx():
		return false

	_source = source
	_weapon = weapon
	_damage = damage
	_phase = Phase.WINDUP
	_elapsed = 0.0
	global_basis = Basis.looking_at(forward, Vector3.UP)
	_sweep_shape.size = strike_size
	_hitbox.position = Vector3(0.0, GRIP_HEIGHT, -GRIP_FORWARD - strike_size.z * 0.5)
	# Start collecting physics overlaps before the first damaging sample.
	_hitbox.set_deferred("monitoring", true)
	if weapon.stamina_cost > 0.0 and not stats.spend_stamina(weapon.stamina_cost):
		cancel()
		return false
	return true


func advance(delta: float) -> void:
	_elapsed += delta
	match _phase:
		Phase.WINDUP:
			if _elapsed >= _weapon.windup_time and _hitbox.monitoring:
				if not _hitbox.begin_window(_source, _damage):
					cancel()
					return
				_phase = Phase.ACTIVE
				_elapsed = 0.0
				_hitbox.sample_hits(_has_clear_swing)
		Phase.ACTIVE:
			if _elapsed >= _weapon.active_time:
				_hitbox.end_window()
				_hitbox.set_deferred("monitoring", false)
				_phase = Phase.RECOVERY
				_elapsed = 0.0
			else:
				_hitbox.sample_hits(_has_clear_swing)
		Phase.RECOVERY:
			if _elapsed >= _weapon.recovery_time:
				cancel()


## The animation uses X for sweep progress and Y for blend weight.
func get_pose() -> Vector2:
	match _phase:
		Phase.WINDUP:
			return Vector2(0.0, minf(_elapsed / _weapon.windup_time, 1.0))
		Phase.ACTIVE:
			return Vector2(_elapsed / _weapon.active_time, 1.0)
		Phase.RECOVERY:
			return Vector2(1.0, 1.0 - _elapsed / _weapon.recovery_time)
	return Vector2.ZERO


func cancel_if_weapon_changed(current: WeaponDefinition) -> void:
	if is_attacking() and current != _weapon:
		cancel()


func cancel() -> void:
	if not is_attacking():
		return
	_phase = Phase.IDLE
	_elapsed = 0.0
	_source = null
	_weapon = null
	_damage = 0.0
	_hitbox.end_window()
	_hitbox.set_deferred("monitoring", false)


func _has_clear_swing(hurtbox: Hurtbox, target: Node) -> bool:
	_sight_query.from = global_position + Vector3.UP * GRIP_HEIGHT
	_sight_query.to = hurtbox.global_position
	for child in hurtbox.get_children():
		if child is CollisionShape3D and not child.disabled and child.shape != null:
			_sight_query.to = child.global_position
			break
	var excluded: Array[RID] = [_source.get_rid()]
	if target is CollisionObject3D:
		excluded.append(target.get_rid())
	_sight_query.exclude = excluded
	var obstruction := get_world_3d().direct_space_state.intersect_ray(_sight_query)
	if obstruction.is_empty():
		return true
	var collider := obstruction.get("collider") as Node
	return collider != null and target.is_ancestor_of(collider)
