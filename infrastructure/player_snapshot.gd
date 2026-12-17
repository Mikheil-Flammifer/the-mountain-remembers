extends RefCounted
## Player fields that travel with the journal in the same atomic save.
## Only replace the live snapshot after validation, even when disk writes fail.

const SaveService = preload("res://infrastructure/save_service.gd")
const StableId = preload("res://core/stable_id.gd")

var loadout: Dictionary = {}
var inventory_ids := PackedStringArray()
var pickup_ids := PackedStringArray()
var checkpoint := ""


func restore(snapshot: Dictionary) -> void:
	loadout = snapshot.loadout
	inventory_ids = snapshot.inventory_ids
	pickup_ids = snapshot.collected_pickups
	checkpoint = snapshot.checkpoint_id


func update_equipment(equipment: Dictionary, inventory: PackedStringArray, collected: PackedStringArray) -> bool:
	var state := SaveService.normalize_player_state(equipment, inventory, collected)
	if not state.ok:
		return false
	if equipment == loadout and state.inventory_ids == inventory_ids and state.collected_pickups == pickup_ids:
		return false
	loadout = equipment.duplicate(true)
	inventory_ids = state.inventory_ids
	pickup_ids = state.collected_pickups
	return true


func update_checkpoint(id: StringName) -> bool:
	var key := String(id)
	if key == checkpoint or not StableId.is_valid(key):
		return false
	checkpoint = key
	return true


func save(path: String, discoveries: PackedStringArray, training: Dictionary) -> Dictionary:
	return SaveService.save_journal(path, discoveries, loadout, checkpoint, inventory_ids, pickup_ids, training)


func reset_journal(path: String, training: Dictionary) -> Dictionary:
	return SaveService.reset_journal(path, loadout, checkpoint, inventory_ids, pickup_ids, training)
