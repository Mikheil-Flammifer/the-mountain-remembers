extends "res://interaction/interactable.gd"
## Routes an interaction to the parent pickup's item transfer.

const EquipmentPickup = preload("res://items/world_pickups/equipment_pickup.gd")
const EquipmentComponent = preload("res://actors/components/equipment_component.gd")
const EquipmentInventory = preload("res://gameplay/equipment_inventory.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const ItemDefinition = preload("res://data/item_definition.gd")

@onready var _pickup := get_parent() as EquipmentPickup


func is_available() -> bool:
	return super.is_available() and is_instance_valid(_pickup) and _pickup.can_collect()


func try_equip(equipment: EquipmentComponent, inventory: EquipmentInventory = null) -> bool:
	if not is_available():
		return false
	var pickup_key := _pickup.pickup_id
	return _pickup.try_collect(func(item: ItemDefinition) -> bool:
		var gear := item as EquipmentItem
		return gear != null and _equip_item(gear, equipment, inventory, pickup_key)
	)


func try_pick_up(equipment: EquipmentComponent, inventory: EquipmentInventory) -> bool:
	if not is_available() or not is_instance_valid(inventory) or inventory.is_queued_for_deletion():
		return false
	var pickup_key := _pickup.pickup_id
	return _pickup.try_collect(func(item: ItemDefinition) -> bool:
		var gear := item as EquipmentItem
		if gear == null:
			return inventory.collect(item, pickup_key)
		return _equip_item(gear, equipment, inventory, pickup_key)
	)


func _equip_item(item: EquipmentItem, equipment: EquipmentComponent, inventory: EquipmentInventory, pickup_key: StringName) -> bool:
	if not is_instance_valid(equipment) or equipment.is_queued_for_deletion():
		return false
	if inventory == null:
		return equipment.equip(item)
	if not is_instance_valid(inventory) or inventory.is_queued_for_deletion():
		return false
	if not inventory.can_collect(item, pickup_key) or not equipment.equip(item):
		return false
	return inventory.collect(item, pickup_key)
