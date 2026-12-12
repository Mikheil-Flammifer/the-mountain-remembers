extends Resource
## Journal entries and the quest that supplies the current objective.

const QuestDefinition = preload("res://data/quest_definition.gd")

@export var entries: Dictionary = {}
@export var quest: QuestDefinition


func get_entries(discoveries: PackedStringArray) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for discovery in discoveries:
		if entries.has(discovery):
			var entry: Dictionary = entries[discovery].duplicate(true)
			entry["id"] = discovery
			result.append(entry)
	return result


func get_objective(discoveries: PackedStringArray) -> String:
	return quest.get_objective(discoveries) if quest != null else ""
