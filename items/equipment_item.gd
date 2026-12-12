extends "res://data/item_definition.gd"
## Shared, immutable item definition. Equipped state belongs to each actor.

@export var slot: StringName
@export var visual_scene: PackedScene
@export var covered_regions: PackedStringArray = []
@export var part_ids: PackedStringArray = []
