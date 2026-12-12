extends Resource
## Shared objective rules. Discovered IDs belong to each playthrough.

const QuestObjective = preload("res://data/quest_objective.gd")

@export_multiline var fallback_objective: String = ""
## Order matching rules from highest to lowest priority.
@export var objective_rules: Array[QuestObjective] = []


func get_objective(discoveries: PackedStringArray) -> String:
	for rule in objective_rules:
		if rule == null or rule.required_discoveries.is_empty() or rule.objective_text.strip_edges().is_empty():
			continue
		if rule.matches(discoveries):
			return rule.objective_text
	return fallback_objective
