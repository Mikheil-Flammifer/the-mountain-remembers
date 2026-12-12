extends WorldEnvironment

const RegionDefinition = preload("res://data/region_definition.gd")


func _ready() -> void:
	if environment == null or not is_forward_plus():
		return
	var region := environment as RegionDefinition
	environment = with_indirect_light(environment)
	if region != null and region.enable_forward_plus_volumetric_fog:
		# The fallback is the long-range color haze authored in the environment.
		environment.volumetric_fog_enabled = true
	elif "--sdfgi" in OS.get_cmdline_user_args():
		environment.sdfgi_enabled = true
		environment.ssil_intensity *= 0.65


static func is_forward_plus() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


static func with_indirect_light(base: Environment) -> Environment:
	if not is_forward_plus():
		return base
	var enhanced := base.duplicate() as Environment
	enhanced.ssil_enabled = true
	return enhanced
