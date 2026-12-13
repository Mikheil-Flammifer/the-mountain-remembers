extends SceneTree
## Isolated save checks: never reads or writes the player's real journal.

const PROGRESS = preload("res://story/story_progress.gd")
const SaveService = preload("res://infrastructure/save_service.gd")

var _failures: Array[String] = []
var _instances: Array[Node] = []
var _test_root: String


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_root = "user://story_progress_smoke_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var mkdir_error := DirAccess.make_dir_recursive_absolute(_test_root)
	_check(mkdir_error == OK, "The isolated test directory must be writable.")
	_test_missing_and_roundtrip()
	_test_unknown_and_order()
	_test_checkpoint_migration()
	_test_inventory_migration()
	_test_training_migration()
	_test_training_reconciliation()
	_test_protected_files()
	_test_service_rejects_invalid_snapshot()
	_test_write_failure_and_retry()
	_test_backup_failure()
	for instance in _instances:
		instance.free()
	_remove_test_tree(_test_root)
	_check(not DirAccess.dir_exists_absolute(_test_root), "The test must clean up its own directory.")
	if _failures.is_empty():
		print("PASS: story persistence smoke (migration, training, inventory, pickup receipts, protected saves, backup safety, isolated cleanup).")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
		quit(1)


func _test_missing_and_roundtrip() -> void:
	var path := _test_root.path_join("roundtrip.json")
	var progress = _new_progress(path)
	var loaded: bool = progress.load_progress()
	_check(loaded and not progress.is_save_blocked(), "A missing journal must start clean and unblocked.")
	_check(progress.get_discoveries().is_empty(), "A missing journal must have no discoveries.")
	_check(progress.get_saved_inventory_ids().is_empty() and progress.get_saved_pickup_ids().is_empty(),
		"A missing journal must have no inventory or pickup receipts.")
	_check(progress.get_training_points() == 0 and progress.get_training_levels() == {"health": 1, "strength": 1, "endurance": 1},
		"A missing journal starts at level one with no training points.")
	_check(not FileAccess.file_exists(path), "Loading a missing journal must not create a file.")
	var signal_count := {"progress": 0}
	progress.progress_changed.connect(func(): signal_count.progress += 1)
	var recorded: bool = progress.record_discovery(&"witness_lead")
	_check(recorded and progress.has_discovery(&"witness_lead"), "A new discovery must be recorded.")
	_check(FileAccess.file_exists(path), "The first discovery must autosave.")
	var first_bytes := _read_text(path)
	var repeated: bool = progress.record_discovery(&"witness_lead")
	_check(not repeated and signal_count.progress == 1, "Duplicate discoveries must be idempotent and emit no change.")
	_check(_read_text(path) == first_bytes, "A repeated discovery must leave the saved journal unchanged.")
	var second_recorded: bool = progress.record_discovery(&"folded_note")
	_check(second_recorded, "The second discovery must be recorded.")
	_check(_read_text(path + ".bak") == first_bytes, "Autosave must retain the previous valid file as .bak.")
	var copy: PackedStringArray = progress.get_discoveries()
	copy.append("external_mutation")
	_check(not progress.has_discovery(&"external_mutation"), "A caller must not mutate the stored discovery list.")
	var reloaded = _new_progress(path)
	var reload_ok: bool = reloaded.load_progress()
	_check(reload_ok and reloaded.get_discoveries() == progress.get_discoveries(), "A second instance must reload all discoveries.")
	var invalid: bool = progress.record_discovery(&"")
	_check(not invalid, "Empty discovery IDs must be rejected.")


