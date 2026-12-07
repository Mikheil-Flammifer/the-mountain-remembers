extends CharacterBody3D
## Small collision-aware movement controller; VisualRoot is replaceable art.

const CameraController = preload("res://actors/player/third_person_camera.gd")
const HumanoidVisual = preload("res://actors/humanoid/humanoid_visual.gd")
const EquipmentComponent = preload("res://actors/components/equipment_component.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const PlayerStats = preload("res://actors/components/player_stats.gd")
const EQUIPMENT_ACTIONS := {
	&"toggle_hat": &"head",
	&"toggle_sword": &"right_hand",
	&"toggle_shield": &"left_hand",
	&"toggle_tunic": &"garment",
}

@export_range(0.5, 8.0) var walk_speed: float = 3.2
@export_range(1.0, 12.0) var sprint_speed: float = 5.5
@export_range(1.0, 40.0) var ground_acceleration: float = 18.0
@export_range(1.0, 50.0) var ground_braking: float = 24.0
@export_range(0.0, 20.0) var air_acceleration: float = 6.0
@export_range(1.0, 10.0) var jump_speed: float = 5.0
@export_range(1.0, 25.0) var turn_speed: float = 12.0
@export var recovery_height: float = -20.0
@export var shield_variants: Array[EquipmentItem] = []
@export var garment_variants: Array[EquipmentItem] = []
@export var sword_variants: Array[EquipmentItem] = []
@export var head_variants: Array[EquipmentItem] = []

@onready var visual_root: HumanoidVisual = $VisualRoot
@onready var camera_rig: CameraController = $CameraRig
@onready var equipment: EquipmentComponent = $EquipmentComponent
@onready var stats: PlayerStats = $PlayerStats

signal returned_to_spawn

var _spawn_transform: Transform3D
var _initial_visual_yaw: float


func _ready() -> void:
	_spawn_transform = global_transform
	_initial_visual_yaw = visual_root.rotation.y


func _physics_process(delta: float) -> void:
	if global_position.y < recovery_height:
		reset_to_spawn()
		return

	var controls_active := camera_rig.is_control_active()
	if controls_active and Input.is_action_just_pressed("reset_player"):
		reset_to_spawn()
		return
	if controls_active:
		for action: StringName in EQUIPMENT_ACTIONS:
			if Input.is_action_just_pressed(action):
				equipment.toggle_slot(EQUIPMENT_ACTIONS[action])
		if Input.is_action_just_pressed(&"cycle_shield"):
			equipment.cycle_slot(&"left_hand", shield_variants)
		if Input.is_action_just_pressed(&"cycle_garment"):
			equipment.cycle_slot(&"garment", garment_variants)
		if Input.is_action_just_pressed(&"cycle_sword"):
			equipment.cycle_slot(&"right_hand", sword_variants)
		if Input.is_action_just_pressed(&"cycle_head"):
			equipment.cycle_slot(&"head", head_variants)

	var guarding := controls_active and Input.is_action_pressed(&"guard_shield") and equipment.get_equipped_item(&"left_hand") != null
	stats.set_guarding(guarding)
	var was_grounded := is_on_floor()
	var input_vector := Vector2.ZERO
	if controls_active:
		input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := camera_rig.movement_direction(input_vector)
	var sprint_requested := controls_active and not input_vector.is_zero_approx() and Input.is_action_pressed("sprint")
	var sprinting := sprint_requested and not guarding and stats.can_sprint()
	var speed := sprint_speed if sprinting else walk_speed
	var target_velocity := Vector2(direction.x, direction.z) * speed
	var horizontal_velocity := Vector2(velocity.x, velocity.z)
	var acceleration := air_acceleration
	if is_on_floor():
		acceleration = ground_braking if input_vector.is_zero_approx() else ground_acceleration
	if controls_active:
		horizontal_velocity = horizontal_velocity.move_toward(target_velocity, acceleration * delta)
	else:
		# Releasing the pointer stops horizontal motion immediately; gravity still runs.
		horizontal_velocity = Vector2.ZERO
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.y

	if not is_on_floor():
		velocity += get_gravity() * delta
		velocity.y = maxf(velocity.y, -35.0)
	elif velocity.y < 0.0:
		velocity.y = 0.0
	var jumped := false
	if controls_active and was_grounded and Input.is_action_just_pressed("jump") and stats.try_jump():
		velocity.y = jump_speed
		jumped = true

	move_and_slide()
	# Actual travel drives locomotion: pushing into a wall should return to idle.
	var real_motion := get_real_velocity()
	var travel_speed := Vector2(real_motion.x, real_motion.z).length()
	if not jumped:
		stats.update_stamina(delta, sprinting and was_grounded and travel_speed > 0.1, sprint_requested)
	visual_root.set_motion_state(travel_speed, is_on_floor(), velocity.y, delta, guarding)
	if not direction.is_zero_approx():
		var local_direction := global_basis.inverse() * direction
		var target_yaw := atan2(-local_direction.x, -local_direction.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))


## Future combat/hitbox code calls this once per actual impact. Only a hit
## confirmed to contact the raised shield can block damage and spend stamina.
func receive_hit(damage: float, shield_contact: bool = false, guard_cost: float = PlayerStats.BLOCK_HIT_COST) -> bool:
	if not is_finite(damage) or damage <= 0.0 or stats.health <= 0.0:
		return false
	if shield_contact and camera_rig.is_control_active() and equipment.get_equipped_item(&"left_hand") != null:
		if stats.try_block_hit(guard_cost):
			return true
	stats.apply_damage(damage)
	return false


func reset_to_spawn() -> void:
	stats.set_guarding(false)
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	visual_root.rotation.y = _initial_visual_yaw
	visual_root.reset_motion()
	camera_rig.reset_view()
	reset_physics_interpolation()
	returned_to_spawn.emit()


## Teleport the same actor through a door without changing spawn or loadout.
func place_at(destination: Vector3, facing_yaw: float) -> void:
	stats.set_guarding(false)
	global_position = destination
	velocity = Vector3.ZERO
	visual_root.rotation.y = wrapf(facing_yaw - global_rotation.y, -PI, PI)
	visual_root.reset_motion()
	camera_rig.reset_view()
	camera_rig.rotation.y = facing_yaw
	reset_physics_interpolation()
