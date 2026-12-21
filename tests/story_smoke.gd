extends SceneTree
## Exercises the actual scene, input routing, dialogue graph, and journal UI.
## The save path is replaced before _ready; the player's journal is never used.

const MAIN = preload("res://scenes/main/main.tscn")
const ItemDefinition = preload("res://data/item_definition.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const STATIONARY_HUMANOID = preload("res://actors/npc/stationary_humanoid.tscn")
const CURVED_SWORD = preload("res://items/definitions/georgian_curved_sword.tres")
const STRAIGHT_SWORD = preload("res://items/definitions/georgian_straight_sword.tres")
const DialogueData = preload("res://story/dialogue_data.gd")
const DialogueDefinition = preload("res://data/dialogue_definition.gd")
const DialogueNode = preload("res://data/dialogue_node.gd")
const ShieldDefinition = preload("res://data/shield_definition.gd")
const QuestDefinition = preload("res://data/quest_definition.gd")
const QuestObjective = preload("res://data/quest_objective.gd")
const JournalCatalog = preload("res://story/journal_catalog.gd")
const WAYFARER = preload("res://data/dialogues/wayfarer.tres")
const FOLDED_NOTE = preload("res://data/dialogues/folded_note.tres")
const CATALOG = preload("res://story/journal_catalog.tres")
const OBJECTIVE_START := "Ask the wayfarer about Samdzivari."
const OBJECTIVE_AFTER_WITNESS := "Inspect the folded scrap on the nearby bench."
const OBJECTIVE_AFTER_NOTE := "Ask the wayfarer about the unsigned sketch."
const OBJECTIVE_COMPLETE := "The Mtskheta sighting and route sketch are recorded in your journal."
const NPC_APPROACH := Vector3(-4.8, 0.03, 5.1)
const NOTE_APPROACH := Vector3(-6.65, 0.03, 5.65)

var _failures: Array[String] = []
var _test_root: String
var _scene: Node3D
var _player: CharacterBody3D
var _camera: Node3D
var _interaction: Node3D
var _session: Node
var _progress: Node
var _ui: CanvasLayer


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# English wording checks must not depend on a user's saved UI language.
	var localization := root.get_node_or_null("Localization")
	if localization != null:
		localization.call("set_language", "en", false)
	root.size = Vector2i(1280, 720)
	_test_root = "user://story_smoke_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var created := DirAccess.make_dir_recursive_absolute(_test_root)
	_check(created == OK, "The isolated test directory must be writable.")
	_test_dialogue_validation()
	_test_resource_round_trip()
	_test_objective_rules()
	await _create_scene()
	_check(_ui.objective_label.text == OBJECTIVE_START, "A fresh game must show the authored starting objective.")
	_test_stationary_entity()
	_test_legacy_dialogue()
	await _test_target_revalidation()
	await _test_witness_then_note()
	await _test_journal_and_modal_input()
	await _tap_key(KEY_LEFT)
	await _tap_key(KEY_RIGHT)
	await _tap_key(KEY_2)
	await _destroy_scene()
	await _create_scene()
	_check(_progress.has_discovery(&"witness_lead") and _progress.has_discovery(&"folded_note"), "Restart must reload both journal discoveries.")
	_check(_ui.objective_label.text == OBJECTIVE_COMPLETE, "Loaded discovery IDs must restore the completed objective.")
	var equipment := _player.get_node("EquipmentComponent")
	var restored_shield := equipment.get_equipped_item(&"left_hand") as ShieldDefinition
	_check(restored_shield != null and restored_shield.item_id == &"khevsur_shield_dark",
		"The saved shield ID must restore the matching typed Resource.")
	_check(equipment.get_equipped_item(&"right_hand") == null, "Restart must restore an unequipped sword slot.")
	await _tap_key(KEY_2)
	var restored_sword: Resource = equipment.get_equipped_item(&"right_hand")
	_check(restored_sword != null and restored_sword.item_id == &"georgian_straight_sword",
		"Equipping the saved slot must restore the previously selected design.")
	await _test_reset_confirmation()
	await _test_note_then_witness()
	await _test_pickup_interaction()
	await _destroy_scene()
	_check(not root.disable_3d, "Removing the scene with inventory open restores viewport rendering.")
	await _create_scene()
	_check(_scene.get_node_or_null("EquipmentStand/StraightSwordPickup") == null,
		"The collected courtyard pickup stays gone after a restart.")
	var inventory := _player.get_node("EquipmentInventory")
	_check(inventory.get_items().has(STRAIGHT_SWORD), "The inventory restores collected gear after a restart.")
	_check(inventory.get_item_ids().has("test_carried_object"),
		"The save preserves an ordinary item ID even when that definition is unavailable on reload.")
	_check(_player.get_node("EquipmentComponent").get_equipped_item(&"right_hand") == CURVED_SWORD,
		"The saved equipped choice is restored independently of ownership.")
	await _destroy_scene()
	_remove_test_tree(_test_root)
	_check(not DirAccess.dir_exists_absolute(_test_root), "The integration test must remove only its own save directory.")
	if _failures.is_empty():
		print("PASS: story integration smoke (dialogue, interaction revalidation, journal and equipment inventory controls, pickup and loadout restore, confirmed reset).")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
		quit(1)


func _test_dialogue_validation() -> void:
	_check(WAYFARER.validate().is_empty() and FOLDED_NOTE.validate().is_empty(), "Both authored dialogue graphs must remain valid.")
	_check(not WAYFARER.dialogue_nodes.is_empty() and not FOLDED_NOTE.dialogue_nodes.is_empty(), "Both playable conversations author typed nodes.")
	var typed_node := DialogueNode.new()
	typed_node.text = "Fixture"
	typed_node.next = "missing"
	var typed := DialogueDefinition.new()
	typed.dialogue_id = &"typed_validation_fixture"
	typed.dialogue_nodes = {"start": typed_node}
	_check(typed.validate().has("Dialogue next link is invalid: start"), "Typed nodes must reject a missing link target.")
	var malformed := DialogueData.new()
	malformed.dialogue_id = &"validation_fixture"
	malformed.nodes = {"start": {"text": "Fixture", "next": 123, "choices": [{"text": "Exit", "next": ""}]}}
	# Previously the int/String conflict check threw and validate() returned an
	# empty array, letting malformed data through the session's validation gate.
	_check(malformed.validate().has("Dialogue next link is invalid: start"), "A non-string next link with choices must return validation errors without throwing.")
	for invalid_id: String in [" invalid ", "clue\nhidden", "x".repeat(129)]:
		malformed.nodes = {"start": {"text": "Fixture", "discoveries": [invalid_id]}}
		_check(not malformed.validate().is_empty(), "A discovery must obey the persisted ID format.")
		malformed.nodes = {"start": {"text": "Fixture", "choices": [{"text": "Exit", "requires": invalid_id}]}}
		_check(not malformed.validate().is_empty(), "A conditional choice must require a valid discovery ID.")
		malformed.nodes = {"start": {"text": "Fixture"}}
		malformed.repeat_entry = &"start"
		malformed.repeat_discovery = StringName(invalid_id)
		_check(not malformed.validate().is_empty(), "A repeat greeting must require a valid discovery ID.")
		malformed.repeat_entry = &""
		malformed.repeat_discovery = &""
	malformed.repeat_entry = &"start"
	_check(not malformed.validate().is_empty(), "A configured repeat entry must name the discovery that unlocks it.")


func _test_resource_round_trip() -> void:
	# Check the actual serialized subresources, independently of the loaded cache.
	for source in [WAYFARER, FOLDED_NOTE, CATALOG.quest]:
		var path := _test_root.path_join(source.resource_path.get_file())
		if ResourceSaver.save(source, path) != OK:
			_check(false, "Could not serialize " + path)
			continue
		var copy := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if copy is DialogueDefinition:
			_check(copy.get_nodes() == source.get_nodes(), "Resaving must retain dialogue awards and links.")
		elif copy is QuestDefinition:
			for ids in [[], ["witness_lead"], ["folded_note"], ["witness_lead", "folded_note"]]:
				var discoveries := PackedStringArray(ids)
				_check(copy.get_objective(discoveries) == source.get_objective(discoveries),
						"Resaving must preserve objective requirements for %s." % [ids])
		else:
			_check(false, "Could not reload " + path)


func _test_stationary_entity() -> void:
	var wayfarer := _scene.get_node("StoryCorner/Wayfarer") as StaticBody3D
	var target := wayfarer.get_node("InteractionTarget")
	var equipment := wayfarer.get_node("EquipmentComponent")
	var hat: Resource = equipment.get_equipped_item(&"head")
	var tunic: Resource = equipment.get_equipped_item(&"garment")
	_check(target.enabled and target.dialogue == WAYFARER and target.interaction_id == &"wayfarer",
		"The Wayfarer entity keeps its authored interaction.")
	_check(hat != null and hat.item_id == &"traveller_hat" and tunic != null and tunic.item_id == &"traveller_tunic",
		"The Wayfarer entity keeps its authored outfit.")
	var generic := STATIONARY_HUMANOID.instantiate() as StaticBody3D
	generic.position = Vector3(200.0, 0.0, 200.0)
	_scene.add_child(generic)
	var generic_target := generic.get_node("InteractionTarget")
	var generic_equipment := generic.get_node("EquipmentComponent")
	_check(not generic_target.is_available() and generic_target.dialogue == null and generic_equipment.get_starting_items().is_empty(),
		"A standalone stationary NPC starts without story content or a configured outfit.")
	_check(not generic.is_physics_processing(), "An NPC without an observer runs no idle tick.")
	_check(generic.get_node("VisualRoot/Skeleton3D") != wayfarer.get_node("VisualRoot/Skeleton3D"),
		"Stationary NPC instances own separate rigs.")
	generic.queue_free()


func _test_legacy_dialogue() -> void:
	var legacy := DialogueData.new()
	legacy.dialogue_id = &"legacy_fixture"
	legacy.nodes = {
		"start": {"text": "Legacy greeting.", "choices": [{"text": "Continue", "next": "end"}]},
		"end": {"text": "Legacy ending."},
	}
	var opened: bool = _session.start_dialogue(legacy)
	_check(opened and _session.get_current_node_id() == &"start", "A legacy dialogue still opens through StorySession.")
	if not opened:
		return
	var expected_choices: Array[Dictionary] = [{"text": "Continue", "next": "end"}]
	_check(_session.get_available_choices() == expected_choices, "Legacy choices retain their public dictionary shape.")
	legacy.nodes["end"]["text"] = "Edited after opening."
	_check(_session.choose_dialogue(0) and _session.get_current_node_id() == &"end" and _ui.dialogue_text.text == "Legacy ending.",
		"The running dialogue follows the graph it opened with.")
	_check(_session.advance_dialogue() and _session.get_mode() == &"", "A legacy dialogue can close normally.")


func _test_objective_rules() -> void:
	_check(CATALOG.get_objective(PackedStringArray()) == OBJECTIVE_START, "No discoveries use the starting objective.")
	_check(CATALOG.get_objective(PackedStringArray(["witness_lead"])) == OBJECTIVE_AFTER_WITNESS, "Witness only points to the note.")
	_check(CATALOG.get_objective(PackedStringArray(["folded_note"])) == OBJECTIVE_AFTER_NOTE, "Note only points to the witness.")
	_check(CATALOG.get_objective(PackedStringArray(["witness_lead", "folded_note"])) == OBJECTIVE_COMPLETE, "Both discoveries use the completed objective.")
	_check(CATALOG.get_objective(PackedStringArray(["folded_note", "future_discovery", "witness_lead"])) == OBJECTIVE_COMPLETE,
		"Discoveries can arrive in either order alongside unrelated IDs.")
	_check(CATALOG.get_objective(PackedStringArray(["future_discovery"])) == OBJECTIVE_START,
		"An unrelated saved discovery leaves the current starting objective in place.")
	var alternate := JournalCatalog.new()
	var alternate_discoveries := PackedStringArray(["fixture_marker", "fixture_confirmation"])
	_check(alternate.get_objective(alternate_discoveries).is_empty(), "A catalog without a quest has a blank objective.")
	var broad := QuestObjective.new()
	broad.objective_text = "Inspect the fixture marker."
	broad.required_discoveries = PackedStringArray(["fixture_marker"])
	var narrow := QuestObjective.new()
	narrow.objective_text = "Record the confirmed fixture."
	narrow.required_discoveries = alternate_discoveries.duplicate()
	var quest := QuestDefinition.new()
	quest.fallback_objective = "Find the fixture marker."
	quest.objective_rules = [narrow, broad]
	alternate.quest = quest
	_check(alternate.get_objective(PackedStringArray()) == quest.fallback_objective, "Another quest supplies its own fallback.")
	_check(alternate.get_objective(alternate_discoveries) == narrow.objective_text, "An authored rule can use new discovery IDs.")
	quest.objective_rules = [broad, narrow]
	_check(alternate.get_objective(alternate_discoveries) == broad.objective_text, "Reordering the data selects the first matching rule.")


func _create_scene() -> void:
	_scene = MAIN.instantiate()
	_progress = _scene.get_node("StoryProgress")
	_progress.save_path = _test_root.path_join("journal.json")
	root.add_child(_scene)
	current_scene = _scene
	_player = _scene.get_node("Xizane")
	_camera = _player.get_node("CameraRig")
	_interaction = _player.get_node("InteractionComponent")
	_session = _scene.get_node("StorySession")
	_ui = _scene.get_node("StoryUI")
	_camera.capture_mouse()
	await _ticks(12)


func _destroy_scene() -> void:
	if _session.get_mode() != &"":
		_session.close_modal()
	_scene.queue_free()
	await process_frame
	await process_frame


func _approach(position: Vector3) -> void:
	_player.global_position = position
	_player.velocity = Vector3.ZERO
	_camera.reset_view()
	await _ticks(12)
	_interaction.refresh_target()


func _test_target_revalidation() -> void:
	await _approach(NPC_APPROACH)
	_check(_is_target(&"wayfarer"), "The actual courtyard wayfarer must have an approach prompt.")
	_player.global_position = Vector3(2, 0.03, 5.1)
	var distant_request: bool = _interaction.request_interaction()
	_check(not distant_request and _session.get_mode() == &"", "An old prompt must not permit interaction after leaving reach.")
	await _approach(NPC_APPROACH)
	# Hold the cached prompt while physics registers a new obstruction. The input
	# request itself must recheck line of sight, independent of the 10 Hz scan.
	_interaction.set_physics_process(false)
	var wall := StaticBody3D.new()
	wall.position = Vector3(-4.8, 1.0, 4.1)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 2.0, 0.2)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	wall.add_child(collision)
	_scene.add_child(wall)
	await _ticks(3)
	var occluded_request: bool = _interaction.request_interaction()
	_check(not occluded_request and _session.get_mode() == &"", "An obstructed cached target must be rejected at interaction time.")
	wall.queue_free()
	_interaction.set_physics_process(true)
	await _ticks(3)


