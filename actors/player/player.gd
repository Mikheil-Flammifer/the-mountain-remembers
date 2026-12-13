extends CharacterBody3D
## Player input, actions, and presentation around the movement component.

const CameraController = preload("res://actors/player/third_person_camera.gd")
const HumanoidVisual = preload("res://actors/humanoid/humanoid_visual.gd")
const EquipmentComponent = preload("res://actors/components/equipment_component.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const ShieldDefinition = preload("res://data/shield_definition.gd")
const WeaponDefinition = preload("res://data/weapon_definition.gd")
const PlayerStats = preload("res://actors/components/player_stats.gd")
const CharacterMovement = preload("res://components/character_movement_component.gd")
const Hurtbox = preload("res://components/hurtbox_component.gd")
const InteractionComponent = preload("res://actors/components/interaction_component.gd")
const Interactable = preload("res://interaction/interactable.gd")
const EquipmentPickupTarget = preload("res://interaction/equipment_pickup_target.gd")
const SwordAttack = preload("res://gameplay/sword_attack.gd")
const EquipmentInventory = preload("res://gameplay/equipment_inventory.gd")
const Damping = preload("res://core/damping.gd")
const SHIELD_GUARD_MIN_DOT := 0.5 # Cosine of the 60-degree guard half-angle.
const EQUIPMENT_ACTIONS := {
	&"toggle_hat": &"head",
	&"toggle_sword": &"right_hand",
	&"toggle_shield": &"left_hand",
	&"toggle_tunic": &"garment",
}

@export_range(0.5, 8.0) var walk_speed: float = 3.2
@export_range(1.0, 12.0) var sprint_speed: float = 5.5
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
@onready var movement: CharacterMovement = $CharacterMovementComponent
@onready var body_hurtbox: Hurtbox = $BodyHurtbox
@onready var interaction: InteractionComponent = $InteractionComponent
@onready var sword_attack: SwordAttack = $SwordAttack
@onready var inventory: EquipmentInventory = $EquipmentInventory

signal returned_to_spawn

var _spawn_transform: Transform3D
var _initial_visual_yaw: float
var _evade_direction := Vector3.ZERO
var _evade_speed := 0.0
var _evade_time_left := 0.0


func _ready() -> void:
	_spawn_transform = global_transform
	_initial_visual_yaw = visual_root.rotation.y
	body_hurtbox.set_damage_handler(_receive_body_damage)
	for item in get_equipment_definitions():
		inventory.register_item(item)
	inventory.restore(PackedStringArray(), PackedStringArray(), equipment.get_starting_items())
	if not interaction.interacted.is_connected(_on_interacted):
		interaction.interacted.connect(_on_interacted)
	camera_rig.control_state_changed.connect(_on_controls_changed)
	equipment.equipment_changed.connect(_on_attack_equipment_changed)
	stats.health_depleted.connect(sword_attack.cancel)
	stats.health_depleted.connect(_end_evade)


func get_equipment_definitions() -> Array[EquipmentItem]:
	return equipment.get_starting_items() + head_variants + sword_variants + shield_variants + garment_variants


func _physics_process(delta: float) -> void:
	if global_position.y < recovery_height:
		reset_to_spawn()
		return

	var controls_active := camera_rig.is_control_active()
	if controls_active and Input.is_action_just_pressed("reset_player"):
		reset_to_spawn()
		return
	if is_evading() and (not controls_active or not movement.is_grounded()):
		_end_evade()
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

	var guard_requested := controls_active and Input.is_action_pressed(&"guard_shield") and equipment.get_equipped_item(&"left_hand") != null
	var input_vector := Vector2.ZERO
	var started_evade := false
	if controls_active and not is_evading() and not sword_attack.is_attacking():
		input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		if not guard_requested and Input.is_action_just_pressed(&"evade"):
			started_evade = _start_evade(input_vector)
	var evading := is_evading()
	var started_attack := controls_active and not evading and not guard_requested and movement.is_grounded() \
		and Input.is_action_just_pressed(&"light_attack") and _start_sword_attack()
	var attacking := sword_attack.is_attacking()
	var movement_enabled := controls_active and not attacking and not evading
	if movement_enabled and Input.is_action_just_pressed(&"use_quick_item"):
		use_quick_item()
	var guarding := guard_requested and not attacking and not evading
	stats.set_guarding(guarding)
	var direction := _evade_direction if evading else camera_rig.movement_direction(input_vector)
	var sprint_requested := movement_enabled and not input_vector.is_zero_approx() and Input.is_action_pressed("sprint")
	var sprinting := movement.is_grounded() and sprint_requested and not guarding and stats.can_sprint()
	var speed := sprint_speed if sprinting else walk_speed
	if evading:
		speed = _evade_speed * minf(_evade_time_left / delta, 1.0)
	var jump_pressed := movement_enabled and Input.is_action_just_pressed(&"jump")
	var jump_held := movement_enabled and Input.is_action_pressed(&"jump")
	var jumped := movement.step(delta, direction, speed, movement_enabled or evading,
		jump_pressed, jump_held, stats.try_jump, evading)
	if evading:
		if not movement.is_grounded() or _evade_time_left <= delta:
			_end_evade()
		else:
			_evade_time_left -= delta
	if attacking and not started_attack:
		if controls_active and movement.is_grounded():
			sword_attack.advance(delta)
		else:
			sword_attack.cancel()

	# Animation follows travel after collision, including sliding along walls.
	var real_motion := get_real_velocity()
	real_motion.y = 0.0
	var travel_speed := real_motion.length()
	if not jumped and not started_attack and not started_evade:
		stats.update_stamina(delta, sprinting and travel_speed > 0.1, sprint_requested)
	visual_root.set_motion_state(travel_speed, movement.is_grounded(), velocity.y, delta, guarding)
	if sword_attack.is_attacking():
		visual_root.apply_sword_attack_pose(sword_attack.get_pose())
	elif movement_enabled:
		var facing := real_motion if travel_speed > 0.15 else direction
		if not facing.is_zero_approx():
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, _facing_yaw(facing), Damping.weight(turn_speed, delta))


