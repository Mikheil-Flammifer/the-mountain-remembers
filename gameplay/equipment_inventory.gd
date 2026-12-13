extends Node
## Per-actor item ownership and receipts for placed pickups.

signal changed

const EquipmentItem = preload("res://items/equipment_item.gd")
const ItemDefinition = preload("res://data/item_definition.gd")
const ConsumableDefinition = preload("res://data/consumable_definition.gd")
const StableId = preload("res://core/stable_id.gd")
const SaveService = preload("res://infrastructure/save_service.gd")

var _definitions: Dictionary[String, ItemDefinition] = {}
var _item_ids := PackedStringArray()
var _pickup_ids := PackedStringArray()


func register_item(item: ItemDefinition) -> void:
	if item == null:
		return
	var item_id := String(item.item_id)
	if StableId.is_valid(item_id) and not _definitions.has(item_id):
		_definitions[item_id] = item


func get_items() -> Array[EquipmentItem]:
	var items: Array[EquipmentItem] = []
	for carried in get_carried_items():
		var gear := carried as EquipmentItem
		if gear != null:
			items.append(gear)
	return items


func get_carried_items() -> Array[ItemDefinition]:
	var items: Array[ItemDefinition] = []
	for item_id in _item_ids:
		var item: ItemDefinition = _definitions.get(item_id)
		if item != null:
			items.append(item)
	return items


func get_quick_item() -> ConsumableDefinition:
	for item_id in _item_ids:
		var item := _definitions.get(item_id) as ConsumableDefinition
		if item != null and is_finite(item.heal_amount) and item.heal_amount > 0.0:
			return item
	return null


## Removes ownership while keeping any recorded world pickup.
func remove_item(item_id: StringName) -> bool:
	var index := _item_ids.find(String(item_id))
	if index < 0:
		return false
	_item_ids.remove_at(index)
	changed.emit()
	return true


func get_item_ids() -> PackedStringArray:
	return _item_ids.duplicate()


func get_pickup_ids() -> PackedStringArray:
	return _pickup_ids.duplicate()


func restore(item_ids: PackedStringArray, pickup_ids: PackedStringArray, starters: Array[EquipmentItem]) -> void:
	var saved_items := _valid_ids(item_ids, SaveService.MAX_INVENTORY_IDS)
	var restored_pickups := _valid_ids(pickup_ids, SaveService.MAX_PICKUP_IDS)
	var restored_items := PackedStringArray()
	# Reserve space for every saved ID, including definitions unavailable today.
	var free_slots := SaveService.MAX_INVENTORY_IDS - saved_items.size()
	for starter in starters:
		register_item(starter)
		if starter == null:
			continue
		var item_id := String(starter.item_id)
		if not _definitions.has(item_id) or restored_items.has(item_id):
			continue
		if saved_items.has(item_id):
			restored_items.append(item_id)
		elif free_slots > 0:
			restored_items.append(item_id)
			free_slots -= 1
	for item_id in saved_items:
		if not restored_items.has(item_id):
			restored_items.append(item_id)
	if restored_items == _item_ids and restored_pickups == _pickup_ids:
		return
	_item_ids = restored_items
	_pickup_ids = restored_pickups
	changed.emit()


func has_collected(pickup_id: StringName) -> bool:
	return _pickup_ids.has(String(pickup_id))


func can_collect(item: ItemDefinition, pickup_id: StringName) -> bool:
	if item == null:
		return false
	var item_id := String(item.item_id)
	if not StableId.is_valid(item_id):
		return false
	var already_owned := _item_ids.has(item_id)
	if item is ConsumableDefinition and already_owned:
		return false
	if not already_owned and _item_ids.size() >= SaveService.MAX_INVENTORY_IDS:
		return false
	return pickup_id.is_empty() or (
		StableId.is_valid(String(pickup_id)) and not has_collected(pickup_id)
		and _pickup_ids.size() < SaveService.MAX_PICKUP_IDS
	)


func collect(item: ItemDefinition, pickup_id: StringName) -> bool:
	if not can_collect(item, pickup_id):
		return false
	register_item(item)
	var item_id := String(item.item_id)
	var added_item := not _item_ids.has(item_id)
	if added_item:
		_item_ids.append(item_id)
	if not pickup_id.is_empty():
		_pickup_ids.append(String(pickup_id))
	if added_item or not pickup_id.is_empty():
		changed.emit()
	return true


static func _valid_ids(ids: PackedStringArray, limit: int) -> PackedStringArray:
	var result := PackedStringArray()
	for id in ids:
		if result.size() >= limit:
			break
		if StableId.is_valid(id) and not result.has(id):
			result.append(id)
	return result