func _test_witness_then_note() -> void:
	await _approach(NPC_APPROACH)
	await _tap_key(KEY_E)
	_check(_session.get_mode() == &"dialogue" and _session.get_current_node_id() == &"start", "E must open the wayfarer greeting.")
	_check(not _camera.is_control_active(), "Dialogue must block player control.")
	var choices: Array[Dictionary] = _session.get_available_choices()
	_check(choices.size() == 2 and choices[0] == {"text": "My sister. Her name is Samdzivari.", "next": "account"},
		"The sketch choice stays hidden and an unconditional choice keeps its dictionary shape.")
	_check(not _progress.has_discovery(&"witness_lead"), "The greeting must not award an unheard account.")
	await _tap_key(KEY_ESCAPE)
	_check(_session.get_mode() == &"" and not _progress.has_discovery(&"witness_lead"), "Escape at the greeting must close without earning a discovery.")
	_check(_camera.is_control_active(), "Closing dialogue must restore prior control capture.")
	_interaction.refresh_target()
	await _tap_key(KEY_E)
	var sword_before: Resource = _player.get_node("EquipmentComponent").get_equipped_item(&"right_hand")
	await _tap_key(KEY_2)
	_check(_session.get_mode() == &"" and not _progress.has_discovery(&"witness_lead"), "The numbered Leave choice must close without awarding an account.")
	_check(_player.get_node("EquipmentComponent").get_equipped_item(&"right_hand") == sword_before, "A numbered closing choice must not leak into a same-frame equipment toggle.")
	_interaction.refresh_target()
	await _tap_key(KEY_E)
	var invalid_choice: bool = _session.choose_dialogue(-1)
	_check(not invalid_choice, "An invalid choice index must not advance dialogue.")
	await _tap_key(KEY_1)
	_check(_session.get_current_node_id() == &"account" and _progress.has_discovery(&"witness_lead"), "Numeric choice 1 must display and record the witness account.")
	_check(_ui.objective_label.text == OBJECTIVE_AFTER_WITNESS, "The witness account must update the objective to the note.")
	_check(_ui.dialogue_text.text.contains("Samdzivari") and _ui.dialogue_text.text.contains("Mtskheta"), "The presented account must name Samdzivari and the confirmed Mtskheta sighting.")
	var ignored_advance: bool = _session.advance_dialogue()
	_check(not ignored_advance, "Continue must not skip a required choice.")
	var chose_bench: bool = _session.choose_dialogue(0)
	_check(chose_bench and _session.get_current_node_id() == &"bench", "The graph API must follow the selected branch.")
	await _tap_key(KEY_E)
	_check(_session.get_current_node_id() == &"resolve", "E must advance a node without choices.")
	await _tap_key(KEY_E)
	_check(_session.get_mode() == &"" and _camera.is_control_active(), "The final E must close dialogue and resume exploration.")
	_interaction.refresh_target()
	await _tap_key(KEY_E)
	_check(_session.get_current_node_id() == &"return", "The wayfarer must use the repeat greeting after his account.")
	_check(_ui.dialogue_text.text.contains("Samdzivari") and _ui.dialogue_text.text.contains("Mtskheta"), "The repeat greeting must retain the confirmed sighting.")
	await _tap_key(KEY_ESCAPE)
	_check(_progress.get_discoveries().size() == 1, "Repeating a conversation must not duplicate journal entries.")
	await _approach(NOTE_APPROACH)
	_check(_is_target(&"folded_note"), "The bench's own collision must not hide its note prompt.")
	await _tap_key(KEY_E)
	_check(_session.get_current_node_id() == &"inspect" and _progress.has_discovery(&"folded_note"), "Inspecting the actual note must record its visible clue.")
	await _tap_key(KEY_E)
	await _tap_key(KEY_E)
	_check(_progress.get_discoveries().size() == 2, "Witness-first exploration must retain both clues.")
	_check(_ui.objective_label.text == OBJECTIVE_COMPLETE, "The objective must reflect both discoveries.")


