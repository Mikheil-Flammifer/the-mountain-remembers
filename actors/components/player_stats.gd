extends Node
## Per-player vitals and attribute levels. Progression currency is deliberately
## external: a future reward system may authorize calls to upgrade_stat().

signal changed
signal health_depleted
signal shield_impact(blocked: bool)

const BASE_HEALTH := 100.0
const BASE_STAMINA := 100.0
const HEALTH_PER_LEVEL := 15.0
const STAMINA_PER_LEVEL := 10.0
const STRENGTH_PER_LEVEL := 0.10
const SPRINT_DRAIN_PER_SECOND := 18.0
const JUMP_COST := 15.0
const BLOCK_HIT_COST := 20.0
const REGEN_PER_SECOND := 24.0
const REGEN_DELAY := 0.85
const SPRINT_RECOVERY_THRESHOLD := 25.0

var health_level: int = 1
var strength_level: int = 1
var endurance_level: int = 1
var health: float = BASE_HEALTH
var stamina: float = BASE_STAMINA
var guarding: bool = false
var _regen_delay_left: float = 0.0
var _exhausted: bool = false


func max_health() -> float:
	return BASE_HEALTH + (health_level - 1) * HEALTH_PER_LEVEL


func max_stamina() -> float:
	return BASE_STAMINA + (endurance_level - 1) * STAMINA_PER_LEVEL


func strength_multiplier() -> float:
	# Available to a future combat system; no attacks are implemented here.
	return 1.0 + (strength_level - 1) * STRENGTH_PER_LEVEL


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
	_regen_delay_left = REGEN_DELAY
	_set_stamina(stamina - amount)
	if stamina <= 0.0:
		_exhausted = true
	return true


func try_jump() -> bool:
	# The controller calls this only when a grounded jump is accepted.
	return spend_stamina(JUMP_COST)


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
		spend_stamina(minf(stamina, SPRINT_DRAIN_PER_SECOND * delta))
		return
	# Consume exactly the waiting portion of a tick, then restore steadily.
	var waiting := minf(delta, _regen_delay_left)
	_regen_delay_left -= waiting
	var restore_time := delta - waiting
	if restore_time > 0.0:
		_set_stamina(stamina + REGEN_PER_SECOND * restore_time)
	# Release the sprint request after exhaustion to prevent repeated bursts.
	if _exhausted and not sprint_requested and stamina >= SPRINT_RECOVERY_THRESHOLD:
		_exhausted = false


func upgrade_stat(stat: StringName) -> bool:
	# No free player-facing upgrade button: the future progression system must
	# decide when an upgrade is earned. Preserve existing missing vital points.
	match stat:
		&"health":
			health_level += 1
			if health > 0.0:
				health = minf(max_health(), health + HEALTH_PER_LEVEL)
		&"strength":
			strength_level += 1
		&"endurance":
			endurance_level += 1
			stamina = minf(max_stamina(), stamina + STAMINA_PER_LEVEL)
		_:
			return false
	changed.emit()
	return true


func _set_stamina(value: float) -> void:
	var next := clampf(value, 0.0, max_stamina())
	if next != stamina:
		stamina = next
		changed.emit()
