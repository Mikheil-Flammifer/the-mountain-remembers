extends RefCounted
## Versioned game snapshots. Scene nodes own live state and save status.

const StableId = preload("res://core/stable_id.gd")
const JOURNAL_VERSION: int = 5
const MAX_JOURNAL_BYTES: int = 65536
const MAX_DISCOVERIES: int = 128
const MAX_LOADOUT_SLOTS: int = 32
const MAX_INVENTORY_IDS: int = 128
const MAX_PICKUP_IDS: int = 128
const MAX_TRAINING_DISCOVERIES: int = 128

const DEFAULT_TRAINING_LEVELS := {"health": 1, "strength": 1, "endurance": 1}


static func default_training() -> Dictionary:
	return {"earned_discoveries": PackedStringArray(), "levels": DEFAULT_TRAINING_LEVELS.duplicate()}


static func load_journal(path: String) -> Dictionary:
	if DirAccess.dir_exists_absolute(path):
		return {"ok": false, "reason": "the save path is a folder"}
	if not FileAccess.file_exists(path):
		return {
			"ok": true, "missing": true, "discoveries": PackedStringArray(), "loadout": {}, "checkpoint_id": "",
			"inventory_ids": PackedStringArray(), "collected_pickups": PackedStringArray(),
			"training": default_training(),
		}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "reason": "the existing file cannot be read"}
	if file.get_length() > MAX_JOURNAL_BYTES:
		file.close()
		return {"ok": false, "reason": "the existing file exceeds the size limit"}
	var source := file.get_as_text()
	var read_error := file.get_error()
	file.close()
	if read_error != OK and read_error != ERR_FILE_EOF:
		return {"ok": false, "reason": "the existing file could not be read completely"}
	var parser := JSON.new()
	if parser.parse(source) != OK or not parser.data is Dictionary:
		return {"ok": false, "reason": "the existing file is not valid journal data"}
	var data: Dictionary = parser.data
	var version: Variant = data.get("version")
	if not (version is int or version is float) or (
		version != 1 and version != 2 and version != 3 and version != 4 and version != JOURNAL_VERSION
	):
		return {"ok": false, "reason": "the existing file uses an unsupported save version"}
	var entries: Variant = data.get("discoveries")
	if not entries is Array or entries.size() > MAX_DISCOVERIES:
		return {"ok": false, "reason": "the existing discovery list is invalid"}
	var discoveries := PackedStringArray()
	for entry: Variant in entries:
		if not entry is String or not StableId.is_valid(entry):
			return {"ok": false, "reason": "the existing file contains an invalid discovery ID"}
		if not discoveries.has(entry):
			discoveries.append(entry)
	# Version 1 has no equipment data. Keep its discoveries and use the authored loadout.
	var loadout: Variant = {} if version == 1 else data.get("loadout")
	var inventory_ids: Variant = PackedStringArray() if version < 4 else data.get("inventory_ids")
	var collected_pickups: Variant = PackedStringArray() if version < 4 else data.get("collected_pickups")
	var player_state := normalize_player_state(loadout, inventory_ids, collected_pickups)
	if not player_state.ok:
		return {"ok": false, "reason": player_state.reason}
	var checkpoint_id: Variant = "" if version < 3 else data.get("checkpoint_id")
	if not _valid_checkpoint(checkpoint_id):
		return {"ok": false, "reason": "the saved checkpoint is invalid"}
	var training: Variant = default_training() if version < 5 else _normalize_training(data.get("training"))
	if training == null:
		return {"ok": false, "reason": "the saved training data is invalid"}
	return {
		"ok": true, "missing": false, "version": version, "discoveries": discoveries,
		"loadout": loadout, "checkpoint_id": checkpoint_id,
		"inventory_ids": player_state.inventory_ids, "collected_pickups": player_state.collected_pickups,
		"training": training,
	}