func _test_unknown_and_order() -> void:
	var path := _test_root.path_join("forward_content.json")
	var legacy_id := "ა".repeat(128)
	var legacy_bytes := JSON.stringify({"version": 1, "discoveries": ["future_chapter_clue", "folded_note", legacy_id]})
	_write_text(path, legacy_bytes)
	var progress = _new_progress(path)
	var loaded: bool = progress.load_progress()
	_check(loaded and progress.get_saved_loadout().is_empty() and _read_text(path) == legacy_bytes,
		"Loading a version 1 journal must preserve it on disk and use the default loadout.")
	var recorded: bool = progress.record_discovery(&"witness_lead")
	_check(loaded and recorded, "A valid file with an unknown content ID must load and accept discoveries.")
	var migrated: Variant = JSON.parse_string(_read_text(path))
	_check(migrated is Dictionary and migrated.get("version") == 5 and migrated.get("loadout") == {} and migrated.get("checkpoint_id") == "",
		"The next save should write version 5 with the default loadout and spawn for version 1 data.")
	_check(_read_text(path + ".before-v5.bak") == legacy_bytes, "Migration must back up the original version 1 journal.")
	var reloaded = _new_progress(path)
	var reload_ok: bool = reloaded.load_progress()
	_check(reload_ok and reloaded.has_discovery(&"future_chapter_clue"), "Saving must preserve unknown valid discovery IDs.")
	_check(reload_ok and reloaded.has_discovery(StringName(legacy_id)), "Saving must preserve a Unicode ID at the character limit.")
	_check(reloaded.save_progress() and _read_text(path + ".before-v5.bak") == legacy_bytes,
		"Later autosaves must preserve the migration backup.")
	var reverse = _new_progress(_test_root.path_join("reverse.json"))
	var reverse_note: bool = reverse.record_discovery(&"folded_note")
	var reverse_witness: bool = reverse.record_discovery(&"witness_lead")
	_check(reverse_note and reverse_witness, "Discoveries must work in either order.")
	_check(reverse.has_discovery(&"witness_lead") and reverse.has_discovery(&"folded_note"), "Reverse order must retain both discoveries.")
	# Protect a file changed by another build after this scene loaded it.
	var newer_text := JSON.stringify({"version": 6, "discoveries": ["future_chapter_clue"]})
	_write_text(path, newer_text)
	var saved: bool = progress.save_progress()
	_check(not saved and progress.is_save_blocked(), "Autosave must revalidate a file replaced by a newer version.")
	_check(_read_text(path) == newer_text, "Autosave must not overwrite externally changed future-version data.")


func _test_checkpoint_migration() -> void:
	var path := _test_root.path_join("equipment_to_checkpoint.json")
	var outfit := {"right_hand": {"item_id": "georgian_straight_sword", "equipped": false}}
	var legacy_bytes := JSON.stringify({"version": 2, "discoveries": ["folded_note"], "loadout": outfit})
	_write_text(path, legacy_bytes)
	var progress = _new_progress(path)
	var loaded: bool = progress.load_progress()
	_check(loaded and progress.get_saved_checkpoint() == &"" and progress.get_saved_loadout() == outfit,
		"Version 2 must load equipment and use the default spawn.")
	_check(_read_text(path) == legacy_bytes, "Loading version 2 must leave the file untouched.")
	var checkpoint := &"svetitskhoveli_west_porch"
	progress.record_checkpoint(checkpoint)
	var migrated: Variant = JSON.parse_string(_read_text(path))
	_check(migrated is Dictionary and migrated.get("version") == 5 and migrated.get("checkpoint_id") == String(checkpoint),
		"Recording a checkpoint should migrate the journal to version 5.")
	_check(_read_text(path + ".before-v5.bak") == legacy_bytes, "Migration must preserve the version 2 snapshot.")
	progress.record_checkpoint(checkpoint)
	_check(not FileAccess.file_exists(path + ".bak"), "Revisiting the same checkpoint must skip the write.")
	var reloaded = _new_progress(path)
	loaded = reloaded.load_progress()
	_check(loaded and reloaded.get_saved_checkpoint() == checkpoint and reloaded.has_discovery(&"folded_note"),
		"Reloading must preserve the checkpoint and discovery.")
	_check(reloaded.reset_progress() and reloaded.load_progress(), "Reset Journal should save a reloadable snapshot.")
	_check(reloaded.get_discoveries().is_empty() and reloaded.get_saved_checkpoint() == checkpoint and reloaded.get_saved_loadout() == outfit,
		"Reset Journal must keep the checkpoint and equipment.")


