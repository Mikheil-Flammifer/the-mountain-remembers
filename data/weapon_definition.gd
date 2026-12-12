extends "res://items/equipment_item.gd"
## Shared game balance values for a weapon. The defaults leave tuning unset.

@export_group("Weapon Tuning")
## Base damage before modifiers.
@export_range(0.0, 100.0, 0.1, "or_greater") var damage: float = 0.0
## Authored gameplay weight in kilograms.
@export_range(0.0, 10.0, 0.01, "or_greater") var weight_kg: float = 0.0
## Prototype reach from the wielder's grip in world meters. Mesh and hitbox dimensions are authored separately.
@export_range(0.0, 3.0, 0.01, "or_greater") var reach_m: float = 0.0
## Stamina assigned to a standard attack.
@export_range(0.0, 100.0, 0.1, "or_greater") var stamina_cost: float = 0.0
