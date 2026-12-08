extends Control
## Gameplay vitals and equipped-item portraits. Animates only while values settle
## or a shield impact is visible.

const Stats = preload("res://actors/components/player_stats.gd")
const Equipment = preload("res://actors/components/equipment_component.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const InputLabels = preload("res://settings/input_labels.gd")
const SLOT_WELL: Texture2D = preload("res://assets/ui/equipment/slot_well.svg")
const EMPTY_SHIELD: Texture2D = preload("res://assets/ui/equipment/khevsur_shield_riveted.webp")
const EMPTY_SWORD: Texture2D = preload("res://assets/ui/equipment/georgian_straight_sword.webp")

const MARGIN := 26.0
const GEAR_SIZE := Vector2(244, 141)
const IMPACT_DURATION := 0.32
const INK := Color(0.066, 0.067, 0.062, 0.93)
const SHADOW := Color(0.025, 0.023, 0.02, 0.74)
const BRONZE := Color("74634b")
const RULE := Color("463e33")
const PAPER := Color("f4e9d6")
const MUTED := Color("beb5a5")
const HEALTH_LIGHT := Color("eda98e")
const STAMINA_LIGHT := Color("b8d3a6")
const GUARD_LIGHT := Color("eaca89")
const GUARD_BREAK := Color("ed947b")

var _health_fill := _make_fill(HEALTH_LIGHT, Color("b25344"), Color("7c322e"))
var _stamina_fill := _make_fill(STAMINA_LIGHT, Color("648e64"), Color("36573e"))
var _stats: Stats
var _equipment: Equipment
var _shown_health: float = 0.0
var _shown_stamina: float = 0.0
var _impact_flash: float = 0.0
var _last_block_succeeded: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)