func _test_inventory_migration() -> void:
	var path := _test_root.path_join("inventory_migration.json")
	var checkpoint := "svetitskhoveli_west_porch"
	var outfit := {"right_hand": {"item_id": "georgian_straight_sword", "equipped": true}}
	var legacy_bytes := JSON.stringify({"version": 3, "discoveries": ["folded_note"], "loadout": {}, "checkpoint_id": checkpoint})
	_write_text(path, legacy_bytes)
	_write_text(path + ".before-v3.bak", "previous migration archive")
	var progress = _new_progress(path)
	_check(progress.load_progress() and progress.get_saved_inventory_ids().is_empty() and progress.get_saved_pickup_ids().is_empty(),
		"Version 3 must load with empty inventory and pickup receipts.")
	_check(_read_text(path) == legacy_bytes and progress.get_saved_checkpoint() == StringName(checkpoint),
		"Loading version 3 must leave the file and checkpoint intact.")
	var items := PackedStringArray(["georgian_straight_sword", "unknown_future_item"])
	var receipts := PackedStringArray(["courtyard_sword", "unknown_future_pickup"])
	var duplicate_items := items.duplicate()
	duplicate_items.append(items[0])
	var duplicate_receipts := receipts.duplicate()
	duplicate_receipts.append(receipts[0])
	var writes := {"count": 0}
	progress.persistence_changed.connect(func(): writes.count += 1)
	_check(progress.record_player_state(outfit, duplicate_items, duplicate_receipts), "A complete valid player state must be recorded.")
	_check(writes.count == 1 and not FileAccess.file_exists(path + ".bak"), "Recording a player state must autosave once.")
	var saved_bytes := _read_text(path)
	var migrated: Variant = JSON.parse_string(saved_bytes)
	_check(migrated is Dictionary and migrated.get("version") == 5 and migrated.get("loadout") == outfit
		and migrated.get("inventory_ids") == Array(items) and migrated.get("collected_pickups") == Array(receipts),
		"Version 5 must write the loadout and deduplicated inventory and pickup arrays together.")
	_check(_read_text(path + ".before-v5.bak") == legacy_bytes and _read_text(path + ".before-v3.bak") == "previous migration archive",
		"Migration must archive the version 3 snapshot and keep earlier migration archives.")
	_check(not progress.record_player_state(outfit, items, receipts) and writes.count == 1, "Equivalent player state must skip the write.")
	_check(not progress.record_player_state({}, items, PackedStringArray(["invalid\npickup"])) and progress.get_saved_loadout() == outfit,
		"An invalid receipt must leave every field of the live player state intact.")
	_check(_read_text(path) == saved_bytes, "An invalid player state must leave the journal untouched.")

	var reloaded = _new_progress(path)
	_check(reloaded.load_progress() and reloaded.get_saved_inventory_ids() == items and reloaded.get_saved_pickup_ids() == receipts,
		"Version 5 must round-trip both known and unknown valid IDs.")
	var copied_items: PackedStringArray = reloaded.get_saved_inventory_ids()
	var copied_receipts: PackedStringArray = reloaded.get_saved_pickup_ids()
	copied_items.clear()
	copied_receipts.clear()
	_check(reloaded.get_saved_inventory_ids() == items and reloaded.get_saved_pickup_ids() == receipts,
		"Callers must not mutate the saved inventory or pickup IDs through their getters.")
	var next_outfit := {"right_hand": {"item_id": "georgian_straight_sword", "equipped": false}}
	reloaded.record_loadout(next_outfit)
	_check(reloaded.load_progress() and reloaded.get_saved_loadout() == next_outfit
		and reloaded.get_saved_inventory_ids() == items and reloaded.get_saved_pickup_ids() == receipts,
		"An equipment-only update must preserve the inventory and pickup receipts.")
	_check(reloaded.reset_progress() and reloaded.load_progress() and reloaded.get_discoveries().is_empty(), "Reset clears journal discoveries.")
	_check(reloaded.get_saved_loadout() == next_outfit and reloaded.get_saved_checkpoint() == StringName(checkpoint)
		and reloaded.get_saved_inventory_ids() == items and reloaded.get_saved_pickup_ids() == receipts,
		"Reset preserves equipment, inventory, pickup receipts and checkpoint.")
	_check(SaveService.save_journal(path, PackedStringArray(["folded_note"]), next_outfit, checkpoint).ok
		and SaveService.reset_journal(path, next_outfit, checkpoint).ok and reloaded.load_progress(),
		"The older save and reset calls must remain usable on version 5.")
	_check(reloaded.get_saved_inventory_ids() == items and reloaded.get_saved_pickup_ids() == receipts,
		"Older save and reset calls must preserve stored inventory and pickup receipts.")


