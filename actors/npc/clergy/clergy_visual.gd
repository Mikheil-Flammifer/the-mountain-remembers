extends "res://actors/humanoid/humanoid_visual.gd"
## The shared idle clip supplies breathing. Set the resting arms relative to
## the chest, so the sleeves and hands follow the same breath.

@export var folded_hands := false

@onready var _head := skeleton.find_bone("head")

var _resting_pose: Dictionary[int, Quaternion] = {}


func _ready() -> void:
	super()
	var hands := $Skeleton3D/BodyRegions/Hands as MeshInstance3D
	for shape in [&"RelaxLeft", &"RelaxRight"]:
		hands.set_blend_shape_value(hands.find_blend_shape_by_name(shape), 1.0)
	for side: int in [-1, 1]:
		var arm := skeleton.find_bone("left_upper_arm" if side < 0 else "right_upper_arm")
		var forearm := skeleton.find_bone("left_forearm" if side < 0 else "right_forearm")
		var hand := skeleton.find_bone("left_hand" if side < 0 else "right_hand")
		var upper := Quaternion(skeleton.get_bone_rest(forearm).origin.normalized(),
				Vector3(.017 * side, -.19, -.105).normalized())
		var lower := Quaternion(skeleton.get_bone_rest(hand).origin.normalized(),
				Vector3(-.153 * side, -.082 + side * .013, -.099 + side * .022).normalized())
		if not folded_hands:
			upper = Quaternion.from_euler(Vector3(.11, 0, -.26 * side))
			lower = Quaternion.from_euler(Vector3(.38, 0, -.41 * side))
		_resting_pose[arm] = upper
		_resting_pose[forearm] = upper.inverse() * lower
		_resting_pose[hand] = lower.inverse() * Quaternion.from_euler(Vector3(.15, 0, -.39 * side if folded_hands else -.23 * side))
	_apply_motion_detail(0.0)


func _apply_motion_detail(_delta: float) -> void:
	for bone in _resting_pose:
		skeleton.set_bone_pose_rotation(bone, _resting_pose[bone])
	if folded_hands:
		skeleton.set_bone_pose_rotation(_head, skeleton.get_bone_pose_rotation(_head) * Quaternion(Vector3.RIGHT, -.17))
