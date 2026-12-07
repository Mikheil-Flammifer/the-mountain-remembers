extends Control
## Lightweight vector gameplay HUD. Draw only on changes to vitals, equipment,
## bindings, language or viewport size; no textures, shaders or polling.

const Stats = preload("res://actors/components/player_stats.gd")
const Equipment = preload("res://actors/components/equipment_component.gd")
const InputLabels = preload("res://settings/input_labels.gd")

const IVORY := Color(0.94, 0.88, 0.76)
const GOLD := Color(0.72, 0.57, 0.34)
const BRONZE := Color(0.34, 0.26, 0.17)
const SHADOW := Color(0.05, 0.045, 0.035, 0.85)
const INSET := Color(0.10, 0.09, 0.075, 0.96)
const HEALTH := Color(0.64, 0.19, 0.17)
const HEALTH_LIGHT := Color(0.88, 0.41, 0.31)
const STAMINA := Color(0.37, 0.49, 0.25)
const STAMINA_LIGHT := Color(0.68, 0.74, 0.40)
const MUTED := Color(0.57, 0.53, 0.44)

var _stats: Stats
var _equipment: Equipment


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func set_actor(stats: Stats, equipment: Equipment) -> void:
	if is_instance_valid(_stats) and _stats.changed.is_connected(queue_redraw):
		_stats.changed.disconnect(queue_redraw)
	if is_instance_valid(_equipment) and _equipment.equipment_changed.is_connected(queue_redraw):
		_equipment.equipment_changed.disconnect(queue_redraw)
	_stats = stats
	_equipment = equipment
	if is_instance_valid(_stats):
		_stats.changed.connect(queue_redraw)
	if is_instance_valid(_equipment):
		_equipment.equipment_changed.connect(queue_redraw)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_stats):
		return
	_draw_vitals()
	_draw_equipment()


