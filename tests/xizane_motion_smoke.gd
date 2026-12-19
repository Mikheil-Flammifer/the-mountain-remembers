extends SceneTree
## Exercise the actual player rig without input, a renderer or save access.
const PLAYER := preload("res://actors/player/player.tscn")
const DT := 1.0 / 60.0

var _failed := false
var _visual: Node3D
var _rig: Skeleton3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var player := PLAYER.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	_visual = player.get_node("VisualRoot")
	_rig = _visual.get_node("Skeleton3D")
	for speed in [3.2, 5.5]:
		_check_stride(speed)
	_check_landing()
	_check_pivot(player)
	player.free()
	if not _failed:
		print("PASS: Xizane flat-ground boot contact, swing clearance, jump, landing, reset and turning.")
	quit(1 if _failed else 0)


func _check_stride(speed: float) -> void:
	_visual.reset_motion()
	var foot := _rig.find_bone(&"left_foot")
	var previous := Vector3.ZERO
	var planted := false
	var contacts := 0
	var slip := 0.0
	var peak := 0.0
	var low := INF
	for i in 240:
		_visual.set_motion_state(speed, true, 0.0, DT)
		if i < 60:
			continue
		var pose := _rig.get_bone_global_pose(foot)
		var heel := pose * Vector3(0, -.12, .088)
		var toe := pose * Vector3(0, -.12, -.20)
		var sole := minf(heel.y, toe.y)
		low = minf(low, sole)
		peak = maxf(peak, sole)
		# Only compare consecutive support samples. The boot moves in
		# local +Z to cancel the character body's forward travel in -Z.
		if planted and sole < .005:
			slip += absf(pose.origin.z - previous.z - speed * DT)
			contacts += 1
		planted = sole < .005
		previous = pose.origin
	_check(contacts >= 30, "Missing sustained support at %.1f m/s" % speed)
	_check(low >= -.005 and peak > .065, "Sole clearance outside gait range")
	_check(slip / maxi(1, contacts) < .012, "Excessive planted boot slide")


func _check_landing() -> void:
	_visual.reset_motion()
	var pelvis := _rig.find_bone(&"pelvis")
	var thigh := _rig.find_bone(&"left_thigh")
	var rest := _rig.get_bone_pose_position(pelvis)
	for i in 15:
		_visual.set_motion_state(0.0, false, 4.0, DT)
	var rise := _rig.get_bone_pose_rotation(thigh)
	for i in 15:
		_visual.set_motion_state(0.0, false, -5.5, DT)
	_check(rise.angle_to(_rig.get_bone_pose_rotation(thigh)) > .2, "Jump pose stays frozen")
	for i in 5:
		_visual.set_motion_state(0.0, true, 0.0, DT)
	_check(_rig.get_bone_pose_position(pelvis).y < rest.y - .035, "Missing landing compression")
	for i in 20:
		_visual.set_motion_state(0.0, true, 0.0, DT)
	_check(_rig.get_bone_pose_position(pelvis).is_equal_approx(rest), "Landing did not settle")
	_visual.set_motion_state(5.5, false, -6.0, DT)
	_visual.reset_motion()
	_visual.set_motion_state(0.0, true, 0.0, DT)
	_check(_rig.get_bone_pose_position(pelvis).is_equal_approx(rest), "Fall state persisted after reset")


func _check_pivot(player: CharacterBody3D) -> void:
	_visual.rotation.y = 0.0
	_visual.reset_motion()
	for tick in 30:
		var last := _visual.rotation.y
		player._turn_toward_travel(Vector3.BACK * 3.2, 3.2, Vector3.BACK, DT)
		var change := absf(angle_difference(last, _visual.rotation.y))
		_check(change <= deg_to_rad(12.01), "Reversal snapped in a single tick")
	_check(absf(angle_difference(_visual.rotation.y, PI)) < .03, "Reversal did not converge")


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		push_error(message)
