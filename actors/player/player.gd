extends CharacterBody3D
## Small collision-aware movement controller; VisualRoot is replaceable art.

const CameraController = preload("res://actors/player/third_person_camera.gd")
const HumanoidVisual = preload("res://actors/humanoid/humanoid_visual.gd")
const EquipmentComponent = preload("res://actors/components/equipment_component.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const ShieldDefinition = preload("res://data/shield_definition.gd")
const PlayerStats = preload("res://actors/components/player_stats.gd")
const Damping = preload("res://core/damping.gd")
const EQUIPMENT_ACTIONS := {
	&"toggle_hat": &"head",
	&"toggle_sword": &"right_hand",
	&"toggle_shield": &"left_hand",
	&"toggle_tunic": &"garment",
}

@export_range(0.5, 8.0) var walk_speed: float = 3.2
@export_range(1.0, 12.0) var sprint_speed: float = 5.5
@export_range(1.0, 40.0) var ground_acceleration: float = 22.0
@export_range(1.0, 50.0) var ground_braking: float = 32.0
@export_range(0.0, 20.0) var air_acceleration: float = 6.0
@export_range(1.0, 10.0) var jump_speed: float = 5.0
@export_range(0.0, 0.25, 0.01) var ledge_jump_grace: float = 0.10
@export_range(0.0, 0.25, 0.01) var jump_buffer_time: float = 0.12
@export_range(1.0, 3.0, 0.05) var released_jump_gravity: float = 1.85
@export_range(1.0, 3.0, 0.05) var falling_gravity: float = 1.45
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
var _ledge_grace_left: float = 0.0
var _jump_buffer_left: float = 0.0
var _floor_contact_valid := false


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
	# A door transition or a respawn can leave the previous floor result cached.
	var was_grounded := _floor_contact_valid and is_on_floor()
	var input_vector := Vector2.ZERO
	if controls_active:
		input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := camera_rig.movement_direction(input_vector)
	var sprint_requested := not input_vector.is_zero_approx() and Input.is_action_pressed("sprint")
	var sprinting := was_grounded and sprint_requested and not guarding and stats.can_sprint()
	_update_horizontal_velocity(direction, controls_active, was_grounded, sprinting, delta)
	var jumped := _update_jump(controls_active, was_grounded, delta)

	move_and_slide()
	_floor_contact_valid = true
	var grounded := is_on_floor()
	if controls_active and was_grounded and not grounded and not jumped:
		_ledge_grace_left = ledge_jump_grace

	# Animation follows travel after collision, including sliding along walls.
	var real_motion := get_real_velocity()
	real_motion.y = 0.0
	var travel_speed := real_motion.length()
	if not jumped:
		stats.update_stamina(delta, sprinting and travel_speed > 0.1, sprint_requested)
	visual_root.set_motion_state(travel_speed, grounded, velocity.y, delta, guarding)
	if controls_active:
		var facing := real_motion if travel_speed > 0.15 else direction
		if not facing.is_zero_approx():
			var local_direction := global_basis.inverse() * facing
			var target_yaw := atan2(-local_direction.x, -local_direction.z)
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, Damping.weight(turn_speed, delta))


func _update_horizontal_velocity(direction: Vector3, controls_active: bool, grounded: bool, sprinting: bool, delta: float) -> void:
	if not controls_active:
		# Menus and pointer release stop travel immediately, while gravity continues.
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var horizontal := Vector2(velocity.x, velocity.z)
	var steering := Vector2(direction.x, direction.z)
	var target := steering * (sprint_speed if sprinting else walk_speed)
	if grounded:
		var slowing := steering.is_zero_approx() or horizontal.dot(target) < 0.0 or horizontal.length_squared() > target.length_squared()
		var rate := ground_braking if slowing else ground_acceleration
		horizontal = horizontal.move_toward(target, rate * delta)
	elif not steering.is_zero_approx():
		# Carry takeoff speed and allow limited steering from the same momentum.
		target = steering.normalized() * maxf(horizontal.length(), target.length())
		horizontal = horizontal.move_toward(target, air_acceleration * delta)

	velocity.x = horizontal.x
	velocity.z = horizontal.y


func _update_jump(controls_active: bool, grounded: bool, delta: float) -> bool:
	if not controls_active or grounded:
		_ledge_grace_left = 0.0
	if not controls_active:
		_jump_buffer_left = 0.0

	var jump_pressed := controls_active and Input.is_action_just_pressed("jump")
	if jump_pressed:
		_jump_buffer_left = jump_buffer_time
	if (jump_pressed or _jump_buffer_left > 0.0) and (grounded or _ledge_grace_left > 0.0):
		_jump_buffer_left = 0.0
		if stats.try_jump():
			_ledge_grace_left = 0.0
			velocity.y = jump_speed
			return true

	_jump_buffer_left = maxf(0.0, _jump_buffer_left - delta)
	_ledge_grace_left = maxf(0.0, _ledge_grace_left - delta)
	if grounded:
		velocity.y = maxf(velocity.y, 0.0)
	else:
		var vertical_gravity := falling_gravity
		if velocity.y > 0.0:
			vertical_gravity = 1.0 if controls_active and Input.is_action_pressed("jump") else released_jump_gravity
		var gravity := get_gravity()
		velocity += Vector3(gravity.x, gravity.y * vertical_gravity, gravity.z) * delta
		velocity.y = maxf(velocity.y, -35.0)
	return false


func _reset_movement() -> void:
	stats.set_guarding(false)
	velocity = Vector3.ZERO
	_ledge_grace_left = 0.0
	_jump_buffer_left = 0.0
	_floor_contact_valid = false
	visual_root.reset_motion()


## Future combat/hitbox code calls this once per actual impact. Only a hit
## confirmed to contact the raised shield can block damage and spend stamina.
## Pass a numeric guard cost to override the equipped shield's authored cost.
func receive_hit(damage: float, shield_contact: bool = false, guard_cost: Variant = null) -> bool:
	if not is_finite(damage) or damage <= 0.0 or stats.health <= 0.0:
		return false
	if shield_contact and camera_rig.is_control_active():
		var shield := equipment.get_equipped_item(&"left_hand")
		if shield != null and stats.try_block_hit(_guard_stamina_cost(shield, guard_cost)):
			return true
	stats.apply_damage(damage)
	return false


func _guard_stamina_cost(shield: EquipmentItem, guard_cost: Variant) -> float:
	if guard_cost != null:
		return float(guard_cost) if guard_cost is float or guard_cost is int else 0.0
	if shield is ShieldDefinition:
		var authored_cost: float = shield.guard_stamina_cost
		if is_finite(authored_cost) and authored_cost > 0.0:
			return authored_cost
	return PlayerStats.BLOCK_HIT_COST


func reset_to_spawn() -> void:
	global_transform = _spawn_transform
	visual_root.rotation.y = _initial_visual_yaw
	_reset_movement()
	camera_rig.reset_view()
	reset_physics_interpolation()
	returned_to_spawn.emit()


## Teleport the same actor through a door without changing spawn or loadout.
func place_at(destination: Vector3, facing_yaw: float) -> void:
	global_position = destination
	visual_root.rotation.y = wrapf(facing_yaw - global_rotation.y, -PI, PI)
	_reset_movement()
	camera_rig.reset_view()
	camera_rig.rotation.y = facing_yaw
	reset_physics_interpolation()
