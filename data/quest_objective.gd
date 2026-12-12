extends Resource
## An objective that applies when all required discovery IDs are present.

@export_multiline var objective_text: String = ""
@export var required_discoveries: PackedStringArray = []


func matches(discoveries: PackedStringArray) -> bool:
	for required_discovery: String in required_discoveries:
		if not discoveries.has(required_discovery):
			return false
	return true
