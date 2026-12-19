extends Node3D
## Shared visual foundation. Movement/input and equipment ownership stay outside this scene.
## Source geometry is built offline by tools/build_humanoid.gd, never at runtime.

const Damping = preload("res://core/damping.gd")
const RIG_ID: StringName = &"mountain_humanoid_v1"
const REGION_NODES: Dictionary[StringName, StringName] = {
	&"head": &"Head", &"torso": &"Torso", &"upper_arms": &"UpperArms",
	&"forearms": &"Forearms", &"hands": &"Hands", &"upper_legs": &"UpperLegs",
	&"lower_legs": &"LowerLegs", &"feet": &"Feet",
}
const SOCKET_PATHS: Dictionary[StringName, NodePath] = {
	&"head": ^"Skeleton3D/HeadSocket",
	&"right_hand": ^"Skeleton3D/RightHandSocket",
	&"left_hand": ^"Skeleton3D/LeftHandSocket",
	&"garment": ^"GarmentSocket",
}

@export_range(1.0, 30.0, 0.5) var blend_response: float = 12.0

var current_horizontal_speed: float = 0.0
var is_grounded: bool = true
var vertical_speed: float = 0.0
var locomotion_blend: float = 0.0
var airborne_blend: float = 0.0
var _guard_blend: float = 0.0
var _guard_arm: int = -1
var _guard_forearm: int = -1
var _guard_hand: int = -1
var _sword_arm: int = -1
var _sword_forearm: int = -1
var _sword_hand: int = -1

@onready var skeleton: Skeleton3D = $Skeleton3D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var _body_regions: Node3D = $Skeleton3D/BodyRegions


func _ready() -> void:
	_guard_arm = skeleton.find_bone(&"left_upper_arm")
	_guard_forearm = skeleton.find_bone(&"left_forearm")
	_guard_hand = skeleton.find_bone(&"left_hand")
	_sword_arm = skeleton.find_bone(&"right_upper_arm")
	_sword_forearm = skeleton.find_bone(&"right_forearm")
	_sword_hand = skeleton.find_bone(&"right_hand")
	reset_motion()


func set_motion_state(horizontal_speed: float, grounded: bool, vertical_velocity: float, delta: float, guarding: bool = false) -> void:
	current_horizontal_speed = maxf(horizontal_speed, 0.0)
	is_grounded = grounded
	vertical_speed = vertical_velocity
	var blend_weight := Damping.weight(blend_response, maxf(delta, 0.0))
	locomotion_blend = _blend_locomotion(maxf(delta, 0.0))
	if current_horizontal_speed < 0.025 and locomotion_blend < 0.025:
		locomotion_blend = 0.0
	airborne_blend = lerpf(airborne_blend, 0.0 if grounded else 1.0, blend_weight)
	animation_tree.set("parameters/Locomotion/blend_position", minf(locomotion_blend, 5.5))
	# Authored cycles represent 2.4 m/s walking and 4.8 m/s running. Scale their
	# cadence from measured travel; blocked movement returns to the idle blend.
	var run_amount := clampf((locomotion_blend - 3.2) / 2.3, 0.0, 1.0)
	var reference_speed := lerpf(2.4, 4.8, run_amount)
	var cadence := clampf(current_horizontal_speed / reference_speed, 0.3, 1.8)
	if locomotion_blend < 0.08:
		cadence = 1.0
	animation_tree.set("parameters/GaitSpeed/scale", cadence)
	animation_tree.set("parameters/AirBlend/blend_amount", airborne_blend)
	# The owner calls once after its collision-aware move. Manual processing
	# avoids a second automatic animation tick and keeps this reusable by NPCs.
	animation_tree.advance(maxf(delta, 0.0))
	_apply_motion_detail(maxf(delta, 0.0))
	_guard_blend = lerpf(_guard_blend, 1.0 if guarding else 0.0, blend_weight)
	if not guarding and _guard_blend < 0.01:
		_guard_blend = 0.0
	if _guard_blend > 0.0:
		_apply_guard_pose()


func _blend_locomotion(delta: float) -> float:
	return lerpf(locomotion_blend, current_horizontal_speed, Damping.weight(blend_response, delta))


## Actor-specific adjustments run after sampling the clips and before combat overrides.
func _apply_motion_detail(_delta: float) -> void:
	pass


