extends Resource
## Shared item identity and display data. Item state belongs to each actor.

@export var item_id: StringName
@export var display_name: String
## Optional compact, translatable caption for the inventory grid.
@export var inventory_label: String
@export_multiline var description: String
@export var hud_icon: Texture2D
## Extra authoring data keyed by a stable name.
@export var properties: Dictionary[StringName, Variant] = {}
