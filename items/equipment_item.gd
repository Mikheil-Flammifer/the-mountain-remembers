extends Resource
## Shared, immutable item definition. Equipped state belongs to each actor.

@export var item_id: StringName
@export var display_name: String
@export var slot: StringName
@export var visual_scene: PackedScene
@export var hud_icon: Texture2D
@export var covered_regions: PackedStringArray = []
@export var part_ids: PackedStringArray = []
