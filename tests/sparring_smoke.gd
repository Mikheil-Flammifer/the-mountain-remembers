extends SceneTree
## Exercises the authored courtyard sparring partner using physical input.

const MAIN = preload("res://scenes/main/main.tscn")
const Player = preload("res://actors/player/player.gd")
const Partner = preload("res://scenes/gameplay/sparring_partner.gd")
const Health = preload("res://components/health_component.gd")
const Hurtbox = preload("res://components/hurtbox_component.gd")
const SHIELD = preload("res://items/definitions/khevsur_shield_riveted.tres")
const SWORD = preload("res://items/definitions/georgian_curved_sword.tres")
const APPROACH := Vector3(-10.75, 0.03, -0.15)

var _scene: Node3D
var _player: Player
var _partner: Partner
var _partner_health: Health
var _readout: Label3D
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var directory := ProjectSettings.globalize_path("user://sparring_smoke_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		push_error("Cannot create the isolated sparring save directory.")
		quit(1)
		return
	_scene = MAIN.instantiate()
	var progress := _scene.get_node("StoryProgress")
	progress.save_path = directory.path_join("journal.json")
	root.add_child(_scene)
	current_scene = _scene
	_player = _scene.get_node("Xizane")
	_partner = _scene.get_node_or_null("SparringPartner") as Partner
	if _partner != null:
		_partner_health = _partner.get_node_or_null("HealthComponent") as Health
		_readout = _partner.get_node("SparringReadout") as Label3D
	_check(_partner_health != null, "The courtyard has a sparring partner with its own health component.")
	if _partner_health != null:
		_check(_partner.get_node_or_null("BodyHurtbox") is Hurtbox and _partner_health.max_health == 60.0,
			"The partner has a direct body hurtbox and starts with a 60 HP training pool.")
		_player.camera_rig.capture_mouse()
		await _approach()
		await _swing()
		_check(not _partner.is_bout_active() and _partner_health.current_health == 60.0,
			"A real sword swing cannot damage the partner before the bout starts.")
		_player.stats.stamina = _player.stats.max_stamina()
		if await _begin_bout():
			await _test_defense()
			await _test_victory()
			await _test_heavy_guard()
			await _test_retry_and_cancel()
			await _test_loss()
	_check(progress.get_discoveries().is_empty() and not FileAccess.file_exists(progress.save_path),
		"Sparring leaves the journal and its save untouched.")
	current_scene = null
	_scene.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(filename))
	DirAccess.remove_absolute(directory)
	for failure in _failures:
		push_error("FAIL: " + failure)
	if _failures.is_empty():
		print("PASS: courtyard sparring (quick interrupts, heavy block/guard break/evade, bilingual rebound hints, victory, cancellation, and nonlethal loss).")
	quit(0 if _failures.is_empty() else 1)


func _test_defense() -> void:
	var starting_health := _player.stats.health
	var stamina := _player.stats.stamina
	_key(KEY_Q, true)
	_check(await _wait_for_cue(&"blocked"), "Holding physical Q blocks one authored return strike.")
	_check(_player.stats.health == starting_health and is_equal_approx(_player.stats.stamina, stamina - SHIELD.guard_stamina_cost),
		"The block preserves HP and charges the equipped shield's stamina cost once.")
	_key(KEY_Q, false)
	_check(await _wait_for_cue(&"heavy_windup"), "The quick strike is followed by a heavy wind-up.")
	_check(_readout.text.begins_with("Heavy strike\n") and _readout.text.contains("34 stamina"),
		"The warning distinguishes the strike and tells the player the block cost.")
	await _tap(KEY_V)
	_check(await _wait_for_cue(&"missed"), "A physical V retreat makes the committed heavy strike miss.")
	_check(_partner.is_bout_active() and _player.stats.health == starting_health,
		"The retreat preserves HP and stays within the live sparring bout.")
	await _approach()


func _test_victory() -> void:
	var damage: float = SWORD.damage * _player.stats.strength_multiplier()
	var starting_health := _player.stats.health
	_check(await _wait_for_cue(&"windup"), "The next wind-up gives Xizane a timing window.")
	await _swing()
	_check(_partner.is_bout_active() and _partner.get("cue") == &"interrupted"
		and is_equal_approx(_partner_health.current_health, 60.0 - damage),
		"A real sword hit during wind-up interrupts the swing and applies normal damage.")
	_check(_readout.text.begins_with(tr("Interrupted")), "The overhead cue confirms the interruption.")
	_check(await _wait_for_cue(&"heavy_windup"), "Interrupting a quick strike leads to a heavy after recovery.")
	await _ticks(20)
	_check(_player.stats.health == starting_health, "The interrupted strike does not land during the new wind-up.")
	await _swing()
	_check(_partner.is_bout_active() and _partner.cue == &"heavy_windup"
		and is_equal_approx(_partner_health.current_health, 60.0 - damage * 2.0),
		"A sword hit still deals damage while the heavy wind-up continues.")
	await _swing()
	_check(await _wait_for_cue(&"won"), "The third real sword hit wins the 60 HP bout.")
	_check(not _partner.is_bout_active(), "Winning closes the live bout.")
	_check(await _wait_for_prompt(), "The interaction prompt returns after victory.")


