extends Node
## Per-player vitals and attribute levels. Progression currency is deliberately
## external: a future reward system may authorize calls to upgrade_stat().

signal changed
signal health_depleted
signal shield_impact(blocked: bool)

const CharacterDefinition = preload("res://data/character_definition.gd")
const Health = preload("res://components/health_component.gd")
const BLOCK_HIT_COST := 20.0

static var _default_tuning := CharacterDefinition.new()

@export var definition: CharacterDefinition:
	set(value):
		definition = value
		var tuning := value if value != null and value.has_valid_tuning() else _default_tuning
		if _tuning == tuning:
			return
		var missing_stamina := maxf(max_stamina() - stamina, 0.0)
		_tuning = tuning
		stamina = maxf(max_stamina() - missing_stamina, 0.0)
		if stamina <= 0.0:
			_exhausted = true
		_refresh_health_limit()

var health_level: int = 1:
	set(value):
		if value == health_level:
			return
		health_level = value
		_refresh_health_limit()
var strength_level: int = 1
var endurance_level: int = 1
var health: float:
	get:
		return _health_component.current_health
	set(value):
		_health_component.current_health = value
var stamina: float = _default_tuning.base_stamina
var guarding: bool = false
var _health_component := Health.new()
var _tuning: CharacterDefinition = _default_tuning
var _regen_delay_left: float = 0.0
var _exhausted: bool = false


func _init() -> void:
	_health_component.name = &"HealthComponent"
	_health_component.max_health = _tuning.base_health
	add_child(_health_component)
	_health_component.changed.connect(func() -> void: changed.emit())
	_health_component.depleted.connect(func() -> void: health_depleted.emit())


func max_health() -> float:
	return _health_component.max_health


func max_stamina() -> float:
	return _tuning.base_stamina + (endurance_level - 1) * _tuning.stamina_per_level


func strength_multiplier() -> float:
	# Available to a future combat system; no attacks are implemented here.
	return _tuning.base_strength_multiplier + (strength_level - 1) * _tuning.strength_per_level


func apply_damage(amount: float) -> void:
	_health_component.apply_damage(amount)


func heal(amount: float) -> void:
	_health_component.heal(amount)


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
			return true
		&"strength":
			strength_level += 1
		&"endurance":
			endurance_level += 1
			stamina = minf(max_stamina(), stamina + _tuning.stamina_per_level)
		_:
			return false
	changed.emit()
	return true


func _refresh_health_limit() -> void:
	var maximum := _tuning.base_health + (health_level - 1) * _tuning.health_per_level
	if maximum == max_health():
		changed.emit()
	else:
		_health_component.max_health = maximum


func _set_stamina(value: float) -> void:
	var next := clampf(value, 0.0, max_stamina())
	if next != stamina:
		stamina = next
		changed.emit()
