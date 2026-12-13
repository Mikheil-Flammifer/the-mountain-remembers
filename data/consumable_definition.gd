extends "res://data/item_definition.gd"
## Shared tuning for an item that is removed from inventory when used.

## Health restored on one use.
@export_range(0.1, 100.0, 0.1, "or_greater") var heal_amount: float = 1.0
