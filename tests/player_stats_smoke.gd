extends SceneTree
## Component and actual HUD/equipment integration check; no writes to saves.
const Stats = preload("res://actors/components/player_stats.gd")
const PlayerHUD = preload("res://ui/player_hud.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const ShieldDefinition = preload("res://data/shield_definition.gd")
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
	_check(view.get_equipped_icon(&"left_hand") != null and view.get_equipped_icon(&"left_hand").resource_path.ends_with("khevsur_shield_riveted.webp"), "HUD uses riveted shield art")
	_check(view.get_equipped_icon(&"right_hand") != null and view.get_equipped_icon(&"right_hand").resource_path.ends_with("georgian_curved_sword.webp"), "HUD uses curved sword art")
	var previous_stamina := stats.stamina
	_check(stats.try_jump() and is_equal_approx(stats.stamina, previous_stamina - Stats.JUMP_COST), "Accepted jump spends exactly its cost")
	stats.update_stamina(10.0, false, false)
	_check(stats.stamina == stats.max_stamina(), "Stamina restores to maximum")
	var camera := player.get_node("CameraRig")
	camera.call("capture_mouse")
	stats.set_guarding(true)
	stats.update_stamina(1.0, false, false)
	_check(stats.stamina == stats.max_stamina(), "Holding guard costs nothing")
	var before_hit := stats.stamina
	var before_health := stats.health
	_check(bool(player.call("receive_hit", 10.0, true)), "A confirmed shield hit blocks damage")
	_check(stats.stamina == before_hit - Stats.BLOCK_HIT_COST and stats.health == before_health, "Only the actual blocked hit costs stamina")
	_check(not bool(player.call("receive_hit", 10.0, false)), "A non-shield hit is not blocked")
	_check(stats.stamina == before_hit - Stats.BLOCK_HIT_COST and stats.health == before_health - 10.0, "Unblocked hit reduces only HP")
	stats.update_stamina(2.0, false, false)
	_check(stats.stamina == stats.max_stamina(), "Guard permits steady restoration between hits")
	stats.set_guarding(false)
	_check(not bool(player.call("receive_hit", 5.0, true)) and stats.stamina == stats.max_stamina(), "Shield contact without guard does not spend stamina")
	stats.set_guarding(true)
	stats.spend_stamina(stats.stamina - 5.0)
	_check(not stats.try_jump() and stats.stamina == 5.0, "Insufficient stamina rejects jump without spending")
	_check(not bool(player.call("receive_hit", 5.0, true)) and stats.stamina == 0.0, "Unaffordable shield hit breaks guard and drains remaining stamina")
	stats.update_stamina(10.0, false, false)
	stats.set_guarding(false)
	equipment.call("toggle_slot", &"left_hand")
	_check(view.get_equipped_id(&"left_hand").is_empty() and view.get_equipped_icon(&"left_hand") == null, "HUD observes shield removal")
	stats.set_guarding(true)
	var no_shield_stamina := stats.stamina
	_check(not bool(player.call("receive_hit", 5.0, true)) and stats.stamina == no_shield_stamina, "Missing shield cannot consume stamina to block")
	stats.set_guarding(false)
	equipment.call("toggle_slot", &"left_hand")
	equipment.call("cycle_slot", &"right_hand", player.get("sword_variants"))
	_check(view.get_equipped_id(&"right_hand") == &"georgian_straight_sword", "HUD observes sword variant")
	_check(view.get_equipped_icon(&"right_hand") != null and view.get_equipped_icon(&"right_hand").resource_path.ends_with("georgian_straight_sword.webp"), "Straight sword uses distinct icon")
	equipment.call("cycle_slot", &"left_hand", player.get("shield_variants"))
	_check(view.get_equipped_icon(&"left_hand") != null and view.get_equipped_icon(&"left_hand").resource_path.ends_with("khevsur_shield_dark.webp"), "Dark shield uses distinct icon")
	_check_shield_costs(player, equipment, stats)
	await process_frame
	fixture.queue_free()
	current_scene = null
	await process_frame
	print("Player stats smoke failures: ", _failures)
	quit(0 if _failures == 0 else 1)


func _check_shield_costs(player: CharacterBody3D, equipment: Node, stats: Stats) -> void:
	var original := equipment.call("get_equipped_item", &"left_hand") as ShieldDefinition
	_check(original != null and original.guard_stamina_cost == Stats.BLOCK_HIT_COST, "The shipped dark shield keeps its standard guard cost")
	if original == null:
		return
	var tuned := original.duplicate() as ShieldDefinition
	tuned.guard_stamina_cost = 7.0
	_check(original.guard_stamina_cost == Stats.BLOCK_HIT_COST, "Tuning a duplicate preserves the shared shield definition")
	_check(equipment.call("equip", tuned), "Equip the separately tuned shield")
	stats.set_guarding(true)
	var expected_stamina := stats.stamina - tuned.guard_stamina_cost
	var expected_health := stats.health
	_check(bool(player.call("receive_hit", 5.0, true)), "A hit blocks using the equipped definition when the cost is omitted")
	_check(stats.stamina == expected_stamina and stats.health == expected_health, "A blocked hit spends the definition's cost")
	expected_stamina -= 11.0
	_check(bool(player.call("receive_hit", 5.0, true, 11)), "An explicit impact cost overrides the definition")
	_check(stats.stamina == expected_stamina and stats.health == expected_health, "The override spends its supplied amount")
	for invalid_cost: float in [0.0, NAN]:
		expected_health -= 5.0
		_check(not bool(player.call("receive_hit", 5.0, true, invalid_cost)), "An invalid explicit cost disables that block")
		_check(stats.stamina == expected_stamina and stats.health == expected_health, "An invalid override passes damage through without spending stamina")
	var malformed := original.duplicate() as ShieldDefinition
	malformed.guard_stamina_cost = NAN
	_check(equipment.call("equip", malformed), "Equip a shield with invalid authored cost")
	expected_stamina -= Stats.BLOCK_HIT_COST
	_check(bool(player.call("receive_hit", 5.0, true)), "An omitted cost can block despite malformed shield data")
	_check(stats.stamina == expected_stamina and stats.health == expected_health, "Malformed shield data falls back to the standard cost")
	var legacy := EquipmentItem.new()
	legacy.item_id = &"legacy_shield_fixture"
	legacy.slot = original.slot
	legacy.visual_scene = original.visual_scene
	_check(equipment.call("equip", legacy), "A legacy shield without typed data still equips")
	expected_stamina -= Stats.BLOCK_HIT_COST
	_check(bool(player.call("receive_hit", 5.0, true)), "A legacy item can still block an impact")
	_check(stats.stamina == expected_stamina and stats.health == expected_health, "A legacy item falls back to the standard cost")


func _on_depleted() -> void:
	_depleted_count += 1


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
