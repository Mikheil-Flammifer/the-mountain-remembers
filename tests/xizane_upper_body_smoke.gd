extends SceneTree
## Test camera and interaction focus, real grip poses and combat priorities.
const PLAYER = preload("res://actors/player/player.tscn")
const Player = preload("res://actors/player/player.gd")
const Interactable = preload("res://interaction/interactable.gd")
var _failed := false
var _player: Player


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ground := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(50, 1, 50)
	floor_shape.position.y = -.5
	floor_shape.shape = box
	ground.add_child(floor_shape)
	root.add_child(ground)
	_player = PLAYER.instantiate()
	root.add_child(_player)
	var camera := _player.camera_rig
	var visual := _player.visual_root
	var motion := visual.upper_body
	camera.capture_mouse()
	await _ticks(36)
	_check(motion.gaze.is_zero_approx(), "Default pitch leaves gaze neutral")
	camera.rotation.y = .8
	camera.pitch_pivot.rotation.x += .5
	await _ticks(1)
	_check(motion.gaze.length() < .026, "One frame cannot snap to the target")
	await _ticks(34)
	var head := _bone(&"head").get_euler()
	var neck := _bone(&"neck").get_euler()
	print("Head yaw / pitch (degrees): ", rad_to_deg(head.y), " / ", rad_to_deg(head.x))
	_check(head.y > .15 and head.y < .25 and head.x > .03 and head.x < .10, "Restrained head rotation")
	_check(neck.y > .04 and neck.y < head.y and absf(visual.rotation.y) < .001, "Neck shares the glance, feet stay still")
	camera.reset_view()
	var focus := Interactable.new()
	var volume := CollisionShape3D.new()
	volume.shape = SphereShape3D.new()
	focus.add_child(volume)
	focus.position = Vector3(.72, 1.30, -1.8)
	root.add_child(focus)
	await _ticks(36)
	_check(_player.interaction.get_current_target() == focus and motion.gaze.y < -.10, "Visible nearby focus guides gaze")
	focus.queue_free()
	await _ticks(48)
	_check(motion.gaze.length() < .002, "Removed focus releases gaze")
	var person := preload("res://actors/npc/stationary_humanoid.tscn").instantiate() as Node3D
	person.position = Vector3(-.75, 0, -1.9)
	person.get_node("InteractionTarget").enabled = true
	root.add_child(person)
	await _ticks(36)
	_check(motion.gaze.y > .10 and absf(motion.gaze.x) < .01, "Humanoid gaze aims at eye height")
	person.queue_free()
	await _ticks(40)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var peak := Vector2.ZERO
	for tick in 45:
		await physics_frame
		peak.x = maxf(peak.x, motion.sword.length())
		peak.y = maxf(peak.y, motion.shield.length())
	print("Peak sword / shield offset (degrees): ", rad_to_deg(peak.x), " / ", rad_to_deg(peak.y))
	_check(peak.x > .018 and peak.x <= .084 and peak.y > .012 and peak.y <= .066, "Bounded response from both hands")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	await _ticks(13)
	_check(motion.sword.x > .005 and motion.shield.x > .005, "Braking carries both items forward")
	await _ticks(45)
	_check(motion.sword.length() < .0001 and motion.shield.length() < .0001, "Both items settle at rest")
	Input.action_press("guard_shield")
	Input.action_press("move_forward")
	await _ticks(32)
	_check(motion.shield.is_zero_approx() and (-_bone(&"left_hand").x).dot(Vector3.FORWARD) > .99, "Guard retains shield facing")
	Input.action_release("guard_shield")
	Input.action_release("move_forward")
	Input.action_press("light_attack")
	await _ticks(3)
	Input.action_release("light_attack")
	_check(_player.sword_attack.is_attacking() and motion.sword.is_zero_approx(), "Strike owns the sword hand")
	await _ticks(34)
	_player.equipment.unequip(&"left_hand")
	_player.equipment.unequip(&"right_hand")
	Input.action_press("move_forward")
	await _ticks(12)
	_check(motion.shield.is_zero_approx() and motion.sword.is_zero_approx(), "Empty hands retain no gear motion")
	_player.equipment.toggle_slot(&"left_hand")
	_player.equipment.toggle_slot(&"right_hand")
	await _ticks(10)
	_check(motion.sword.length() > .001 and motion.shield.length() > .001, "Re-equipping restores response")
	Input.action_release("move_forward")
	_player.reset_to_spawn()
	_check(motion.sword.is_zero_approx() and motion.shield.is_zero_approx() and motion.gaze.is_zero_approx(), "Reset clears offsets")
	if not _failed:
		print("PASS: Xizane gaze, grips, combat and equipment changes")
	quit(1 if _failed else 0)


func _bone(bone: StringName) -> Basis:
	var rig := _player.visual_root.skeleton
	return rig.get_bone_global_pose(rig.find_bone(bone)).basis


func _ticks(count: int) -> void:
	for tick in count:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		_failed = true
