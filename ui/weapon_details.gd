extends CanvasLayer
## Read-only, event-driven anatomy labels for the currently equipped weapon.
## This preview overlay does not capture input or add another inventory/modal.

const Terms = preload("res://localization/weapon_terms.gd")
const CameraController = preload("res://actors/player/third_person_camera.gd")
const Player = preload("res://actors/player/player.gd")
const EquipmentComponent = preload("res://actors/components/equipment_component.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")

@export_node_path("CharacterBody3D") var player_path: NodePath = ^"../Xizane"

@onready var panel: PanelContainer = $Panel
@onready var heading: Label = $Panel/Rows/Heading
@onready var weapon_name: Label = $Panel/Rows/WeaponName
@onready var part_rows: VBoxContainer = $Panel/Rows/Parts
@onready var hint: Label = $Panel/Rows/Hint

var _equipment: EquipmentComponent
var _camera: CameraController
var _requested_visible := false


func _ready() -> void:
	_resolve_actor.call_deferred()
	_refresh()


func _resolve_actor() -> void:
	if player_path.is_empty():
		return
	var player := get_node_or_null(player_path) as Player
	if player == null:
		return
	_equipment = player.equipment
	_camera = player.camera_rig
	if _equipment != null:
		_equipment.equipment_changed.connect(_refresh)
	if _camera != null:
		_camera.events.modal_controls_changed.connect(_update_panel_visibility)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_weapon_details") and not event.is_echo():
		if is_instance_valid(_camera) and _camera.is_control_active():
			_requested_visible = not _requested_visible
			_update_panel_visibility(false)
			get_viewport().set_input_as_handled()


func _update_panel_visibility(blocked: bool) -> void:
	panel.visible = _requested_visible and not blocked


func _refresh() -> void:
	if not is_node_ready():
		return
	_update_panel_visibility(is_instance_valid(_camera) and _camera.is_modal_blocked())
	heading.text = tr("Weapon parts")
	hint.text = tr("F7 hides this panel")
	for child in part_rows.get_children():
		part_rows.remove_child(child)
		child.queue_free()
	var item: EquipmentItem
	if is_instance_valid(_equipment):
		item = _equipment.get_equipped_item(&"right_hand")
	weapon_name.text = tr("No weapon equipped") if item == null else tr(item.display_name)
	if item == null:
		return
	for part_id in item.part_ids:
		if not Terms.PART_LABELS.has(part_id):
			continue
		var label := Label.new()
		label.text = "• " + tr(Terms.PART_LABELS[part_id])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 17)
		part_rows.add_child(label)