func _draw_vitals() -> void:
	var width := minf(320.0, maxf(160.0, size.x * 0.50 - 40.0))
	var x := 24.0
	# A restrained warm-metal frame with red ochre and olive pigments.
	_text(Vector2(x, 35), tr("Health"), 15, IVORY)
	_text(Vector2(x, 35), _vital_text(_stats.health, _stats.max_health()), 14, IVORY, width, HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(Rect2(x, 43, width, 17), _stats.health / _stats.max_health(), HEALTH, HEALTH_LIGHT)
	_text(Vector2(x, 78), tr("Stamina"), 14, IVORY)
	_text(Vector2(x, 78), _vital_text(_stats.stamina, _stats.max_stamina()), 13, IVORY, width, HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(Rect2(x, 85, width, 12), _stats.stamina / _stats.max_stamina(), STAMINA, STAMINA_LIGHT)
	var levels := tr("Health %d · Strength %d · Endurance %d") % [_stats.health_level, _stats.strength_level, _stats.endurance_level]
	_text(Vector2(x, 119), levels, 13, IVORY)
	# Small decorative finial; the pattern is abstract, not a historical claim.
	draw_line(Vector2(x, 126), Vector2(x + 34, 126), GOLD, 1.0, true)
	draw_line(Vector2(x + 42, 126), Vector2(x + width, 126), BRONZE, 1.0, true)
	_diamond(Vector2(x + 38, 126), 3.0, GOLD)


func _vital_text(current: float, maximum: float) -> String:
	return "%d / %d" % [ceili(current), roundi(maximum)]


func _bar(rect: Rect2, ratio: float, pigment: Color, highlight: Color) -> void:
	draw_rect(rect.grow(3.0), SHADOW)
	draw_rect(rect.grow(1.0), GOLD)
	draw_rect(rect, INSET)
	var inner := rect.grow(-2.0)
	var fill_width := inner.size.x * clampf(ratio, 0.0, 1.0)
	if fill_width > 0.0:
		var fill := Rect2(inner.position, Vector2(fill_width, inner.size.y))
		draw_rect(fill, pigment)
		draw_rect(Rect2(fill.position, Vector2(fill_width, 2)), highlight)
		draw_rect(Rect2(fill.position + Vector2(0, fill.size.y - 2), Vector2(fill_width, 2)), pigment.darkened(0.25))
	_diamond(Vector2(rect.position.x - 3, rect.get_center().y), 3.0, GOLD)
	_diamond(Vector2(rect.end.x + 3, rect.get_center().y), 3.0, GOLD)


func _draw_equipment() -> void:
	# Three round medallions: shield left, sword right, reserved slot above.
	var left := Vector2(64, size.y - 62)
	var right := Vector2(156, size.y - 62)
	var upper := Vector2(110, size.y - 138)
	var shield_id: StringName = get_equipped_id(&"left_hand")
	var sword_id: StringName = get_equipped_id(&"right_hand")
	var has_shield := not shield_id.is_empty()
	var has_sword := not sword_id.is_empty()
	_slot(upper, false)
	_diamond(upper, 9.0, MUTED)
	draw_circle(upper, 4.0, INSET, true, -1.0, true)
	_text(upper + Vector2(-45, 44), tr("Reserved"), 12, MUTED, 90, HORIZONTAL_ALIGNMENT_CENTER)
	_slot(left, has_shield)
	_slot(right, has_sword)
	_shield(left, has_shield, shield_id == &"khevsur_shield_dark")
	_sword(right, has_sword, sword_id == &"georgian_curved_sword")
	_text(left + Vector2(-45, 45), "%s · %s" % [InputLabels.key_label(&"toggle_shield"), tr("Shield")], 12, IVORY if has_shield else MUTED, 90, HORIZONTAL_ALIGNMENT_CENTER)
	_text(right + Vector2(-45, 45), "%s · %s" % [InputLabels.key_label(&"toggle_sword"), tr("Sword")], 12, IVORY if has_sword else MUTED, 90, HORIZONTAL_ALIGNMENT_CENTER)


func get_equipped_id(slot: StringName) -> StringName:
	if is_instance_valid(_equipment):
		var item := _equipment.get_equipped_item(slot)
		if item != null:
			return item.item_id
	return &""


func _slot(center: Vector2, active: bool) -> void:
	draw_circle(center + Vector2(0, 2), 34, SHADOW, true, -1.0, true)
	draw_circle(center, 31, GOLD if active else BRONZE, true, -1.0, true)
	draw_circle(center, 29, INSET, true, -1.0, true)
	draw_circle(center, 26, Color(0.16, 0.13, 0.10), true, -1.0, true)
	draw_arc(center, 27, 0, TAU, 48, BRONZE, 1.0, true)
	if active:
		draw_arc(center, 30, PI + 0.25, TAU - 0.25, 28, IVORY.darkened(0.18), 1.2, true)
		for angle: float in [0.0, PI * 0.5, PI, PI * 1.5]:
			_diamond(center + Vector2.from_angle(angle) * 30, 2.5, GOLD)


func _shield(center: Vector2, active: bool, dark_variant: bool) -> void:
	var rim := GOLD if active else MUTED.darkened(0.30)
	var face := Color(0.24, 0.23, 0.20) if dark_variant else Color(0.40, 0.28, 0.19)
	if not active:
		face = INSET
	draw_circle(center, 19, rim, true, -1.0, true)
	draw_circle(center, 16, face, true, -1.0, true)
	draw_arc(center, 13, 0, TAU, 40, rim.darkened(0.25), 1.0, true)
	draw_circle(center, 5, rim, true, -1.0, true)
	draw_circle(center - Vector2(1, 1), 2, IVORY if active else BRONZE, true, -1.0, true)
	for i in range(8):
		var rivet := center + Vector2.from_angle(i * TAU / 8.0) * 16.5
		draw_circle(rivet, 1.4, rim, true, -1.0, true)
	if not dark_variant:
		for angle: float in [0.0, PI * 0.5, PI, PI * 1.5]:
			draw_line(center + Vector2.from_angle(angle) * 6, center + Vector2.from_angle(angle) * 11, rim, 1.0, true)


func _sword(center: Vector2, active: bool, curved: bool) -> void:
	var steel := Color(0.75, 0.78, 0.73) if active else MUTED.darkened(0.35)
	var edge := IVORY if active else MUTED.darkened(0.22)
	var metal := GOLD if active else MUTED.darkened(0.35)
	draw_set_transform(center, 0.72)
	if curved:
		draw_colored_polygon(PackedVector2Array([Vector2(-3, 8), Vector2(-5, -7), Vector2(-1, -19), Vector2(6, -25), Vector2(3, -12), Vector2(3, 8)]), steel)
		draw_polyline(PackedVector2Array([Vector2(-3, 6), Vector2(-4, -7), Vector2(-1, -18), Vector2(6, -25)]), edge, 1.0, true)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-4, 8), Vector2(-4, -17), Vector2(0, -25), Vector2(4, -17), Vector2(4, 8)]), steel)
		draw_line(Vector2(0, 6), Vector2(0, -21), edge, 1.0, true)
	draw_line(Vector2(-8, 9), Vector2(8, 9), metal, 3.0, true)
	draw_line(Vector2(0, 11), Vector2(0, 20), Color(0.40, 0.26, 0.16) if active else BRONZE, 4.0, true)
	draw_circle(Vector2(0, 22), 3, metal, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _diamond(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0)]), color)


func _text(at: Vector2, value: String, font_size: int, color: Color, width: float = -1.0, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := get_theme_default_font()
	draw_string(font, at + Vector2(1, 2), value, alignment, width, font_size, SHADOW)
	draw_string(font, at, value, alignment, width, font_size, color)
