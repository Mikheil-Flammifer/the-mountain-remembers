extends Label3D
## Overhead drill cues. The partner owns timing and outcomes.

const InputLabels = preload("res://settings/input_labels.gd")
const NEUTRAL := Color(0.94, 0.89, 0.77)
const WINDUP := Color(1.0, 0.74, 0.34)
const BLOCKED := Color(0.72, 0.90, 0.75)
const HIT := Color(1.0, 0.62, 0.50)

var _cue: StringName = &"ready"


func _ready() -> void:
	font = ThemeDB.fallback_font
	var partner := get_parent()
	if partner != null and partner.has_signal(&"cue_changed"):
		partner.connect(&"cue_changed", _on_cue_changed)
		var initial_cue: Variant = partner.get(&"cue")
		if initial_cue is StringName:
			_cue = initial_cue
	var settings := get_node_or_null("/root/GameSettings")
	if settings != null:
		settings.connect(&"bindings_changed", _refresh)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _on_cue_changed(cue_name: StringName) -> void:
	_cue = cue_name
	_refresh()


func _refresh() -> void:
	modulate = NEUTRAL
	match _cue:
		&"ready":
			text = tr("Shield drill")
		&"windup":
			text = tr("Hold %s to guard") % InputLabels.key_label(&"guard_shield")
			modulate = WINDUP
		&"blocked":
			text = tr("Blocked")
			modulate = BLOCKED
		&"hit":
			text = tr("Hit")
			modulate = HIT
		&"missed":
			text = tr("Missed")
		&"rest":
			text = tr("Rest before practicing")
		_:
			text = ""
