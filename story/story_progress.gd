extends Node
## Event-driven journal state. Save failures never discard the current session.

signal progress_changed()
signal persistence_changed()
signal snapshot_loaded()
signal training_changed()

const StableId = preload("res://core/stable_id.gd")
const SaveService = preload("res://infrastructure/save_service.gd")
const TrainingLedger = preload("res://gameplay/training_ledger.gd")
const PlayerSnapshot = preload("res://infrastructure/player_snapshot.gd")

@export var save_path: String = "user://story_progress_v1.json"
@export var load_on_ready: bool = true
@export var training_discoveries := PackedStringArray()

var _discoveries: PackedStringArray = PackedStringArray()
var _player := PlayerSnapshot.new()
var _training := TrainingLedger.new(SaveService.DEFAULT_TRAINING_LEVELS, SaveService.MAX_TRAINING_DISCOVERIES)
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
	var training_earned := _training.award(key, training_discoveries)
	progress_changed.emit()
	if training_earned:
		training_changed.emit()
	# A new discovery is useful in this session even when the disk is unavailable.
	# The return value says whether it was newly recorded, not whether I/O succeeded.
	save_progress()
	return true


func get_discoveries() -> PackedStringArray:
	return _discoveries.duplicate()


func get_training_points() -> int:
	return _training.points()


func get_training_levels() -> Dictionary:
	return _training.levels()


## A failed save leaves the point spent in memory for the next retry.
func spend_training_point(stat: StringName) -> bool:
	if not _training.spend(stat):
		return false
	training_changed.emit()
	save_progress()
	return true


func get_saved_loadout() -> Dictionary:
	return _player.loadout.duplicate(true)


func record_loadout(loadout: Dictionary) -> void:
	record_player_state(loadout, _player.inventory_ids, _player.pickup_ids)


func get_saved_inventory_ids() -> PackedStringArray:
	return _player.inventory_ids.duplicate()


func get_saved_pickup_ids() -> PackedStringArray:
	return _player.pickup_ids.duplicate()


## Updates the live snapshot together. A write failure leaves it available for retry.
func record_player_state(loadout: Dictionary, inventory_ids: PackedStringArray, collected_pickups: PackedStringArray) -> bool:
	if not _player.update_equipment(loadout, inventory_ids, collected_pickups):
		return false
	save_progress()
	return true


func get_saved_checkpoint() -> StringName:
	return StringName(_player.checkpoint)


func record_checkpoint(id: StringName) -> void:
	if _player.update_checkpoint(id):
		save_progress()


func load_progress() -> bool:
	var snapshot := SaveService.load_journal(save_path)
	if not snapshot.ok:
		_protect_existing_save(String(snapshot.reason))
		return false
	_discoveries = snapshot.discoveries
	_player.restore(snapshot)
	_training.restore(snapshot.training, training_discoveries, _discoveries)
	_save_blocked = false
	progress_changed.emit()
	training_changed.emit()
	_set_status("No saved journal yet." if snapshot.missing else "Journal loaded.")
	snapshot_loaded.emit()
	return true


func save_progress() -> bool:
	if _save_blocked:
		return false
	var result := _player.save(save_path, _discoveries, _training.snapshot())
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
	var result := _player.reset_journal(save_path, _training.snapshot())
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
