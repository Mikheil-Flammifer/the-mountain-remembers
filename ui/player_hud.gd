extends Control
## Gameplay vitals and equipped-item portraits. Animates only while values settle
## or a shield impact is visible.

const Stats = preload("res://actors/components/player_stats.gd")
const Equipment = preload("res://actors/components/equipment_component.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const InputLabels = preload("res://settings/input_labels.gd")
const PAPER_SHEET: Texture2D = preload("res://assets/ui/vitals_paper.webp")
const SLOT_WELL: Texture2D = preload("res://assets/ui/equipment_paper.webp")
const EMPTY_SHIELD: Texture2D = preload("res://assets/ui/equipment/khevsur_shield_riveted.webp")
const EMPTY_SWORD: Texture2D = preload("res://assets/ui/equipment/georgian_straight_sword.webp")

const MARGIN := 26.0
const GEAR_SIZE := Vector2(260, 146)
const IMPACT_DURATION := 0.32
const INK := Color("382e23")
const SHADOW := Color(0.08, 0.06, 0.035, 0.35)
const RULE := Color("9b835c")
const MUTED := Color("77664b")
const HEALTH_INK := Color("823d31")
const STAMINA_INK := Color("42593c")
const GUARD_LIGHT := Color("55452a")
const GUARD_BREAK := Color("ad4935")

var _health_fill := _make_fill(Color("b65742"), Color("9e4435"), Color("84392e"))
var _stamina_fill := _make_fill(Color("738252"), Color("586e43"), Color("455b36"))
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
	var width := clampf(size.x * 0.36, 208.0, 340.0)
	var panel := Rect2(MARGIN, MARGIN, width, 98)
	_paper(panel)
	var row := Rect2(panel.position + Vector2(17, 13), Vector2(width - 34, 32))
	_draw_vital(row, tr("Health"), _stats.health, _stats.max_health(), _shown_health, _health_fill, HEALTH_INK)
	row.position.y += 38
	row.size.y = 28
	_draw_vital(row, tr("Stamina"), _stats.stamina, _stats.max_stamina(), _shown_stamina, _stamina_fill, STAMINA_INK)


func _draw_vital(row: Rect2, label: String, current: float, maximum: float, shown: float, fill: Texture2D, accent: Color) -> void:
	var baseline := row.position + Vector2(0, 12)
	var value := "%d / %d" % [ceili(current), roundi(maximum)]
	var value_width := get_theme_default_font().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	_text(baseline, label, 14, INK, row.size.x - value_width - 12)
	_text(baseline + Vector2(row.size.x - value_width, 0), value, 12, accent)

	var track := Rect2(row.position + Vector2(0, 19), row.size - Vector2(0, 19))
	draw_rect(track, Color(0.46, 0.35, 0.2, 0.17))
	draw_rect(track.grow(1), RULE, false, 1.0)
	var inner := track.grow(-1)
	var ratio := clampf(shown / maximum, 0.0, 1.0)
	var fill_width := inner.size.x * ratio
	if fill_width > 0.0:
		var fill_rect := Rect2(inner.position, Vector2(fill_width, inner.size.y))
		draw_texture_rect(fill, fill_rect, false)
		# The paper grain also shows through the pigment.
		draw_texture_rect(PAPER_SHEET, fill_rect, false, Color(1, 1, 1, 0.13))
	for fraction in [0.25, 0.5, 0.75]:
		var notch := Vector2(roundf(inner.position.x + inner.size.x * fraction) + 0.5, track.end.y)
		draw_line(notch, notch - Vector2(0, 2), Color(0.3, 0.23, 0.14, 0.4))


func _draw_equipment() -> void:
	var panel := Rect2(Vector2(MARGIN, size.y - MARGIN - GEAR_SIZE.y), GEAR_SIZE)
	var upper := panel.position + Vector2(130, -24)
	_paper_circle(upper, 33)
	draw_arc(upper, 19, 0, TAU, 56, Color(0.48, 0.39, 0.26, 0.42), 1, true)
	draw_line(upper - Vector2(6, 0), upper + Vector2(6, 0), MUTED, 1, true)
	_text(upper + Vector2(-29, 15), tr("Reserved"), 10, MUTED, 58, HORIZONTAL_ALIGNMENT_CENTER)
	_paper(panel)

	var shield := _get_item(&"left_hand")
	var sword := _get_item(&"right_hand")
	var left := panel.position + Vector2(66, 56)
	var right := panel.position + Vector2(194, 56)
	var guarding := shield != null and _stats.guarding

	_draw_slot(left, shield, EMPTY_SHIELD, &"left_hand", &"cycle_shield")
	_draw_slot(right, sword, EMPTY_SWORD, &"right_hand", &"cycle_sword")
	if guarding:
		draw_arc(left, 43.5, 0, TAU, 80, GUARD_LIGHT, 2.0, true)
	if _impact_flash > 0.0 and shield != null:
		var flash_color := GUARD_LIGHT if _last_block_succeeded else GUARD_BREAK
		flash_color.a = _impact_flash / IMPACT_DURATION
		draw_arc(left, 45.5, 0, TAU, 80, flash_color, 2.5, true)

	if shield != null:
		var hint := tr("%s Guard") % InputLabels.key_label(&"guard_shield")
		var rule := panel.position + Vector2(17, 122)
		draw_line(rule, rule + Vector2(panel.size.x - 34, 0), RULE)
		_text(rule + Vector2(0, 15), hint, 12, GUARD_LIGHT if guarding else MUTED, panel.size.x - 34, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_slot(center: Vector2, item: EquipmentItem, fallback: Texture2D, slot: StringName, action: StringName) -> void:
	var equipped := item != null
	_paper_circle(center, 45)
	var portrait := item.hud_icon if equipped else null
	var portrait_rect := Rect2(center - Vector2(40, 40), Vector2(80, 80))
	if portrait != null:
		var shadow := Rect2(portrait_rect.position + Vector2(1, 2), portrait_rect.size)
		draw_texture_rect(portrait, shadow, false, Color(0, 0, 0, 0.22))
		draw_texture_rect(portrait, portrait_rect, false)
	elif not equipped:
		draw_texture_rect(fallback, portrait_rect, false, Color(0.48, 0.42, 0.32, 0.3))
	_key_hint(center + Vector2(0, 36), InputLabels.key_label(action))
	_text(center + Vector2(-60, 58), _short_name(item, slot), 13, INK if equipped else MUTED, 120, HORIZONTAL_ALIGNMENT_CENTER)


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


func _paper(rect: Rect2) -> void:
	draw_texture_rect(PAPER_SHEET, Rect2(rect.position + Vector2(1, 3), rect.size), false, SHADOW)
	draw_texture_rect(PAPER_SHEET, rect, false)


func _paper_circle(center: Vector2, radius: float) -> void:
	var rect := Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2)
	draw_texture_rect(SLOT_WELL, Rect2(rect.position + Vector2(1, 2), rect.size), false, SHADOW)
	draw_texture_rect(SLOT_WELL, rect, false)


func _key_hint(center: Vector2, key: String) -> void:
	var arrow := key in ["Left", "Right"]
	var font := get_theme_default_font()
	var width := 25.0 if arrow else clampf(ceilf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 8, 19, 50)
	var rect := Rect2(center - Vector2(width * 0.5, 8), Vector2(width, 17))
	draw_rect(rect, Color("d9c9a7"))
	draw_rect(rect, RULE, false, 1.0)
	if arrow:
		var direction := -1.0 if key == "Left" else 1.0
		var tip := center + Vector2(direction * 6, 0)
		draw_line(center - Vector2(direction * 6, 0), tip, INK, 1.5, true)
		var head := PackedVector2Array([
			tip + Vector2(-direction * 4, -4), tip, tip + Vector2(-direction * 4, 4)
		])
		draw_polyline(head, INK, 1.5, true)
	else:
		_text(rect.position + Vector2(1, 12), key, 11, INK, width - 2, HORIZONTAL_ALIGNMENT_CENTER)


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