func _test_journal_and_modal_input() -> void:
	await _tap_key(KEY_J)
	_check(_session.get_mode() == &"journal" and _ui.current_mode == &"journal", "J must open the journal through real input.")
	var journal_text := ""
	for child in _ui.journal_entries.get_children():
		if child is Label:
			journal_text += child.text + "\n"
	_check(journal_text.contains("The wayfarer's account") and journal_text.contains("An unsigned route sketch"), "The journal must show both authored entries.")
	_check(_ui.save_status_label.text == _progress.get_status_text(), "Journal save status must reflect actual persistence state.")
	var position_before := _player.global_position
	var yaw_before := _camera.rotation.y
	var pitch_before: float = _camera.pitch_pivot.rotation.x
	var zoom_before: float = _camera.spring_arm.spring_length
	var equipment := _player.get_node("EquipmentComponent")
	var loadout: Array[Resource] = []
	var slots: Array[StringName] = [&"head", &"right_hand", &"left_hand", &"garment"]
	for slot in slots:
		loadout.append(equipment.get_equipped_item(slot))
	_send_key(KEY_W, true)
	_send_key(KEY_SHIFT, true)
	# Space is also Godot's ui_accept and intentionally activates a focused UI
	# button. Poll the jump action directly to test the gameplay gate itself.
	Input.action_press("jump")
	await _ticks(3)
	Input.action_release("jump")
	for key in [KEY_R, KEY_1, KEY_2, KEY_3, KEY_4, KEY_LEFT, KEY_6, KEY_RIGHT, KEY_8, KEY_F7]:
		await _tap_key(key)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(120, 80)
	motion.screen_relative = motion.relative
	Input.parse_input_event(motion)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	Input.parse_input_event(wheel)
	Input.flush_buffered_events()
	await _ticks(3)
	_send_key(KEY_W, false)
	_send_key(KEY_SHIFT, false)
	_check(_player.global_position.distance_to(position_before) < 0.03, "Journal input must not walk, jump, or reset the player.")
	_check(is_equal_approx(_camera.rotation.y, yaw_before) and is_equal_approx(_camera.pitch_pivot.rotation.x, pitch_before), "Journal input must not orbit the camera.")
	_check(is_equal_approx(_camera.spring_arm.spring_length, zoom_before), "Journal input must not zoom the camera.")
	for index in slots.size():
		_check(equipment.get_equipped_item(slots[index]) == loadout[index], "Journal choice keys must not toggle equipment: %s" % slots[index])
	# Modal input stops intentional movement, not world physics.
	_player.position.y += 0.8
	await _ticks(45)
	_check(_player.is_on_floor(), "Gravity must continue while the journal is open.")
	await _tap_key(KEY_SPACE)
	_check(_session.get_mode() == &"" and _player.is_on_floor(), "Space activating the focused Close button must not leak into a gameplay jump.")
	await _tap_key(KEY_J)
	await _tap_key(KEY_J)
	_check(_session.get_mode() == &"" and _camera.is_control_active(), "J must close the journal and restore prior capture.")
	_camera.release_mouse()
	await _tap_key(KEY_J)
	await _tap_key(KEY_ESCAPE)
	_check(_session.get_mode() == &"" and not _camera.is_control_active(), "A journal opened with released controls must close with controls still released.")
	_camera.capture_mouse()
	var opened: bool = _session.open_journal()
	_check(opened, "The public journal API must open from exploration.")
	root.focus_exited.emit()
	root.focus_entered.emit()
	_session.close_modal()
	_check(not _camera.is_control_active(), "Losing and regaining focus during a modal must not recapture control.")
	_camera.capture_mouse()


