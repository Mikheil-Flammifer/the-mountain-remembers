extends "res://actors/humanoid/humanoid_visual.gd"
## Player-only gait on the shared rig. All distances are in local metres.
## The collision body drives the pose, never the reverse.

signal foot_planted(point: Vector3, collider: Object, normal: Vector3, strength: float)

const THIGH := 0.43
const SHIN := 0.39
const FOREARM_SCALE := 1.10
const Boot = preload("res://actors/player/appearance/boot_contact.gd")
const UpperBodyMotion = preload("res://actors/player/appearance/upper_body_motion.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const HIP := 0.94
const LAND_TIME := 0.26

@onready var _hips := skeleton.find_bone(&"pelvis")
@onready var _spine := skeleton.find_bone(&"spine")
@onready var _chest := skeleton.find_bone(&"chest")
@onready var _neck := skeleton.find_bone(&"neck")
@onready var _head := skeleton.find_bone(&"head")
@onready var _left := skeleton.find_bone(&"left_thigh")
@onready var _right := skeleton.find_bone(&"right_thigh")

@onready var _body := get_parent() as CharacterBody3D
@onready var _hands: MeshInstance3D = $Skeleton3D/BodyRegions/Hands
var _free_hands: Array[int] = []
var _openness := 1.0
var upper_body := UpperBodyMotion.new()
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
var _has_landed := false
var _breath := 0.0


func _ready() -> void:
	super._ready()
	# Lengthen Xizane's reach in pose space. Keep the shared bind pose and
	# the scale of the hands, sockets and carried items unchanged.
	for elbow in [_guard_forearm, _sword_forearm]:
		skeleton.set_bone_pose_position(elbow, skeleton.get_bone_rest(elbow).origin + Vector3.DOWN * .065)
		skeleton.set_bone_pose_scale(elbow, Vector3.ONE * FOREARM_SCALE)
	for wrist in [_guard_hand, _sword_hand]:
		skeleton.set_bone_pose_position(wrist, skeleton.get_bone_rest(wrist).origin + Vector3.DOWN * .012)
		skeleton.set_bone_pose_scale(wrist, Vector3.ONE / FOREARM_SCALE)
	if _body != null:
		_left_boot.configure(_body)
		_right_boot.configure(_body)


func on_slot_changed(slot: StringName, previous: EquipmentItem, item: EquipmentItem) -> void:
	upper_body.on_slot_changed(slot, previous, item)
	if slot == &"left_hand" or slot == &"right_hand":
		var shape := &"RelaxLeft" if slot == &"left_hand" else &"RelaxRight"
		var index := _hands.find_blend_shape_by_name(shape)
		_free_hands.erase(index)
		if item == null:
			_free_hands.append(index)
		_hands.set_blend_shape_value(index, _openness if item == null else 0.0)


func _relax_hands(openness: float) -> void:
	if is_equal_approx(_openness, openness):
		return
	_openness = openness
	for index in _free_hands:
		_hands.set_blend_shape_value(index, openness)


func reset_motion() -> void:
	super.reset_motion()
	upper_body.reset()
	_relax_hands(1.0)
	for arm in [_guard_arm, _sword_arm]:
		skeleton.set_bone_pose_position(arm, skeleton.get_bone_rest(arm).origin)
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
	_left_leads = true
	_in_air = false
	_has_landed = false
	_breath = 0.0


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
	var landing := is_grounded and _in_air and _fall_speed > 1.4
	if landing:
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
	var uphill := smoothstep(0.0, .55, climb)
	var stride := lerpf(1.80, 2.88, run) * (1.0 - .18 * uphill)
	var previous_phase := _phase
	var advancing := is_grounded and current_horizontal_speed > .025
	if advancing:
		# Distance per full cycle, shortened for the first and last steps.
		var cycle_length := stride * maxf(.24, pace)
		_phase = fposmod(_phase + minf(current_horizontal_speed / cycle_length, 2.25) * delta, 1.0)
	elif is_grounded and pace == 0.0:
		_phase = 0.0
	var wave := cos(TAU * _phase)
	var contact := lerpf(.43, .27, run) * maxf(.65, 1.0 - _grade * _grade)
	var support := cos(2.0 * TAU * (_phase - contact * .5))
	var drop := lerpf(.051 - .032 * support, .077 + .046 * support, run) * pace
	# Movement along local -Z is forward. Bring the hips over the uphill
	# leg and sit farther back on descents, flexing the loaded knee.
	var load := -cos(TAU * (_phase - contact * .5))
	var sway := load * lerpf(.037, .023, run) * pace
	sway -= _cross_grade * .032
	var fore_aft := (downhill * .085 - climb * .065) * pace
	var flex := (climb * .025 + downhill * (.060 + .024 * support)) * pace
	drop *= 1.0 - .55 * uphill
	var height := HIP - drop - land * .072 - flex
	_target(_left_boot, _phase, contact, stride, pace, run, -.11, space, floor_normal, delta)
	_target(_right_boot, fposmod(_phase + .5, 1.0), contact, stride, pace, run, .11, space, floor_normal, delta)
	# A landing starts a new support phase. Never count an idle reset as a step.
	if space != null:
		if landing and _has_landed:
			_report_contact(_left_boot if _left_leads else _right_boot, .68 + .32 * _impact)
		elif advancing and (_phase < previous_phase or (previous_phase < .5 and _phase >= .5)):
			_report_contact(_left_boot if _phase < .5 else _right_boot, .35 + .23 * pace + .20 * run)
		# Spawn and door placement can start slightly above the floor.
		_has_landed = true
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
	# Lean from the waist, with a smaller bend in the upper back. Counter
	# the sprint's forward drive on descents and keep the gaze on the trail.
	var slope_pitch := downhill * (.045 + (.36 + .14 * run) * pace) - climb * (.06 + .52 * pace)
	slope_pitch = clampf(slope_pitch, -.29, .24)
	var waist := .65 * slope_pitch
	var pitch := slope_pitch - .035 * pace - .12 * run - _lean - .14 * land
	_breath = fposmod(_breath + delta * TAU / 2.4, TAU)
	pitch += .012 * (1.0 - pace) * sin(_breath)
	_pose(_spine, Vector3(waist, 0, 0), Vector3.ZERO)
	_pose(_chest, Vector3(pitch - waist, twist + .10 * _turn, bank), Vector3(-.10 + .08 * descent, .04, 0))
	_pose(_head, Vector3(-pitch * .65 - .36 * downhill * pace, -.68 * twist + .12 * _turn, -.72 * bank), Vector3(.055 - .12 * descent, 0, 0))
	# Distribute attention over the neck and head, retaining the turn lead.
	_add_rotation(_neck, upper_body.gaze * .30)
	_add_rotation(_head, upper_body.gaze * .70)
	var swing := cos(TAU * (_phase - .045)) * carry * lerpf(.30, .43, run)
	upper_body.advance(swing, acceleration, yaw_rate, land, delta)
	_relax_hands(1.0 - .34 * run)
	_pose_arm(_guard_arm, -1.0, upper_body.shield_carry, carry, run, land)
	_pose_arm(_sword_arm, 1.0, upper_body.sword_carry, carry, run, land)
	# Hand sockets inherit the grip. The guard and strike overlays run last.
	_add_rotation(_sword_forearm, upper_body.sword * .32)
	_add_rotation(_sword_hand, upper_body.sword * .68)
	_add_rotation(_guard_forearm, upper_body.shield * .65)
	_add_rotation(_guard_hand, upper_body.shield * .35)


func _pose_arm(arm: int, side: float, load_weight: float, pace: float, run: float, land: float) -> void:
	# The shoulder leads the forearm. Flex on the way forward and let the
	# wrist follow through as the elbow reverses direction.
	var cycle := TAU * _phase
	var drive := side * cos(cycle) * pace
	var follow := side * cos(cycle - .48) * pace
	var rest := sin(_breath - .35 * side) * (1.0 - pace)
	var shoulder := skeleton.get_bone_rest(arm).origin
	shoulder.y += .004 * rest + .012 * run * maxf(drive, 0.0) - .012 * land
	shoulder.z -= drive * (.009 + .009 * run)
	skeleton.set_bone_pose_position(arm, shoulder)
	var reach := -.10 - .20 * run + drive * (.32 + .36 * run) + .018 * rest
	var bend := .25 + .12 * pace + 1.01 * run + follow * (.14 + .06 * run)
	var tuck := .15 - .04 * pace
	var wrist := Vector3(-.08 - .10 * follow, side * .12, side * .18)
	if side > 0.0:
		# Lead with a bent elbow and keep the blade outside the moving knee.
		# Lift the tip if the ground rises ahead or under the sword side.
		var climb := maxf(_grade, 0.0)
		var lift := smoothstep(0.0, .62, climb + 1.25 * maxf(-_cross_grade, 0.0))
		lift += .24 * climb * pace # Compensate for the waist leaning into the climb.
		reach = lerpf(reach, -.12 - .06 * run + .25 * drive + .012 * rest, load_weight)
		bend = lerpf(bend, .52 + .14 * pace + .46 * run + .09 * follow + .85 * lift, load_weight)
		tuck = lerpf(tuck, .075 - .04 * pace, load_weight)
		wrist = wrist.lerp(Vector3(-.07 - .13 * follow + .22 * lift, -.08, .31), load_weight)
	else:
		# Support the shield closer to the ribs with less pendulum motion.
		reach = lerpf(reach, -.09 - .04 * run + .19 * drive + .01 * rest, load_weight)
		bend = lerpf(bend, .72 + .10 * pace + .33 * run + .08 * follow, load_weight)
		tuck = lerpf(tuck, .04, load_weight)
		wrist = wrist.lerp(Vector3(-.16, -.18, -.10), load_weight)
	var inward := .065 + .14 * run * (1.0 - load_weight)
	_pose(arm, Vector3(reach, side * inward, -side * tuck), Vector3(-.30, 0, side * .06))
	_pose(arm + 1, Vector3(bend + .19 * land, 0, -side * (.12 - .07 * load_weight)), Vector3(.82, 0, 0))
	_pose(arm + 2, wrist, Vector3(.05, 0, side * .11))


func _report_contact(boot: Boot, strength: float) -> void:
	var hit := boot.support_hit
	if not hit.is_empty():
		foot_planted.emit(hit.position, hit.collider, hit.normal, strength)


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


func _target(boot: Boot, phase: float, contact: float, stride: float, pace: float, run: float, x: float,
		space: PhysicsDirectSpaceState3D, floor_normal: Vector3, delta: float) -> void:
	# The boot moves back at travel speed during support. Ease the return
	# through toe-off, knee lift and heel strike with a short flight in a run.
	var span := contact * stride
	# Keep the downhill landing closer to the hips so the leading knee
	# can absorb the step without pulling the whole body down.
	var descent := smoothstep(0.0, .55, -_grade)
	var z := (-.47 + .12 * descent) * span
	var climb := maxf(_grade, 0.0)
	var uphill := smoothstep(0.0, .55, climb)
	# Pitch is relative to the ground. Land progressively farther forward
	# on the sole and release the heel earlier as the path steepens.
	var strike := .15 * (1.0 - smoothstep(0.0, .18, climb)) - .85 * climb * uphill
	var push := -.36 - climb
	var pitch := 0.0
	var lift := 0.0
	if phase < contact:
		var t := phase / contact
		z += span * t
		var support := minf(strike, 0.0)
		pitch = lerpf(strike, support, smoothstep(0.0, .24, t))
		pitch = lerpf(pitch, push, smoothstep(.68 - .36 * uphill, 1.0, t))
	else:
		var t := (phase - contact) / (1.0 - contact)
		var arc := sin(PI * t)
		# Match the supporting foot's backward speed at both ends of the swing.
		var edge := 1.0 - smoothstep(0.0, .18, minf(t, 1.0 - t))
		var sweep := lerpf(.059, stride * (1.0 - contact) / TAU, edge * smoothstep(0.0, .18, climb))
		z += span * (1.0 - smoothstep(0.0, 1.0, t)) + sweep * sin(TAU * t)
		pitch = lerpf(push, strike, smoothstep(.25, .87, t)) - (.21 + .31 * run + .25 * climb) * arc
		lift = arc * arc * lerpf(.095, .227, run) * (1.0 + .42 * cos(PI * t))
	z *= pace
	pitch *= pace
	if space != null:
		z = boot.plant(global_transform, x, z, phase, contact, pace)
		boot.sample(space, global_transform, floor_normal, cos(_body.floor_max_angle) - .001, delta, x + boot.lateral, z)
		lift *= 1.0 - .25 * uphill - .35 * descent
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
