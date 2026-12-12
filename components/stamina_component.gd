class_name StaminaComponent
extends Node
## Per-instance stamina with explicit spending and recovery.

signal changed

const DEFAULT_MAX_STAMINA := 100.0

## Changing capacity preserves missing points, including when stamina is empty.
@export_range(0.1, 1000.0, 0.1, "or_greater") var max_stamina: float = DEFAULT_MAX_STAMINA:
	set(value):
		if not is_finite(value) or value <= 0.0 or value == max_stamina:
			return
		var missing := max_stamina - current_stamina
		max_stamina = value
		var next := maxf(max_stamina - missing, 0.0)
		if next == current_stamina:
			changed.emit()
		else:
			current_stamina = next

@export_range(0.0, 100.0, 0.1, "or_greater") var regen_per_second: float = 24.0:
	set(value):
		if is_finite(value) and value >= 0.0:
			regen_per_second = value

@export_range(0.0, 10.0, 0.01, "or_greater") var regen_delay: float = 0.85:
	set(value):
		if is_finite(value) and value >= 0.0:
			regen_delay = value

var current_stamina: float = DEFAULT_MAX_STAMINA:
	set(value):
		if not is_finite(value):
			return
		var next := clampf(value, 0.0, max_stamina)
		if next != current_stamina:
			current_stamina = next
			changed.emit()

var _regen_delay_left: float = 0.0


func spend(amount: float) -> bool:
	if not is_finite(amount) or amount <= 0.0 or amount > current_stamina:
		return false
	_regen_delay_left = regen_delay
	current_stamina -= amount
	return true


## Refills the gauge and clears any pending recovery delay.
func refill() -> bool:
	var recovered := current_stamina < max_stamina or _regen_delay_left > 0.0
	_regen_delay_left = 0.0
	current_stamina = max_stamina
	return recovered


func recover(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	var waiting := minf(delta, _regen_delay_left)
	_regen_delay_left -= waiting
	var restore_time := delta - waiting
	if restore_time > 0.0:
		current_stamina += minf(regen_per_second * restore_time, max_stamina - current_stamina)
