extends CanvasLayer
## Select and equip items owned by the player while the camera controls are blocked.

const Player = preload("res://actors/player/player.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")

@export_node_path("CharacterBody3D") var player_path: NodePath = ^"../Xizane"

@onready var _screen: Control = $Screen
@onready var _title: Label = %Title
@onready var _list: ItemList = %Items
@onready var _empty: Label = %EmptyLabel
@onready var _details: ScrollContainer = %Details
@onready var _item_name: Label = %ItemName
@onready var _description: Label = %ItemDescription
@onready var _icon: TextureRect = %ItemIcon
@onready var _equipped_label: Label = %EquippedLabel
@onready var _equip_button: Button = %EquipButton
@onready var _close_button: Button = %CloseButton

var _player: Player
var _items: Array[EquipmentItem] = []
var _selected: EquipmentItem


func _ready() -> void:
	_list.item_selected.connect(_select_item)
	_equip_button.pressed.connect(_equip_selected)
	_close_button.pressed.connect(close_inventory)
	_resolve_player.call_deferred()


func _resolve_player() -> void:
	if player_path.is_empty():
		return
	_player = get_node_or_null(player_path) as Player
	if _player == null:
		return
	_player.inventory.changed.connect(_refresh_items)
	_player.equipment.equipment_changed.connect(_refresh_items)


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"open_inventory"):
		if is_open():
			close_inventory()
		elif not open_inventory():
			return
		get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed(&"release_mouse"):
		close_inventory()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return is_instance_valid(_screen) and _screen.visible


func open_inventory() -> bool:
	if is_open() or not is_instance_valid(_player) or not _player.camera_rig.try_block_controls(self):
		return false
	_screen.show()
	_refresh_items()
	if not _items.is_empty():
		_list.grab_focus()
	return true


func close_inventory() -> void:
	if not is_open():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and _screen.is_ancestor_of(focused):
		focused.release_focus()
	_screen.hide()
	if is_instance_valid(_player):
		_player.camera_rig.release_control_block(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_items()


func _refresh_items() -> void:
	if not is_open() or not is_instance_valid(_player):
		return
	_title.text = tr("Inventory")
	_empty.text = tr("Inventory is empty.")
	_equip_button.text = tr("Equip")
	_close_button.text = tr("Close")
	_items = _player.inventory.get_items()
	_list.clear()
	for item in _items:
		_list.add_item(tr(item.display_name), item.hud_icon)
	var has_items := not _items.is_empty()
	_list.visible = has_items
	_empty.visible = not has_items
	_details.visible = has_items
	_equip_button.visible = has_items
	if has_items:
		var index := maxi(_items.find(_selected), 0)
		_list.select(index)
		_list.ensure_current_is_visible()
		_select_item(index)
	else:
		_selected = null
		_close_button.grab_focus()


func _select_item(index: int) -> void:
	if _selected != _items[index]:
		_details.scroll_vertical = 0
	_selected = _items[index]
	_item_name.text = tr(_selected.display_name)
	_description.visible = not _selected.description.is_empty()
	_description.text = tr(_selected.description) if _description.visible else ""
	_icon.texture = _selected.hud_icon
	_icon.visible = _icon.texture != null
	var equipped_item := _player.equipment.get_equipped_item(_selected.slot)
	var equipped := equipped_item != null and equipped_item.item_id == _selected.item_id
	_equipped_label.visible = equipped
	_equipped_label.text = tr("Equipped")
	var equip_had_focus := _equip_button.has_focus()
	_equip_button.disabled = equipped
	if equipped and equip_had_focus:
		_list.grab_focus()


func _equip_selected() -> void:
	if is_open() and is_instance_valid(_player) and _player.inventory.get_items().has(_selected):
		_player.equipment.equip(_selected)
