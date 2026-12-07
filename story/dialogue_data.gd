extends Resource
## Authored conversation graph. Runtime progress never mutates this resource.

const MAX_ID_LENGTH: int = 128

@export var dialogue_id: StringName
@export var entry: StringName = &"start"
@export var repeat_entry: StringName
@export var repeat_discovery: StringName
@export var is_draft: bool = true
@export var nodes: Dictionary = {}


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if dialogue_id.is_empty() or nodes.is_empty() or nodes.size() > 128:
		errors.append("Dialogue needs an ID and between 1 and 128 nodes.")
	if not nodes.has(String(entry)):
		errors.append("Dialogue entry is missing.")
	if not repeat_entry.is_empty() and not nodes.has(String(repeat_entry)):
		errors.append("Dialogue repeat entry is missing.")
	if (not repeat_entry.is_empty() or not repeat_discovery.is_empty()) and not _valid_discovery_id(String(repeat_discovery)):
		errors.append("Dialogue repeat discovery must be a valid ID.")
	for node_id in nodes:
		if not node_id is String or not nodes[node_id] is Dictionary:
			errors.append("Dialogue nodes need string IDs and dictionary data.")
			continue
		var node: Dictionary = nodes[node_id]
		if not node.get("speaker", "") is String or not node.get("text", "") is String:
			errors.append("Dialogue speaker and text must be strings.")
		elif str(node.get("text", "")).is_empty():
			errors.append("Dialogue text is empty: " + node_id)
		var next_id = node.get("next", "")
		if not next_id is String or (not next_id.is_empty() and not nodes.has(next_id)):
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
				if not target is String or (not target.is_empty() and not nodes.has(target)):
					errors.append("Dialogue choice link is invalid.")
				var requirement = choice.get("requires", "")
				if not requirement is String or (not requirement.is_empty() and not _valid_discovery_id(requirement)):
					errors.append("Dialogue choice requirement must be a valid ID or empty.")
		var discoveries = node.get("discoveries", PackedStringArray())
		if not discoveries is Array and not discoveries is PackedStringArray:
			errors.append("Node discoveries must be an array of IDs.")
		else:
			for discovery in discoveries:
				if not discovery is String or not _valid_discovery_id(discovery):
					errors.append("Invalid discovery ID.")
	return errors


func _valid_discovery_id(id: String) -> bool:
	# Match StoryProgress's persisted-ID contract before accepting authored data.
	if id.is_empty() or id.length() > MAX_ID_LENGTH or id.strip_edges() != id:
		return false
	for index in id.length():
		if id.unicode_at(index) < 32:
			return false
	return true
