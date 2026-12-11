extends RefCounted
## A scene-local claim that can only be released by its current owner.

signal released

var _owner: Node


func is_held() -> bool:
	return _owner != null


func try_acquire(owner: Node) -> bool:
	if is_held() or not is_instance_valid(owner) or not owner.is_inside_tree():
		return false
	_owner = owner
	_owner.tree_exiting.connect(_release_claim)
	return true


func release(owner: Node) -> bool:
	if not is_held() or owner != _owner:
		return false
	_release_claim()
	return true


## Discard the claim when the gate's scope exits.
func reset() -> void:
	if is_held():
		_owner.tree_exiting.disconnect(_release_claim)
		_owner = null


func _release_claim() -> void:
	reset()
	released.emit()
