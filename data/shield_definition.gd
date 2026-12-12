extends "res://items/equipment_item.gd"
## Shared shield tuning. Stamina and guard state belong to each actor.

@export_group("Shield Tuning")
## Defence rating from zero to one.
@export_range(0.0, 1.0, 0.01) var defence: float = 0.0
## Authored gameplay weight in kilograms.
@export_range(0.0, 10.0, 0.01, "or_greater") var weight_kg: float = 0.0
## Stability rating from zero to one for future guard tuning.
@export_range(0.0, 1.0, 0.01) var stability: float = 0.0
## Stamina spent when a confirmed hit is blocked by this raised shield.
@export_range(0.1, 100.0, 0.1, "or_greater") var guard_stamina_cost: float = 20.0