func _test_training_migration() -> void:
	var path := _test_root.path_join("training_migration.json")
	var checkpoint := "svetitskhoveli_west_porch"
	var outfit := {"right_hand": {"item_id": "georgian_straight_sword", "equipped": true}}
	var legacy_bytes := JSON.stringify({
		"version": 4, "discoveries": ["witness_lead", "future_clue"], "loadout": outfit, "checkpoint_id": checkpoint,
		"inventory_ids": ["georgian_straight_sword"], "collected_pickups": ["courtyard_sword"],
	})
	_write_text(path, legacy_bytes)
	_write_text(path + ".before-v4.bak", "earlier migration archive")
	var progress = _new_progress(path)
	progress.training_discoveries = PackedStringArray(["witness_lead", "folded_note", "witness_lead"])
	var observations: Array[Vector2i] = []
	progress.training_changed.connect(func():
		observations.append(Vector2i(progress.get_training_points(), progress.get_training_levels().health))
	)
	_check(progress.load_progress() and observations == [Vector2i(1, 1)] and _read_text(path) == legacy_bytes,
		"Version 4 credits eligible discoveries once before notifying listeners, without saving at startup.")
	_check(not progress.spend_training_point(&"unknown_stat") and _read_text(path) == legacy_bytes,
		"An invalid stat cannot spend a point or write a save.")
	_check(progress.spend_training_point(&"health") and observations == [Vector2i(1, 1), Vector2i(0, 2)],
		"A valid spend updates the available points and level together before notifying listeners.")
	var migrated := SaveService.load_journal(path)
	_check(migrated.ok and migrated.version == 5 and migrated.training.earned_discoveries == PackedStringArray(["witness_lead"])
		and migrated.training.levels.health == 2, "Version 5 stores the training receipt and level together.")
	_check(_read_text(path + ".before-v5.bak") == legacy_bytes and _read_text(path + ".before-v4.bak") == "earlier migration archive",
		"The first normal write archives version 4 and retains earlier migration backups.")
	_check(migrated.inventory_ids == PackedStringArray(["georgian_straight_sword"]) and migrated.loadout == outfit
		and migrated.collected_pickups == PackedStringArray(["courtyard_sword"]) and migrated.checkpoint_id == checkpoint,
		"The training migration preserves equipment, inventory, pickup receipts, and checkpoint.")
	var writes := {"count": 0}
	progress.persistence_changed.connect(func(): writes.count += 1)
	_check(not progress.spend_training_point(&"strength") and writes.count == 0, "Without a point, spending leaves the save alone.")
	_check(progress.record_discovery(&"folded_note") and observations.back() == Vector2i(1, 2) and writes.count == 1,
		"A newly eligible clue earns one point in the same autosave as the discovery.")
	_check(not progress.record_discovery(&"folded_note") and writes.count == 1, "A repeated clue earns nothing and does not autosave.")
	_check(progress.record_discovery(&"ordinary_clue") and observations.size() == 3 and progress.get_training_points() == 1,
		"Other clues can be recorded without earning a point or emitting training changes.")

	var reloaded = _new_progress(path)
	reloaded.training_discoveries = PackedStringArray(["witness_lead", "folded_note"])
	_check(reloaded.load_progress() and reloaded.get_training_points() == 1 and reloaded.get_training_levels().health == 2,
		"Reload restores unspent points and trained levels without rewarding old discoveries again.")
	var level_copy: Dictionary = reloaded.get_training_levels()
	level_copy.health = 99
	_check(reloaded.get_training_levels().health == 2, "The level getter returns a copy of the live state.")
	_check(reloaded.reset_progress() and reloaded.get_discoveries().is_empty(), "Reset clears only journal discoveries.")
	_check(reloaded.load_progress() and reloaded.get_training_points() == 1 and reloaded.get_training_levels().health == 2,
		"Reset keeps unspent points, levels, and training receipts through reload.")
	_check(reloaded.record_discovery(&"witness_lead") and reloaded.record_discovery(&"folded_note") and reloaded.get_training_points() == 1,
		"Rediscovering clues after reset cannot earn the same training points twice.")
	_check(SaveService.save_journal(path, PackedStringArray(), outfit, checkpoint).ok
		and SaveService.reset_journal(path, outfit, checkpoint).ok and reloaded.load_progress()
		and reloaded.get_training_points() == 1 and reloaded.get_training_levels().health == 2,
		"Older save and reset calls preserve existing version 5 training data.")


