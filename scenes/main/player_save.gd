extends Node
## Connects Xizane's inventory, equipment, attributes, and checkpoint to the save snapshot.

const Player = preload("res://actors/player/player.gd")
const StoryProgress = preload("res://story/story_progress.gd")
const CathedralPortal = preload("res://world/mtskheta/cathedral_portal.gd")
const EquipmentPickup = preload("res://items/world_pickups/equipment_pickup.gd")
const CATHEDRAL_CHECKPOINT := &"svetitskhoveli_west_porch"

## Scene-specific starts can keep saved gear and progress at their own spawn.
@export var resume_checkpoint := true

@onready var _player: Player = $"../Xizane"
@onready var _progress: StoryProgress = $"../StoryProgress"
@onready var _cathedral: CathedralPortal = $"../CathedralExterior/InteriorPortal"

var _restoring := false
var _save_queued := false
var _pickups: Array[EquipmentPickup] = []


func _ready() -> void:
	_register_scene_pickups()
	_restore_player_state()
	_apply_training_levels()
	if resume_checkpoint and _progress.get_saved_checkpoint() == CATHEDRAL_CHECKPOINT:
		_cathedral.place_at_outside_return(_player)
	_progress.snapshot_loaded.connect(_restore_player_state)
	_progress.training_changed.connect(_apply_training_levels)
	_player.equipment.equipment_changed.connect(_queue_player_save)
	_player.inventory.changed.connect(_queue_player_save)
	_cathedral.interior_entered.connect(_record_cathedral_checkpoint)


func _register_scene_pickups() -> void:
	var scene := get_parent()
	for node in get_tree().get_nodes_in_group(&"equipment_pickups"):
		var pickup := node as EquipmentPickup
		if pickup == null or not scene.is_ancestor_of(pickup):
			continue
		_pickups.append(pickup)
		_player.inventory.register_item(pickup.definition)


func _restore_player_state() -> void:
	_save_queued = false
	_restoring = true
	_player.inventory.restore(_progress.get_saved_inventory_ids(), _progress.get_saved_pickup_ids(),
		_player.equipment.get_starting_items())
	var loadout := _progress.get_saved_loadout()
	if not loadout.is_empty():
		var available := _player.get_equipment_definitions() + _player.inventory.get_items()
		_player.equipment.restore_loadout(loadout, available)
	for pickup in _pickups:
		if is_instance_valid(pickup) and _player.inventory.has_collected(pickup.pickup_id):
			pickup.queue_free()
	_restoring = false


func _apply_training_levels() -> void:
	_player.stats.apply_training_levels(_progress.get_training_levels())


func _queue_player_save() -> void:
	if _restoring or _save_queued:
		return
	_save_queued = true
	_save_player_state.call_deferred()


func _save_player_state() -> void:
	if not _save_queued:
		return
	_save_queued = false
	if is_inside_tree():
		_progress.record_player_state(_player.equipment.capture_loadout(), _player.inventory.get_item_ids(),
			_player.inventory.get_pickup_ids())


func _record_cathedral_checkpoint() -> void:
	_progress.record_checkpoint(CATHEDRAL_CHECKPOINT)
