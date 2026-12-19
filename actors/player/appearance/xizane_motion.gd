extends "res://actors/humanoid/humanoid_visual.gd"
## Player-only gait on the shared rig. All distances are in local metres.
## The collision body drives the pose, never the reverse.

const THIGH := 0.43
const SHIN := 0.39
const SOLE := 0.12
const HIP := 0.94
const LAND_TIME := 0.26

@onready var _hips := skeleton.find_bone(&"pelvis")
@onready var _chest := skeleton.find_bone(&"chest")
@onready var _head := skeleton.find_bone(&"head")
@onready var _left := skeleton.find_bone(&"left_thigh")
@onready var _right := skeleton.find_bone(&"right_thigh")

var _phase := 0.0
var _last_yaw := 0.0
var _turn := 0.0
var _fall_speed := 0.0
var _impact := 0.0
var _land_time := 0.0
var _last_speed := 0.0
var _lean := 0.0
var _left_leads := true
var _in_air := false
var _breath := 0.0


func reset_motion() -> void:
	super.reset_motion()
	_phase = 0.0
	_last_yaw = rotation.y
	_turn = 0.0
	_fall_speed = 0.0
	_impact = 0.0
	_land_time = 0.0
	_last_speed = 0.0
	_lean = 0.0
	_left_leads = true
	_in_air = false
	_breath = 0.0


func _apply_motion_detail(delta: float) -> void:
	if delta <= 0.0:
		return
	var response := Damping.weight(13.0, delta)
	var yaw_rate := angle_difference(_last_yaw, rotation.y) / delta
	_last_yaw = rotation.y
	var acceleration := (current_horizontal_speed - _last_speed) / delta
	_last_speed = current_horizontal_speed
	var pace := clampf(locomotion_blend / 3.2, 0.0, 1.0)
	var run := clampf((locomotion_blend - 3.2) / 2.3, 0.0, 1.0)
	_turn = lerpf(_turn, clampf(yaw_rate / 6.0, -1.0, 1.0) * pace, response)
	_lean = lerpf(_lean, clampf(acceleration * .004, -.065, .09) if is_grounded else 0.0, response)
	if not is_grounded and not _in_air:
		_left_leads = cos(TAU * _phase) >= 0.0
	if is_grounded and _in_air and _fall_speed > 1.4:
		# Start support on landing instead of resuming halfway through a swing.
		_phase = 0.0 if _left_leads else .5
	_in_air = not is_grounded
	var land := _landing(delta)
	if is_grounded and current_horizontal_speed > .025:
		# Distance per full cycle, shortened for the first and last steps.
		var stride := lerpf(1.80, 2.88, run) * maxf(.24, pace)
		_phase = fposmod(_phase + minf(current_horizontal_speed / stride, 2.25) * delta, 1.0)
	elif is_grounded and pace == 0.0:
		_phase = 0.0
	var wave := cos(TAU * _phase)
	var contact := lerpf(.43, .27, run)
	var support := cos(2.0 * TAU * (_phase - contact * .5))
	var drop := lerpf(.051 - .032 * support, .077 + .046 * support, run) * pace
	var height := HIP - drop - land * .072
	var sway := -.022 * sin(TAU * _phase) * pace
	var ground_hips := Vector3(sway, height, 0.0)
	skeleton.set_bone_pose_position(_hips, ground_hips.lerp(Vector3.UP * HIP, _air_weight()))
	skeleton.set_bone_pose_rotation(_hips, Quaternion.IDENTITY)
	var descent := 1.0 - smoothstep(-4.0, 2.0, vertical_speed)
	_leg(_left, _phase, contact, height, pace, run, descent, _left_leads)
	_leg(_right, fposmod(_phase + .5, 1.0), contact, height, pace, run, descent, not _left_leads)

	# Counter-swing the shoulders and keep the gaze steadier than the torso.
	var twist := wave * pace * lerpf(.065, .105, run)
	var bank := _turn * lerpf(.075, .13, run)
	var pitch := -.035 * pace - .12 * run - _lean - .14 * land
	_breath = fposmod(_breath + delta * TAU / 2.4, TAU)
	pitch += .012 * (1.0 - pace) * sin(_breath)
	_pose(_chest, Vector3(pitch, twist + .10 * _turn, bank), Vector3(-.10 + .08 * descent, .04, 0))
	_pose(_head, Vector3(-pitch * .65, -.68 * twist + .12 * _turn, -.72 * bank), Vector3(.055 - .12 * descent, 0, 0))
	var swing := cos(TAU * (_phase - .045)) * pace * lerpf(.30, .43, run)
	var elbow := .10 + pace * .12 + run * .31 + land * .14
	_pose(_guard_arm, Vector3(-.035 - swing, 0, -.035 - .055 * pace), Vector3(-.22, 0, -.18))
	_pose(_sword_arm, Vector3(-.035 + .76 * swing, 0, .035 + .085 * pace), Vector3(-.22, 0, .18))
	_pose(_guard_forearm, Vector3(elbow - .16 * swing, 0, 0), Vector3(.54, 0, 0))
	_pose(_sword_forearm, Vector3(elbow + .08 * swing, 0, 0), Vector3(.54, 0, 0))
	# Counter the carrying arm at the wrist so the blade stays clear of the stride.
	_pose(_sword_hand, Vector3(-.48 * swing, 0, .14 * pace), Vector3(.05, 0, .11))


