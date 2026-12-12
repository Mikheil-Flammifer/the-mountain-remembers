extends StaticBody3D
## A stationary humanoid with optional nearby idle animation.

const HumanoidVisual = preload("res://actors/humanoid/humanoid_visual.gd")
const NEARBY_REFRESH: float = 0.5

@export_node_path("Node3D") var player_path: NodePath
@export_range(4.0, 30.0, 1.0) var animation_distance: float = 18.0

@onready var _visual: HumanoidVisual = $VisualRoot

var _player: Node3D
var _animate_nearby: bool = false
var _refresh_elapsed: float = NEARBY_REFRESH


func _ready() -> void:
	if player_path.is_empty():
		set_physics_process(false)
		return
	# A deferred, fixed-path lookup also works when the player is a later sibling
	# in the scene. There is no per-frame find_child or scene-tree scan.
	_resolve_player.call_deferred()


func _resolve_player() -> void:
	_player = get_node_or_null(player_path) as Node3D


func _physics_process(delta: float) -> void:
	_refresh_elapsed += delta
	if _refresh_elapsed >= NEARBY_REFRESH:
		_refresh_elapsed = 0.0
		_animate_nearby = is_instance_valid(_player) and global_position.distance_squared_to(
			_player.global_position
		) <= animation_distance * animation_distance
	if _animate_nearby:
		_visual.set_motion_state(0.0, true, 0.0, delta)
