extends Control
## Gameplay vitals and equipped-item portraits. Animates only while values settle
## or a shield impact is visible.

const Stats = preload("res://actors/components/player_stats.gd")
const Equipment = preload("res://actors/components/equipment_component.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const EquipmentInventory = preload("res://gameplay/equipment_inventory.gd")
const ConsumableDefinition = preload("res://data/consumable_definition.gd")
const InputLabels = preload("res://settings/input_labels.gd")
const EMPTY_SHIELD: Texture2D = preload("res://assets/ui/equipment/khevsur_shield_riveted.webp")
const EMPTY_SWORD: Texture2D = preload("res://assets/ui/equipment/georgian_straight_sword.webp")

const MARGIN := 26.0
const IMPACT_DURATION := 0.32
const TEXT := Color("f1ece2")
const MUTED := Color("c1b7a7")
const OUTLINE := Color(0.85, 0.82, 0.75, 0.32)
const BACKDROP := Color(0.045, 0.047, 0.044, 0.84)
const GUARD_LIGHT := Color("ead6aa")
const GUARD_BREAK := Color("e18a72")
const HEALTH_COLOR := Color("c97062")
const STAMINA_COLOR := Color("a5bd83")

var _vitals_back := _panel_style()
var _stats: Stats
var _equipment: Equipment
var _inventory: EquipmentInventory
var _quick_item: ConsumableDefinition
var _shown_health: float = 0.0
var _shown_stamina: float = 0.0
var _impact_flash: float = 0.0
var _last_block_succeeded: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)


func set_actor(stats: Stats, equipment: Equipment, inventory: EquipmentInventory = null) -> void:
	if is_instance_valid(_stats):
		if _stats.changed.is_connected(_on_stats_changed):
			_stats.changed.disconnect(_on_stats_changed)
		if _stats.shield_impact.is_connected(_on_shield_impact):
			_stats.shield_impact.disconnect(_on_shield_impact)
	if is_instance_valid(_equipment) and _equipment.equipment_changed.is_connected(queue_redraw):
		_equipment.equipment_changed.disconnect(queue_redraw)
	if is_instance_valid(_inventory) and _inventory.changed.is_connected(_refresh_quick_item):
		_inventory.changed.disconnect(_refresh_quick_item)
	_stats = stats
	_equipment = equipment
	_inventory = inventory
	_impact_flash = 0.0
	if is_instance_valid(_stats):
		_shown_health = _stats.health
		_shown_stamina = _stats.stamina
		_stats.changed.connect(_on_stats_changed)
		_stats.shield_impact.connect(_on_shield_impact)
	if is_instance_valid(_equipment):
		_equipment.equipment_changed.connect(queue_redraw)
	if is_instance_valid(_inventory):
		_inventory.changed.connect(_refresh_quick_item)
	_refresh_quick_item()
	set_process(false)
	queue_redraw()


func _refresh_quick_item() -> void:
	var item: ConsumableDefinition = _inventory.get_quick_item() if is_instance_valid(_inventory) else null
	if item != _quick_item:
		_quick_item = item
		queue_redraw()


func _on_stats_changed() -> void:
	set_process(true)
	queue_redraw()


func _on_shield_impact(blocked: bool) -> void:
	_last_block_succeeded = blocked
	_impact_flash = IMPACT_DURATION
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_instance_valid(_stats):
		set_process(false)
		return
	_shown_health = move_toward(_shown_health, _stats.health, maxf(180.0, _stats.max_health() * 2.0) * delta)
	_shown_stamina = move_toward(_shown_stamina, _stats.stamina, maxf(180.0, _stats.max_stamina() * 2.0) * delta)
	_impact_flash = maxf(0.0, _impact_flash - delta)
	queue_redraw()
	if _shown_health == _stats.health and _shown_stamina == _stats.stamina and _impact_flash <= 0.0:
		set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_stats):
		return
	_draw_vitals()
	_draw_equipment()


func _draw_vitals() -> void:
	var width := clampf(size.x * 0.32, 210.0, 306.0)
	var panel := Rect2(MARGIN, MARGIN, width, 92)
	draw_style_box(_vitals_back, panel)
	var row := Rect2(panel.position + Vector2(16, 12), Vector2(width - 32, 29))
	_draw_vital(row, tr("Health"), _stats.health, _stats.max_health(), _shown_health, HEALTH_COLOR)
	row.position.y += 37
	_draw_vital(row, tr("Stamina"), _stats.stamina, _stats.max_stamina(), _shown_stamina, STAMINA_COLOR)


func _draw_vital(row: Rect2, label: String, current: float, maximum: float, shown: float, color: Color) -> void:
	var baseline := row.position + Vector2(0, 12)
	var value := "%d / %d" % [ceili(current), ceili(maximum)]
	var value_width := get_theme_default_font().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	_text(baseline, label, 13, TEXT, row.size.x - value_width - 10)
	_text(baseline + Vector2(row.size.x - value_width, 0), value, 12, MUTED)

	var track := Rect2(row.position + Vector2(0, 20), Vector2(row.size.x, 6))
	draw_rect(track, Color(1, 1, 1, 0.15))
	var fill_width := track.size.x * clampf(shown / maximum, 0.0, 1.0)
	if fill_width > 0:
		draw_rect(Rect2(track.position, Vector2(fill_width, track.size.y)), color)


