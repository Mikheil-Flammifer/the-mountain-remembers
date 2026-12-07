extends CanvasLayer
## Read-only, event-driven anatomy labels for the currently equipped weapon.
## This preview overlay does not capture input or add another inventory/modal.

const Terms = preload("res://localization/weapon_terms.gd")

@onready var panel: PanelContainer = $Panel
@onready var heading: Label = $Panel/Rows/Heading
@onready var weapon_name: Label = $Panel/Rows/WeaponName
@onready var part_rows: VBoxContainer = $Panel/Rows/Parts
@onready var hint: Label = $Panel/Rows/Hint

var _equipment: Node
var _camera: Node
var _requested_visible := false
var _story_mode: StringName = &""


func _ready() -> void:
	_resolve_actor.call_deferred()
	_refresh()


func _resolve_actor() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	_equipment = scene.get_node_or_null("Xizane/EquipmentComponent")
	_camera = scene.get_node_or_null("Xizane/CameraRig")
	if _equipment != null:
		_equipment.connect("equipment_changed", _refresh)
	var story := scene.get_node_or_null("StorySession")
	if story != null:
		story.connect("mode_changed", _on_story_mode_changed)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_weapon_details") and not event.is_echo():
		if is_instance_valid(_camera) and _camera.call("is_control_active"):
			_requested_visible = not _requested_visible
			_refresh()
			get_viewport().set_input_as_handled()


func _on_story_mode_changed(mode: StringName) -> void:
	_story_mode = mode
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	panel.visible = _requested_visible and _story_mode.is_empty()
	heading.text = tr("Weapon parts")
	hint.text = tr("F7 hides this panel")
	for child in part_rows.get_children():
		part_rows.remove_child(child)
		child.queue_free()
	var item: Resource = null
	if is_instance_valid(_equipment):
		item = _equipment.call("get_equipped_item", &"right_hand")
	weapon_name.text = tr("No weapon equipped") if item == null else tr(item.get("display_name"))
	if item == null:
		return
	var ids: PackedStringArray = item.get("part_ids")
	for part_id in ids:
		if not Terms.PART_LABELS.has(part_id):
			continue
		var label := Label.new()
		label.text = "• " + tr(Terms.PART_LABELS[part_id])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 17)
		part_rows.add_child(label)
