extends CanvasLayer
## Browse carried equipment and attributes while the camera controls are blocked.

const Player = preload("res://actors/player/player.gd")
const StoryProgress = preload("res://story/story_progress.gd")
const TrainingPanel = preload("res://ui/training_panel.gd")
const ItemDefinition = preload("res://data/item_definition.gd")
const ConsumableDefinition = preload("res://data/consumable_definition.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const EquipmentComponent = preload("res://actors/components/equipment_component.gd")
const WeaponDefinition = preload("res://data/weapon_definition.gd")
const ShieldDefinition = preload("res://data/shield_definition.gd")
const ArmorDefinition = preload("res://data/armor_definition.gd")
const CATEGORY_LABELS: Dictionary[StringName, String] = {
	&"all": "All",
	&"weapons": "Weapons",
	&"shields": "Shields",
	&"garments": "Garments",
	&"headgear": "Helmets & hats",
	&"trousers": "Trousers",
	&"items": "Items",
}

@export_node_path("CharacterBody3D") var player_path: NodePath = ^"../Xizane"

@onready var _screen: Control = $Screen
@onready var _title: Label = %Title
@onready var _attributes_button: Button = %AttributesButton
@onready var _gear_content: Control = %GearContent
@onready var _training_panel: TrainingPanel = %TrainingPanel
@onready var _categories: VBoxContainer = %Categories
@onready var _list: ItemList = %Items
@onready var _empty: Label = %EmptyLabel
@onready var _inspector: PanelContainer = %Inspector
@onready var _details: ScrollContainer = %Details
@onready var _item_name: Label = %ItemName
@onready var _description: Label = %ItemDescription
@onready var _icon: TextureRect = %ItemIcon
@onready var _equip_button: Button = %EquipButton
@onready var _close_button: Button = %CloseButton

var _player: Player
var _progress: StoryProgress
var _items: Array[ItemDefinition] = []
var _selected: ItemDefinition
var _category: StringName = &"all"
var _category_buttons: Dictionary[StringName, Button] = {}
var _suspended_viewport: Viewport


func _ready() -> void:
	_build_categories()
	_attributes_button.hide()
	_attributes_button.pressed.connect(_toggle_attributes)
	_list.item_selected.connect(_select_item)
	_equip_button.pressed.connect(_equip_selected)
	_close_button.pressed.connect(close_inventory)
	_resolve_player.call_deferred()


func _build_categories() -> void:
	var group := ButtonGroup.new()
	for id in CATEGORY_LABELS:
		var button := Button.new()
		button.name = String(id).capitalize().replace(" ", "") + "Category"
		button.text = tr(CATEGORY_LABELS[id])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 36.0
		button.focus_mode = Control.FOCUS_ALL
		button.toggle_mode = true
		button.button_group = group
		button.set_pressed_no_signal(id == _category)
		button.pressed.connect(select_category.bind(id))
		_categories.add_child(button)
		_category_buttons[id] = button


func _resolve_player() -> void:
	if player_path.is_empty():
		return
	_player = get_node_or_null(player_path) as Player
	if _player == null:
		return
	_player.inventory.changed.connect(_refresh_items)
	_player.equipment.equipment_changed.connect(_refresh_items)
	_progress = get_node_or_null(^"../StoryProgress") as StoryProgress
	if _progress != null:
		_training_panel.bind_player(_player.stats, _progress)
		_attributes_button.show()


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
	var viewport := get_viewport()
	if not viewport.disable_3d:
		# The opaque inventory covers the world. Let the viewport draw only the UI.
		_suspended_viewport = viewport
		viewport.disable_3d = true
	_screen.show()
	show_inventory()
	return true


func show_attributes() -> bool:
	if not is_open() or not is_instance_valid(_progress):
		return false
	_gear_content.hide()
	_training_panel.show()
	_refresh_header()
	_attributes_button.grab_focus()
	_training_panel.focus_first_action()
	return true


func show_inventory() -> void:
	if not is_open():
		return
	_training_panel.hide()
	_gear_content.show()
	_refresh_header()
	_refresh_items()
	if _items.is_empty():
		_category_buttons[_category].grab_focus()
	else:
		_list.grab_focus()


func is_showing_attributes() -> bool:
	return is_open() and _training_panel.visible


func _toggle_attributes() -> void:
	if is_showing_attributes():
		show_inventory()
	else:
		show_attributes()


func close_inventory() -> void:
	if not is_open():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and _screen.is_ancestor_of(focused):
		focused.release_focus()
	_screen.hide()
	_resume_world_rendering()
	if is_instance_valid(_player):
		_player.camera_rig.release_control_block(self)


func _exit_tree() -> void:
	_resume_world_rendering()


func _resume_world_rendering() -> void:
	if is_instance_valid(_suspended_viewport):
		_suspended_viewport.disable_3d = false
	_suspended_viewport = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and is_open():
		_refresh_header()
		_refresh_items()


func select_category(id: StringName) -> bool:
	if not CATEGORY_LABELS.has(id):
		return false
	if _category == id:
		return true
	_category = id
	_selected = null
	if is_node_ready():
		_details.scroll_vertical = 0
		_list.get_v_scroll_bar().value = 0.0
	_refresh_items()
	return true


func get_category() -> StringName:
	return _category


func _refresh_header() -> void:
	var showing_attributes := is_showing_attributes()
	_title.text = tr("Attributes") if showing_attributes else tr("Inventory")
	_attributes_button.text = tr("Inventory") if showing_attributes else tr("Attributes")
	_close_button.text = tr("Close")


func _refresh_items() -> void:
	if not is_open() or is_showing_attributes() or not is_instance_valid(_player):
		return
	_empty.text = tr("No items carried.") if _category in [&"all", &"items"] else tr("No equipment in this category.")
	for id in _category_buttons:
		var button := _category_buttons[id]
		button.text = tr(CATEGORY_LABELS[id])
		button.set_pressed_no_signal(id == _category)
	var focused := get_viewport().gui_get_focus_owner()
	var selected_id: StringName = _selected.item_id if _selected != null else &""
	var selected_index := 0
	_items.clear()
	_list.clear()
	for item in _player.inventory.get_carried_items():
		if _category != &"all" and _item_category(item) != _category:
			continue
		var index := _items.size()
		_items.append(item)
		var item_name := tr(item.display_name)
		var caption := item_name if item.inventory_label.is_empty() else tr(item.inventory_label)
		_list.add_item(caption, item.hud_icon)
		_list.set_item_metadata(index, item.item_id)
		_list.set_item_tooltip(index, item_name)
		if item.item_id == selected_id:
			selected_index = index
	var has_items := not _items.is_empty()
	_list.visible = has_items
	_empty.visible = not has_items
	_inspector.visible = has_items
	_details.visible = has_items
	if has_items:
		_list.select(selected_index)
		_list.ensure_current_is_visible()
		_select_item(selected_index)
	else:
		_selected = null
		_equip_button.hide()
		_item_name.text = ""
		_description.text = ""
		_icon.texture = null
		if focused == _list or (focused != null and _inspector.is_ancestor_of(focused)):
			_category_buttons[_category].grab_focus()


func _select_item(index: int) -> void:
	if index < 0 or index >= _items.size():
		return
	if _selected == null or _selected.item_id != _items[index].item_id:
		_details.scroll_vertical = 0
	_selected = _items[index]
	_item_name.text = tr(_selected.display_name)
	var description := tr(_selected.description) if not _selected.description.is_empty() else ""
	var consumable := _selected as ConsumableDefinition
	if consumable != null and is_finite(consumable.heal_amount) and consumable.heal_amount > 0.0:
		if not description.is_empty():
			description += "\n\n"
		description += tr("Restores up to %s health when used.") % String.num(consumable.heal_amount, 1).trim_suffix(".0")
	_description.text = description
	_description.visible = not description.is_empty()
	_icon.texture = _selected.hud_icon
	_icon.visible = _icon.texture != null
	var gear := _get_equippable(_selected)
	var equipped_item: EquipmentItem = _player.equipment.get_equipped_item(gear.slot) if gear != null else null
	var equipped := equipped_item != null and equipped_item.item_id == _selected.item_id
	var equip_had_focus := _equip_button.has_focus()
	_equip_button.text = tr("Equipped") if equipped else tr("Equip")
	_equip_button.visible = gear != null
	_equip_button.disabled = equipped
	if equip_had_focus and (equipped or gear == null):
		_list.grab_focus()


func _equip_selected() -> void:
	var gear := _get_equippable(_selected)
	if is_open() and not is_showing_attributes() and is_instance_valid(_player) and gear != null \
		and _player.inventory.get_items().has(gear):
		_player.equipment.equip(gear)


func _get_equippable(item: ItemDefinition) -> EquipmentItem:
	var gear := item as EquipmentItem
	if gear == null or not EquipmentComponent.SLOTS.has(gear.slot) or gear.visual_scene == null \
		or not gear.visual_scene.can_instantiate():
		return null
	return gear


func _item_category(item: ItemDefinition) -> StringName:
	var gear := item as EquipmentItem
	if gear == null:
		return &"items"
	match gear.slot:
		&"right_hand":
			return &"weapons"
		&"left_hand":
			return &"shields"
		&"head":
			return &"headgear"
		&"trousers", &"pants", &"legs", &"legwear", &"lower_body", &"lower_legs":
			return &"trousers"
		&"garment", &"torso", &"body", &"armor", &"armour", &"foot", &"feet", &"footwear", &"boots", &"shoes":
			return &"garments"
	if gear is WeaponDefinition:
		return &"weapons"
	if gear is ShieldDefinition:
		return &"shields"
	if gear is ArmorDefinition:
		return &"garments"
	return &"items"
