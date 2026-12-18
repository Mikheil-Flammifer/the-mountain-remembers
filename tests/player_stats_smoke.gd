extends SceneTree
## Component and actual HUD/equipment integration check; no writes to saves.
const Stats = preload("res://components/player_stats_component.gd")
const PlayerHUD = preload("res://ui/player_hud.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const ShieldDefinition = preload("res://data/shield_definition.gd")
const CharacterDefinition = preload("res://data/character_definition.gd")
const EnemyDefinition = preload("res://data/enemy_definition.gd")
const Health = preload("res://components/health_component.gd")
const Stamina = preload("res://components/stamina_component.gd")
const XIZANE_DEFINITION = preload("res://data/characters/xizane.tres")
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
	player.name = &"TestPlayer"
	fixture.add_child(player)
	player.set_physics_process(false)
	var hud := HUD.instantiate()
	hud.player_path = ^"../TestPlayer"
	fixture.add_child(hud)
	await process_frame
	await process_frame
	var stats := player.get_node("PlayerStats") as Stats
	_check(stats is PlayerStatsComponent and player.get_node("EquipmentComponent") is EquipmentComponent
		and player.get_node("InteractionComponent") is InteractionComponent,
		"The player uses the canonical typed stats, equipment and interaction components.")
	_check(player.get_node("CharacterMovementComponent") is CharacterMovementComponent
		and player.get_node("BodyHurtbox") is HurtboxComponent
		and player.get_node("SwordAttack/Hitbox") is HitboxComponent,
		"The player uses the canonical typed movement and impact components.")
	var player_health := stats.get_node_or_null("HealthComponent") as Health
	_check(player_health != null and player_health.current_health == stats.health, "PlayerStats composes a reusable HealthComponent")
	var player_stamina := stats.get_node_or_null("StaminaComponent") as Stamina
	_check(player_stamina != null and player_stamina.current_stamina == stats.stamina and player_stamina.max_stamina == stats.max_stamina(),
		"PlayerStats composes a reusable StaminaComponent")
	var view := hud.get_node("Screen/PlayerHUD") as PlayerHUD
	var equipment := player.get_node("EquipmentComponent") as EquipmentComponent
	_check(view.get_equipped_id(&"right_hand") == &"georgian_curved_sword",
		"The HUD binds equipment through its configured player path.")
	_check(hud.get("_camera_controller") == player.get_node("CameraRig"),
		"The configured player also supplies the camera controller.")
	_check(stats.definition == XIZANE_DEFINITION, "Player scene assigns the authored character definition")
	_check(equipment.definition == XIZANE_DEFINITION, "Xizane's outfit and vitals use the same character definition")
	var starter := equipment.get_starting_items()
	_check(starter.size() == 4, "Xizane has four authored starting items")
	for item in starter:
		_check(item != null and equipment.get_equipped_item(item.slot) == item, "Each authored starter is equipped through its usual slot")
	starter.clear()
	_check(XIZANE_DEFINITION.starting_equipment.size() == 4, "Changing the loadout list copy leaves the shared character resource intact")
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
	view.set_actor(stats, equipment)
	stats.update_stamina(1.0, true, true)
	_check(is_equal_approx(stats.stamina, 82.0), "Sprint drains stamina")
	_check(view.is_processing(), "A stamina change wakes the bound HUD meter")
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
	_check(stats.try_jump() and is_equal_approx(stats.stamina, previous_stamina - 15.0), "Accepted jump spends exactly its shipped cost")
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
	_check(view._impact_flash > 0.0 and view._last_block_succeeded, "The HUD shows a successful guard impact")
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
	_check(view._impact_flash > 0.0 and not view._last_block_succeeded, "The HUD distinguishes a guard break")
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
	_check_directional_shield(player, stats)
	_check_shield_costs(player, equipment, stats)
	_check_character_tuning(fixture)
	_check_standalone_health(fixture)
	_check_standalone_stamina(fixture)
	_check_rest(fixture)
	await process_frame
	fixture.queue_free()
	current_scene = null
	await process_frame
	print("Player stats smoke failures: ", _failures)
	quit(0 if _failures == 0 else 1)


func _check_standalone_health(fixture: Node) -> void:
	var door := Node3D.new()
	var health := Health.new()
	health.max_health = 40.0
	door.add_child(health)
	fixture.add_child(door)
	var other := Health.new()
	fixture.add_child(other)
	var depletion_events := [0]
	health.depleted.connect(func() -> void: depletion_events[0] += 1)
	_check(health.current_health == 40.0, "A non-character scene starts at its own authored capacity")
	health.apply_damage(INF)
	health.apply_damage(-5.0)
	health.heal(NAN)
	_check(health.current_health == 40.0, "Health ignores invalid amounts")
	health.apply_damage(12.0)
	health.max_health = 50.0
	_check(health.current_health == 38.0, "Capacity changes preserve missing health points")
	health.apply_damage(50.0)
	health.apply_damage(1.0)
	health.max_health = 60.0
	_check(health.current_health == 0.0 and depletion_events[0] == 1, "Depletion signals once and changing capacity does not revive")
	health.heal(999.0)
	_check(health.current_health == 60.0 and other.current_health == other.max_health, "Healing clamps to capacity and health is independent per instance")
	health.max_health = 0.0
	_check(health.max_health == 60.0, "Health rejects invalid capacity")


func _check_standalone_stamina(fixture: Node) -> void:
	var stamina := Stamina.new()
	stamina.max_stamina = 50.0
	stamina.regen_per_second = 8.0
	stamina.regen_delay = 0.25
	fixture.add_child(stamina)
	var other := Stamina.new()
	fixture.add_child(other)
	var changes := [0]
	stamina.changed.connect(func() -> void: changes[0] += 1)
	_check(stamina.current_stamina == 50.0 and stamina.spend(20.0), "A standalone stamina component starts full and accepts an affordable cost")
	stamina.recover(0.125)
	_check(stamina.current_stamina == 30.0 and changes[0] == 1, "A spend emits once and delays recovery")
	_check(not stamina.spend(31.0) and not stamina.spend(NAN), "An invalid or unaffordable cost leaves stamina and its timer intact")
	stamina.recover(INF)
	stamina.recover(0.25)
	_check(stamina.current_stamina == 31.0 and changes[0] == 2, "Only the portion of a tick after the delay restores stamina")
	_check(stamina.spend(31.0) and stamina.current_stamina == 0.0, "Exact-cost spending reaches zero")
	stamina.max_stamina = 60.0
	_check(stamina.current_stamina == 10.0, "Increasing capacity preserves missing stamina points")
	stamina.recover(20.0)
	_check(stamina.current_stamina == 60.0 and other.current_stamina == other.max_stamina, "Recovery clamps to capacity and each instance owns its state")


func _check_rest(fixture: Node) -> void:
	var stats := Stats.new()
	fixture.add_child(stats)
	stats.upgrade_stat(&"health")
	stats.upgrade_stat(&"strength")
	stats.upgrade_stat(&"endurance")
	stats.set_guarding(true)
	var observations: Array[Vector2] = []
	stats.changed.connect(func() -> void: observations.append(Vector2(stats.health, stats.stamina)))
	_check(not stats.rest() and observations.is_empty(), "Resting at full health and stamina is a no-op")
	stats.apply_damage(25.0)
	stats.spend_stamina(stats.stamina)
	_check(not stats.can_sprint() and stats.stamina == 0.0, "The rest fixture starts injured and exhausted")
	observations.clear()
	_check(stats.rest() and stats.can_sprint(), "Rest restores a living actor and clears sprint exhaustion immediately")
	_check(stats.health == 115.0 and stats.stamina == 110.0 and observations == [Vector2(115.0, 110.0)],
		"Rest refills both upgraded gauges before notifying listeners once")
	_check(stats.health_level == 2 and stats.strength_level == 2 and stats.endurance_level == 2 and stats.guarding,
		"Rest preserves progression and guard state")
	stats.stamina -= 5.0
	stats.update_stamina(0.125, false, false)
	_check(stats.stamina == 108.0, "Rest clears the recovery delay from the previous stamina spend")

	stats.spend_stamina(stats.stamina)
	stats.update_stamina(20.0, false, true)
	_check(stats.stamina == stats.max_stamina() and not stats.can_sprint(), "Held sprint can leave a full gauge exhausted")
	_check(stats.rest() and stats.can_sprint() and not stats.rest(), "Clearing exhaustion alone is meaningful recovery")
	stats.apply_damage(stats.health)
	stats.spend_stamina(7.0)
	var stamina_before := stats.stamina
	observations.clear()
	_check(not stats.rest() and stats.health == 0.0 and stats.stamina == stamina_before and observations.is_empty(),
		"Rest leaves a depleted actor's health and stamina alone")


func _check_character_tuning(fixture: Node) -> void:
	var profile := EnemyDefinition.new()
	profile.detection_range_m = 5.0
	_check(profile.detection_range_m == 5.0, "Enemy definitions have their own authored behavior parameters")
	profile.base_health = 140.0
	profile.base_stamina = 20.0
	profile.base_strength_multiplier = 1.25
	profile.health_per_level = 8.0
	profile.stamina_per_level = 6.0
	profile.strength_per_level = 0.25
	profile.sprint_drain_per_second = 9.0
	profile.jump_cost = 4.0
	profile.regen_per_second = 8.0
	profile.regen_delay = 0.5
	profile.sprint_recovery_threshold = 40.0
	var first := Stats.new()
	first.definition = profile
	_check(first.health == 140.0 and first.stamina == 20.0 and first.strength_multiplier() == 1.25, "Detached stats start full from assigned data")
	first.apply_damage(10.0)
	_check(first.try_jump() and first.stamina == 16.0, "Jump uses the assigned cost")
	fixture.add_child(first)
	_check(first.health == 130.0 and first.stamina == 16.0, "Entering the tree preserves detached vitals")
	var second := Stats.new()
	second.definition = profile
	fixture.add_child(second)
	_check(first.upgrade_stat(&"health") and first.max_health() == 148.0 and first.health == 138.0, "Health gain uses the profile and preserves missing points")
	_check(first.upgrade_stat(&"strength") and first.strength_multiplier() == 1.5, "Strength gain uses the profile")
	first.update_stamina(0.5, true, true)
	_check(first.stamina == 11.5, "Sprint uses the profile's drain rate")
	first.update_stamina(0.25, false, false)
	_check(first.stamina == 11.5, "Regeneration waits for the authored delay")
	first.update_stamina(0.5, false, false)
	_check(first.stamina == 13.5, "Stamina restores at the authored rate after the delay")
	_check(first.upgrade_stat(&"endurance") and first.max_stamina() == 26.0 and first.stamina == 19.5, "Endurance gain uses the profile and preserves missing points")
	first.update_stamina(10.0, true, true)
	first.update_stamina(3.0, false, false)
	_check(first.stamina == 20.0 and not first.can_sprint(), "Exhaustion waits for the effective recovery threshold")
	first.update_stamina(1.0, false, true)
	_check(first.stamina == 26.0 and not first.can_sprint(), "A held sprint request still prevents restarting")
	first.update_stamina(0.1, false, false)
	_check(first.can_sprint(), "Exhaustion can recover at full stamina when the authored threshold is higher")
	_check(second.health == 140.0 and second.stamina == 20.0 and second.health_level == 1 and second.endurance_level == 1, "Actors sharing a profile keep separate vitals and levels")
	var legacy := Stats.new()
	_check(legacy.health == 100.0 and legacy.stamina == 100.0, "Detached stats without a definition use shipped defaults")
	legacy.apply_damage(23.0)
	_check(legacy.try_jump() and legacy.stamina == 85.0, "Detached stats can spend default stamina")
	fixture.add_child(legacy)
	_check(legacy.health == 77.0 and legacy.stamina == 85.0, "A legacy component keeps its existing state on tree entry")
	var observed_vitals: Array[Vector2] = []
	legacy.changed.connect(func() -> void: observed_vitals.append(Vector2(legacy.health, legacy.stamina)))
	legacy.definition = profile
	_check(legacy.health == 117.0 and legacy.stamina == 5.0, "Assigning new tuning preserves missing health and stamina")
	_check(observed_vitals == [Vector2(117.0, 5.0)], "Profile swaps notify the HUD once with both new vitals")
	var malformed := profile.duplicate() as CharacterDefinition
	malformed.regen_delay = NAN
	legacy.definition = malformed
	_check(legacy.max_health() == 100.0 and legacy.max_stamina() == 100.0 and legacy.health == 77.0 and legacy.stamina == 85.0, "Invalid authored tuning falls back while preserving missing vitals")


func _check_directional_shield(player: CharacterBody3D, stats: Stats) -> void:
	var visual := player.get_node("VisualRoot") as Node3D
	var old_yaw := visual.rotation.y
	visual.rotation.y = PI * 0.5
	var forward := -visual.global_basis.z.normalized()
	var origin := player.global_position
	var old_health := stats.health
	var old_stamina := stats.stamina
	stats.set_guarding(true)
	for degrees: float in [-59.0, 59.0]:
		var source := origin + forward.rotated(Vector3.UP, deg_to_rad(degrees)) + Vector3.UP
		_check(bool(player.call("receive_attack_from", 2.0, source)), "Directional guard covers both sides within 60 degrees of the visible facing")
	var blocked_stamina := old_stamina - 2.0 * Stats.BLOCK_HIT_COST
	_check(stats.stamina == blocked_stamina and stats.health == old_health, "Directional blocks use the standard guard and damage rules")
	var outside_guard: Array[Vector3] = [
		origin + forward.rotated(Vector3.UP, deg_to_rad(61.0)),
		origin - forward,
		origin + Vector3.UP,
		origin + forward + Vector3(0.0, INF, 0.0),
	]
	for source in outside_guard:
		_check(not bool(player.call("receive_attack_from", 2.0, source)), "Side, rear and indeterminate directions cannot spend guard stamina")
	_check(stats.stamina == blocked_stamina and stats.health == old_health - 2.0 * outside_guard.size(),
		"Directional hits outside guard reduce only health")
	stats.set_guarding(false)
	stats.stamina = old_stamina
	stats.health = old_health
	visual.rotation.y = old_yaw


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
