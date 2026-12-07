extends Node
## Event-driven equipment visuals; no per-frame work or item physics bodies.

signal equipment_changed

const EquipmentItem = preload("res://items/equipment_item.gd")
const SLOTS: Array[StringName] = [&"head", &"right_hand", &"left_hand", &"garment"]

@export_node_path("Node3D") var visual_root_path: NodePath = ^"../VisualRoot"
@export var starting_items: Array[EquipmentItem] = []

var _visual_root: Node3D
var _equipped: Dictionary[StringName, EquipmentItem] = {}
var _visuals: Dictionary[StringName, Node3D] = {}
var _defaults: Dictionary[StringName, EquipmentItem] = {}


func _ready() -> void:
	_visual_root = get_node_or_null(visual_root_path) as Node3D
	if _visual_root == null or not _visual_root.has_method("get_equipment_socket"):
		push_error("EquipmentComponent needs a humanoid visual with equipment sockets.")
		return
	for item in starting_items:
		if item != null and SLOTS.has(item.slot):
			_defaults[item.slot] = item
			equip(item)


func equip(item: EquipmentItem) -> bool:
	if item == null or not SLOTS.has(item.slot) or item.visual_scene == null:
		return false
	if not is_instance_valid(_visual_root):
		return false
	if _equipped.get(item.slot) == item:
		return true
	var socket := _visual_root.call("get_equipment_socket", item.slot) as Node3D
	if socket == null:
		return false
	var candidate := item.visual_scene.instantiate()
	if not candidate is Node3D:
		candidate.free()
		return false
	var instance := candidate as Node3D
	socket.add_child(instance)
	# Validate the replacement before removing the currently equipped visual.
	if not _visual_root.call("configure_equipped_visual", instance, item.slot):
		socket.remove_child(instance)
		instance.queue_free()
		return false
	_remove_visual(item.slot)
	instance.name = "EquippedVisual"
	_equipped[item.slot] = item
	_visuals[item.slot] = instance
	_refresh_coverage()
	equipment_changed.emit()
	return true


func unequip(slot: StringName) -> bool:
	if not _equipped.has(slot):
		return false
	_remove_visual(slot)
	_equipped.erase(slot)
	_refresh_coverage()
	equipment_changed.emit()
	return true


func toggle_slot(slot: StringName) -> bool:
	if _equipped.has(slot):
		return unequip(slot)
	return equip(_defaults.get(slot))


func get_equipped_item(slot: StringName) -> EquipmentItem:
	return _equipped.get(slot)


func get_equipped_visual(slot: StringName) -> Node3D:
	return _visuals.get(slot)


func get_summary() -> String:
	return "Hat %s  |  Sword %s  |  Shield %s  |  Tunic %s" % [
		"on" if _equipped.has(&"head") else "off",
		"on" if _equipped.has(&"right_hand") else "off",
		"on" if _equipped.has(&"left_hand") else "off",
		"on" if _equipped.has(&"garment") else "off",
	]


func _remove_visual(slot: StringName) -> void:
	var previous := _visuals.get(slot) as Node3D
	if is_instance_valid(previous):
		previous.get_parent().remove_child(previous)
		previous.queue_free()
	_visuals.erase(slot)


func _refresh_coverage() -> void:
	var covered := PackedStringArray()
	for item: EquipmentItem in _equipped.values():
		for region in item.covered_regions:
			if not covered.has(region):
				covered.append(region)
	_visual_root.call("set_covered_regions", covered)
