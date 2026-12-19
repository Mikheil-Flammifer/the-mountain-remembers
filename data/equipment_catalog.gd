extends Resource
## Ordered preview choices. Membership does not grant inventory ownership.
const Item = preload("res://items/equipment_item.gd")
const StableId = preload("res://core/stable_id.gd")

@export var variants: Array[Item] = []


func validation_errors(slots: Array[StringName], starters: Array[Item]) -> PackedStringArray:
	var errors := PackedStringArray()
	var known := {}
	for starter in starters:
		if starter != null:
			known[starter.item_id] = starter
	var seen := {}
	for index in variants.size():
		var item := variants[index]
		if item == null or not StableId.is_valid(String(item.item_id)):
			errors.append("Missing item or invalid ID at index %d" % index)
			continue
		if seen.has(item.item_id) or known.get(item.item_id, item) != item:
			errors.append("Duplicate equipment ID %s" % item.item_id)
		seen[item.item_id] = true
		if not slots.has(item.slot) or item.visual_scene == null:
			errors.append("Invalid slot or missing visual for %s" % item.item_id)
	return errors
