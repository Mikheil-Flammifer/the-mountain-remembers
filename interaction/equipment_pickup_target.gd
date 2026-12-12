extends "res://interaction/interactable.gd"
## Routes an interaction to the parent pickup's equipment transfer.

const EquipmentPickup = preload("res://items/world_pickups/equipment_pickup.gd")
const EquipmentComponent = preload("res://actors/components/equipment_component.gd")

@onready var _pickup := get_parent() as EquipmentPickup


func is_available() -> bool:
	return super.is_available() and is_instance_valid(_pickup) and _pickup.can_collect()


func try_equip(equipment: EquipmentComponent) -> bool:
	if not is_available() or not is_instance_valid(equipment) or equipment.is_queued_for_deletion():
		return false
	return _pickup.try_collect(equipment.equip)
