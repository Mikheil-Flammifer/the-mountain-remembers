extends Node
## Per-player vitals and attribute levels. Progression currency is deliberately
## external: a future reward system may authorize calls to upgrade_stat().

signal changed
signal health_depleted
signal shield_impact(blocked: bool)

const CharacterDefinition = preload("res://data/character_definition.gd")
const BLOCK_HIT_COST := 20.0

static var _default_tuning := CharacterDefinition.new()

@export var definition: CharacterDefinition:
	set(value):
		definition = value
		var tuning := value if value != null and value.has_valid_tuning() else _default_tuning
		if _tuning == tuning:
			return
		var missing_health := maxf(max_health() - health, 0.0)
		var missing_stamina := maxf(max_stamina() - stamina, 0.0)
		var was_alive := health > 0.0
		_tuning = tuning
		health = maxf(max_health() - missing_health, 0.0) if was_alive else 0.0
		stamina = maxf(max_stamina() - missing_stamina, 0.0)
		if stamina <= 0.0:
			_exhausted = true
		changed.emit()
		if was_alive and health <= 0.0:
			health_depleted.emit()

var health_level: int = 1
var strength_level: int = 1
var endurance_level: int = 1
var health: float = _default_tuning.base_health
var stamina: float = _default_tuning.base_stamina
var guarding: bool = false
var _tuning: CharacterDefinition = _default_tuning
var _regen_delay_left: float = 0.0
var _exhausted: bool = false


func max_health() -> float:
	return _tuning.base_health + (health_level - 1) * _tuning.health_per_level


func max_stamina() -> float:
	return _tuning.base_stamina + (endurance_level - 1) * _tuning.stamina_per_level


func strength_multiplier() -> float:
	# Available to a future combat system; no attacks are implemented here.
	return _tuning.base_strength_multiplier + (strength_level - 1) * _tuning.strength_per_level


func apply_damage(amount: float) -> void:
	if not is_finite(amount) or amount <= 0.0 or health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	changed.emit()
	if health <= 0.0:
		health_depleted.emit()


func heal(amount: float) -> void:
	if not is_finite(amount) or amount <= 0.0 or health >= max_health():
		return
	health = minf(max_health(), health + amount)
	changed.emit()


func can_sprint() -> bool:
	return not _exhausted and stamina > 0.0


func spend_stamina(amount: float) -> bool:
	# Reusable for later actions. An unaffordable action does not spend points.
	if not is_finite(amount) or amount <= 0.0 or amount > stamina:
		return false
	_regen_delay_left = _tuning.regen_delay
	_set_stamina(stamina - amount)
	if stamina <= 0.0:
		_exhausted = true
	return true


func try_jump() -> bool:
	# The controller calls this only when a jump can take off.
	return spend_stamina(_tuning.jump_cost)


func set_guarding(active: bool) -> void:
	if guarding == active:
		return
	guarding = active
	changed.emit()


func try_block_hit(cost: float = BLOCK_HIT_COST) -> bool:
	# Only invoke for a confirmed impact on an equipped, raised shield.
	# Merely raising/holding the shield never calls this or spends stamina.
	if not guarding or not is_finite(cost) or cost <= 0.0:
		return false
	var blocked := stamina >= cost
	if stamina > 0.0:
		spend_stamina(minf(stamina, cost))
	# An unaffordable impact breaks the guard, spending remaining stamina.
	shield_impact.emit(blocked)
	return blocked


func update_stamina(delta: float, sprinting: bool, sprint_requested: bool) -> void:
	if delta <= 0.0:
		return
	if sprinting and can_sprint():
		spend_stamina(minf(stamina, _tuning.sprint_drain_per_second * delta))
		return
	# Consume exactly the waiting portion of a tick, then restore steadily.
	var waiting := minf(delta, _regen_delay_left)
	_regen_delay_left -= waiting
	var restore_time := delta - waiting
	if restore_time > 0.0:
		_set_stamina(stamina + _tuning.regen_per_second * restore_time)
	# Release the sprint request after exhaustion to prevent repeated bursts.
	if _exhausted and not sprint_requested and stamina >= minf(_tuning.sprint_recovery_threshold, max_stamina()):
		_exhausted = false


func upgrade_stat(stat: StringName) -> bool:
	# No free player-facing upgrade button: the future progression system must
	# decide when an upgrade is earned. Preserve existing missing vital points.
	match stat:
		&"health":
			health_level += 1
			if health > 0.0:
				health = minf(max_health(), health + _tuning.health_per_level)
		&"strength":
			strength_level += 1
		&"endurance":
			endurance_level += 1
			stamina = minf(max_stamina(), stamina + _tuning.stamina_per_level)
		_:
			return false
	changed.emit()
	return true


func _set_stamina(value: float) -> void:
	var next := clampf(value, 0.0, max_stamina())
	if next != stamina:
		stamina = next
		changed.emit()