## Blend a left-arm guard over the existing locomotion tracks; the shared
## equipment socket follows the hand. No new animation tree or physics body.
func _apply_guard_pose() -> void:
	if mini(_guard_arm, mini(_guard_forearm, _guard_hand)) < 0:
		return
	var upper := Quaternion.from_euler(Vector3(0.58, 0.0, 0.24))
	var lower := Quaternion.from_euler(Vector3(1.05, 0.0, 0.10))
	skeleton.set_bone_pose_rotation(_guard_arm, skeleton.get_bone_pose_rotation(_guard_arm).slerp(upper, _guard_blend))
	skeleton.set_bone_pose_rotation(_guard_forearm, skeleton.get_bone_pose_rotation(_guard_forearm).slerp(lower, _guard_blend))
	# Shield face is authored toward local -X; turn it toward actor forward -Z.
	var parent_rotation := skeleton.get_bone_global_pose(_guard_forearm).basis.get_rotation_quaternion()
	var facing := Quaternion(Vector3.UP, -PI * 0.5)
	var local_hand := parent_rotation.inverse() * facing
	skeleton.set_bone_pose_rotation(_guard_hand, skeleton.get_bone_pose_rotation(_guard_hand).slerp(local_hand.normalized(), _guard_blend))


## Overlay a right-arm swing after the locomotion tracks have advanced.
func apply_sword_attack_pose(pose: Vector2) -> void:
	if pose.y <= 0.0 or mini(_sword_arm, mini(_sword_forearm, _sword_hand)) < 0:
		return
	var upper := Quaternion.from_euler(Vector3(0.10, -0.20, 0.88).lerp(Vector3(1.03, 0.28, -0.67), pose.x))
	var lower := Quaternion.from_euler(Vector3(0.55, 0.0, -0.10).lerp(Vector3(0.12, 0.0, -0.15), pose.x))
	var hand := Quaternion.from_euler(Vector3(0.12, 0.0, 0.05).lerp(Vector3(0.18, 0.0, -0.20), pose.x))
	skeleton.set_bone_pose_rotation(_sword_arm, skeleton.get_bone_pose_rotation(_sword_arm).slerp(upper, pose.y))
	skeleton.set_bone_pose_rotation(_sword_forearm, skeleton.get_bone_pose_rotation(_sword_forearm).slerp(lower, pose.y))
	skeleton.set_bone_pose_rotation(_sword_hand, skeleton.get_bone_pose_rotation(_sword_hand).slerp(hand, pose.y))


func reset_motion() -> void:
	_guard_blend = 0.0
	current_horizontal_speed = 0.0
	is_grounded = true
	vertical_speed = 0.0
	locomotion_blend = 0.0
	airborne_blend = 0.0
	animation_tree.set("parameters/Locomotion/blend_position", 0.0)
	animation_tree.set("parameters/GaitSpeed/scale", 1.0)
	animation_tree.set("parameters/AirBlend/blend_amount", 0.0)
	animation_tree.set("parameters/ResetSeek/seek_request", 0.0)
	animation_tree.advance(0.0)


func get_equipment_socket(slot: StringName) -> Node3D:
	if not SOCKET_PATHS.has(slot):
		return null
	return get_node_or_null(SOCKET_PATHS[slot]) as Node3D


func configure_equipped_visual(instance: Node3D, slot: StringName) -> bool:
	if instance == null or not SOCKET_PATHS.has(slot):
		return false
	var meshes := instance.find_children("*", "MeshInstance3D", true, false)
	if instance is MeshInstance3D:
		meshes.push_front(instance)
	if meshes.is_empty() or not instance.find_children("*", "Skeleton3D", true, false).is_empty():
		return false
	if slot != &"garment":
		for mesh: MeshInstance3D in meshes:
			if mesh.skin != null:
				return false
		return true
	if StringName(instance.get_meta("compatible_rig", &"")) != RIG_ID:
		return false
	# This first garment convention uses actor-space vertices and identity node
	# transforms. A matching label alone is not enough: verify every inverse bind.
	for mesh: MeshInstance3D in meshes:
		if mesh.skin == null or mesh.skin.get_bind_count() != skeleton.get_bone_count():
			return false
		if not mesh.global_transform.is_equal_approx(skeleton.global_transform):
			return false
		for bind_index in mesh.skin.get_bind_count():
			var bone_name := mesh.skin.get_bind_name(bind_index)
			var bone_index := skeleton.find_bone(bone_name)
			if bone_index < 0 or bone_name != skeleton.get_bone_name(bind_index):
				return false
			var expected_bind := skeleton.get_bone_global_rest(bone_index).affine_inverse()
			if not mesh.skin.get_bind_pose(bind_index).is_equal_approx(expected_bind):
				return false
	# Apply only after all meshes have passed, so validation cannot partially bind.
	for mesh: MeshInstance3D in meshes:
		mesh.skeleton = mesh.get_path_to(skeleton)
	return true


func set_covered_regions(regions: PackedStringArray) -> void:
	for region: StringName in REGION_NODES:
		var mesh := _body_regions.get_node(NodePath(REGION_NODES[region])) as MeshInstance3D
		mesh.visible = not regions.has(String(region))
