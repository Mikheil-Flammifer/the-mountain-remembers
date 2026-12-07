extends Node
## Event-driven journal state. Save failures never discard the current session.

signal progress_changed()
signal persistence_changed()

const SAVE_VERSION: int = 1
const MAX_SAVE_BYTES: int = 65536
const MAX_DISCOVERIES: int = 128
const MAX_ID_LENGTH: int = 128

@export var save_path: String = "user://story_progress_v1.json"
@export var load_on_ready: bool = true

var _discoveries: PackedStringArray = PackedStringArray()
var _save_blocked: bool = false
var _status_text: String = "No saved journal yet."
var _status_reason: String = ""
var _status_error: int = OK


func _ready() -> void:
	if load_on_ready:
		load_progress()


func has_discovery(id: StringName) -> bool:
	return _discoveries.has(String(id))


func record_discovery(id: StringName) -> bool:
	var key := String(id)
	if not _valid_id(key) or _discoveries.has(key):
		return false
	if _discoveries.size() >= MAX_DISCOVERIES:
		_set_status("Journal is full; this discovery could not be recorded.")
		return false
	_discoveries.append(key)
	progress_changed.emit()
	# A new discovery is useful in this session even when the disk is unavailable.
	# The return value says whether it was newly recorded, not whether I/O succeeded.
	save_progress()
	return true


func get_discoveries() -> PackedStringArray:
	return _discoveries.duplicate()


func load_progress() -> bool:
	var snapshot := _read_snapshot(save_path)
	if not snapshot.ok:
		_protect_existing_save(String(snapshot.reason))
		return false
	_discoveries = snapshot.discoveries
	_save_blocked = false
	progress_changed.emit()
	_set_status("No saved journal yet." if snapshot.missing else "Journal loaded.")
	return true


func save_progress() -> bool:
	if _save_blocked:
		return false
	# Check again before replacing the file: an external edit or a newer build may
	# have changed it since this scene started. Never overwrite unreadable data.
	var previous := _read_snapshot(save_path)
	if not previous.ok:
		_protect_existing_save(String(previous.reason))
		return false
	if not _write_snapshot(_discoveries, false):
		return false
	_set_status("Journal saved.")
	return true


func reset_progress() -> bool:
	# Only called after the journal's explicit New Journal confirmation. Keep the
	# old file under a unique name, including malformed or newer-version saves.
	# Do not clear memory or protection until the replacement has succeeded.
	if not _write_snapshot(PackedStringArray(), true):
		return false
	_discoveries.clear()
	_save_blocked = false
	progress_changed.emit()
	_set_status("New journal saved.")
	return true


func get_status_text() -> String:
	if _status_reason.is_empty():
		return tr(_status_text)
	if _status_text == "Save protected: %s. New discoveries stay in this session only. Start a new journal to replace it.":
		return tr(_status_text) % tr(_status_reason)
	var detail := tr(" (error %d)") % _status_error if _status_error != OK else ""
	return tr(_status_text) % [tr(_status_reason), detail]


func is_save_blocked() -> bool:
	return _save_blocked


func _read_snapshot(path: String) -> Dictionary:
	if DirAccess.dir_exists_absolute(path):
		return {"ok": false, "reason": "the save path is a folder"}
	if not FileAccess.file_exists(path):
		return {"ok": true, "missing": true, "discoveries": PackedStringArray()}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "reason": "the existing file cannot be read"}
	if file.get_length() > MAX_SAVE_BYTES:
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
	if not (version is int or version is float) or version != SAVE_VERSION:
		return {"ok": false, "reason": "the existing file uses an unsupported save version"}
	var entries: Variant = data.get("discoveries")
	if not entries is Array or entries.size() > MAX_DISCOVERIES:
		return {"ok": false, "reason": "the existing discovery list is invalid"}
	var discoveries := PackedStringArray()
	for entry: Variant in entries:
		if not entry is String or not _valid_id(entry):
			return {"ok": false, "reason": "the existing file contains an invalid discovery ID"}
		if not discoveries.has(entry):
			discoveries.append(entry)
	return {"ok": true, "missing": false, "discoveries": discoveries}


func _write_snapshot(discoveries: PackedStringArray, archive_previous: bool) -> bool:
	var absolute_path := ProjectSettings.globalize_path(save_path)
	if save_path.is_empty() or DirAccess.dir_exists_absolute(absolute_path):
		return _write_failed("the save path is not a file")
	var directory_error := DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir())
	if directory_error != OK:
		return _write_failed("the save folder cannot be created", directory_error)
	var serialized := JSON.stringify({"version": SAVE_VERSION, "discoveries": discoveries}, "\t") + "\n"
	if serialized.to_utf8_buffer().size() > MAX_SAVE_BYTES:
		return _write_failed("the journal exceeds the size limit")
	# A sibling temp keeps the final rename on one filesystem. Closing before
	# rename also permits replacement on Windows. No open handle reaches rename.
	var temporary_path := absolute_path + ".tmp-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return _write_failed("the temporary journal cannot be opened", FileAccess.get_open_error())
	file.store_string(serialized)
	file.flush()
	var write_error := file.get_error()
	var written_bytes := file.get_length()
	file.close()
	if write_error != OK or written_bytes != serialized.to_utf8_buffer().size():
		DirAccess.remove_absolute(temporary_path)
		return _write_failed("the temporary journal could not be written completely", write_error)
	if FileAccess.file_exists(absolute_path):
		var backup_path := absolute_path + ".bak"
		if archive_previous:
			backup_path = absolute_path + ".before-reset-%s-%s.bak" % [OS.get_process_id(), Time.get_ticks_usec()]
		if DirAccess.dir_exists_absolute(backup_path):
			DirAccess.remove_absolute(temporary_path)
			return _write_failed("the previous journal's backup path is a folder")
		var backup_error := DirAccess.copy_absolute(absolute_path, backup_path)
		if backup_error != OK:
			DirAccess.remove_absolute(temporary_path)
			return _write_failed("the previous journal could not be backed up", backup_error)
	var rename_error := DirAccess.rename_absolute(temporary_path, absolute_path)
	if rename_error != OK:
		DirAccess.remove_absolute(temporary_path)
		return _write_failed("the previous journal could not be replaced", rename_error)
	return true


func _valid_id(id: String) -> bool:
	if id.is_empty() or id.length() > MAX_ID_LENGTH or id.strip_edges() != id:
		return false
	for index in id.length():
		if id.unicode_at(index) < 32:
			return false
	return true


func _protect_existing_save(reason: String) -> void:
	_save_blocked = true
	_set_status("Save protected: %s. New discoveries stay in this session only. Start a new journal to replace it.", reason)


func _write_failed(reason: String, error: int = OK) -> bool:
	_set_status("Progress is in memory only: %s%s.", reason, error)
	return false


func _set_status(value: String, reason: String = "", error: int = OK) -> void:
	_status_text = value
	_status_reason = reason
	_status_error = error
	persistence_changed.emit()
