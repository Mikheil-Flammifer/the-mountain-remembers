extends Label3D
## Brief feedback from the rest point's interaction result.

const CREAM := Color(0.94, 0.89, 0.77)
const SAGE := Color(0.79, 0.87, 0.70)

@onready var _hide_timer: Timer = $HideTimer

var _outcome: StringName


func _ready() -> void:
	font = ThemeDB.fallback_font
	_hide_timer.timeout.connect(hide)
	var rest_point := get_parent()
	if rest_point != null and rest_point.has_signal(&"rest_feedback"):
		rest_point.connect(&"rest_feedback", _on_rest_feedback)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_refresh()


func _on_rest_feedback(outcome: StringName) -> void:
	_outcome = outcome
	_refresh()
	if text.is_empty():
		_hide_timer.stop()
		hide()
		return
	show()
	_hide_timer.start()


func _refresh() -> void:
	modulate = CREAM
	match _outcome:
		&"recovered":
			text = tr("Health and stamina restored")
			modulate = SAGE
		&"full":
			text = tr("Health and stamina are full")
		&"unavailable":
			text = tr("Rest is unavailable")
		_:
			text = ""
