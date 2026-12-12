extends Timer
## Keeps one recently released resource alive so Godot can reuse its cached copy.

var _retained: Resource


func _init() -> void:
	one_shot = true
	ignore_time_scale = true
	wait_time = 12.0


func _ready() -> void:
	timeout.connect(_release)


func retain(resource: Resource) -> void:
	_retained = resource
	start()


func _release() -> void:
	_retained = null
