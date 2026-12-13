extends StaticBody3D
## Restores the local player's vitals through the ordinary interaction route.

signal rest_feedback(outcome: StringName)

const Player = preload("res://actors/player/player.gd")
const Interactable = preload("res://interaction/interactable.gd")

@export_node_path("CharacterBody3D") var player_path: NodePath = ^"../Xizane"
@export var interaction_id: StringName = &"courtyard_rest"

@onready var _target: Interactable = $InteractionTarget

var _player: Player


func _ready() -> void:
	_target.interaction_id = interaction_id
	_bind_player.call_deferred()


func _bind_player() -> void:
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as Player
	if not is_instance_valid(_player):
		_target.enabled = false
		return
	_player.interaction.interacted.connect(_on_interacted)


func _on_interacted(target: Interactable) -> void:
	if target != _target or not _target.is_available() or not is_instance_valid(_player) \
		or not _player.camera_rig.is_control_active():
		return
	if _player.stats.health <= 0.0:
		rest_feedback.emit(&"unavailable")
		return
	rest_feedback.emit(&"recovered" if _player.stats.rest() else &"full")