func _test_reset_confirmation() -> void:
	var saved_loadout: Dictionary = _progress.get_saved_loadout()
	await _tap_key(KEY_J)
	var reset_button := _ui.get_node("%ResetJournalButton") as Button
	reset_button.pressed.emit()
	await _ticks(2)
	_check(_ui.is_confirmation_open() and _progress.get_discoveries().size() == 2, "New Journal must ask for confirmation without clearing progress.")
	_ui.reset_confirmation.get_cancel_button().pressed.emit()
	await _ticks(2)
	_check(not _ui.is_confirmation_open() and _progress.get_discoveries().size() == 2, "Cancel must retain all discoveries.")
	reset_button.pressed.emit()
	await _ticks(2)
	_ui.reset_confirmation.get_ok_button().pressed.emit()
	await _ticks(2)
	_check(_progress.get_discoveries().is_empty(), "Confirming New Journal must clear the current journal.")
	var reset_snapshot: Variant = JSON.parse_string(FileAccess.get_file_as_string(_progress.save_path))
	_check(not saved_loadout.is_empty() and reset_snapshot is Dictionary and reset_snapshot.get("loadout") == saved_loadout,
		"Reset Journal must preserve the saved equipment loadout.")
	_check(_ui.objective_label.text == OBJECTIVE_START, "New Journal must restore the starting objective.")
	var archived := false
	for filename in DirAccess.get_files_at(_test_root):
		if filename.begins_with("journal.json.before-reset-"):
			archived = true
	_check(archived, "New Journal must retain a copy of the prior save.")
	await _tap_key(KEY_ESCAPE)
	_check(_session.get_mode() == &"", "Escape after reset must return to exploration.")
	# A native confirmation window can generate focus exit/entry. Resume with an
	# explicit capture as a player click would; focus changes never recapture.
	_camera.capture_mouse()


