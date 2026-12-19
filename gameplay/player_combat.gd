extends RefCounted
## Per-player action rules. The sword owns its hit window and recovery clock.
const SwordAttack = preload("res://gameplay/sword_attack.gd")
const Weapon = preload("res://data/weapon_definition.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const Stats = preload("res://components/player_stats_component.gd")

enum State { FREE, BLOCKING, ATTACKING, RECOVERY, STAGGERED }
const STAGGER_SECONDS := 0.25

var _stats: Stats
var _sword: SwordAttack
var _stagger_left := 0.0
var state: State:
	get:
		if _stagger_left > 0.0:
			return State.STAGGERED
		if _sword.is_recovering():
			return State.RECOVERY
		if _sword.is_attacking():
			return State.ATTACKING
		return State.BLOCKING if _stats.guarding else State.FREE


func _init(stats: Stats, sword: SwordAttack) -> void:
	_stats = stats
	_sword = sword
	_stats.health_depleted.connect(reset)
	_stats.damage_taken.connect(_on_damage_taken)
	_stats.shield_impact.connect(_on_shield_impact)


func can_move() -> bool:
	var current := state
	return current == State.FREE or current == State.BLOCKING


func request_guard(raised: bool) -> void:
	_stats.set_guarding(raised and can_move() and _stats.health > 0.0)


func try_attack(body: CharacterBody3D, grounded: bool, weapon: Weapon, forward: Vector3) -> bool:
	if state != State.FREE or not grounded:
		return false
	return _sword.try_start(body, weapon, _stats, forward)


func advance(delta: float, grounded: bool, just_started: bool) -> void:
	match state:
		State.STAGGERED:
			_stagger_left = maxf(0.0, _stagger_left - delta)
		State.ATTACKING, State.RECOVERY:
			if not grounded:
				_sword.cancel()
			elif not just_started:
				_sword.advance(delta)


func _on_shield_impact(blocked: bool) -> void:
	if not blocked and state == State.BLOCKING:
		_stagger()


func on_slot_changed(slot: StringName, _previous: EquipmentItem, current: EquipmentItem) -> void:
	match slot:
		&"right_hand":
			_sword.cancel_if_weapon_changed(current as Weapon)
		&"left_hand":
			if current == null:
				request_guard(false)


func _on_damage_taken(_amount: float) -> void:
	if state == State.ATTACKING:
		_stagger()


func _stagger() -> void:
	_stagger_left = STAGGER_SECONDS
	cancel_actions()


func cancel_actions() -> void:
	_sword.cancel()
	_stats.set_guarding(false)


func reset() -> void:
	_stagger_left = 0.0
	cancel_actions()