func _test_training_reconciliation() -> void:
	var path := _test_root.path_join("training_reconciliation.json")
	var training := {"earned_discoveries": PackedStringArray(["witness_lead"]), "levels": {"health": 1, "strength": 2, "endurance": 1}}
	_check(SaveService.save_journal(path, PackedStringArray(["witness_lead", "folded_note"]), {}, "", null, null, training).ok,
		"Create a version 5 fixture with an uncredited clue.")
	var source := _read_text(path)
	var progress = _new_progress(path)
	progress.training_discoveries = PackedStringArray(["witness_lead", "folded_note"])
	_check(progress.load_progress() and progress.get_training_points() == 1 and progress.get_training_levels().strength == 2,
		"Version 5 reconciles an eligible uncredited clue while keeping the existing spend.")
	_check(_read_text(path) == source and not FileAccess.file_exists(path + ".bak"), "Reconciliation does not autosave at startup.")


func _test_protected_files() -> void:
	var too_many: Array[String] = []
	for index in range(129):
		too_many.append("entry_%s" % index)
	var cases := {
		"corrupt": "{unclosed journal",
		"future": JSON.stringify({"version": 6, "discoveries": ["future_clue"]}),
		"wrong_checkpoint": JSON.stringify({"version": 3, "discoveries": [], "loadout": {}, "checkpoint_id": 42}),
		"wrong_loadout": JSON.stringify({"version": 2, "discoveries": [], "loadout": {"head": {"equipped": "yes"}}}),
		"wrong_root": "[]",
		"boolean_version": JSON.stringify({"version": true, "discoveries": []}),
		"wrong_entries": JSON.stringify({"version": 1, "discoveries": [4]}),
		"long_id": JSON.stringify({"version": 1, "discoveries": ["a".repeat(129)]}),
		"too_many": JSON.stringify({"version": 1, "discoveries": too_many}),
		"oversized": "x".repeat(65537),
	}
	var valid_v4 := {"version": 4, "discoveries": [], "loadout": {}, "checkpoint_id": "", "inventory_ids": [], "collected_pickups": []}
	cases["invalid_inventory_type"] = JSON.stringify(valid_v4.merged({"inventory_ids": "a sword"}, true))
	cases["invalid_inventory_id"] = JSON.stringify(valid_v4.merged({"inventory_ids": [" invalid_sword "]}, true))
	cases["too_many_inventory_ids"] = JSON.stringify(valid_v4.merged({"inventory_ids": too_many}, true))
	cases["invalid_pickup_type"] = JSON.stringify(valid_v4.merged({"collected_pickups": {}}, true))
	cases["invalid_pickup_id"] = JSON.stringify(valid_v4.merged({"collected_pickups": [4]}, true))
	cases["too_many_pickup_ids"] = JSON.stringify(valid_v4.merged({"collected_pickups": too_many}, true))
	var valid_v5 := valid_v4.merged({"version": 5}, true)
	cases["missing_training"] = JSON.stringify(valid_v5)
	var training := {"earned_discoveries": ["witness_lead"], "levels": {"health": 1, "strength": 1, "endurance": 1}}
	var invalid_training := {
		"duplicate_training_receipts": training.merged({"earned_discoveries": ["witness_lead", "witness_lead"]}, true),
		"invalid_training_receipt_id": training.merged({"earned_discoveries": [" invalid_clue "]}, true),
		"too_many_training_receipts": training.merged({"earned_discoveries": too_many}, true),
		"unknown_training_stat": training.merged({"levels": {"health": 1, "unknown": 1, "endurance": 1}}, true),
		"nonintegral_training_level": training.merged({"levels": {"health": 1.5, "strength": 1, "endurance": 1}}, true),
		"boolean_training_level": training.merged({"levels": {"health": true, "strength": 1, "endurance": 1}}, true),
		"decremented_training_level": training.merged({"levels": {"health": 0, "strength": 1, "endurance": 1}}, true),
		"spent_too_many_training_points": training.merged({"levels": {"health": 2, "strength": 2, "endurance": 1}}, true),
	}
	for label: String in invalid_training:
		cases[label] = JSON.stringify(valid_v5.merged({"training": invalid_training[label]}, true))
	valid_v4.erase("collected_pickups")
	cases["missing_pickups"] = JSON.stringify(valid_v4)
	for label: String in cases:
		var path := _test_root.path_join(label + ".json")
		var old_text: String = cases[label]
		_write_text(path, old_text)
		var progress = _new_progress(path)
		var loaded: bool = progress.load_progress()
		_check(not loaded and progress.is_save_blocked(), "%s must block saving." % label)
		var recorded: bool = progress.record_discovery(&"witness_lead")
		_check(recorded and progress.has_discovery(&"witness_lead"), "%s must permit current-session discoveries." % label)
		var saved: bool = progress.save_progress()
		_check(not saved and _read_text(path) == old_text, "%s must remain byte-for-byte intact until explicit reset." % label)
		_check(progress.get_status_text().begins_with("Save protected:"), "%s must expose a clear protection status." % label)
		if label == "corrupt" or label == "future":
			var reset: bool = progress.reset_progress()
			_check(reset and not progress.is_save_blocked() and progress.get_discoveries().is_empty(), "%s must allow explicit new journal." % label)
			var archived := false
			for filename in DirAccess.get_files_at(_test_root):
				if filename.begins_with(label + ".json.before-reset-"):
					archived = _read_text(_test_root.path_join(filename)) == old_text
			_check(archived, "%s reset must preserve the old file in a unique archive." % label)
			var clean = _new_progress(path)
			var clean_loaded: bool = clean.load_progress()
			_check(clean_loaded and clean.get_discoveries().is_empty(), "A new %s journal must load as empty." % label)