func _test_note_then_witness() -> void:
	await _approach(NOTE_APPROACH)
	await _tap_key(KEY_E)
	_check(_progress.has_discovery(&"folded_note") and not _progress.has_discovery(&"witness_lead"), "The note must work before talking to the wayfarer.")
	_check(_ui.objective_label.text == OBJECTIVE_AFTER_NOTE, "Note-first exploration must point back to the wayfarer.")
	_session.close_modal()
	await _approach(NPC_APPROACH)
	await _tap_key(KEY_E)
	var choices: Array[Dictionary] = _session.get_available_choices()
	_check(_session.get_current_node_id() == &"start" and choices.size() == 3, "Reading the note must unlock its conversation choice.")
	_check(choices.size() == 3 and choices[1] == {"text": "I found this sketch on the bench.", "next": "sketch", "requires": "folded_note"},
		"The available sketch choice retains its discovery requirement in the public API.")
	await _tap_key(KEY_2)
	_check(_session.get_current_node_id() == &"sketch" and _progress.has_discovery(&"witness_lead"), "Numeric choice 2 must follow the unlocked sketch branch and record the account.")
	_check(_ui.dialogue_text.text.contains("Samdzivari") and _ui.dialogue_text.text.contains("Mtskheta"), "The note-first branch must retain the confirmed sighting.")
	await _tap_key(KEY_E)
	await _tap_key(KEY_E)
	_check(_progress.get_discoveries().size() == 2 and _ui.objective_label.text == OBJECTIVE_COMPLETE, "Note-first exploration must reach the same completed journal.")
	var opened: bool = _session.start_dialogue(WAYFARER)
	_check(opened and _session.get_current_node_id() == &"return", "The dialogue API must also select the repeat entry.")
	var nested: bool = _session.open_journal()
	_check(not nested and _session.get_mode() == &"dialogue", "Opening a second modal must not replace an active conversation.")
	_session.close_modal()


