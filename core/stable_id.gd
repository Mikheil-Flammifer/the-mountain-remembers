extends RefCounted
## Validates persistent content keys while preserving their exact spelling.

const MAX_LENGTH: int = 128


static func is_valid(value: String) -> bool:
	if value.is_empty() or value.length() > MAX_LENGTH or value.strip_edges() != value:
		return false
	for index in value.length():
		if value.unicode_at(index) < 32:
			return false
	return true