func _test_service_rejects_invalid_snapshot() -> void:
	var path := _test_root.path_join("service_invalid_snapshot.json")
	var valid := SaveService.save_journal(path, PackedStringArray(["folded_note"]), {}, "")
	_check(valid.ok, "The save service must accept a valid journal snapshot.")
	var previous := _read_text(path)
	var invalid := SaveService.save_journal(path, PackedStringArray(["invalid\nclue"]), {}, "")
	_check(not invalid.ok and invalid.get("error") == ERR_INVALID_DATA, "The save service must reject invalid IDs before writing.")
	var invalid_inventory := SaveService.save_journal(path, PackedStringArray(), {}, "", PackedStringArray([" invalid_item "]))
	var invalid_pickup := SaveService.reset_journal(path, {}, "", PackedStringArray(), PackedStringArray(["invalid\npickup"]))
	var invalid_training := SaveService.reset_journal(path, {}, "", null, null,
		{"earned_discoveries": ["witness_lead"], "levels": {"health": INF, "strength": 1, "endurance": 1}})
	_check(not invalid_inventory.ok and invalid_inventory.get("error") == ERR_INVALID_DATA
		and not invalid_pickup.ok and invalid_pickup.get("error") == ERR_INVALID_DATA
		and not invalid_training.ok and invalid_training.get("error") == ERR_INVALID_DATA,
		"A save or reset with invalid inventory, pickup IDs or training must be rejected before writing.")
	_check(_read_text(path) == previous and not FileAccess.file_exists(path + ".bak"),
		"Rejecting an invalid snapshot must leave the save and backups untouched.")


