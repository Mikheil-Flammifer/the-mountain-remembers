extends RefCounted
## Versioned journal storage. The story session owns discoveries and UI status.

const StableId = preload("res://core/stable_id.gd")
const JOURNAL_VERSION: int = 1
const MAX_JOURNAL_BYTES: int = 65536
const MAX_DISCOVERIES: int = 128


static func load_journal(path: String) -> Dictionary:
	if DirAccess.dir_exists_absolute(path):
		return {"ok": false, "reason": "the save path is a folder"}
	if not FileAccess.file_exists(path):
		return {"ok": true, "missing": true, "discoveries": PackedStringArray()}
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
	if not (version is int or version is float) or version != JOURNAL_VERSION:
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
	return {"ok": true, "missing": false, "discoveries": discoveries}


static func save_journal(path: String, discoveries: PackedStringArray) -> Dictionary:
	# A different game session may have updated the file since it was loaded.
	var previous := load_journal(path)
	if not previous.ok:
		return {"ok": false, "protected": true, "reason": previous.reason}
	if discoveries.size() > MAX_DISCOVERIES:
		return _write_error("the discovery list is invalid", ERR_INVALID_DATA)
	for id in discoveries:
		if not StableId.is_valid(id):
			return _write_error("the discovery list is invalid", ERR_INVALID_DATA)
	return _write_journal(path, discoveries, false)


## Starts an empty journal and archives the previous file, including unreadable saves.
static func reset_journal(path: String) -> Dictionary:
	return _write_journal(path, PackedStringArray(), true)


static func _write_journal(path: String, discoveries: PackedStringArray, archive_previous: bool) -> Dictionary:
	var absolute_path := ProjectSettings.globalize_path(path)
	if path.is_empty() or DirAccess.dir_exists_absolute(absolute_path):
		return _write_error("the save path is not a file")
	var directory_error := DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir())
	if directory_error != OK:
		return _write_error("the save folder cannot be created", directory_error)
	var serialized := JSON.stringify({"version": JOURNAL_VERSION, "discoveries": discoveries}, "\t") + "\n"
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
		var backup_path := absolute_path + ".bak"
		if archive_previous:
			backup_path = absolute_path + ".before-reset-%s-%s.bak" % [OS.get_process_id(), Time.get_ticks_usec()]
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
