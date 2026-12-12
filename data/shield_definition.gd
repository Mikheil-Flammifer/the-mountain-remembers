extends "res://items/equipment_item.gd"
## Shared shield tuning. Stamina and guard state belong to each actor.

## Stamina spent when a confirmed hit is blocked by this raised shield.
@export_range(0.1, 100.0, 0.1, "or_greater") var guard_stamina_cost: float = 20.0
