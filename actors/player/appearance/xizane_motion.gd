extends "res://actors/humanoid/humanoid_visual.gd"
## Player-only gait on the shared rig. All distances are in local metres.
## The collision body drives the pose, never the reverse.

const THIGH := 0.43
const SHIN := 0.39
const Boot = preload("res://actors/player/appearance/boot_contact.gd")
const UpperBodyMotion = preload("res://actors/player/appearance/upper_body_motion.gd")
const StandingTurn = preload("res://actors/player/appearance/standing_turn.gd")
const HIP := 0.94
const LAND_TIME := 0.26

## Set to zero to retain unrestricted idle camera orbit.
@export_range(0.0, 180.0, 1.0) var pivot_threshold_degrees := 55.0

@onready var _hips := skeleton.find_bone(&"pelvis")
@onready var _chest := skeleton.find_bone(&"chest")
@onready var _neck := skeleton.find_bone(&"neck")
@onready var _head := skeleton.find_bone(&"head")
@onready var _left := skeleton.find_bone(&"left_thigh")
@onready var _right := skeleton.find_bone(&"right_thigh")

@onready var _body := get_parent() as CharacterBody3D
var upper_body := UpperBodyMotion.new()
var _pivot := StandingTurn.new()
var _left_boot := Boot.new()
var _right_boot := Boot.new()
var _hip_lowering := 0.0
var _phase := 0.0
var _last_yaw := 0.0
var _turn := 0.0
var _fall_speed := 0.0
var _impact := 0.0
var _land_time := 0.0
var _last_speed := 0.0
var _blend_velocity := 0.0
var _lean := 0.0
var _grade := 0.0
var _cross_grade := 0.0
var _left_leads := true
var _in_air := false
var _breath := 0.0


func _ready() -> void:
	super._ready()
	if _body != null:
		_left_boot.configure(_body)
		_right_boot.configure(_body)


func reset_motion() -> void:
	super.reset_motion()
	upper_body.reset()
	_left_boot.reset()
	_right_boot.reset()
	_hip_lowering = 0.0
	_phase = 0.0
	_last_yaw = rotation.y
	_turn = 0.0
	_fall_speed = 0.0
	_impact = 0.0
	_land_time = 0.0
	_last_speed = 0.0
	_blend_velocity = 0.0
	_lean = 0.0
	_grade = 0.0
	_cross_grade = 0.0
	_pivot.reset()
	_left_leads = true
	_in_air = false
	_breath = 0.0


func update_standing_turn(view_yaw: float, allowed: bool, delta: float) -> void:
	if not allowed or pivot_threshold_degrees <= 0.0 or locomotion_blend > .12:
		_pivot.settle(delta)
		return
	rotation.y = _pivot.advance(rotation.y, view_yaw, deg_to_rad(pivot_threshold_degrees), delta)


## Critically damped speed blend. Keep gait phase independent of blend weight,
## and discard momentum that would carry the pose past a changed target.
func _blend_locomotion(delta: float) -> float:
	var offset := locomotion_blend - current_horizontal_speed
	var response := blend_response * 2.5
	if _blend_velocity * offset >= 0.0:
		_blend_velocity = 0.0
	var slope := _blend_velocity + response * offset
	var decay := exp(-response * delta)
	var next := (offset + slope * delta) * decay
	if offset * next <= 0.0:
		_blend_velocity = 0.0
		return current_horizontal_speed
	_blend_velocity = (_blend_velocity - response * slope * delta) * decay
	return current_horizontal_speed + next


