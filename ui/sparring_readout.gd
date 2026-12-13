extends Label3D
## Shows the sparring partner's current cue and health during a bout.

const InputLabels = preload("res://settings/input_labels.gd")
const Health = preload("res://components/health_component.gd")
const SparringPartner = preload("res://scenes/gameplay/sparring_partner.gd")
const CREAM := Color(0.94, 0.89, 0.77)
const BRASS := Color(1.0, 0.74, 0.34)
const SAGE := Color(0.72, 0.90, 0.75)
const TERRACOTTA := Color(1.0, 0.62, 0.50)

@onready var _health_label: Label3D = $OpponentHealth

var _partner: Node
var _health: Health
var _cue: StringName = &"ready"


func _ready() -> void:
	font = ThemeDB.fallback_font
	_health_label.font = font
	_partner = get_parent()
	if _partner != null:
		if _partner.has_signal(&"cue_changed"):
			_partner.connect(&"cue_changed", _on_cue_changed)
			var initial_cue: Variant = _partner.get(&"cue")
			if initial_cue is StringName:
				_cue = initial_cue
		_health = _partner.get_node_or_null(^"HealthComponent") as Health
		if _health != null:
			_health.changed.connect(_refresh_health)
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
	modulate = CREAM
	match _cue:
		&"ready":
			text = tr("Sparring")
		&"approach":
			text = tr("Move closer")
		&"active":
			text = _attack_hint()
		&"windup":
			text = "%s\n%s" % [tr("Quick strike"), tr("Interrupt %s  ·  Guard %s  ·  Evade %s") % [
				InputLabels.key_label(&"light_attack"), InputLabels.key_label(&"guard_shield"), InputLabels.key_label(&"evade")]]
			modulate = BRASS
		&"heavy_windup":
			text = "%s\n%s" % [tr("Heavy strike"), tr("Evade %s  ·  Guard %s (%d stamina)") % [
				InputLabels.key_label(&"evade"), InputLabels.key_label(&"guard_shield"), SparringPartner.HEAVY_GUARD_COST]]
			modulate = TERRACOTTA
		&"blocked":
			text = "%s  ·  %s" % [tr("Blocked"), _attack_hint()]
			modulate = SAGE
		&"interrupted":
			text = "%s  ·  %s" % [tr("Interrupted"), _attack_hint()]
			modulate = SAGE
		&"hit":
			text = "%s  ·  %s" % [tr("Hit"), _attack_hint()]
			modulate = TERRACOTTA
		&"missed":
			text = "%s  ·  %s" % [tr("Missed"), _attack_hint()]
		&"won":
			text = tr("You won")
			modulate = SAGE
		&"lost":
			text = tr("You lost")
			modulate = TERRACOTTA
		&"ended":
			text = tr("Bout ended")
		&"rest":
			text = tr("Rest before practicing")
		_:
			text = ""
	_refresh_health()


func _attack_hint() -> String:
	return tr("Attack %s") % InputLabels.key_label(&"light_attack")


func _refresh_health() -> void:
	_health_label.visible = is_instance_valid(_health) and is_instance_valid(_partner) \
		and _partner.has_method(&"is_bout_active") and _partner.call(&"is_bout_active")
	if _health_label.visible:
		_health_label.text = "%d / %d" % [ceili(_health.current_health), ceili(_health.max_health)]
