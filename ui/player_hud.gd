extends Control
## Living Fresco gameplay HUD: compact enamel-style meters, bronze medallions,
## and item-specific illustrated icons. No per-frame work while fully settled.

const Stats = preload("res://actors/components/player_stats.gd")
const Equipment = preload("res://actors/components/equipment_component.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const InputLabels = preload("res://settings/input_labels.gd")
const MEDALLION: Texture2D = preload("res://assets/ui/equipment/medallion.svg")
const EMPTY_SHIELD: Texture2D = preload("res://assets/ui/equipment/khevsur_shield_riveted.svg")
const EMPTY_SWORD: Texture2D = preload("res://assets/ui/equipment/georgian_straight_sword.svg")

const IVORY := Color("f0e4ca")
const GOLD := Color("c6a570")
const DARK_GOLD := Color("725435")
const SHADOW := Color(0.045, 0.035, 0.025, 0.92)
const INSET := Color("211c17")
const HEALTH := Color("a34135")
const HEALTH_LIGHT := Color("e59471")
const STAMINA := Color("637d3f")
const STAMINA_LIGHT := Color("bdc987")
const MUTED := Color("b0a28a")
const GUARD_LIGHT := Color("e3d3a2")
const GUARD_BREAK := Color("e18566")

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
	# Actual values remain authoritative; the visual fills catch up smoothly.
	set_process(true)
	queue_redraw()


func _on_shield_impact(blocked: bool) -> void:
	_last_block_succeeded = blocked
	_impact_flash = 0.32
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
	var width := minf(324.0, maxf(170.0, size.x * 0.50 - 40.0))
	var x := 29.0
	# The dark shaped backplate keeps the text legible against warm limestone,
	# snow, and dark interiors without turning the HUD into a large black box.
	var panel := PackedVector2Array([
		Vector2(x - 13, 16), Vector2(x + width + 9, 16),
		Vector2(x + width + 16, 23), Vector2(x + width + 16, 126),
		Vector2(x + width + 9, 133), Vector2(x - 13, 133),
		Vector2(x - 20, 126), Vector2(x - 20, 23)
	])
	draw_colored_polygon(panel, Color(0.065, 0.05, 0.04, 0.78))
	var outline := panel.duplicate()
	outline.append(panel[0])
	draw_polyline(outline, DARK_GOLD, 1.0, true)
	draw_line(Vector2(x - 7, 18), Vector2(x + 35, 18), GOLD, 1.0, true)
	draw_line(Vector2(x + width - 35, 18), Vector2(x + width + 7, 18), GOLD, 1.0, true)

	_text(Vector2(x, 36), tr("Health"), 15, IVORY)
	_text(Vector2(x, 36), _vital_text(_stats.health, _stats.max_health()), 14, IVORY, width, HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(Rect2(x, 43, width, 17), _shown_health / _stats.max_health(), HEALTH, HEALTH_LIGHT)
	_text(Vector2(x, 78), tr("Stamina"), 14, IVORY)
	_text(Vector2(x, 78), _vital_text(_stats.stamina, _stats.max_stamina()), 13, IVORY, width, HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(Rect2(x, 84, width, 12), _shown_stamina / _stats.max_stamina(), STAMINA, STAMINA_LIGHT)
	var levels := tr("Health %d · Strength %d · Endurance %d") % [_stats.health_level, _stats.strength_level, _stats.endurance_level]
	_text(Vector2(x, 116), levels, 13, IVORY, width, HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(x, 125), Vector2(x + width * 0.5 - 8, 125), DARK_GOLD, 1.0, true)
	draw_line(Vector2(x + width * 0.5 + 8, 125), Vector2(x + width, 125), DARK_GOLD, 1.0, true)
	_diamond(Vector2(x + width * 0.5, 125), 3.0, GOLD)


func _vital_text(current: float, maximum: float) -> String:
	return "%d / %d" % [ceili(current), roundi(maximum)]


func _bar(rect: Rect2, ratio: float, pigment: Color, highlight: Color) -> void:
	draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size).grow(3.0), SHADOW)
	draw_rect(rect.grow(3.0), DARK_GOLD)
	draw_rect(rect.grow(2.0), GOLD)
	draw_rect(rect.grow(1.0), INSET)
	draw_rect(rect, Color("302a24"))
	var inner := rect.grow(-1.0)
	var fill_width := inner.size.x * clampf(ratio, 0.0, 1.0)
	if fill_width > 0.0:
		# Six broad painted tonal bands, not a runtime shader or animated texture.
		for i in range(6):
			var y := floorf(inner.size.y * i / 6.0)
			var bottom := floorf(inner.size.y * (i + 1) / 6.0)
			var tone := highlight.lerp(pigment, float(i) / 5.0).darkened(float(i) * 0.035)
			draw_rect(Rect2(inner.position + Vector2(0, y), Vector2(fill_width, bottom - y)), tone)
		draw_line(inner.position + Vector2(fill_width, 1), inner.position + Vector2(fill_width, inner.size.y - 1), highlight, 1.0, true)
	draw_line(rect.position + Vector2(0, -2), Vector2(rect.end.x, rect.position.y - 2), IVORY.darkened(0.18), 1.0, true)
	_diamond(Vector2(rect.position.x - 4, rect.get_center().y), 4.0, GOLD)
	_diamond(Vector2(rect.end.x + 4, rect.get_center().y), 4.0, GOLD)


func _draw_equipment() -> void:
	# Keep these anchored to the lower left, independent of viewport height.
	var left := Vector2(65, size.y - 77)
	var right := Vector2(173, size.y - 77)
	var upper := Vector2(119, size.y - 162)
	var shield := _get_item(&"left_hand")
	var sword := _get_item(&"right_hand")
	var has_shield := shield != null
	var has_sword := sword != null
	var guarding := has_shield and _stats.guarding

	draw_line(left + Vector2(30, -30), upper + Vector2(-16, 21), DARK_GOLD, 2.0, true)
	draw_line(right + Vector2(-30, -30), upper + Vector2(16, 21), DARK_GOLD, 2.0, true)
	_medallion(upper, 31, false, false)
	_diamond(upper, 10.0, MUTED.darkened(0.45))
	_diamond(upper, 5.0, INSET)
	_text(upper + Vector2(-45, -35), tr("Reserved"), 11, MUTED, 90, HORIZONTAL_ALIGNMENT_CENTER)

	_medallion(left, 47, has_shield, guarding)
	_medallion(right, 47, has_sword, false)
	_item_art(left, get_equipped_icon(&"left_hand"), EMPTY_SHIELD, has_shield)
	_item_art(right, get_equipped_icon(&"right_hand"), EMPTY_SWORD, has_sword)
	if _impact_flash > 0.0:
		var flash_color := GUARD_LIGHT if _last_block_succeeded else GUARD_BREAK
		flash_color.a = _impact_flash / 0.32
		draw_arc(left, 45, 0.0, TAU, 64, flash_color, 3.0, true)

	# Name the actual design, not just the equipment category.
	_text(left + Vector2(-52, 54), _short_name(shield, &"left_hand"), 12, IVORY if has_shield else MUTED, 104, HORIZONTAL_ALIGNMENT_CENTER)
	_text(right + Vector2(-52, 54), _short_name(sword, &"right_hand"), 12, IVORY if has_sword else MUTED, 104, HORIZONTAL_ALIGNMENT_CENTER)
	_key_hint(left + Vector2(0, 65), InputLabels.key_label(&"toggle_shield"))
	_key_hint(right + Vector2(0, 65), InputLabels.key_label(&"toggle_sword"))
	if has_shield:
		_text(Vector2(13, size.y - 133), tr("%s Guard") % InputLabels.key_label(&"guard_shield"), 11, GUARD_LIGHT if guarding else IVORY, 104, HORIZONTAL_ALIGNMENT_CENTER)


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


func _medallion(center: Vector2, radius: float, active: bool, guarding: bool) -> void:
	var tint := Color.WHITE if active else Color(0.67, 0.62, 0.53, 0.88)
	draw_texture_rect(MEDALLION, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, tint)
	if guarding:
		draw_arc(center, radius - 2.0, 0.0, TAU, 64, GUARD_LIGHT, 2.5, true)


func _item_art(center: Vector2, icon: Texture2D, fallback: Texture2D, active: bool) -> void:
	var texture := icon if icon != null else fallback
	var tint := Color.WHITE if active else Color(0.55, 0.48, 0.38, 0.31)
	draw_texture_rect(texture, Rect2(center - Vector2(42, 42), Vector2(84, 84)), false, tint)


func _key_hint(center: Vector2, key: String) -> void:
	var font := get_theme_default_font()
	var width := maxf(19.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 8.0)
	var rect := Rect2(center - Vector2(width * 0.5, 7), Vector2(width, 15))
	draw_rect(rect, SHADOW)
	draw_rect(rect, DARK_GOLD, false, 1.0)
	_text(rect.position + Vector2(0, 11), key, 10, IVORY, width, HORIZONTAL_ALIGNMENT_CENTER)


func _diamond(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0)]), color)


func _text(at: Vector2, value: String, font_size: int, color: Color, width: float = -1.0, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := get_theme_default_font()
	var fitted := font_size
	if width > 0:
		while fitted > 9 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > width:
			fitted -= 1
	draw_string(font, at + Vector2(1, 2), value, alignment, width, fitted, SHADOW)
	draw_string(font, at, value, alignment, width, fitted, color)