static func save_journal(
	path: String, discoveries: PackedStringArray, loadout: Dictionary, checkpoint_id: String,
	inventory_ids: Variant = null, collected_pickups: Variant = null, training: Variant = null
) -> Dictionary:
	# A different game session may have updated the file since it was loaded.
	var previous := load_journal(path)
	if not previous.ok:
		return {"ok": false, "protected": true, "reason": previous.reason}
	if discoveries.size() > MAX_DISCOVERIES:
		return _write_error("the discovery list is invalid", ERR_INVALID_DATA)
	for id in discoveries:
		if not StableId.is_valid(id):
			return _write_error("the discovery list is invalid", ERR_INVALID_DATA)
	var backup_suffix := ".before-v5.bak" if previous.get("version", JOURNAL_VERSION) < JOURNAL_VERSION else ".bak"
	# Older callers omit these fields, so keep their current data on disk.
	if inventory_ids == null:
		inventory_ids = previous.inventory_ids
	if collected_pickups == null:
		collected_pickups = previous.collected_pickups
	if training == null:
		training = previous.training
	return _write_journal(path, discoveries, loadout, checkpoint_id, inventory_ids, collected_pickups, training, backup_suffix)


## Clears discoveries and archives the previous file, including unreadable saves.
static func reset_journal(
	path: String, loadout: Dictionary, checkpoint_id: String,
	inventory_ids: Variant = null, collected_pickups: Variant = null, training: Variant = null
) -> Dictionary:
	if inventory_ids == null or collected_pickups == null or training == null:
		var previous := load_journal(path)
		if inventory_ids == null:
			inventory_ids = previous.get("inventory_ids", PackedStringArray())
		if collected_pickups == null:
			collected_pickups = previous.get("collected_pickups", PackedStringArray())
		if training == null:
			training = previous.get("training", default_training())
	var backup_suffix := ".before-reset-%s-%s.bak" % [OS.get_process_id(), Time.get_ticks_usec()]
	return _write_journal(path, PackedStringArray(), loadout, checkpoint_id, inventory_ids, collected_pickups, training, backup_suffix)


## Validates a complete set of player equipment and inventory data before changing state.
static func normalize_player_state(loadout: Variant, inventory_ids: Variant, collected_pickups: Variant) -> Dictionary:
	if not _valid_loadout(loadout):
		return _write_error("the saved equipment data is invalid", ERR_INVALID_DATA)
	var items: Variant = _unique_ids(inventory_ids, MAX_INVENTORY_IDS)
	if items == null:
		return _write_error("the saved inventory list is invalid", ERR_INVALID_DATA)
	var pickups: Variant = _unique_ids(collected_pickups, MAX_PICKUP_IDS)
	if pickups == null:
		return _write_error("the saved pickup list is invalid", ERR_INVALID_DATA)
	return {"ok": true, "inventory_ids": items, "collected_pickups": pickups}