func _test_pickup_interaction() -> void:
	var equipment := _player.get_node("EquipmentComponent")
	_check(equipment.equip(CURVED_SWORD), "The pickup fixture starts with a different sword.")
	var pickup := _scene.get_node_or_null("EquipmentStand/StraightSwordPickup")
	_check(pickup != null, "The main scene contains the straight sword pickup.")
	if pickup == null:
		return
	var anchor := pickup.get_node("VisualAnchor")
	_check(pickup.can_collect() and anchor.get_child_count() == 1
		and anchor.get_child(0).scene_file_path == STRAIGHT_SWORD.visual_scene.resource_path,
		"The placed pickup displays the straight sword model and is eligible for collection.")
	await _approach(Vector3(2.0, 0.03, 8.0))
	await _tap_key(KEY_E)
	_check(is_instance_valid(pickup) and equipment.get_equipped_item(&"right_hand") == CURVED_SWORD,
		"Interact cannot collect a pickup outside reach.")

	await _approach(Vector3(2.0, 0.03, 5.8))
	_check(_ui.prompt_label.text.contains("Pick up equipment"), "A nearby pickup uses the shared Interact prompt.")
	await _tap_key(KEY_J)
	await _tap_key(KEY_E)
	_check(_session.get_mode() == &"journal" and is_instance_valid(pickup),
		"An open journal blocks direct collection.")
	await _tap_key(KEY_J)
	await _ticks(8)
	var discoveries: PackedStringArray = _progress.get_discoveries()
	await _tap_key(KEY_E)
	_check(not is_instance_valid(pickup) and equipment.get_equipped_item(&"right_hand") == STRAIGHT_SWORD,
		"Interact equips the shared definition and consumes the pickup.")
	_check(_interaction.get_current_target() == null and _ui.prompt_label.text.is_empty(),
		"Collecting the pickup clears its prompt.")
	_check(_session.get_mode().is_empty() and _progress.get_discoveries() == discoveries,
		"Equipment collection leaves the story session and discoveries alone.")
	_check(_progress.get_saved_inventory_ids().has("georgian_straight_sword")
		and _progress.get_saved_pickup_ids().has("courtyard_straight_sword"),
		"The collection records the owned sword and the placed pickup ID together.")
	await _test_inventory_panel()
	if is_instance_valid(pickup):
		pickup.queue_free()


