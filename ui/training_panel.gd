extends PanelContainer
## Displays training rewards and spends points through story progress.

const ATTRIBUTES: Array[StringName] = [&"health", &"strength", &"endurance"]

@onready var _points_label: Label = %PointsLabel
@onready var _explanation: Label = %Explanation
@onready var _names: Array[Label] = [%HealthName, %StrengthName, %EnduranceName]
@onready var _levels: Array[Label] = [%HealthLevel, %StrengthLevel, %EnduranceLevel]
@onready var _effects: Array[Label] = [%HealthEffect, %StrengthEffect, %EnduranceEffect]
@onready var _upgrades: Array[Button] = [%UpgradeHealth, %UpgradeStrength, %UpgradeEndurance]

var _stats: Node
var _progress: Node


func _ready() -> void:
	for index in ATTRIBUTES.size():
		_upgrades[index].pressed.connect(_upgrade.bind(ATTRIBUTES[index]))
	visibility_changed.connect(_refresh)
	_refresh()


func bind_player(stats: Node, progress: Node) -> void:
	if is_instance_valid(_progress):
		_progress.disconnect(&"training_changed", _refresh)
	_stats = stats
	_progress = progress
	if is_instance_valid(_progress):
		# PlayerSave applies the new levels to Stats through the same signal.
		_progress.connect(&"training_changed", _refresh, CONNECT_DEFERRED)
	_refresh()


func focus_first_action() -> void:
	for button in _upgrades:
		if button.is_visible_in_tree() and not button.disabled:
			button.grab_focus()
			return


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh()


func _refresh() -> void:
	if not is_node_ready() or not is_visible_in_tree():
		return
	var has_progress := is_instance_valid(_progress)
	var points := int(_progress.call("get_training_points")) if has_progress else 0
	var levels: Dictionary = _progress.call("get_training_levels") if has_progress else {}
	var can_upgrade := points > 0 and is_instance_valid(_stats)
	_points_label.text = tr("Available points  ·  %d") % points
	_explanation.text = tr("Each new journal discovery earns one point. Spend one point to raise an attribute.")
	_names[0].text = tr("Health")
	_names[1].text = tr("Strength")
	_names[2].text = tr("Endurance")
	_effects[0].text = tr("Maximum health %s") % _stat_value(&"max_health")
	_effects[1].text = tr("Sword damage ×%s") % _stat_value(&"strength_multiplier")
	_effects[2].text = tr("Maximum stamina %s") % _stat_value(&"max_stamina")
	var focused := get_viewport().gui_get_focus_owner()
	for index in ATTRIBUTES.size():
		_levels[index].text = tr("Level %d") % int(levels.get(String(ATTRIBUTES[index]), 1))
		var button := _upgrades[index]
		button.text = tr("Upgrade")
		button.disabled = not can_upgrade
		button.focus_mode = Control.FOCUS_ALL if can_upgrade else Control.FOCUS_NONE
	if not can_upgrade and focused in _upgrades:
		var next := focused.find_next_valid_focus()
		if next != null:
			next.grab_focus()


func _stat_value(method: StringName) -> String:
	if not is_instance_valid(_stats):
		return "—"
	return String.num(float(_stats.call(method)), 2).trim_suffix(".0")


func _upgrade(attribute: StringName) -> void:
	if is_visible_in_tree() and is_instance_valid(_progress):
		_progress.call("spend_training_point", attribute)