static func _write_journal(
	path: String, discoveries: PackedStringArray, loadout: Dictionary, checkpoint_id: String,
	inventory_ids: Variant, collected_pickups: Variant, training: Variant, backup_suffix: String
) -> Dictionary:
	var player_state := normalize_player_state(loadout, inventory_ids, collected_pickups)
	if not player_state.ok:
		return player_state
	if not _valid_checkpoint(checkpoint_id):
		return _write_error("the saved checkpoint is invalid", ERR_INVALID_DATA)
	var saved_training: Variant = _normalize_training(training)
	if saved_training == null:
		return _write_error("the saved training data is invalid", ERR_INVALID_DATA)
	var absolute_path := ProjectSettings.globalize_path(path)
	if path.is_empty() or DirAccess.dir_exists_absolute(absolute_path):
		return _write_error("the save path is not a file")
	var directory_error := DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir())
	if directory_error != OK:
		return _write_error("the save folder cannot be created", directory_error)
	var snapshot := {
		"version": JOURNAL_VERSION, "discoveries": discoveries,
		"loadout": loadout, "checkpoint_id": checkpoint_id,
		"inventory_ids": player_state.inventory_ids, "collected_pickups": player_state.collected_pickups,
		"training": saved_training,
	}
	var serialized := JSON.stringify(snapshot, "\t") + "\n"
	var payload := serialized.to_utf8_buffer()
	if payload.size() > MAX_JOURNAL_BYTES:
		return _write_error("the journal exceeds the size limit")
	# The sibling temp stays on the same filesystem. Close it before the rename.
	var temporary_path := absolute_path + ".tmp-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return _write_error("the temporary journal cannot be opened", FileAccess.get_open_error())
	file.store_buffer(payload)
	file.flush()
	var write_error := file.get_error()
	var written_bytes := file.get_length()
	file.close()
	if write_error != OK or written_bytes != payload.size():
		DirAccess.remove_absolute(temporary_path)
		return _write_error("the temporary journal could not be written completely", write_error)
	if FileAccess.file_exists(absolute_path):
		var backup_path := absolute_path + backup_suffix
		if DirAccess.dir_exists_absolute(backup_path):
			DirAccess.remove_absolute(temporary_path)
			return _write_error("the previous journal's backup path is a folder")
		var backup_error := DirAccess.copy_absolute(absolute_path, backup_path)
		if backup_error != OK:
			DirAccess.remove_absolute(temporary_path)
			return _write_error("the previous journal could not be backed up", backup_error)
	var rename_error := DirAccess.rename_absolute(temporary_path, absolute_path)
	if rename_error != OK:
		DirAccess.remove_absolute(temporary_path)
		return _write_error("the previous journal could not be replaced", rename_error)
	return {"ok": true}


static func _write_error(reason: String, error: Error = OK) -> Dictionary:
	return {"ok": false, "reason": reason, "error": error}


static func _valid_checkpoint(checkpoint_id: Variant) -> bool:
	return checkpoint_id is String and (checkpoint_id.is_empty() or StableId.is_valid(checkpoint_id))


static func _unique_ids(entries: Variant, limit: int) -> Variant:
	if not (entries is Array or entries is PackedStringArray) or entries.size() > limit:
		return null
	var ids := PackedStringArray()
	for entry: Variant in entries:
		if not entry is String or not StableId.is_valid(entry):
			return null
		if not ids.has(entry):
			ids.append(entry)
	return ids


static func _normalize_training(training: Variant) -> Variant:
	if not training is Dictionary:
		return null
	var entries: Variant = training.get("earned_discoveries")
	var earned: Variant = _unique_ids(entries, MAX_TRAINING_DISCOVERIES)
	if earned == null or earned.size() != entries.size():
		return null
	var levels: Variant = training.get("levels")
	if not levels is Dictionary or levels.size() != DEFAULT_TRAINING_LEVELS.size():
		return null
	var normalized_levels := {}
	var spent := 0
	for stat: Variant in levels:
		if not stat is String or not DEFAULT_TRAINING_LEVELS.has(stat):
			return null
		var level: Variant = levels[stat]
		if not (level is int or level is float) or not is_finite(level) or level < 1 or level > earned.size() + 1:
			return null
		if level != floorf(level):
			return null
		var whole_level := int(level)
		normalized_levels[stat] = whole_level
		spent += whole_level - 1
	if spent > earned.size():
		return null
	return {"earned_discoveries": earned, "levels": normalized_levels}


static func _valid_loadout(loadout: Variant) -> bool:
	if not loadout is Dictionary or loadout.size() > MAX_LOADOUT_SLOTS:
		return false
	for slot: Variant in loadout:
		if not slot is String or not StableId.is_valid(slot):
			return false
		var entry: Variant = loadout[slot]
		if not entry is Dictionary or not entry.get("equipped") is bool:
			return false
		var item_id: Variant = entry.get("item_id")
		if not item_id is String or not StableId.is_valid(item_id):
			return false
	return true
