extends RefCounted
## Receipts survive a journal reset. Each eligible discovery earns at most one point.

var _earned := PackedStringArray()
var _levels: Dictionary
var _capacity: int


func _init(initial_levels: Dictionary, capacity: int) -> void:
	_levels = initial_levels.duplicate()
	_capacity = capacity


func restore(saved: Dictionary, eligible: PackedStringArray, discoveries: PackedStringArray) -> void:
	_earned = saved.earned_discoveries.duplicate()
	_levels = saved.levels.duplicate()
	# Reconcile older saves and newly eligible discoveries without writing on load.
	for id in discoveries:
		award(id, eligible)


func award(id: String, eligible: PackedStringArray) -> bool:
	if not eligible.has(id) or _earned.has(id) or _earned.size() >= _capacity:
		return false
	_earned.append(id)
	return true


func points() -> int:
	var available := _earned.size()
	for level: int in _levels.values():
		available -= level - 1
	return available


func spend(stat: StringName) -> bool:
	var key := String(stat)
	if not _levels.has(key) or points() <= 0:
		return false
	_levels[key] += 1
	return true


func levels() -> Dictionary:
	return _levels.duplicate()


func snapshot() -> Dictionary:
	return {"earned_discoveries": _earned.duplicate(), "levels": levels()}