func _test_heavy_guard() -> void:
	if not (await _begin_bout()):
		return
	_player.stats.rest()
	var starting_health := _player.stats.health
	_key(KEY_Q, true)
	_check(await _wait_for_cue(&"blocked"), "Retry starts with the normal guardable strike.")
	_check(await _wait_for_cue(&"heavy_windup"), "The partner telegraphs the next heavy strike.")
	_player.stats.rest()
	_check(await _wait_for_cue(&"blocked"), "A raised shield can stop a heavy strike with enough stamina.")
	_check(_player.stats.health == starting_health
		and is_equal_approx(_player.stats.stamina, _player.stats.max_stamina() - Partner.HEAVY_GUARD_COST),
		"The heavy hit spends its advertised stamina exactly once and preserves HP.")
	await _ticks(45)
	_check(_partner.cue == &"blocked", "A heavy strike leaves a longer recovery opening than a quick strike.")
	_check(await _wait_for_cue(&"windup"), "A heavy strike is followed by a quick strike.")
	_check(await _wait_for_cue(&"blocked"), "The next quick strike remains guardable.")
	_check(await _wait_for_cue(&"heavy_windup"), "Another heavy wind-up follows the quick strike.")
	await _ticks(50)
	var remaining_stamina := 25.0
	_check(_player.stats.spend_stamina(_player.stats.stamina - remaining_stamina),
		"The fixture leaves stamina for a quick guard but too little for a heavy guard.")
	_check(await _wait_for_cue(&"hit"), "The second heavy strike breaks the low-stamina guard.")
	_check(_player.stats.health == starting_health - Partner.HEAVY_DAMAGE and _player.stats.stamina == 0.0,
		"Breaking guard spends the remaining stamina and applies heavy damage once.")
	_key(KEY_Q, false)
	await _tap(KEY_R)
	_check(not _partner.is_bout_active() and _partner.cue == &"ended",
		"Physical R ends the bout and clears the pending recovery.")
	await _approach()


func _test_retry_and_cancel() -> void:
	_player.stats.rest()
	if not (await _begin_bout()):
		return
	_check(_partner_health.current_health == 60.0, "Retry starts a fresh partner health pool.")
	_key(KEY_Q, true)
	_check(await _wait_for_cue(&"blocked"), "The remap fixture blocks the quick strike.")
	_key(KEY_Q, false)
	_check(await _wait_for_cue(&"heavy_windup"), "The remap fixture is in a heavy wind-up.")
	await _test_heavy_hint()
	var health := _player.stats.health
	await _tap(KEY_J)
	var story := _scene.get_node("StorySession")
	_check(story.get_mode() == &"journal" and _player.camera_rig.is_modal_blocked(), "Physical J opens the real journal during a wind-up.")
	await _tap(KEY_F)
	await _ticks(72)
	_check(not _partner.is_bout_active() and _partner.get("cue") == &"ended" and _player.stats.health == health
		and _partner_health.current_health == 60.0, "The journal cancels the pending swing and prevents both sides from taking damage.")
	await _tap(KEY_ESCAPE)
	_check(story.get_mode().is_empty() and _player.camera_rig.is_control_active(), "The journal closes and restores exploration input.")
	_check(await _wait_for_prompt(), "The interaction prompt returns after cancellation.")


func _test_heavy_hint() -> void:
	var settings := root.get_node("GameSettings")
	var localization := root.get_node("Localization")
	settings.settings_path = _scene.get_node("StoryProgress").save_path.get_base_dir().path_join("game_settings.cfg")
	var defaults: Dictionary = settings.get_preferences()
	var remapped := defaults.duplicate(true)
	remapped["bindings"]["evade"] = KEY_G
	_check(settings.apply_and_save(remapped) == OK, "The evade remap succeeds in an isolated settings file.")
	_check(localization.set_language("ka", false), "Georgian loads during the bout.")
	await _ticks(2)
	_check(_readout.text.begins_with("ძლიერი დარტყმა\n")
		and _readout.text.contains("G თავის არიდება") and _readout.text.contains("34 გამძლეობა"),
		"The visible heavy warning updates to Georgian and the new evade binding during the wind-up.")
	localization.set_language("en", false)
	_check(settings.apply_and_save(defaults) == OK, "Original bindings are restored for the remaining tests.")


func _test_loss() -> void:
	_player.stats.health = 2.0
	if not (await _begin_bout()):
		return
	_check(await _wait_for_cue(&"lost"), "Taking a return strike with 2 HP loses the bout.")
	_check(not _partner.is_bout_active() and _player.stats.health == 1.0,
		"Practice damage ends a lost bout at the one-HP floor.")
	await _ticks(15)
	_check(_player.stats.health == 1.0, "No pending practice impact can damage the player after the bout has ended.")


func _begin_bout() -> bool:
	var prompt := await _wait_for_prompt()
	_check(prompt, "The courtyard sparring prompt is available from the authored approach.")
	if not prompt:
		return false
	await _tap(KEY_E)
	var started: bool = _partner.is_bout_active() and _partner.get("cue") == &"windup"
	_check(started, "Physical E starts a voluntary bout and its opening wind-up.")
	return started


func _wait_for_prompt() -> bool:
	for _tick in range(65):
		_player.interaction.refresh_target()
		var target := _player.interaction.get_current_target()
		if target != null and target.interaction_id == &"courtyard_sparring":
			return true
		await _ticks(1)
	return false


func _approach() -> void:
	_player.place_at(APPROACH, 0.0)
	await _ticks(15)


func _swing() -> void:
	await _tap(KEY_F)
	_check(_player.sword_attack.is_attacking(), "Physical F starts the real sword attack.")
	for _tick in range(45):
		if not _player.sword_attack.is_attacking():
			return
		await _ticks(1)
	_check(false, "The sword recovers before the next attempted strike.")


func _wait_for_cue(expected: StringName) -> bool:
	for _tick in range(120):
		if _partner.get("cue") == expected:
			return true
		await _ticks(1)
	return false


func _tap(code: Key) -> void:
	_key(code, true)
	await _ticks(2)
	_key(code, false)
	await _ticks(2)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for _tick in count:
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
