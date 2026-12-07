extends Resource
## Authored journal text and the small courtyard lead's objective wording.

@export var entries: Dictionary = {}
@export var objective_start: String
@export var objective_after_witness: String
@export var objective_after_note: String
@export var objective_complete: String


func get_entries(discoveries: PackedStringArray) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for discovery in discoveries:
		if entries.has(discovery):
			var entry: Dictionary = entries[discovery].duplicate(true)
			entry["id"] = discovery
			result.append(entry)
	return result


func get_objective(discoveries: PackedStringArray) -> String:
	var heard_account := discoveries.has("witness_lead")
	var found_note := discoveries.has("folded_note")
	if heard_account and found_note:
		return objective_complete
	if heard_account:
		return objective_after_witness
	if found_note:
		return objective_after_note
	return objective_start
