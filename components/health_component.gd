class_name HealthComponent
extends Node
## Per-instance health for any scene that responds to damage.

signal changed
signal depleted

const DEFAULT_MAX_HEALTH := 100.0

## Changing capacity preserves missing points. Depleted health stays at zero.
@export_range(0.1, 1000.0, 0.1, "or_greater") var max_health: float = DEFAULT_MAX_HEALTH:
	set(value):
		if not is_finite(value) or value <= 0.0 or value == max_health:
			return
		var missing := max_health - current_health
		max_health = value
		var next := maxf(max_health - missing, 0.0) if current_health > 0.0 else 0.0
		if next == current_health:
			changed.emit()
		else:
			current_health = next

var current_health: float = DEFAULT_MAX_HEALTH:
	set(value):
		if not is_finite(value):
			return
		var next := clampf(value, 0.0, max_health)
		if next == current_health:
			return
		var became_depleted := current_health > 0.0 and next == 0.0
		current_health = next
		changed.emit()
		if became_depleted:
			depleted.emit()


func apply_damage(amount: float) -> void:
	if is_finite(amount) and amount > 0.0:
		current_health -= amount


func heal(amount: float) -> void:
	if is_finite(amount) and amount > 0.0:
		# Cap the input before adding so even a very large finite heal is safe.
		current_health += minf(amount, max_health - current_health)
