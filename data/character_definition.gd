extends Resource
## Shared character appearance and tuning. Runtime state belongs to each actor.

const EquipmentItem = preload("res://items/equipment_item.gd")

@export_group("Base Attributes")
@export_range(0.1, 1000.0, 0.1, "or_greater") var base_health: float = 100.0
@export_range(0.1, 1000.0, 0.1, "or_greater") var base_stamina: float = 100.0
@export_range(0.01, 10.0, 0.01, "or_greater") var base_strength_multiplier: float = 1.0

@export_group("Level Gains")
@export_range(0.0, 100.0, 0.1, "or_greater") var health_per_level: float = 15.0
@export_range(0.0, 100.0, 0.1, "or_greater") var stamina_per_level: float = 10.0
@export_range(0.0, 1.0, 0.01, "or_greater") var strength_per_level: float = 0.10

@export_group("Stamina")
@export_range(0.1, 100.0, 0.1, "or_greater") var sprint_drain_per_second: float = 18.0
@export_range(0.1, 100.0, 0.1, "or_greater") var jump_cost: float = 15.0
@export_range(0.1, 100.0, 0.1, "or_greater") var regen_per_second: float = 24.0
@export_range(0.0, 10.0, 0.01, "or_greater") var regen_delay: float = 0.85
@export_range(0.0, 100.0, 0.1, "or_greater") var sprint_recovery_threshold: float = 25.0

@export_group("Evade")
@export_range(0.1, 100.0, 0.1, "or_greater") var evade_cost: float = 22.0
@export_range(0.1, 20.0, 0.1, "or_greater") var evade_speed: float = 8.5
@export_range(0.01, 1.0, 0.01, "or_greater") var evade_duration: float = 0.24

@export_group("Appearance")
@export var starting_equipment: Array[EquipmentItem] = []


func has_valid_tuning() -> bool:
	for value: float in [
		base_health, base_stamina, base_strength_multiplier, sprint_drain_per_second, jump_cost, regen_per_second,
		evade_cost, evade_speed, evade_duration,
	]:
		if not is_finite(value) or value <= 0.0:
			return false
	for value: float in [health_per_level, stamina_per_level, strength_per_level, regen_delay, sprint_recovery_threshold]:
		if not is_finite(value) or value < 0.0:
			return false
	return true
