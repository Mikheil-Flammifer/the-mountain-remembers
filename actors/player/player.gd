extends CharacterBody3D
## Player input, actions, and presentation around the movement component.

const CameraController = preload("res://actors/player/third_person_camera.gd")
const XizaneMotion = preload("res://actors/player/appearance/xizane_motion.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const ShieldDefinition = preload("res://data/shield_definition.gd")
const WeaponDefinition = preload("res://data/weapon_definition.gd")
const PlayerStats = preload("res://components/player_stats_component.gd")
const CharacterMovement = preload("res://components/character_movement_component.gd")
const Hurtbox = preload("res://components/hurtbox_component.gd")
const Interactable = preload("res://interaction/interactable.gd")
const EquipmentPickupTarget = preload("res://interaction/equipment_pickup_target.gd")
const Combat = preload("res://gameplay/player_combat.gd")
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

const CYCLE_ACTIONS := {
	&"cycle_shield": &"left_hand",
	&"cycle_garment": &"garment",
	&"cycle_sword": &"right_hand",
	&"cycle_head": &"head",
}

@export_range(0.5, 8.0) var walk_speed: float = 3.2
@export_range(1.0, 12.0) var sprint_speed: float = 5.5
@export_range(0.0, 0.5, 0.01) var downhill_speed_bonus: float = 0.25
@export_range(1.0, 25.0) var turn_speed: float = 12.0
@export var recovery_height: float = -20.0

@onready var visual_root: XizaneMotion = $VisualRoot
@onready var camera_rig: CameraController = $CameraRig
@onready var equipment: EquipmentComponent = $EquipmentComponent
@onready var stats: PlayerStats = $PlayerStats
@onready var movement: CharacterMovement = $CharacterMovementComponent
@onready var body_hurtbox: Hurtbox = $BodyHurtbox
@onready var interaction: InteractionComponent = $InteractionComponent
@onready var sword_attack: SwordAttack = $SwordAttack
@onready var combat := Combat.new(stats, sword_attack)
@onready var inventory: EquipmentInventory = $EquipmentInventory

signal returned_to_spawn

var _spawn_transform: Transform3D
var _initial_visual_yaw: float


func _ready() -> void:
	_spawn_transform = global_transform
	_initial_visual_yaw = visual_root.rotation.y
	# Inherited scenes can retain old offsets. Keep the shared capsule grounded at the soles.
	var collider := $CollisionShape3D as CollisionShape3D
	collider.position.y = (collider.shape as CapsuleShape3D).height * 0.5
	$BodyHurtbox/CollisionShape3D.position.y = collider.position.y
	body_hurtbox.set_damage_handler(_receive_body_damage)
	for item in get_equipment_definitions():
		inventory.register_item(item)
	inventory.restore(PackedStringArray(), PackedStringArray(), equipment.get_starting_items())
	if not interaction.interacted.is_connected(_on_interacted):
		interaction.interacted.connect(_on_interacted)
	camera_rig.control_state_changed.connect(_on_attack_controls_changed)
	equipment.slot_changed.connect(combat.on_slot_changed)
	equipment.slot_changed.connect(visual_root.on_slot_changed)
	for slot: StringName in [&"right_hand", &"left_hand"]:
		visual_root.on_slot_changed(slot, null, equipment.get_equipped_item(slot))


func get_equipment_definitions() -> Array[EquipmentItem]:
	return equipment.get_definitions()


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
		for action: StringName in CYCLE_ACTIONS:
			if Input.is_action_just_pressed(action):
				equipment.cycle_variant(CYCLE_ACTIONS[action])

	combat.request_guard(controls_active and Input.is_action_pressed(&"guard_shield")
			and equipment.get_equipped_item(&"left_hand") != null)
	var started_attack := controls_active and Input.is_action_just_pressed(&"light_attack") and _start_sword_attack()
	if controls_active and Input.is_action_just_pressed(&"use_quick_item"):
		use_quick_item()
	var movement_enabled := controls_active and combat.can_move()
	var input_vector := Vector2.ZERO
	if movement_enabled:
		input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := camera_rig.movement_direction(input_vector)
	var sprint_requested := not input_vector.is_zero_approx() and Input.is_action_pressed("sprint")
	var sprinting := movement.is_grounded() and sprint_requested and combat.state == Combat.State.FREE and stats.can_sprint()
	var speed := sprint_speed if sprinting else walk_speed
	if movement.is_grounded() and is_on_floor() and combat.state == Combat.State.FREE and not direction.is_zero_approx():
		# The horizontal part of the floor normal points downhill. Leave
		# steering strength and the movement component's acceleration intact.
		var descent := direction.normalized().dot(get_floor_normal())
		speed *= 1.0 + downhill_speed_bonus * smoothstep(sin(deg_to_rad(2.0)), sin(deg_to_rad(24.0)), descent)
	var jump_pressed := movement_enabled and Input.is_action_just_pressed(&"jump")
	var jump_held := movement_enabled and Input.is_action_pressed(&"jump")
	var jumped := movement.step(delta, direction, speed, movement_enabled, jump_pressed, jump_held, stats.try_jump, sprinting)
	combat.advance(delta, movement.is_grounded(), started_attack)

	# Animation follows travel after collision, including sliding along walls.
	var real_motion := get_real_velocity()
	real_motion.y = 0.0
	var travel_speed := real_motion.length()
	if not jumped and not started_attack:
		stats.update_stamina(delta, movement.state == CharacterMovement.State.RUNNING, sprint_requested)
	var turn_lead := 0.0
	if movement_enabled:
		turn_lead = _turn_toward_travel(real_motion, travel_speed, direction, delta)
	_update_attention(delta, controls_active and stats.health > 0.0, turn_lead)
	visual_root.upper_body.set_combat(stats.guarding, sword_attack.is_attacking())
	visual_root.set_motion_state(travel_speed, movement.is_grounded(), velocity.y, delta, stats.guarding)
	if sword_attack.is_attacking():
		visual_root.apply_sword_attack_pose(sword_attack.get_pose())


func _update_attention(delta: float, active: bool, turn_lead: float) -> void:
	var focus := Vector3.ZERO
	if active and combat.state == Combat.State.FREE:
		var target := interaction.get_current_target()
		if target != null and target.is_available():
			var point := target.get_focus_position() + target.global_basis * target.gaze_offset
			focus = visual_root.to_local(point) - Vector3.UP * 1.65
	var pace := clampf(visual_root.locomotion_blend / walk_speed, 0.0, 1.0)
	visual_root.upper_body.look(turn_lead, focus, pace, delta)


## Only deliberate, collision-resolved travel changes facing. Return the
## remaining angle so the gaze can lead a moving turn by a few degrees.
func _turn_toward_travel(travel: Vector3, speed: float, intent: Vector3, delta: float) -> float:
	if intent.is_zero_approx() or speed < .025:
		return 0.0
	var yaw := visual_root.rotation.y
	var error := angle_difference(yaw, _facing_yaw(travel))
	var limit := deg_to_rad(600.0) * lerpf(.35, 1.0, smoothstep(0.0, 1.6, speed)) * delta
	var step := clampf(error * Damping.weight(turn_speed, delta), -limit, limit)
	visual_root.rotation.y = wrapf(yaw + step, -PI, PI)
	return error - step


func _start_sword_attack() -> bool:
	var weapon := equipment.get_equipped_item(&"right_hand") as WeaponDefinition
	return combat.try_attack(self, movement.is_grounded(), weapon, -visual_root.global_basis.z)


func _facing_yaw(direction: Vector3) -> float:
	var local_direction := global_basis.inverse() * direction
	return atan2(-local_direction.x, -local_direction.z)


func _on_attack_controls_changed(active: bool) -> void:
	if not active:
		combat.cancel_actions()


func _reset_movement() -> void:
	combat.reset()
	movement.reset_motion()
	visual_root.reset_motion()


func _on_interacted(target: Interactable) -> void:
	if target is EquipmentPickupTarget and target.try_pick_up(equipment, inventory):
		interaction.refresh_target()


func use_quick_item() -> bool:
	if not is_node_ready() or not camera_rig.is_control_active() or not combat.can_move():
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
func receive_attack_from(damage: float, source_position: Vector3) -> bool:
	var offset := source_position - global_position
	if not offset.is_finite():
		return receive_hit(damage)
	var forward := -visual_root.global_basis.z
	forward.y = 0.0
	offset.y = 0.0
	var shield_contact := forward.is_finite() and not forward.is_zero_approx() and not offset.is_zero_approx() \
		and forward.normalized().dot(offset.normalized()) >= SHIELD_GUARD_MIN_DOT
	return receive_hit(damage, shield_contact)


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
