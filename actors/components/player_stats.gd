extends Node
## Per-player vitals and attribute levels. StoryProgress owns earned training.

signal changed
signal health_depleted
signal shield_impact(blocked: bool)

const CharacterDefinition = preload("res://data/character_definition.gd")
const Health = preload("res://components/health_component.gd")
const Stamina = preload("res://components/stamina_component.gd")
const BLOCK_HIT_COST := 20.0

static var _default_tuning := CharacterDefinition.new()

@export var definition: CharacterDefinition:
	set(value):
		definition = value
		var tuning := value if value != null and value.has_valid_tuning() else _default_tuning
		if _tuning == tuning:
			return
		_tuning = tuning
		_updating_vitals = true
		_apply_stamina_tuning()
		_updating_vitals = false
		if stamina <= 0.0:
			_exhausted = true
		# Refresh health last so one notification sees both new capacities.
		_refresh_health_limit()

var health_level: int = 1:
	set(value):
		if value == health_level:
			return
		health_level = value
		_refresh_health_limit()
var strength_level: int = 1
var endurance_level: int = 1:
	set(value):
		if value == endurance_level:
			return
		endurance_level = value
		var previous_maximum := max_stamina()
		_refresh_stamina_limit()
		if previous_maximum == max_stamina():
			_on_vitals_changed()
var health: float:
	get:
		return _health_component.current_health
	set(value):
		_health_component.current_health = value
var stamina: float:
	get:
		return _stamina_component.current_stamina
	set(value):
		_stamina_component.current_stamina = value
var guarding: bool = false
var _health_component := Health.new()
var _stamina_component := Stamina.new()
var _tuning: CharacterDefinition = _default_tuning
var _updating_vitals := false
var _exhausted: bool = false


func _init() -> void:
	_health_component.name = &"HealthComponent"
	_health_component.max_health = _tuning.base_health
	add_child(_health_component)
	_health_component.changed.connect(_on_vitals_changed)
	_health_component.depleted.connect(func() -> void: health_depleted.emit())
	_stamina_component.name = &"StaminaComponent"
	_apply_stamina_tuning()
	add_child(_stamina_component)
	_stamina_component.changed.connect(_on_vitals_changed)


func max_health() -> float:
	return _health_component.max_health


func max_stamina() -> float:
	return _stamina_component.max_stamina


func strength_multiplier() -> float:
	return _tuning.base_strength_multiplier + (strength_level - 1) * _tuning.strength_per_level


func apply_damage(amount: float) -> void:
	_health_component.apply_damage(amount)


func heal(amount: float) -> void:
	_health_component.heal(amount)


## Rest restores the current vitals of a living actor.
func rest() -> bool:
	if health <= 0.0:
		return false
	var needed_health := health < max_health()
	var was_exhausted := _exhausted
	_updating_vitals = true
	_exhausted = false
	health = max_health()
	var refilled_stamina := _stamina_component.refill()
	_updating_vitals = false
	var recovered := needed_health or was_exhausted or refilled_stamina
	if recovered:
		changed.emit()
	return recovered


func can_sprint() -> bool:
	return not _exhausted and stamina > 0.0


func spend_stamina(amount: float) -> bool:
	if not _stamina_component.spend(amount):
		return false
	if stamina <= 0.0:
		_exhausted = true
	return true


func try_jump() -> bool:
	# The controller calls this only when a jump can take off.
	return spend_stamina(_tuning.jump_cost)


func try_evade() -> bool:
	return spend_stamina(_tuning.evade_cost)


func evade_speed() -> float:
	return _tuning.evade_speed


func evade_duration() -> float:
	return _tuning.evade_duration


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
	if not is_finite(delta) or delta <= 0.0:
		return
	if sprinting and can_sprint():
		spend_stamina(minf(stamina, _tuning.sprint_drain_per_second * delta))
		return
	_stamina_component.recover(delta)
	# Release the sprint request after exhaustion to prevent repeated bursts.
	if _exhausted and not sprint_requested and stamina >= minf(_tuning.sprint_recovery_threshold, max_stamina()):
		_exhausted = false


## Applies a saved set of absolute levels as one attribute change.
func apply_training_levels(levels: Dictionary) -> void:
	var next_health: Variant = levels.get("health", 1)
	var next_strength: Variant = levels.get("strength", 1)
	var next_endurance: Variant = levels.get("endurance", 1)
	if not (next_health is int and next_strength is int and next_endurance is int):
		return
	if next_health < 1 or next_strength < 1 or next_endurance < 1:
		return
	if health_level == next_health and strength_level == next_strength and endurance_level == next_endurance:
		return
	_updating_vitals = true
	strength_level = next_strength
	endurance_level = next_endurance
	if stamina <= 0.0:
		_exhausted = true
	health_level = next_health
	_updating_vitals = false
	changed.emit()


func upgrade_stat(stat: StringName) -> bool:
	# The caller authorizes the upgrade. Preserve existing missing vital points.
	match stat:
		&"health":
			health_level += 1
			return true
		&"strength":
			strength_level += 1
		&"endurance":
			endurance_level += 1
			return true
		_:
			return false
	changed.emit()
	return true


func _refresh_health_limit() -> void:
	var maximum := _tuning.base_health + (health_level - 1) * _tuning.health_per_level
	if maximum == max_health():
		_on_vitals_changed()
	else:
		_health_component.max_health = maximum


func _refresh_stamina_limit() -> void:
	_stamina_component.max_stamina = _tuning.base_stamina + (endurance_level - 1) * _tuning.stamina_per_level


func _apply_stamina_tuning() -> void:
	_stamina_component.regen_per_second = _tuning.regen_per_second
	_stamina_component.regen_delay = _tuning.regen_delay
	_refresh_stamina_limit()


func _on_vitals_changed() -> void:
	if not _updating_vitals:
		changed.emit()