func set_actor(stats: Stats, equipment: Equipment) -> void:
	if is_instance_valid(_stats):
		if _stats.changed.is_connected(_on_stats_changed):
			_stats.changed.disconnect(_on_stats_changed)
		if _stats.shield_impact.is_connected(_on_shield_impact):
			_stats.shield_impact.disconnect(_on_shield_impact)
	if is_instance_valid(_equipment) and _equipment.equipment_changed.is_connected(queue_redraw):
		_equipment.equipment_changed.disconnect(queue_redraw)
	_stats = stats
	_equipment = equipment
	_impact_flash = 0.0
	if is_instance_valid(_stats):
		_shown_health = _stats.health
		_shown_stamina = _stats.stamina
		_stats.changed.connect(_on_stats_changed)
		_stats.shield_impact.connect(_on_shield_impact)
	if is_instance_valid(_equipment):
		_equipment.equipment_changed.connect(queue_redraw)
	set_process(false)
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
	var width := clampf(size.x * 0.36, 208.0, 316.0)
	var panel := Rect2(MARGIN, MARGIN, width, 116)
	_draw_panel(panel)
	var row := Rect2(panel.position + Vector2(14, 12), Vector2(width - 28, 33))
	_draw_vital(row, tr("Health"), _stats.health, _stats.max_health(), _shown_health, _health_fill, HEALTH_LIGHT)
	row.position.y += 37
	row.size.y = 29
	_draw_vital(row, tr("Stamina"), _stats.stamina, _stats.max_stamina(), _shown_stamina, _stamina_fill, STAMINA_LIGHT)

	var levels := tr("Health %d · Strength %d · Endurance %d") % [_stats.health_level, _stats.strength_level, _stats.endurance_level]
	var divider := Vector2(row.position.x, panel.position.y + 90)
	draw_line(divider, divider + Vector2(row.size.x, 0), RULE)
	_text(divider + Vector2(0, 17), levels, 12, MUTED, row.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_vital(row: Rect2, label: String, current: float, maximum: float, shown: float, fill: Texture2D, accent: Color) -> void:
	var baseline := row.position + Vector2(0, 12)
	var value := "%d / %d" % [ceili(current), roundi(maximum)]
	var value_width := get_theme_default_font().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	_text(baseline, label, 14, PAPER, row.size.x - value_width - 12)
	_text(baseline + Vector2(row.size.x - value_width, 0), value, 13, accent)

	var track := Rect2(row.position + Vector2(0, 20), row.size - Vector2(0, 20))
	draw_rect(track.grow(1), RULE)
	draw_rect(track, Color("10110f"))
	draw_line(track.position + Vector2(0, 1), Vector2(track.end.x, track.position.y + 1), Color("242622"))
	var inner := track.grow(-2)
	var ratio := clampf(shown / maximum, 0.0, 1.0)
	var fill_width := inner.size.x * ratio
	if fill_width > 0.0:
		draw_texture_rect(fill, Rect2(inner.position, Vector2(fill_width, inner.size.y)), false)
		if ratio < 1.0:
			draw_rect(Rect2(Vector2(inner.position.x + fill_width - minf(1, fill_width), inner.position.y),
				Vector2(minf(1, fill_width), inner.size.y)), accent)
	for fraction in [0.25, 0.5, 0.75]:
		var notch := Vector2(roundf(inner.position.x + inner.size.x * fraction) + 0.5, track.end.y)
		draw_line(notch, notch - Vector2(0, 3), Color(0.08, 0.075, 0.065, 0.64))


func _draw_equipment() -> void:
	var panel := Rect2(Vector2(MARGIN, size.y - MARGIN - GEAR_SIZE.y), GEAR_SIZE)
	_draw_panel(panel)
	var shield := _get_item(&"left_hand")
	var sword := _get_item(&"right_hand")
	var left := panel.position + Vector2(61, 53)
	var right := panel.position + Vector2(183, 53)
	var guarding := shield != null and _stats.guarding
	var divider := panel.position + Vector2(GEAR_SIZE.x * 0.5, 15)
	draw_line(divider, divider + Vector2(0, 95), RULE)

	_draw_slot(left, shield, EMPTY_SHIELD, &"left_hand", &"toggle_shield")
	_draw_slot(right, sword, EMPTY_SWORD, &"right_hand", &"toggle_sword")
	if guarding:
		draw_arc(left, 43.5, 0, TAU, 80, GUARD_LIGHT, 1.5, true)
	if _impact_flash > 0.0 and shield != null:
		var flash_color := GUARD_LIGHT if _last_block_succeeded else GUARD_BREAK
		flash_color.a = _impact_flash / IMPACT_DURATION
		draw_arc(left, 45.5, 0, TAU, 80, flash_color, 2.0, true)

	if shield != null:
		var hint := tr("%s Guard") % InputLabels.key_label(&"guard_shield")
		var rule := panel.position + Vector2(14, 118)
		draw_line(rule, rule + Vector2(panel.size.x - 28, 0), RULE)
		_text(rule + Vector2(0, 16), hint, 12, GUARD_LIGHT if guarding else MUTED, panel.size.x - 28, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_slot(center: Vector2, item: EquipmentItem, fallback: Texture2D, slot: StringName, action: StringName) -> void:
	var equipped := item != null
	var tint := Color.WHITE if equipped else Color(0.66, 0.64, 0.59, 1)
	draw_texture_rect(SLOT_WELL, Rect2(center - Vector2(45, 45), Vector2(90, 90)), false, tint)
	var portrait := item.hud_icon if equipped else null
	var portrait_rect := Rect2(center - Vector2(40, 40), Vector2(80, 80))
	if portrait != null:
		var shadow := Rect2(portrait_rect.position + Vector2(1, 2), portrait_rect.size)
		draw_texture_rect(portrait, shadow, false, Color(0, 0, 0, 0.54))
		draw_texture_rect(portrait, portrait_rect, false)
	elif not equipped:
		draw_texture_rect(fallback, portrait_rect, false, Color(0.68, 0.64, 0.56, 0.24))
	_key_hint(center + Vector2(33, 31), InputLabels.key_label(action))
	_text(center + Vector2(-58, 58), _short_name(item, slot), 13, PAPER if equipped else MUTED, 116, HORIZONTAL_ALIGNMENT_CENTER)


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


func _draw_panel(rect: Rect2) -> void:
	var start := rect.position
	var end := rect.end
	const CUT := 7.0
	var edge := PackedVector2Array([
		start + Vector2(CUT, 0), Vector2(end.x - CUT, start.y),
		Vector2(end.x, start.y + CUT), Vector2(end.x, end.y - CUT),
		end - Vector2(CUT, 0), Vector2(start.x + CUT, end.y),
		Vector2(start.x, end.y - CUT), start + Vector2(0, CUT),
	])
	var shadow := edge.duplicate()
	for i in range(shadow.size()):
		shadow[i].y += 3.0
	draw_colored_polygon(shadow, SHADOW)
	draw_colored_polygon(edge, INK)
	edge.append(edge[0])
	draw_polyline(edge, RULE, 1.0, true)
	draw_line(start + Vector2(CUT, 0), Vector2(end.x - CUT, start.y), BRONZE, 1.0, true)
	draw_line(start + Vector2(1, CUT + 1), start + Vector2(1, 27), BRONZE, 1.0, true)


func _key_hint(center: Vector2, key: String) -> void:
	var font := get_theme_default_font()
	var width := clampf(ceilf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 8, 19, 50)
	var rect := Rect2(center - Vector2(width * 0.5, 8), Vector2(width, 17))
	draw_rect(rect, Color("151510"))
	draw_rect(rect, BRONZE, false, 1.0)
	_text(rect.position + Vector2(1, 12), key, 11, PAPER, width - 2, HORIZONTAL_ALIGNMENT_CENTER)


func _text(at: Vector2, value: String, font_size: int, color: Color, width: float = -1.0, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := get_theme_default_font()
	var fitted := font_size
	if width > 0:
		while fitted > 9 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > width:
			fitted -= 1
	draw_string(font, at, value, alignment, width, fitted, color)


static func _make_fill(highlight: Color, middle: Color, base: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([highlight, middle, base])
	var texture := GradientTexture2D.new()
	texture.width = 2
	texture.height = 32
	texture.gradient = gradient
	texture.fill_to = Vector2(0, 1)
	return texture