func is_evading() -> bool:
	return _evade_time_left > 0.0


func _start_evade(input_vector: Vector2) -> bool:
	if stats.health <= 0.0 or not movement.is_grounded():
		return false
	var forward := camera_rig.movement_direction(Vector2.UP)
	var backward := input_vector.is_zero_approx()
	var direction := -forward if backward else camera_rig.movement_direction(input_vector).normalized()
	if not direction.is_finite() or direction.is_zero_approx() or not stats.try_evade():
		return false
	_evade_direction = direction
	_evade_speed = stats.evade_speed()
	_evade_time_left = stats.evade_duration()
	visual_root.rotation.y = _facing_yaw(forward if backward else direction)
	return true


func _end_evade() -> void:
	if not is_evading():
		return
	_evade_time_left = 0.0
	velocity.x = 0.0
	velocity.z = 0.0


func _start_sword_attack() -> bool:
	var weapon := equipment.get_equipped_item(&"right_hand") as WeaponDefinition
	var forward := camera_rig.movement_direction(Vector2(0.0, -1.0))
	if not sword_attack.try_start(self, weapon, stats, forward):
		return false
	if sword_attack.is_attacking():
		visual_root.rotation.y = _facing_yaw(forward)
	return true


func _facing_yaw(direction: Vector3) -> float:
	var local_direction := global_basis.inverse() * direction
	return atan2(-local_direction.x, -local_direction.z)


func _on_controls_changed(active: bool) -> void:
	if not active:
		_end_evade()
		sword_attack.cancel()


func _on_attack_equipment_changed() -> void:
	sword_attack.cancel_if_weapon_changed(equipment.get_equipped_item(&"right_hand") as WeaponDefinition)


func _reset_movement() -> void:
	_end_evade()
	stats.set_guarding(false)
	sword_attack.cancel()
	movement.reset_motion()
	visual_root.reset_motion()


func _on_interacted(target: Interactable) -> void:
	if target is EquipmentPickupTarget and target.try_pick_up(equipment, inventory):
		interaction.refresh_target()


func use_quick_item() -> bool:
	if not is_node_ready() or not camera_rig.is_control_active() or sword_attack.is_attacking() or is_evading():
		return false
	if stats.health <= 0.0 or stats.health >= stats.max_health():
		return false
	var item := inventory.get_quick_item()
	if item == null:
		return false
	var healing := item.heal_amount
	if not is_finite(healing) or healing <= 0.0 or not inventory.remove_item(item.item_id):
		return false
	stats.heal(healing)
	return true


func _receive_body_damage(damage: float) -> bool:
	if stats.health <= 0.0:
		return false
	receive_hit(damage)
	return true


## Uses the visible character's facing to classify a directional impact.
func receive_attack_from(damage: float, source_position: Vector3, guard_cost: Variant = null) -> bool:
	var offset := source_position - global_position
	if not offset.is_finite():
		return receive_hit(damage)
	var forward := -visual_root.global_basis.z
	forward.y = 0.0
	offset.y = 0.0
	var shield_contact := forward.is_finite() and not forward.is_zero_approx() and not offset.is_zero_approx() \
		and forward.normalized().dot(offset.normalized()) >= SHIELD_GUARD_MIN_DOT
	return receive_hit(damage, shield_contact, guard_cost)


## A confirmed shield contact can block damage and spend stamina on impact.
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
