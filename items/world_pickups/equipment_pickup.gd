extends Node3D
## A world representation of one shared item definition.

const EquipmentItem = preload("res://items/equipment_item.gd")
const ItemDefinition = preload("res://data/item_definition.gd")
const StableId = preload("res://core/stable_id.gd")

@export var definition: ItemDefinition
## A stable ID records collection across visits. An empty ID lasts for this visit.
@export var pickup_id: StringName
## A separate model for display in the world. Required for garments and ordinary items.
@export var world_visual: PackedScene

@onready var _visual_anchor: Node3D = $VisualAnchor

var _item: ItemDefinition
var _visual: Node3D
var _collecting := false


func _ready() -> void:
	add_to_group(&"equipment_pickups")
	var item := definition
	if item == null or not StableId.is_valid(String(item.item_id)) or is_instance_valid(_visual):
		return
	if not pickup_id.is_empty() and not StableId.is_valid(String(pickup_id)):
		return
	var source := world_visual
	var gear := item as EquipmentItem
	if gear != null:
		match gear.slot:
			&"head", &"right_hand", &"left_hand":
				if source == null:
					source = gear.visual_scene
			&"garment":
				pass
			_:
				return
	if source == null or not source.can_instantiate():
		return
	var instance := source.instantiate()
	if not instance is Node3D:
		if instance != null:
			instance.free()
		return
	_visual_anchor.add_child(instance)
	_visual = instance
	_item = item


func can_collect() -> bool:
	return _item != null and is_instance_valid(_visual) and is_inside_tree() and not is_queued_for_deletion() and not _collecting


## Give the definition to the receiver and consume this pickup on acceptance.
func try_collect(accept_item: Callable) -> bool:
	if not can_collect() or not accept_item.is_valid():
		return false
	_collecting = true
	var accepted: Variant = accept_item.callv([_item])
	_collecting = false
	if not (accepted is bool and accepted):
		return false
	queue_free()
	return true