func _test_inventory_panel() -> void:
	var panel := _scene.get_node("InventoryPanel")
	var inventory := _player.get_node("EquipmentInventory")
	var equipment := _player.get_node("EquipmentComponent")
	await _tap_key(KEY_I)
	_check(panel.is_open() and _camera.is_modal_blocked(), "Physical I opens the inventory and locks gameplay.")
	_check(root.disable_3d, "An opaque inventory suspends 3D rendering behind the menu.")
	await _tap_key(KEY_J)
	_check(panel.is_open() and _session.get_mode().is_empty(), "Inventory and journal cannot overlap.")
	var items := panel.get_node("%Items") as ItemList
	panel.select_category(&"all")
	_check(items.item_count == inventory.get_carried_items().size(), "All lists the carried equipment and items.")
	var starters := {
		&"shields": &"khevsur_shield_riveted",
		&"garments": &"khevsur_warrior_mail",
		&"headgear": &"khevsur_mail_coif",
	}
	for category: StringName in starters:
		panel.select_category(category)
		_check(items.item_count == 1 and _inventory_row(items, starters[category]) == 0,
			"The %s filter separates its starting equipment." % category)
		if items.item_count == 1:
			_check(items.get_item_icon(0) != null and not items.get_item_tooltip(0).is_empty(),
				"The %s starter has a rendered portrait and a full-name tooltip." % category)
	panel.select_category(&"trousers")
	_check(items.item_count == 0 and panel.get_node("%EmptyLabel").is_visible_in_tree(),
		"Trousers has an empty state when no trousers are carried.")
	panel.select_category(&"items")
	_check(items.item_count == 0 and panel.get_node("%EmptyLabel").is_visible_in_tree(),
		"Items excludes equipment.")
	var carried_object := ItemDefinition.new()
	carried_object.item_id = &"test_carried_object"
	carried_object.display_name = "Test carried object"
	_check(inventory.collect(carried_object, &""), "The inventory accepts ordinary items.")
	_check(_inventory_row(items, carried_object.item_id) == 0 and not panel.get_node("%EquipButton").is_visible_in_tree(),
		"An ordinary carried item appears under Items without an equip action.")
	var trousers := EquipmentItem.new()
	trousers.item_id = &"test_trousers"
	trousers.display_name = "Test trousers"
	trousers.slot = &"legs"
	_check(inventory.collect(trousers, &""), "The inventory accepts a trousers definition.")
	panel.select_category(&"trousers")
	_check(_inventory_row(items, trousers.item_id) == 0 and not panel.get_node("%EquipButton").is_visible_in_tree(),
		"Trousers are separate from garments and unequippable items present no equip action.")
	panel.select_category(&"weapons")
	var row := _inventory_row(items, CURVED_SWORD.item_id)
	_check(panel.get_category() == &"weapons" and row >= 0 and items.item_count == 2
		and _inventory_row(items, STRAIGHT_SWORD.item_id) >= 0, "Weapons lists the two owned swords.")
	if row >= 0 and row < items.item_count:
		items.select(row)
		items.item_selected.emit(row)
		var equip := panel.get_node("%EquipButton") as Button
		var localization := root.get_node("Localization")
		var previous_locale: String = localization.current_locale
		localization.set_language("ka", false)
		await _ticks(2)
		var title := panel.get_node("%Title") as Label
		_check(title.text == "ინვენტარი" and equip.text == "აღჭურვა" and items.is_selected(row),
			"An open inventory updates to Georgian without losing selection.")
		localization.set_language(previous_locale, false)
		await _ticks(2)
		equip.pressed.emit()
		_check(equipment.get_equipped_item(&"right_hand") == CURVED_SWORD,
			"The inventory equips the selected owned item.")
		_check(equip.disabled and equip.text == tr("Equipped"), "The action shows the selected item's equipped status.")
	await _tap_key(KEY_ESCAPE)
	await _ticks(6)
	_check(not panel.is_open() and _camera.is_control_active(), "Escape closes inventory and restores prior controls.")
	_check(not root.disable_3d, "Closing inventory restores world rendering.")
	root.disable_3d = true
	_check(panel.open_inventory(), "Inventory can open on a viewport with 3D rendering already disabled.")
	panel.close_inventory()
	_check(root.disable_3d, "Closing inventory preserves a viewport that was already 2D-only.")
	root.disable_3d = false
	_check(panel.open_inventory(), "Inventory can remain open during scene teardown.")


func _inventory_row(items: ItemList, item_id: StringName) -> int:
	for row in items.item_count:
		if items.get_item_metadata(row) == item_id:
			return row
	return -1


func _is_target(id: StringName) -> bool:
	var target: Node = _interaction.get_current_target()
	return target != null and target.interaction_id == id


func _send_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap_key(key: Key) -> void:
	_send_key(key, true)
	await _ticks(2)
	_send_key(key, false)
	await _ticks(2)


func _ticks(count: int) -> void:
	for _tick in count:
		await physics_frame
		await process_frame


func _remove_test_tree(path: String) -> void:
	if path != _test_root and not path.begins_with(_test_root + "/"):
		_failures.append("Cleanup refused a path outside this test directory.")
		return
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	for directory in DirAccess.get_directories_at(path):
		_remove_test_tree(path.path_join(directory))
	DirAccess.remove_absolute(path)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
