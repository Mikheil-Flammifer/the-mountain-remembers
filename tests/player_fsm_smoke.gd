extends SceneTree
## Exercise both state machines through the playable player controller.
const MAIN = preload("res://scenes/main/main.tscn")
const Motion = preload("res://components/character_movement_component.gd").State
const Action = preload("res://gameplay/player_combat.gd").State
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene := MAIN.instantiate()
	var folder := "user://fsm_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(folder)
	scene.get_node("StoryProgress").save_path = folder.path_join("journal.json")
	root.add_child(scene)
	current_scene = scene
	var player := scene.get_node("Xizane")
	var motion := player.get_node("CharacterMovementComponent")
	var combat = player.combat
	player.camera_rig.capture_mouse()
	await _ticks(30)
	_check(motion.state == Motion.IDLE, "Spawn settles to idle")
	Input.action_press("move_forward")
	await _ticks(4)
	_check(motion.state == Motion.WALKING, "Walking")
	Input.action_press("sprint")
	await _ticks(6)
	_check(motion.state == Motion.RUNNING, "Running")
	Input.action_press("guard_shield")
	Input.action_press("light_attack")
	await _ticks(2)
	_check(combat.state == Action.BLOCKING and motion.state == Motion.WALKING, "Guard wins over attack and sprint")
	Input.action_release("guard_shield")
	Input.action_release("light_attack")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _ticks(12)
	Input.action_press("jump")
	await _ticks(2)
	Input.action_release("jump")
	_check(motion.state == Motion.JUMPING, "Takeoff")
	Input.action_press("light_attack")
	await _ticks(2)
	Input.action_release("light_attack")
	_check(combat.state == Action.FREE, "No airborne attack")
	var fell := false
	var landed := false
	for tick in 70:
		await physics_frame
		fell = fell or motion.state == Motion.FALLING
		landed = landed or motion.state == Motion.LANDING
	_check(fell and landed and motion.state == Motion.IDLE, "Fall, landing and idle")
	await process_frame
	Input.action_press("light_attack")
	Input.action_press("jump")
	await _ticks(2)
	Input.action_release("light_attack")
	Input.action_release("jump")
	_check(combat.state == Action.ATTACKING and motion.is_grounded(), "Strike wins over jump")
	Input.action_press("guard_shield")
	await _ticks(17)
	_check(combat.state == Action.RECOVERY and not player.stats.guarding, "Committed recovery")
	await _ticks(16)
	_check(combat.state == Action.BLOCKING, "Held guard resumes")
	player.stats.stamina = 1.0
	player.receive_hit(1.0, true)
	_check(combat.state == Action.STAGGERED and not player.stats.guarding, "Guard break")
	Input.action_release("guard_shield")
	await _ticks(17)
	_check(combat.state == Action.FREE, "Stagger expires")
	player.stats.stamina = 100.0
	Input.action_press("light_attack")
	await _ticks(2)
	Input.action_release("light_attack")
	player.equipment.toggle_slot(&"right_hand")
	_check(combat.state == Action.FREE, "Unequipping cancels a strike")
	player.equipment.toggle_slot(&"right_hand")
	await _ticks(2)
	Input.action_press("light_attack")
	await _ticks(2)
	Input.action_release("light_attack")
	player.receive_hit(1.0)
	_check(combat.state == Action.STAGGERED and not player.sword_attack.is_attacking(), "Damage interrupts windup")
	player.reset_to_spawn()
	_check(combat.state == Action.FREE and not motion.is_grounded(), "Reset clears stagger and stale ground")
	if failures.is_empty():
		print("PASS: player locomotion and combat state transitions")
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _ticks(count: int) -> void:
	for tick in count:
		await physics_frame
		await process_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
