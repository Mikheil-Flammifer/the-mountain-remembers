extends SceneTree
## Checks actual packed lighting bindings without starting gameplay or saves.

const RegionDefinition = preload("res://data/region_definition.gd")
const MAIN = preload("res://scenes/main/main.tscn")
const CATHEDRAL = preload("res://world/mtskheta/svetitskhoveli_full_preview.tscn")
const JVARI = preload("res://world/mtskheta/jvari_grounds_preview.tscn")
const MOUNTAIN = preload("res://world/mountains/high_mountain_lighting.tscn")
const MTSKHETA_REGION = preload("res://data/regions/mtskheta_courtyard.tres")
const JVARI_REGION = preload("res://data/regions/jvari.tres")
const MOUNTAIN_REGION = preload("res://data/regions/high_mountains.tres")
const KARTLI_SUN = preload("res://world/lighting/kartli_sun.tscn")
const KARTLI_SUN_COLOR := Color(1.0, 0.953, 0.863)

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_profile(MTSKHETA_REGION, Color(0.81, 0.85, 0.78), 0.47, Color(0.82, 0.755, 0.61), Vector2(65, 182), 0.42)
	_check_profile(JVARI_REGION, Color(0.86, 0.83, 0.75), 0.54, Color(0.84, 0.79, 0.67), Vector2(63, 462), 0.32)
	_check_profile(MOUNTAIN_REGION, Color(0.76, 0.81, 0.76), 0.48, Color(0.68, 0.74, 0.71), Vector2(95, 230), 0.36, true)
	_check(is_equal_approx(MOUNTAIN_REGION.volumetric_fog_density, 0.016), "High mountains keep the authored volumetric density.")
	_check_scene(MAIN, MTSKHETA_REGION, KARTLI_SUN_COLOR, 0.76, 79.0)
	_check_scene(CATHEDRAL, MTSKHETA_REGION, KARTLI_SUN_COLOR, 0.76, 79.0)
	_check_scene(JVARI, JVARI_REGION, Color(1.0, 0.95, 0.83), 0.78, 60.0)
	_check_scene(MOUNTAIN, MOUNTAIN_REGION, KARTLI_SUN_COLOR, 0.76, 105.0)
	_check_sun_render_profiles()
	for failure in _failures:
		push_error("FAIL: " + failure)
	if _failures.is_empty():
		print("PASS: region lighting (%s, four authored scene bindings, regional palettes, shared resource isolation)." % RenderingServer.get_current_rendering_method())
	quit(0 if _failures.is_empty() else 1)


func _check_sun_render_profiles() -> void:
	var settings := root.get_node("GameSettings")
	var previous_profile: String = settings.get_preferences()["graphics_profile"]
	var sun := KARTLI_SUN.instantiate() as DirectionalLight3D
	root.add_child(sun)
	settings.apply_graphics_profile("performance")
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_check(sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL
			and is_equal_approx(sun.directional_shadow_max_distance, 40.0),
			"Compatibility Performance keeps one short-range sun shadow pass.")
	settings.apply_graphics_profile("quality")
	_check(sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		and is_equal_approx(sun.directional_shadow_max_distance, 79.0),
		"Full quality restores the authored shadows after switching graphics profiles.")
	settings.apply_graphics_profile(previous_profile)
	sun.free()


func _check_profile(region: RegionDefinition, ambient_color: Color, ambient_energy: float, fog_color: Color,
		fog_depth: Vector2, ssil_intensity: float, mountain_fog: bool = false) -> void:
	var label := region.resource_path.get_file()
	var expected_sky := "res://world/lighting/jvari_sky.tres" if region == JVARI_REGION else "res://world/lighting/kartli_sky.tres"
	_check(region.sky != null and region.sky.resource_path == expected_sky, "%s has its assigned sky." % label)
	if region == JVARI_REGION and region.sky != null:
		var material := region.sky.sky_material as ShaderMaterial
		_check(material != null and material.get_shader_parameter("show_jvari_horizon") == true
			and material.get_shader_parameter("horizon") == preload("res://world/terrain/jvari_ridges.webp"),
			"Jvari preview draws the same mountain range as the playable valley.")
	_check(region.ambient_light_color.is_equal_approx(ambient_color) and is_equal_approx(region.ambient_light_energy, ambient_energy),
		"%s retains its ambient palette and energy." % label)
	_check(region.fog_enabled and region.fog_mode == Environment.FOG_MODE_DEPTH and region.fog_light_color.is_equal_approx(fog_color)
		and Vector2(region.fog_depth_begin, region.fog_depth_end).is_equal_approx(fog_depth), "%s retains its depth haze." % label)
	_check(is_equal_approx(region.ssil_intensity, ssil_intensity) and region.enable_forward_plus_volumetric_fog == mountain_fog,
		"%s retains its authored indirect light and mountain fog setting." % label)


func _check_scene(packed: PackedScene, expected: RegionDefinition, sun_color: Color, sun_energy: float, shadow_range: float) -> void:
	var label := packed.resource_path.get_file()
	var scene := packed.instantiate()
	var sun := scene.get_node_or_null("Sun") as DirectionalLight3D
	_check(sun != null, "%s has a directional sun." % label)
	if sun != null:
		_check(sun.light_color.is_equal_approx(sun_color) and is_equal_approx(sun.light_energy, sun_energy)
			and sun.rotation_degrees.is_equal_approx(Vector3(-52, -32, 0)), "%s retains its sun palette and orientation." % label)
		_check(sun.directional_shadow_blend_splits and is_equal_approx(sun.shadow_bias, 0.05)
			and is_equal_approx(sun.shadow_blur, 2.0) and is_equal_approx(sun.directional_shadow_max_distance, shadow_range),
			"%s retains its sun shadow settings." % label)
		if packed == MOUNTAIN:
			_check(is_equal_approx(sun.light_volumetric_fog_energy, 0.7), "%s retains its volumetric sun override." % label)
	var lighting := scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check(lighting != null and lighting.environment == expected, "%s binds the expected shared region in WorldEnvironment." % label)
	if lighting != null and lighting.environment == expected:
		# Wake the scene's actual lighting node without initializing the rest of the scene.
		var authored_intensity := expected.ssil_intensity
		lighting.owner = null
		scene.remove_child(lighting)
		root.add_child(lighting)
		_check_renderer(lighting.environment, expected, authored_intensity, label)
		lighting.free()
	scene.free()


func _check_renderer(active: Environment, authored: RegionDefinition, authored_intensity: float, label: String) -> void:
	_check(not authored.ssil_enabled and not authored.sdfgi_enabled and not authored.volumetric_fog_enabled
		and is_equal_approx(authored.ssil_intensity, authored_intensity), "%s leaves the shared definition unmodified." % label)
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		_check(active == authored, "%s uses the original environment in Compatibility." % label)
		return
	_check(active != null and active != authored, "%s creates a renderer-specific environment copy." % label)
	if active == null:
		return
	var mountain_fog := authored.enable_forward_plus_volumetric_fog
	var use_sdfgi := not mountain_fog and "--sdfgi" in OS.get_cmdline_user_args()
	var expected_intensity := authored_intensity * (0.65 if use_sdfgi else 1.0)
	_check(active.ssil_enabled and active.sdfgi_enabled == use_sdfgi and active.volumetric_fog_enabled == mountain_fog
		and is_equal_approx(active.ssil_intensity, expected_intensity), "%s applies its Forward+ options on the copy." % label)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
