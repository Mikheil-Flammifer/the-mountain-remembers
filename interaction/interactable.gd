extends Area3D
## A reusable interaction target. The area's origin is the prompt/LOS focus.
## Dialogue definitions are shared data; progress belongs to the story system.

@export var interaction_id: StringName
@export var prompt_text: String = "Inspect"
@export var dialogue: Resource
@export var enabled: bool = true
## Local visual aim offset from the prompt. Does not affect selection or visibility.
@export var gaze_offset := Vector3.ZERO
## The owning solid body must not occlude its own interaction point.
@export_node_path("CollisionObject3D") var collision_body_path: NodePath

var _collision_body: CollisionObject3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true
	if not collision_body_path.is_empty():
		_collision_body = get_node_or_null(collision_body_path) as CollisionObject3D


func get_focus_position() -> Vector3:
	return global_position


func get_body_rid() -> RID:
	if is_instance_valid(_collision_body):
		return _collision_body.get_rid()
	return RID()


func is_available() -> bool:
	return enabled and is_inside_tree() and is_visible_in_tree() and not is_queued_for_deletion()