func _air_weight() -> float:
	# Recover foot contact faster than the upper body settles.
	return airborne_blend * airborne_blend if is_grounded else airborne_blend


func _landing(delta: float) -> float:
	if not is_grounded:
		_fall_speed = maxf(_fall_speed, -vertical_speed)
		_impact = 0.0
		return 0.0
	if _fall_speed > 0.0:
		_impact = smoothstep(1.4, 6.0, _fall_speed)
		_land_time = 0.0
		_fall_speed = 0.0
	_land_time = minf(_land_time + delta, LAND_TIME)
	var t := _land_time / LAND_TIME
	return _impact * smoothstep(0.0, .28, t) * (1.0 - smoothstep(.28, 1.0, t))


func _leg(thigh: int, phase: float, contact: float, height: float, pace: float, run: float, descent: float, leads: bool) -> void:
	# The boot moves back at travel speed during support. Ease the return
	# through toe-off, knee lift and heel strike with a short flight in a run.
	var span := contact * lerpf(1.80, 2.88, run)
	var z := -.47 * span
	var pitch := 0.0
	var lift := 0.0
	if phase < contact:
		var t := phase / contact
		z += span * t
		pitch = .15 * (1.0 - smoothstep(0.0, .24, t)) - .36 * smoothstep(.68, 1.0, t)
	else:
		var t := (phase - contact) / (1.0 - contact)
		var arc := sin(PI * t)
		z += span * (1.0 - smoothstep(0.0, 1.0, t)) + .059 * sin(TAU * t)
		pitch = lerpf(-.36, .15, smoothstep(.25, .87, t)) - (.21 + .31 * run) * arc
		lift = arc * arc * lerpf(.095, .227, run) * (1.0 + .42 * cos(PI * t))
	z *= pace
	pitch *= pace
	var ankle := SOLE * cos(pitch) + maxf(.088 * sin(pitch), -.20 * sin(pitch)) + lift * pace
	# Two-link solve in the sagittal plane. Rig v1 stores shin and foot
	# immediately after each thigh. The ankle compensates for both joints.
	var down := height - ankle
	var reach := clampf(Vector2(z, down).length(), absf(THIGH - SHIN) + .001, THIGH + SHIN)
	var hip_cos := (THIGH * THIGH + reach * reach - SHIN * SHIN) / (2.0 * THIGH * reach)
	var hip_angle := atan2(-z, down) + acos(clampf(hip_cos, -1.0, 1.0))
	var knee_cos := (reach * reach - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN)
	var knee := -acos(clampf(knee_cos, -1.0, 1.0))
	var air_hip := lerpf(.66, .22, descent) if leads else lerpf(.04, .32, descent)
	var air_knee := lerpf(-.98, -.35, descent) if leads else lerpf(-.66, -.43, descent)
	_pitch(thigh, hip_angle, air_hip)
	_pitch(thigh + 1, knee, air_knee)
	_pitch(thigh + 2, pitch - hip_angle - knee, lerpf(.08, .16, descent))


func _pitch(bone: int, ground: float, air: float) -> void:
	skeleton.set_bone_pose_rotation(bone, Quaternion(Vector3.RIGHT, lerpf(ground, air, _air_weight())))


func _pose(bone: int, ground: Vector3, air: Vector3) -> void:
	skeleton.set_bone_pose_rotation(bone, Quaternion.from_euler(ground.lerp(air, airborne_blend)))