func _draw_equipment() -> void:
	var left := Vector2(MARGIN + 43, size.y - MARGIN - 59)
	var right := left + Vector2(112, 0)
	var upper := (left + right) * 0.5 + Vector2(0, -72)
	var shield := _get_item(&"left_hand")
	var sword := _get_item(&"right_hand")
	var guarding := shield != null and _stats.guarding

	_draw_quick_slot(upper)
	_draw_slot(left, shield, EMPTY_SHIELD, &"left_hand", &"cycle_shield")
	_draw_slot(right, sword, EMPTY_SWORD, &"right_hand", &"cycle_sword")
	if guarding:
		draw_arc(left, 42, 0, TAU, 72, GUARD_LIGHT, 2.0, true)
	if _impact_flash > 0.0 and shield != null:
		var flash_color := GUARD_LIGHT if _last_block_succeeded else GUARD_BREAK
		flash_color.a = _impact_flash / IMPACT_DURATION
		draw_arc(left, 44, 0, TAU, 72, flash_color, 2.5, true)
	if shield != null:
		var hint := tr("%s Guard") % InputLabels.key_label(&"guard_shield")
		_text(left + Vector2(-51, -50), hint, 11, GUARD_LIGHT if guarding else TEXT, 102, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_quick_slot(center: Vector2) -> void:
	_circle(center, 24, _quick_item != null)
	if _quick_item == null:
		draw_line(center - Vector2(5, 0), center + Vector2(5, 0), MUTED, 1.0, true)
		return
	var key := InputLabels.key_label(&"use_quick_item")
	if _quick_item.hud_icon == null:
		_key_hint(center, key)
		return
	draw_texture_rect(_quick_item.hud_icon, Rect2(center - Vector2(20, 20), Vector2(40, 40)), false)
	_key_hint(center + Vector2(0, -24), key)


func _draw_slot(center: Vector2, item: EquipmentItem, fallback: Texture2D, slot: StringName, action: StringName) -> void:
	var equipped := item != null
	_circle(center, 40, equipped)
	var portrait := item.hud_icon if equipped else fallback
	var portrait_rect := Rect2(center - Vector2(36, 36), Vector2(72, 72))
	if portrait != null:
		var tint := Color.WHITE if equipped else Color(0.75, 0.75, 0.75, 0.23)
		draw_texture_rect(portrait, portrait_rect, false, tint)
	_key_hint(center + Vector2(0, 36), InputLabels.key_label(action))
	_text(center + Vector2(-54, 57), _short_name(item, slot), 12, TEXT if equipped else MUTED, 108, HORIZONTAL_ALIGNMENT_CENTER)


func _get_item(slot: StringName) -> EquipmentItem:
	if is_instance_valid(_equipment):
		return _equipment.get_equipped_item(slot)
	return null


func get_equipped_id(slot: StringName) -> StringName:
	var item := _get_item(slot)
	return item.item_id if item != null else &""


func get_equipped_icon(slot: StringName) -> Texture2D:
	var item := _get_item(slot)
	return item.hud_icon if item != null else null


func get_quick_item_id() -> StringName:
	return _quick_item.item_id if _quick_item != null else &""


func _short_name(item: EquipmentItem, slot: StringName) -> String:
	if item == null:
		return tr("Shield off") if slot == &"left_hand" else tr("Weapon off")
	match item.item_id:
		&"khevsur_shield_riveted":
			return tr("Riveted shield")
		&"khevsur_shield_dark":
			return tr("Dark shield")
		_:
			return tr(item.display_name)


func _circle(center: Vector2, radius: float, active: bool) -> void:
	draw_circle(center + Vector2(0, 2), radius + 1, Color(0, 0, 0, 0.25), true, -1, true)
	draw_circle(center, radius, BACKDROP, true, -1, true)
	var outline := OUTLINE if active else Color(0.85, 0.82, 0.75, 0.20)
	draw_arc(center, radius, 0, TAU, 72, outline, 1.0, true)


func _key_hint(center: Vector2, key: String) -> void:
	var arrow := key in ["Left", "Right"]
	var font := get_theme_default_font()
	var width := 23.0 if arrow else clampf(ceilf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 10, 20, 52)
	var rect := Rect2(center - Vector2(width * 0.5, 8), Vector2(width, 16))
	draw_style_box(_vitals_back, rect)
	if arrow:
		var direction := -1.0 if key == "Left" else 1.0
		var tip := center + Vector2(direction * 5, 0)
		draw_line(center - Vector2(direction * 5, 0), tip, TEXT, 1.3, true)
		var head := PackedVector2Array([
			tip + Vector2(-direction * 3, -3), tip, tip + Vector2(-direction * 3, 3)
		])
		draw_polyline(head, TEXT, 1.3, true)
	else:
		_text(rect.position + Vector2(1, 12), key, 11, TEXT, width - 2, HORIZONTAL_ALIGNMENT_CENTER)


func _text(at: Vector2, value: String, font_size: int, color: Color, width: float = -1.0, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := get_theme_default_font()
	var fitted := font_size
	if width > 0:
		while fitted > 9 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > width:
			fitted -= 1
	draw_string(font, at + Vector2(1, 1), value, alignment, width, fitted, Color(0, 0, 0, 0.75))
	draw_string(font, at, value, alignment, width, fitted, color)


static func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BACKDROP
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	return style
