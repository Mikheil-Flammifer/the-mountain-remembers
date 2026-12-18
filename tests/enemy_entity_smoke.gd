extends SceneTree
## Checks a reusable enemy entity in a standalone physics scene.

const ENEMY = preload("res://actors/enemy/humanoid_enemy.tscn")
const EnemyDefinition = preload("res://data/enemy_definition.gd")
const Health = preload("res://components/health_component.gd")
const HAT = preload("res://items/definitions/traveller_hat.tres")

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fixture := Node3D.new()
	var profile := EnemyDefinition.new()
	profile.base_health = 60.0
	profile.move_speed = 2.0
	profile.starting_equipment = [HAT]
	var first := _add_enemy(fixture, profile, Vector3(-3.0, 0.05, 0.0))
	var other := _add_enemy(fixture, profile, Vector3(3.0, 0.05, 0.0))
	var floor := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(12.0, 0.5, 12.0)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = -0.25
	floor.add_child(collider)
	fixture.add_child(floor)
	root.add_child(fixture)

	var health := first.get_node("HealthComponent") as Health
	var other_health := other.get_node("HealthComponent") as Health
	var equipment := first.get_node("EquipmentComponent")
	_check(equipment is EquipmentComponent and health is HealthComponent
		and first.get_node("CharacterMovementComponent") is CharacterMovementComponent
		and first.get_node("BodyHurtbox") is HurtboxComponent,
		"The enemy uses the same canonical components as the player.")
	_check(health.current_health == 60.0 and other_health.current_health == 60.0,
		"Both entities start with the definition's health.")
	_check(equipment.get_equipped_item(&"head") == HAT, "The definition equips the authored starter.")
	_check(not first.is_physics_processing() and not other.is_physics_processing(), "The standalone actor has no automatic movement tick.")
	var hurtbox := first.get_node("BodyHurtbox")
	_check(hurtbox.get_recipient() == first and hurtbox.receive_damage(15.0), "The hurtbox accepts damage for the owning entity.")
	_check(health.current_health == 45.0 and other_health.current_health == 60.0 and profile.base_health == 60.0,
		"Damage changes only its recipient's runtime state.")

	var delta := 1.0 / Engine.physics_ticks_per_second
	for _tick in range(18):
		await physics_frame
		first.step(delta, Vector3.ZERO)
	_check(first.is_on_floor(), "The commanded actor settles onto its floor.")
	for _tick in range(30):
		await physics_frame
		first.step(delta, Vector3.RIGHT)
	_check(first.position.x > -2.3 and is_equal_approx(first.velocity.x, profile.move_speed),
		"The actor obeys the controller's direction at its authored speed.")
	_check(other.position.is_equal_approx(Vector3(3.0, 0.05, 0.0)), "A second actor stays put without a controller command.")
	_check(hurtbox.receive_damage(99.0) and health.current_health == 0.0, "The enemy entity can be depleted through its hurtbox.")
	await physics_frame
	var stopped_x: float = first.position.x
	first.step(delta, Vector3.RIGHT)
	_check(is_equal_approx(first.position.x, stopped_x) and is_zero_approx(first.velocity.x),
		"Depleted enemies stop horizontal movement even with a controller command.")
	_check(not hurtbox.receive_damage(1.0), "The depleted receiver rejects another hit.")

	fixture.queue_free()
	await process_frame
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("PASS: enemy entity (authored outfit and health, controller-driven movement, damage and independent state).")
	quit(0 if _failures.is_empty() else 1)


func _add_enemy(fixture: Node3D, profile: Resource, position: Vector3) -> CharacterBody3D:
	var enemy := ENEMY.instantiate() as CharacterBody3D
	enemy.definition = profile
	enemy.position = position
	fixture.add_child(enemy)
	return enemy


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