func _test_write_failure_and_retry() -> void:
	# A plain file cannot act as a directory, even when tests run as root.
	var obstruction := _test_root.path_join("blocked_parent")
	_write_text(obstruction, "keep this sentinel")
	var path := obstruction.path_join("journal.json")
	var progress = _new_progress(path)
	progress.training_discoveries = PackedStringArray(["witness_lead"])
	var recorded: bool = progress.record_discovery(&"witness_lead")
	_check(recorded and progress.has_discovery(&"witness_lead"), "A failed write must retain new progress in memory.")
	_check(progress.spend_training_point(&"strength") and progress.get_training_points() == 0 and progress.get_training_levels().strength == 2,
		"A failed write must retain an accepted training spend in memory.")
	var items := PackedStringArray(["georgian_straight_sword"])
	var receipts := PackedStringArray(["courtyard_sword"])
	_check(progress.record_player_state({}, items, receipts)
		and progress.get_saved_inventory_ids() == items and progress.get_saved_pickup_ids() == receipts,
		"A failed write must retain inventory and pickup receipts together in memory.")
	_check(not progress.is_save_blocked(), "A transient write failure must permit retry.")
	_check(progress.get_status_text().contains("memory only"), "A failed write must not report a successful save.")
	_check(_read_text(obstruction) == "keep this sentinel", "A failed write must not alter the obstructing file.")
	var reset: bool = progress.reset_progress()
	_check(not reset and progress.has_discovery(&"witness_lead"), "A failed reset must not clear current progress.")
	var removed := DirAccess.remove_absolute(obstruction)
	_check(removed == OK, "The test obstruction must be removable.")
	var saved: bool = progress.save_progress()
	_check(saved and FileAccess.file_exists(path), "Retry must save retained progress once the path is writable.")
	var reloaded = _new_progress(path)
	var loaded: bool = reloaded.load_progress()
	_check(loaded and reloaded.has_discovery(&"witness_lead"), "Retried progress must survive reload.")
	_check(reloaded.get_saved_inventory_ids() == items and reloaded.get_saved_pickup_ids() == receipts,
		"Retried inventory and pickup receipts must survive reload together.")
	_check(reloaded.get_training_points() == 0 and reloaded.get_training_levels().strength == 2,
		"Retried training receipts and spending must survive reload together.")


func _test_backup_failure() -> void:
	var path := _test_root.path_join("backup_failure.json")
	var progress = _new_progress(path)
	var first: bool = progress.record_discovery(&"witness_lead")
	_check(first, "The backup-failure fixture must save an initial discovery.")
	var old_text := _read_text(path)
	var created := DirAccess.make_dir_absolute(path + ".bak")
	_check(created == OK, "The backup obstruction must be created.")
	var second: bool = progress.record_discovery(&"folded_note")
	_check(second and progress.has_discovery(&"folded_note"), "A backup failure must keep the new discovery in memory.")
	_check(_read_text(path) == old_text, "A backup failure must leave the prior save untouched.")
	_check(progress.get_status_text().contains("memory only"), "A backup failure must report unsaved progress.")


func _new_progress(path: String) -> Node:
	var progress := PROGRESS.new()
	progress.load_on_ready = false
	progress.save_path = path
	_instances.append(progress)
	return progress


func _write_text(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "Test fixture must be writable: %s" % path)
	if file != null:
		file.store_string(contents)
		file.close()


func _read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	_check(file != null, "Test file must be readable: %s" % path)
	if file == null:
		return ""
	var contents := file.get_as_text()
	file.close()
	return contents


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
