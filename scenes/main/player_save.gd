extends Node
## Connects Xizane's equipment and checkpoint to the main game's save snapshot.

const Player = preload("res://actors/player/player.gd")
const StoryProgress = preload("res://story/story_progress.gd")
const CathedralPortal = preload("res://world/mtskheta/cathedral_portal.gd")
const CATHEDRAL_CHECKPOINT := &"svetitskhoveli_west_porch"

@onready var _player: Player = $"../Xizane"
@onready var _progress: StoryProgress = $"../StoryProgress"
@onready var _cathedral: CathedralPortal = $"../CathedralExterior/InteriorPortal"

var _restoring := false
var _save_queued := false


func _ready() -> void:
	_restore_loadout()
	if _progress.get_saved_checkpoint() == CATHEDRAL_CHECKPOINT:
		_cathedral.place_at_outside_return(_player)
	_progress.snapshot_loaded.connect(_restore_loadout)
	_player.equipment.equipment_changed.connect(_queue_loadout_save)
	_cathedral.interior_entered.connect(_record_cathedral_checkpoint)


func _restore_loadout() -> void:
	var loadout := _progress.get_saved_loadout()
	if loadout.is_empty():
		return
	var available := _player.equipment.get_starting_items() + _player.head_variants + _player.sword_variants \
		+ _player.shield_variants + _player.garment_variants
	_restoring = true
	_player.equipment.restore_loadout(loadout, available)
	_restoring = false


func _queue_loadout_save() -> void:
	if _restoring or _save_queued:
		return
	_save_queued = true
	_save_loadout.call_deferred()


func _save_loadout() -> void:
	_save_queued = false
	if is_inside_tree():
		_progress.record_loadout(_player.equipment.capture_loadout())


func _record_cathedral_checkpoint() -> void:
	_progress.record_checkpoint(CATHEDRAL_CHECKPOINT)
