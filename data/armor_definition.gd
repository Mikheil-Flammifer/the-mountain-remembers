extends "res://items/equipment_item.gd"
## Shared prototype armor tuning and material descriptions.

@export_group("Armor Tuning")
## Protection rating from zero to one.
@export_range(0.0, 1.0, 0.01) var protection: float = 0.0
## Authored gameplay weight in kilograms.
@export_range(0.0, 20.0, 0.01, "or_greater") var weight_kg: float = 0.0
## Descriptive material names for the item.
@export var materials: PackedStringArray = []
