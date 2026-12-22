extends RefCounted
## Small additive angles in radians. Owned by one visual rig, independent of hitboxes.
const Damping = preload("res://core/damping.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const Weapon = preload("res://data/weapon_definition.gd")
const Shield = preload("res://data/shield_definition.gd")

var gaze := Vector3.ZERO
var sword := Vector3.ZERO
var shield := Vector3.ZERO
var sword_carry := 0.0
var shield_carry := 0.0
var _blade_load := 0.0
var _shield_load := 0.0
var _last_swing := 0.0
var _striking := false
var _guarding := false


func reset() -> void:
	gaze = Vector3.ZERO
	sword = Vector3.ZERO
	shield = Vector3.ZERO
	sword_carry = float(_blade_load > 0.0)
	shield_carry = float(_shield_load > 0.0)
	_last_swing = 0.0
	_striking = false
	_guarding = false


func on_slot_changed(slot: StringName, _previous: EquipmentItem, item: EquipmentItem) -> void:
	match slot:
		&"right_hand":
			sword = Vector3.ZERO
			_blade_load = _load_factor(item.weight_kg, 1.0) if item is Weapon else 0.0
		&"left_hand":
			shield = Vector3.ZERO
			_shield_load = _load_factor(item.weight_kg, 2.0) if item is Shield else 0.0


func _load_factor(mass: float, reference: float) -> float:
	return clampf(sqrt(mass / reference), .75, 1.25) if is_finite(mass) and mass > 0.0 else 1.0


## A short glance into a moving turn. Idle attention comes from nearby
## interaction targets, independent of the camera's orbit angles.
func look(turn_lead: float, focus: Vector3, pace: float, delta: float) -> void:
	var yaw := clampf(turn_lead * .18, -.105, .105)
	var pitch := 0.0
	if focus.z < -.25:
		var bearing := atan2(-focus.x, -focus.z)
		var interest := (1.0 - pace) * (1.0 - smoothstep(.55, 1.15, absf(bearing)))
		yaw = lerpf(yaw, bearing * .52, interest)
		pitch = lerpf(pitch, atan2(focus.y, Vector2(focus.x, focus.z).length()) * .40, interest)
	var target := Vector3(clampf(pitch, -.105, .087), clampf(yaw, -.235, .235), 0.0)
	var damped := gaze.lerp(target, Damping.weight(9.0, delta))
	gaze = gaze.move_toward(damped, 1.45 * delta)


func set_combat(guarding: bool, striking: bool) -> void:
	_guarding = guarding
	_striking = striking


func advance(swing: float, acceleration: float, yaw_rate: float, landing: float, delta: float) -> void:
	# Each arm settles into its own carrying pose when a slot changes.
	sword_carry = move_toward(sword_carry, float(_blade_load > 0.0), 6.0 * delta)
	shield_carry = move_toward(shield_carry, float(_shield_load > 0.0), 6.0 * delta)
	# Lag opposite the hand's swing, with a brief forward carry on braking.
	var arm_rate := clampf((swing - _last_swing) / delta, -5.0, 5.0)
	_last_swing = swing
	var drive := clampf(acceleration / 26.0, -1.0, 1.0)
	var turn := clampf(yaw_rate / 5.0, -1.0, 1.0)
	if _striking or _blade_load == 0.0:
		sword = Vector3.ZERO
	else:
		var target := Vector3(-.009 * arm_rate - .048 * drive + .042 * landing, -.036 * turn, .015 * turn)
		sword = sword.lerp((target * _blade_load).limit_length(.083), Damping.weight(17.0 / _blade_load, delta))
	if _guarding or _shield_load == 0.0:
		shield = Vector3.ZERO
	else:
		var target := Vector3(.006 * arm_rate - .036 * drive + .03 * landing, -.041 * turn, -.018 * landing)
		shield = shield.lerp((target * _shield_load).limit_length(.065), Damping.weight(13.0 / _shield_load, delta))
