extends SceneTree
## Component and actual HUD/equipment integration check; no writes to saves.
const Stats = preload("res://actors/components/player_stats.gd")
const PlayerHUD = preload("res://ui/player_hud.gd")
const PLAYER = preload("res://actors/player/player.tscn")
const HUD = preload("res://ui/prototype_hud.tscn")

var _failures := 0
var _depleted_count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var fixture := Node3D.new()
	root.add_child(fixture)
	current_scene = fixture
	var player := PLAYER.instantiate() as CharacterBody3D
	fixture.add_child(player)
	player.set_physics_process(false)
	var hud := HUD.instantiate()
	fixture.add_child(hud)
	await process_frame
	await process_frame
	var stats := player.get_node("PlayerStats") as Stats
	var view := hud.get_node("Screen/PlayerHUD") as PlayerHUD
	var equipment := player.get_node("EquipmentComponent")
	_check(stats.health == 100.0 and stats.stamina == 100.0, "Full initial vitals")
	_check(stats.health_level == 1 and stats.strength_level == 1 and stats.endurance_level == 1, "Independent level-one attributes")
	stats.health_depleted.connect(_on_depleted)
	stats.apply_damage(30.0)
	_check(stats.health == 70.0, "Damage lowers health")
	stats.upgrade_stat(&"health")
	_check(stats.health_level == 2 and stats.max_health() == 115.0 and stats.health == 85.0, "Health upgrade preserves missing points")
	stats.heal(999.0)
	_check(stats.health == 115.0, "Healing is capped")
	stats.apply_damage(999.0)
	stats.apply_damage(1.0)
	_check(stats.health == 0.0 and _depleted_count == 1, "Depletion clamps and signals once")
	stats.heal(999.0)
	_check(stats.upgrade_stat(&"strength") and is_equal_approx(stats.strength_multiplier(), 1.1), "Strength upgrade")
	_check(not stats.upgrade_stat(&"unknown"), "Unknown stat rejected")
	stats.update_stamina(1.0, true, true)
	_check(is_equal_approx(stats.stamina, 82.0), "Sprint drains stamina")
	stats.update_stamina(0.5, false, false)
	_check(is_equal_approx(stats.stamina, 82.0), "Regen delay")
	stats.update_stamina(0.5, false, false)
	stats.update_stamina(0.5, false, false)
	_check(stats.stamina > 82.0, "Stamina regenerates")
	stats.update_stamina(10.0, true, true)
	_check(stats.stamina == 0.0 and not stats.can_sprint(), "Exhaustion blocks sprint")
	stats.update_stamina(1.0, false, true)
	stats.update_stamina(2.0, false, true)
	_check(stats.stamina >= 25.0 and not stats.can_sprint(), "Holding sprint does not restart exhausted sprint")
	stats.update_stamina(0.1, false, false)
	_check(stats.can_sprint(), "Release after recovery permits sprint")
	var before_upgrade := stats.stamina
	_check(stats.upgrade_stat(&"endurance") and stats.max_stamina() == 110.0 and is_equal_approx(stats.stamina, before_upgrade + 10.0), "Endurance upgrade")
	_check(not stats.spend_stamina(999.0) and not stats.spend_stamina(-1.0), "Invalid or unaffordable expenditure rejected")
	_check(view.get_equipped_id(&"right_hand") == &"georgian_curved_sword", "HUD binds actual sword")
	_check(view.get_equipped_id(&"left_hand") == &"khevsur_shield_riveted", "HUD binds actual shield")
	equipment.call("toggle_slot", &"left_hand")
	_check(view.get_equipped_id(&"left_hand").is_empty(), "HUD observes shield removal")
	equipment.call("toggle_slot", &"left_hand")
	equipment.call("cycle_slot", &"right_hand", player.get("sword_variants"))
	_check(view.get_equipped_id(&"right_hand") == &"georgian_straight_sword", "HUD observes sword variant")
	await process_frame
	fixture.queue_free()
	current_scene = null
	await process_frame
	print("Player stats smoke failures: ", _failures)
	quit(0 if _failures == 0 else 1)


func _on_depleted() -> void:
	_depleted_count += 1


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
