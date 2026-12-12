extends Node
## Event-driven journal state. Save failures never discard the current session.

signal progress_changed()
signal persistence_changed()
signal snapshot_loaded()

const StableId = preload("res://core/stable_id.gd")
const SaveService = preload("res://infrastructure/save_service.gd")

@export var save_path: String = "user://story_progress_v1.json"
@export var load_on_ready: bool = true

var _discoveries: PackedStringArray = PackedStringArray()
var _saved_loadout: Dictionary = {}
var _saved_inventory_ids := PackedStringArray()
var _saved_pickup_ids := PackedStringArray()
var _saved_checkpoint := ""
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
	if not StableId.is_valid(key) or _discoveries.has(key):
		return false
	if _discoveries.size() >= SaveService.MAX_DISCOVERIES:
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


func get_saved_loadout() -> Dictionary:
	return _saved_loadout.duplicate(true)


func record_loadout(loadout: Dictionary) -> void:
	record_player_state(loadout, _saved_inventory_ids, _saved_pickup_ids)


func get_saved_inventory_ids() -> PackedStringArray:
	return _saved_inventory_ids.duplicate()


func get_saved_pickup_ids() -> PackedStringArray:
	return _saved_pickup_ids.duplicate()


## Updates the live snapshot together. A write failure leaves it available for retry.
func record_player_state(loadout: Dictionary, inventory_ids: PackedStringArray, collected_pickups: PackedStringArray) -> bool:
	var player_state := SaveService.normalize_player_state(loadout, inventory_ids, collected_pickups)
	if not player_state.ok:
		return false
	var items: PackedStringArray = player_state.inventory_ids
	var pickups: PackedStringArray = player_state.collected_pickups
	if loadout == _saved_loadout and items == _saved_inventory_ids and pickups == _saved_pickup_ids:
		return false
	_saved_loadout = loadout.duplicate(true)
	_saved_inventory_ids = items
	_saved_pickup_ids = pickups
	save_progress()
	return true


func get_saved_checkpoint() -> StringName:
	return StringName(_saved_checkpoint)


func record_checkpoint(id: StringName) -> void:
	var key := String(id)
	if key == _saved_checkpoint or not StableId.is_valid(key):
		return
	_saved_checkpoint = key
	save_progress()


func load_progress() -> bool:
	var snapshot := SaveService.load_journal(save_path)
	if not snapshot.ok:
		_protect_existing_save(String(snapshot.reason))
		return false
	_discoveries = snapshot.discoveries
	_saved_loadout = snapshot.loadout
	_saved_inventory_ids = snapshot.inventory_ids
	_saved_pickup_ids = snapshot.collected_pickups
	_saved_checkpoint = snapshot.checkpoint_id
	_save_blocked = false
	progress_changed.emit()
	_set_status("No saved journal yet." if snapshot.missing else "Journal loaded.")
	snapshot_loaded.emit()
	return true


func save_progress() -> bool:
	if _save_blocked:
		return false
	var result := SaveService.save_journal(save_path, _discoveries, _saved_loadout, _saved_checkpoint, _saved_inventory_ids, _saved_pickup_ids)
	if not result.ok:
		if result.get("protected", false):
			_protect_existing_save(result.reason)
		else:
			_report_write_failure(result)
		return false
	_set_status("Journal saved.")
	return true


func reset_progress() -> bool:
	# The journal's confirmation allows the service to archive a protected save.
	var result := SaveService.reset_journal(save_path, _saved_loadout, _saved_checkpoint, _saved_inventory_ids, _saved_pickup_ids)
	if not result.ok:
		_report_write_failure(result)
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


func _protect_existing_save(reason: String) -> void:
	_save_blocked = true
	_set_status("Save protected: %s. New discoveries stay in this session only. Start a new journal to replace it.", reason)


func _report_write_failure(result: Dictionary) -> void:
	_set_status("Progress is in memory only: %s%s.", result.reason, result.error)


func _set_status(value: String, reason: String = "", error: int = OK) -> void:
	_status_text = value
	_status_reason = reason
	_status_error = error
	persistence_changed.emit()
