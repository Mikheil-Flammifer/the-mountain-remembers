extends SceneTree
## Inject future items without changing any scene, controller or shared definition.
const PLAYER = preload("res://actors/player/player.tscn")
const CATALOG = preload("res://data/characters/xizane_equipment.tres")
const BLADE = preload("res://items/definitions/georgian_curved_sword.tres")
const COAT = preload("res://items/definitions/khevsur_warrior_mail.tres")
const Combat = preload("res://gameplay/player_combat.gd")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var player := PLAYER.instantiate()
	var gear := player.get_node("EquipmentComponent") as EquipmentComponent
	var catalog := CATALOG.duplicate()
	catalog.variants = CATALOG.variants.duplicate()
	var blade := BLADE.duplicate()
	blade.item_id = &"test_slow_blade"
	blade.windup_time = 0.6
	var coat := COAT.duplicate()
	coat.item_id = &"test_new_coat"
	catalog.variants.append(blade)
	catalog.variants.append(coat)
	var starters := gear.get_starting_items()
	_check(catalog.validation_errors(gear.SLOTS, starters).is_empty(), "Extra items accepted")
	catalog.variants.append(blade)
	_check(not catalog.validation_errors(gear.SLOTS, starters).is_empty(), "Reject duplicate IDs")
	catalog.variants.pop_back()
	gear.catalog = catalog
	root.add_child(player)
	player.set_physics_process(false)
	_check(player.get_equipment_definitions().has(coat) and not player.inventory.get_items().has(coat), "Catalog does not grant items")
	var changes := []
	gear.slot_changed.connect(func(slot, old, current):
		changes.append([slot, old, current])
		_check(gear.get_equipped_item(slot) == current, "Slot committed before notification"))
	gear.equip(BLADE)
	_check(changes.is_empty(), "No notification for same item")
	gear.cycle_variant(&"right_hand")
	gear.cycle_variant(&"right_hand")
	_check(changes.size() == 2 and changes[0][1] == BLADE and changes[1][2] == blade, "New weapon in cycle")
	var stats = player.stats
	var combat = player.combat
	var before: float = stats.stamina
	blade.active_time = NAN
	_check(not combat.try_attack(player, true, blade, Vector3.FORWARD) and stats.stamina == before, "Invalid timing rejected before cost")
	blade.active_time = 0.12
	_check(combat.try_attack(player, true, blade, Vector3.FORWARD), "New blade can attack")
	await physics_frame
	await physics_frame
	combat.advance(0.3, true, false)
	_check(player.sword_attack.get_pose().is_equal_approx(Vector2(0.0, 0.5)), "Weapon-specific windup")
	gear.cycle_variant(&"garment")
	_check(gear.get_equipped_item(&"garment") == coat and combat.state == Combat.State.ATTACKING, "Coat change preserves strike")
	var hits := []
	stats.damage_taken.connect(func(amount): hits.append(amount))
	stats.apply_damage(-1.0)
	stats.apply_damage(4.0)
	_check(hits == [4.0] and combat.state == Combat.State.STAGGERED, "Damage observed once and strike interrupted")
	stats.apply_damage(1000.0)
	_check(hits == [4.0, 96.0] and combat.state == Combat.State.FREE, "Lethal event reports actual loss and clears combat")
	gear.unequip(&"garment")
	_check(changes.back() == [&"garment", coat, null], "Removal reports previous item")
	_check(not CATALOG.variants.has(coat) and BLADE.windup_time == 0.15, "Original resources unchanged")
	player.queue_free()
	await process_frame
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PASS: catalog extension, ownership, slot events, weapon timing and damage observers")
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