func _apply_motion_detail(delta: float) -> void:
	if delta <= 0.0:
		return
	var response := Damping.weight(13.0, delta)
	var yaw_rate := angle_difference(_last_yaw, rotation.y) / delta
	_last_yaw = rotation.y
	var acceleration := (current_horizontal_speed - _last_speed) / delta
	_last_speed = current_horizontal_speed
	# Settle the legs first while the arms and carried equipment follow through.
	var carry := clampf(locomotion_blend / 3.2, 0.0, 1.0)
	var pace := smoothstep(0.0, 3.2, locomotion_blend)
	var run := smoothstep(3.2, 5.5, locomotion_blend)
	_turn = lerpf(_turn, clampf(yaw_rate / 6.0, -1.0, 1.0) * pace, response)
	_lean = lerpf(_lean, clampf(acceleration * .004, -.065, .09) if is_grounded else 0.0, response)
	if not is_grounded and not _in_air:
		_left_leads = cos(TAU * _phase) >= 0.0
	if is_grounded and _in_air and _fall_speed > 1.4:
		# Start support on landing instead of resuming halfway through a swing.
		_phase = 0.0 if _left_leads else .5
	_in_air = not is_grounded
	var land := _landing(delta)
	var space: PhysicsDirectSpaceState3D
	var floor_normal := Vector3.UP
	if is_grounded and _body != null and _body.is_on_floor() and Engine.is_in_physics_frame():
		space = get_world_3d().direct_space_state
		floor_normal = global_basis.transposed() * _body.get_floor_normal()
	# Positive grade rises toward local -Z. Filter triangle seams before
	# asking the torso to lean, independently of the instant boot solve.
	var slope_weight := Damping.weight(8.0, delta)
	_grade = lerpf(_grade, clampf(floor_normal.z, -.65, .65), slope_weight)
	_cross_grade = lerpf(_cross_grade, clampf(floor_normal.x, -.65, .65), slope_weight)
	var climb := maxf(_grade, 0.0)
	var downhill := maxf(-_grade, 0.0)
	# Shorten horizontal steps on a grade to keep the downhill leg in reach.
	var stride_scale := maxf(.65, 1.0 - floor_normal.z * floor_normal.z)
	if is_grounded and current_horizontal_speed > .025:
		# Distance per full cycle, shortened for the first and last steps.
		var stride := lerpf(1.80, 2.88, run) * maxf(.24, pace)
		_phase = fposmod(_phase + minf(current_horizontal_speed / stride, 2.25) * delta, 1.0)
	elif is_grounded and pace == 0.0:
		_phase = 0.0
	var wave := cos(TAU * _phase)
	var contact := lerpf(.43, .27, run) * stride_scale
	var support := cos(2.0 * TAU * (_phase - contact * .5))
	var drop := lerpf(.051 - .032 * support, .077 + .046 * support, run) * pace
	# Movement along local -Z is forward. Bring the hips over the uphill
	# leg and sit farther back on descents, flexing the loaded knee.
	var load := -cos(TAU * (_phase - contact * .5))
	var sway := load * lerpf(.037, .023, run) * pace + _pivot.shift
	sway -= _cross_grade * .032
	var fore_aft := (downhill * .065 - climb * .045) * pace
	var flex := (climb * .025 + downhill * (.060 + .024 * support)) * pace
	var height := HIP - drop - land * .072 - flex - absf(_pivot.shift) * .40
	if _pivot.active and space != null:
		_pivot_foot(_left_boot, -.11, sway, floor_normal, space, delta)
		_pivot_foot(_right_boot, .11, sway, floor_normal, space, delta)
	else:
		_target(_left_boot, _phase, contact, pace, run, -.11, space, floor_normal, delta)
		_target(_right_boot, fposmod(_phase + .5, 1.0), contact, pace, run, .11, space, floor_normal, delta)
		# Foot targets are in rig space. Translate to each moving hip socket.
		_left_boot.lateral -= sway
		_right_boot.lateral -= sway
		_left_boot.ankle.x -= fore_aft
		_right_boot.ankle.x -= fore_aft
	# Both legs share a single pelvis. Lower it before solving either leg,
	# then recover gradually as the trailing boot leaves support.
	# A small bend keeps the knee away from full extension during support.
	var reach := THIGH + SHIN - .006 * pace
	var limit := minf(_left_boot.hip_limit(reach), _right_boot.hip_limit(reach))
	var required := clampf(height - limit, 0.0, .28) if space != null else 0.0
	_hip_lowering = maxf(required, lerpf(_hip_lowering, required, response))
	height -= _hip_lowering
	var ground_hips := Vector3(sway, height, fore_aft)
	skeleton.set_bone_pose_position(_hips, ground_hips.lerp(Vector3.UP * HIP, _air_weight()))
	skeleton.set_bone_pose_rotation(_hips, Quaternion.IDENTITY)
	var descent := 1.0 - smoothstep(-4.0, 2.0, vertical_speed)
	_leg(_left, _left_boot, height, descent, _left_leads)
	_leg(_right, _right_boot, height, descent, not _left_leads)

	# Counter-swing the shoulders and keep the gaze steadier than the torso.
	var twist := wave * carry * lerpf(.065, .105, run)
	var bank := _turn * lerpf(.075, .13, run) + sway * .70
	var pitch := -.035 * pace - .12 * run - _lean - .14 * land
	pitch -= climb * (.06 + .30 * pace)
	pitch += downhill * (.045 + .15 * pace)
	_breath = fposmod(_breath + delta * TAU / 2.4, TAU)
	pitch += .012 * (1.0 - pace) * sin(_breath)
	_pose(_chest, Vector3(pitch, twist + .10 * _turn + _pivot.chest, bank), Vector3(-.10 + .08 * descent, .04, 0))
	_pose(_head, Vector3(-pitch * .65 - .16 * downhill * pace, -.68 * twist + .12 * _turn + _pivot.head, -.72 * bank), Vector3(.055 - .12 * descent, 0, 0))
	# Distribute attention over the neck and head, retaining the turn lead.
	_add_rotation(_neck, upper_body.gaze * .30)
	_add_rotation(_head, upper_body.gaze * .70)
	var swing := cos(TAU * (_phase - .045)) * carry * lerpf(.30, .43, run)
	var elbow := .10 + carry * .12 + run * .31 + land * .14
	_pose(_guard_arm, Vector3(-.035 - swing, 0, -.035 - .055 * pace), Vector3(-.22, 0, -.18))
	_pose(_sword_arm, Vector3(-.035 + .76 * swing, 0, .035 + .085 * pace), Vector3(-.22, 0, .18))
	_pose(_guard_forearm, Vector3(elbow - .16 * swing, 0, 0), Vector3(.54, 0, 0))
	_pose(_sword_forearm, Vector3(elbow + .08 * swing, 0, 0), Vector3(.54, 0, 0))
	# Counter the carrying arm at the wrist so the blade stays clear of the stride.
	_pose(_sword_hand, Vector3(-.48 * swing, 0, .14 * pace), Vector3(.05, 0, .11))

	# Hand sockets inherit the grip. The guard and strike overlays run last.
	upper_body.advance(swing, acceleration, yaw_rate, land, delta)
	_add_rotation(_sword_forearm, upper_body.sword * .32)
	_add_rotation(_sword_hand, upper_body.sword * .68)
	_add_rotation(_guard_forearm, upper_body.shield * .65)
	_add_rotation(_guard_hand, upper_body.shield * .35)


