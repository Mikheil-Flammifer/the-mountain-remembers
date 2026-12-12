class_name HurtboxComponent
extends Area3D
## A damage receiver with one recipient identity across overlapping shapes.

const Health = preload("res://components/health_component.gd")

@export var health: Health
## Defaults to this area's immediate parent.
@export var recipient: Node:
	set(value):
		recipient = value
		_use_parent_recipient = value == null

var _use_parent_recipient := true
var _damage_handler: Callable
var _has_damage_handler := false


func _init() -> void:
	collision_layer = 8
	collision_mask = 0
	monitoring = false
	monitorable = true


## The handler receives the damage amount and returns whether it accepted the hit.
func set_damage_handler(handler: Callable) -> void:
	_damage_handler = handler
	_has_damage_handler = true


func get_recipient() -> Node:
	var target := get_parent() if _use_parent_recipient else recipient
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return null
	return target


func receive_damage(amount: float) -> bool:
	if not is_finite(amount) or amount <= 0.0:
		return false
	if _has_damage_handler:
		if not _damage_handler.is_valid():
			return false
		var accepted: Variant = _damage_handler.call(amount)
		return accepted is bool and accepted
	if not is_instance_valid(health) or health.is_queued_for_deletion() or health.current_health <= 0.0:
		return false
	health.apply_damage(amount)
	return true
