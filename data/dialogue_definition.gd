extends Resource
## Authored conversation graph. Runtime progress belongs to each session.

const DialogueNode = preload("res://data/dialogue_node.gd")
const StableId = preload("res://core/stable_id.gd")

@export var dialogue_id: StringName
@export var entry: StringName = &"start"
@export var repeat_entry: StringName
@export var repeat_discovery: StringName
@export var is_draft: bool = true
@export var dialogue_nodes: Dictionary[String, DialogueNode] = {}
@export_storage var nodes: Dictionary = {}


## Copies the authored graph into the dictionaries used by the dialogue session.
func get_nodes() -> Dictionary:
	if dialogue_nodes.is_empty():
		return nodes.duplicate(true)
	var graph := {}
	for node_id: String in dialogue_nodes:
		var node: DialogueNode = dialogue_nodes[node_id]
		if node == null:
			graph[node_id] = null
			continue
		var choices := []
		for choice in node.choices:
			if choice == null:
				choices.append(null)
				continue
			var option := {"text": choice.text, "next": choice.next}
			if not choice.requires.is_empty():
				option["requires"] = choice.requires
			choices.append(option)
		graph[node_id] = {
			"speaker": node.speaker,
			"text": node.text,
			"next": node.next,
			"discoveries": node.discoveries.duplicate(),
			"choices": choices,
		}
	return graph


func validate() -> PackedStringArray:
	return validate_nodes(get_nodes())


func validate_nodes(graph: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	if dialogue_id.is_empty() or graph.is_empty() or graph.size() > 128:
		errors.append("Dialogue needs an ID and between 1 and 128 nodes.")
	if not graph.has(String(entry)):
		errors.append("Dialogue entry is missing.")
	if not repeat_entry.is_empty() and not graph.has(String(repeat_entry)):
		errors.append("Dialogue repeat entry is missing.")
	if (not repeat_entry.is_empty() or not repeat_discovery.is_empty()) and not StableId.is_valid(String(repeat_discovery)):
		errors.append("Dialogue repeat discovery must be a valid ID.")
	for node_id in graph:
		if not node_id is String or not graph[node_id] is Dictionary:
			errors.append("Dialogue nodes need string IDs and dictionary data.")
			continue
		var node: Dictionary = graph[node_id]
		if not node.get("speaker", "") is String or not node.get("text", "") is String:
			errors.append("Dialogue speaker and text must be strings.")
		elif str(node.get("text", "")).is_empty():
			errors.append("Dialogue text is empty: " + node_id)
		var next_id = node.get("next", "")
		if not next_id is String or (not next_id.is_empty() and not graph.has(next_id)):
			errors.append("Dialogue next link is invalid: " + node_id)
		var choices = node.get("choices", [])
		if not choices is Array or choices.size() > 3:
			errors.append("Dialogue supports up to three choices per node.")
		else:
			if not choices.is_empty() and next_id is String and not next_id.is_empty():
				errors.append("A node cannot have both choices and an automatic next link.")
			for choice in choices:
				if not choice is Dictionary:
					errors.append("Dialogue choice must be a dictionary.")
					continue
				if not choice.get("text", "") is String or str(choice.get("text", "")).is_empty():
					errors.append("Dialogue choice text is missing.")
				var target = choice.get("next", "")
				if not target is String or (not target.is_empty() and not graph.has(target)):
					errors.append("Dialogue choice link is invalid.")
				var requirement = choice.get("requires", "")
				if not requirement is String or (not requirement.is_empty() and not StableId.is_valid(requirement)):
					errors.append("Dialogue choice requirement must be a valid ID or empty.")
		var discoveries = node.get("discoveries", PackedStringArray())
		if not discoveries is Array and not discoveries is PackedStringArray:
			errors.append("Node discoveries must be an array of IDs.")
		else:
			for discovery in discoveries:
				if not discovery is String or not StableId.is_valid(discovery):
					errors.append("Invalid discovery ID.")
	return errors