func _add_rotation(bone: int, angles: Vector3) -> void:
	var base := skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, (base * Quaternion.from_euler(angles)).normalized())


func _air_weight() -> float:
	# Recover foot contact faster than the upper body settles.
	return 0.0 if is_grounded else airborne_blend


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


func _pivot_foot(boot: Boot, side: float, sway: float, normal: Vector3,
		space: PhysicsDirectSpaceState3D, delta: float) -> void:
	var step := _pivot.foot(side < 0.0)
	var turn := Basis(Vector3.UP, step.x)
	var frame := Transform3D(global_basis * turn, global_position)
	# Probe along this boot's heading, including when the body has already
	# turned away from the planted foot. Reuse the normal gait's six rays.
	boot.release()
	boot.sample(space, frame, turn.transposed() * normal, cos(_body.floor_max_angle) - .001, delta, side, 0.0)
	var ankle := turn.x * side
	boot.lateral = ankle.x - side - sway
	boot.place(ankle.z, 0.0, step.y)
	boot.orientation = turn.get_rotation_quaternion() * boot.orientation


func _target(boot: Boot, phase: float, contact: float, pace: float, run: float, x: float,
		space: PhysicsDirectSpaceState3D, floor_normal: Vector3, delta: float) -> void:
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
	if space != null:
		z = boot.plant(global_transform, x, z, phase, contact, pace)
		boot.sample(space, global_transform, floor_normal, cos(_body.floor_max_angle) - .001, delta, x + boot.lateral, z)
		lift *= 1.0 + .55 * maxf(0.0, _grade)
	else:
		boot.release()
		if is_grounded or airborne_blend > .95:
			boot.reset()
	boot.place(z, pitch, lift * pace)


func _leg(thigh: int, boot: Boot, height: float, descent: float, leads: bool) -> void:
	# Rotate the knee's bending plane toward the planted ankle. Cancel
	# that rotation at the ankle to preserve the sampled sole orientation.
	var z := boot.ankle.x
	var vertical := height - boot.ankle.y
	var roll := atan2(boot.lateral, vertical)
	var down := Vector2(vertical, boot.lateral).length()
	var reach := clampf(Vector2(z, down).length(), absf(THIGH - SHIN) + .001, THIGH + SHIN)
	var hip_cos := (THIGH * THIGH + reach * reach - SHIN * SHIN) / (2.0 * THIGH * reach)
	var hip_angle := atan2(-z, down) + acos(clampf(hip_cos, -1.0, 1.0))
	var knee_cos := (reach * reach - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN)
	var knee := -acos(clampf(knee_cos, -1.0, 1.0))
	var air_hip := lerpf(.66, .22, descent) if leads else lerpf(.04, .32, descent)
	var air_knee := lerpf(-.98, -.35, descent) if leads else lerpf(-.66, -.43, descent)
	var plane := Quaternion(Vector3.BACK, roll)
	var hip := plane * Quaternion(Vector3.RIGHT, hip_angle)
	skeleton.set_bone_pose_rotation(thigh, hip.slerp(Quaternion(Vector3.RIGHT, air_hip), _air_weight()))
	_pitch(thigh + 1, knee, air_knee)
	var foot := Quaternion(Vector3.RIGHT, -hip_angle - knee) * plane.inverse() * boot.orientation
	var airborne := Quaternion(Vector3.RIGHT, lerpf(.08, .16, descent))
	skeleton.set_bone_pose_rotation(thigh + 2, foot.normalized().slerp(airborne, _air_weight()))


func _pitch(bone: int, ground: float, air: float) -> void:
	skeleton.set_bone_pose_rotation(bone, Quaternion(Vector3.RIGHT, lerpf(ground, air, _air_weight())))


func _pose(bone: int, ground: Vector3, air: Vector3) -> void:
	skeleton.set_bone_pose_rotation(bone, Quaternion.from_euler(ground.lerp(air, airborne_blend)))
