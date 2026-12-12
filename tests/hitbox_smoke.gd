extends SceneTree
## Exercises real physics overlaps and the existing player damage route.

const Hitbox = preload("res://components/hitbox_component.gd")
const Hurtbox = preload("res://components/hurtbox_component.gd")
const Health = preload("res://components/health_component.gd")
const PLAYER = preload("res://actors/player/player.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fixture := Node3D.new()
	var source_health := _add_target(fixture, Vector3.ZERO)
	var target_health := _add_target(fixture, Vector3(0.5, 0.0, 0.0), 2)
	var other_health := _add_target(fixture, Vector3(-0.5, 0.0, 0.0))
	var source := source_health.get_parent() as Node3D
	var target := target_health.get_parent() as Node3D
	var hitbox := Hitbox.new()
	_add_shape(hitbox, 1.5)
	source.add_child(hitbox)
	var player := PLAYER.instantiate()
	player.position = Vector3(8.0, 0.0, 0.0)
	fixture.add_child(player)
	root.add_child(fixture)
	player.set_physics_process(false)
	var stats := player.get_node("PlayerStats")
	await _sync_overlaps()

	_check(hitbox.sample_hits() == 0 and target_health.current_health == 100.0, "An idle hitbox deals no damage.")
	_check(not hitbox.begin_window(source, NAN), "Invalid damage cannot open an impact window.")
	_check(hitbox.begin_window(source, 12.0), "A valid source and damage open a window.")
	_check(hitbox.sample_hits() == 2, "A window hits two distinct receivers.")
	_check(source_health.current_health == 100.0 and target_health.current_health == 88.0 and other_health.current_health == 88.0,
		"The source is skipped, and a receiver with two hurtboxes takes damage once.")
	_check(hitbox.sample_hits() == 0, "Continuous overlap does not repeat damage in the same window.")
	target.position.x = 4.0
	await _sync_overlaps()
	target.position.x = 0.5
	await _sync_overlaps()
	_check(hitbox.sample_hits() == 0 and target_health.current_health == 88.0, "Re-entry is still deduplicated within the window.")
	hitbox.end_window()
	_check(hitbox.begin_window(source, 12.0) and hitbox.sample_hits() == 2 and target_health.current_health == 76.0,
		"A new window can hit a receiver that is already overlapping.")
	source.remove_child(hitbox)
	source.add_child(hitbox)
	await _sync_overlaps()
	_check(hitbox.sample_hits() == 0, "A hitbox re-entering the scene starts with no active window.")

	var player_health: float = stats.health
	var player_stamina: float = stats.stamina
	stats.set_guarding(true)
	hitbox.global_position = player.global_position + Vector3.UP * 0.9
	await _sync_overlaps()
	_check(hitbox.begin_window(source, 9.0) and hitbox.sample_hits() == 1, "Xizane's passive body hurtbox accepts an overlap.")
	_check(stats.health == player_health - 9.0 and stats.stamina == player_stamina,
		"An ordinary body impact uses Xizane's damage route and charges no guard stamina.")
	hitbox.end_window()
	fixture.queue_free()
	await process_frame
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("PASS: hitboxes (physics overlaps, impact windows, self exclusion, duplicate hurtboxes, and Xizane's body damage).")
	quit(0 if _failures.is_empty() else 1)


func _add_target(fixture: Node3D, position: Vector3, hurtbox_count: int = 1) -> Health:
	var target := Node3D.new()
	target.position = position
	var health := Health.new()
	target.add_child(health)
	for _index in range(hurtbox_count):
		var hurtbox := Hurtbox.new()
		hurtbox.health = health
		_add_shape(hurtbox, 0.25)
		target.add_child(hurtbox)
	fixture.add_child(target)
	return health


func _add_shape(area: Area3D, radius: float) -> void:
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var collision := CollisionShape3D.new()
	collision.shape = sphere
	area.add_child(collision)


func _sync_overlaps() -> void:
	for _tick in range(3):
		await physics_frame
	await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
