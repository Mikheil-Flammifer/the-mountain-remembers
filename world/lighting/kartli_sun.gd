extends DirectionalLight3D
## Keep nearby sun shadows within the Compatibility performance budget.

const PERFORMANCE_SHADOW_DISTANCE := 40.0

@onready var _authored_mode := directional_shadow_mode
@onready var _authored_distance := directional_shadow_max_distance
@onready var _settings := get_node_or_null("/root/GameSettings")


func _ready() -> void:
	if _settings == null or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return
	_settings.graphics_profile_changed.connect(_apply_shadow_profile)
	_apply_shadow_profile()


func _apply_shadow_profile() -> void:
	if _settings.performance_graphics:
		directional_shadow_mode = SHADOW_ORTHOGONAL
		directional_shadow_max_distance = minf(_authored_distance, PERFORMANCE_SHADOW_DISTANCE)
	else:
		directional_shadow_mode = _authored_mode
		directional_shadow_max_distance = _authored_distance
