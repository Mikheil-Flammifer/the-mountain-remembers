extends RefCounted
## One playthrough of a shared dialogue definition. No scene or input dependencies.
## Select the visible choices before awarding discoveries from the current line.

const DialogueDefinition = preload("res://data/dialogue_definition.gd")

var current_node_id: StringName
var speaker := ""
var text := ""
var is_draft := true
var discoveries := PackedStringArray()

var _graph: Dictionary = {}
var _choices: Array[Dictionary] = []


func start(definition: DialogueDefinition, known: PackedStringArray) -> bool:
	if definition == null or not current_node_id.is_empty():
		return false
	var graph := definition.get_nodes()
	var errors := definition.validate_nodes(graph)
	if not errors.is_empty():
		push_warning("Cannot open dialogue: " + "; ".join(errors))
		return false
	_graph = graph
	is_draft = definition.is_draft
	var entry := definition.entry
	if not definition.repeat_entry.is_empty() and known.has(String(definition.repeat_discovery)):
		entry = definition.repeat_entry
	_enter(entry, known)
	return true


func has_choices() -> bool:
	return not _choices.is_empty()


func available_choices() -> Array[Dictionary]:
	return _choices.duplicate(true)


func advance(known: PackedStringArray) -> bool:
	if current_node_id.is_empty() or has_choices():
		return false
	var node: Dictionary = _graph[String(current_node_id)]
	_enter(StringName(node.get("next", "")), known)
	return true


func choose(index: int, known: PackedStringArray) -> bool:
	if index < 0 or index >= _choices.size():
		return false
	_enter(StringName(_choices[index].get("next", "")), known)
	return true


func _enter(id: StringName, known: PackedStringArray) -> void:
	current_node_id = id
	_choices.clear()
	if id.is_empty():
		_graph.clear()
		speaker = ""
		text = ""
		discoveries.clear()
		return
	var node: Dictionary = _graph[String(id)]
	speaker = node.get("speaker", "")
	text = node.text
	discoveries = PackedStringArray(node.get("discoveries", []))
	for choice: Dictionary in node.get("choices", []):
		var requirement := String(choice.get("requires", ""))
		if requirement.is_empty() or known.has(requirement):
			_choices.append(choice)
