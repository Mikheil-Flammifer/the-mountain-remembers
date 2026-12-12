extends Node
## Event-driven equipment visuals; no per-frame work or item physics bodies.

signal equipment_changed

const EquipmentItem = preload("res://items/equipment_item.gd")
const CharacterDefinition = preload("res://data/character_definition.gd")
const SLOTS: Array[StringName] = [&"head", &"right_hand", &"left_hand", &"garment"]

@export_node_path("Node3D") var visual_root_path: NodePath = ^"../VisualRoot"
@export var definition: CharacterDefinition
@export var starting_items: Array[EquipmentItem] = []

var _visual_root: Node3D
var _equipped: Dictionary[StringName, EquipmentItem] = {}
var _visuals: Dictionary[StringName, Node3D] = {}
var _last_selected: Dictionary[StringName, EquipmentItem] = {}


func _ready() -> void:
	_visual_root = get_node_or_null(visual_root_path) as Node3D
	if _visual_root == null or not _visual_root.has_method("get_equipment_socket"):
		push_error("EquipmentComponent needs a humanoid visual with equipment sockets.")
		return
	for item in get_starting_items():
		if item != null and SLOTS.has(item.slot):
			equip(item)


func get_starting_items() -> Array[EquipmentItem]:
	var items := definition.starting_equipment if definition != null else starting_items
	return items.duplicate()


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
	_last_selected[item.slot] = item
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
	return equip(_last_selected.get(slot))


func cycle_slot(slot: StringName, variants: Array[EquipmentItem]) -> bool:
	if not SLOTS.has(slot) or variants.is_empty():
		return false
	var current: EquipmentItem = _last_selected.get(slot)
	var index := variants.find(current)
	for offset in range(1, variants.size() + 1):
		var candidate := variants[(index + offset) % variants.size()]
		if candidate != null and candidate.slot == slot and equip(candidate):
			return true
	return false


func get_equipped_item(slot: StringName) -> EquipmentItem:
	return _equipped.get(slot)


func get_equipped_visual(slot: StringName) -> Node3D:
	return _visuals.get(slot)


func capture_loadout() -> Dictionary:
	var loadout := {}
	for slot in SLOTS:
		var selected: EquipmentItem = _last_selected.get(slot)
		if selected != null and not selected.item_id.is_empty():
			loadout[String(slot)] = {"item_id": String(selected.item_id), "equipped": _equipped.has(slot)}
	return loadout


func restore_loadout(loadout: Dictionary, available: Array[EquipmentItem]) -> void:
	for slot in SLOTS:
		var entry: Dictionary = loadout.get(String(slot), {})
		if entry.is_empty():
			continue
		for item in available:
			if item == null or item.slot != slot or String(item.item_id) != entry.item_id:
				continue
			if entry.equipped:
				equip(item)
			else:
				_last_selected[slot] = item
				unequip(slot)
			break


func get_summary() -> String:
	return "%s · %s\n%s · %s" % [
		tr(_equipped[&"head"].display_name) if _equipped.has(&"head") else tr("Headgear off"),
		tr(_equipped[&"right_hand"].display_name) if _equipped.has(&"right_hand") else tr("Weapon off"),
		tr(_equipped[&"left_hand"].display_name) if _equipped.has(&"left_hand") else tr("Shield off"),
		tr(_equipped[&"garment"].display_name) if _equipped.has(&"garment") else tr("Garment off"),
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
