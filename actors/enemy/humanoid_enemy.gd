extends CharacterBody3D
## A humanoid enemy whose controller supplies world-space movement intent.

const EnemyDefinition = preload("res://data/enemy_definition.gd")
const CharacterMovement = preload("res://components/character_movement_component.gd")
const Health = preload("res://components/health_component.gd")
const EquipmentComponent = preload("res://actors/components/equipment_component.gd")
const HumanoidVisual = preload("res://actors/humanoid/humanoid_visual.gd")
const Damping = preload("res://core/damping.gd")
const TURN_RESPONSE := 12.0

@export var definition: EnemyDefinition

@onready var movement: CharacterMovement = $CharacterMovementComponent
@onready var visual_root: HumanoidVisual = $VisualRoot

var health: Health
var equipment: EquipmentComponent
var _move_speed := 0.0


func _enter_tree() -> void:
	health = $HealthComponent
	equipment = $EquipmentComponent
	# Pass the definition before the equipment child equips its starting items.
	equipment.definition = definition
	_move_speed = 0.0
	if definition != null:
		health.max_health = definition.base_health
		if is_finite(definition.move_speed) and definition.move_speed > 0.0:
			_move_speed = definition.move_speed


## Move and animate once per physics tick using the controller's planar intent.
func step(delta: float, direction: Vector3) -> void:
	if not is_node_ready() or not is_inside_tree() or not is_finite(delta) or delta <= 0.0:
		return
	var planar_direction := Vector3(direction.x, 0.0, direction.z)
	planar_direction = planar_direction.limit_length() if planar_direction.is_finite() else Vector3.ZERO
	var can_move := health.current_health > 0.0 and _move_speed > 0.0
	movement.step(delta, planar_direction, _move_speed, can_move)

	var travel := get_real_velocity()
	travel.y = 0.0
	var travel_speed := travel.length()
	visual_root.set_motion_state(travel_speed, movement.is_grounded(), velocity.y, delta)
	if can_move and travel_speed > 0.15:
		var local_travel := global_basis.inverse() * travel
		var target_yaw := atan2(-local_travel.x, -local_travel.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, Damping.weight(TURN_RESPONSE, delta))
