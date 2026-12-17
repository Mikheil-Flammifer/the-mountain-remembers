extends SceneTree
## Actual landmark assets, course connection, collision, and attribution UI.
## Headless configuration/physics checks do not prove rendered LOD transitions or FPS.
## Run: godot --headless --path . --script res://tests/svetitskhoveli_smoke.gd

const MAIN_PATH := "res://scenes/main/main.tscn"
const LOD_NAMES := ["LODNear", "LODMid", "LODFar"]
const TRIANGLE_LIMITS := [40000, 12000, 4000]
const SOURCE_URL := "https://sketchfab.com/3d-models/svetitskhoveli-cathedral-mtskheta-georgia-22362072fe5d4bd08ea78e89df4b3e4c"
const LICENSE_URL := "https://creativecommons.org/licenses/by/4.0/"

var _failures: Array[String] = []
var _test_root: String
var _scene: Node3D
var _exterior: Node3D
var _landmark: Node3D
var _player: CharacterBody3D
var _rig: Node3D
var _camera: Camera3D
var _arm: SpringArm3D
var _localization: Node
var _original_locale: String
var _original_settings_path: String
var _spawn: Vector3
var _collision_bounds := AABB()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_test_root = "user://svetitskhoveli_smoke_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	_check(DirAccess.make_dir_recursive_absolute(_test_root) == OK, "The isolated test folder is writable.")
	_localization = root.get_node_or_null("Localization")
	if _localization == null:
		_check(false, "The language manager is available.")
		await _finish()
		return
	_original_locale = str(_localization.get("current_locale"))
	_original_settings_path = str(_localization.get("settings_path"))
	_localization.set("settings_path", _test_root.path_join("settings.cfg"))
	_localization.call("set_language", "en", false)
	var packed := load(MAIN_PATH) as PackedScene
	if packed == null:
		_check(false, "The real main scene loads with the new landmark resources.")
		await _finish()
		return
	_scene = packed.instantiate() as Node3D
	_scene.get_node("StoryProgress").set("save_path", _test_root.path_join("journal.json"))
	root.add_child(_scene)
	current_scene = _scene
	_exterior = _scene.get_node_or_null("CathedralExterior") as Node3D
	_landmark = _scene.get_node_or_null("CathedralExterior/Complex/Cathedral") as Node3D
	_player = _scene.get_node_or_null("Xizane") as CharacterBody3D
	if _exterior == null or _landmark == null or _player == null:
		_check(false, "The main scene contains both the cathedral exterior and playable actor.")
		await _finish()
		return
	_rig = _player.get_node("CameraRig") as Node3D
	_camera = _rig.get_node("Pitch/SpringArm3D/Camera3D") as Camera3D
	_arm = _rig.get_node("Pitch/SpringArm3D") as SpringArm3D
	_spawn = _player.global_position
	_rig.call("capture_mouse")
	await _ticks(18)
	_check(_camera.far >= 200.0, "The camera can show the full landmark from the starting course.")
	_check(_exterior.scene_file_path == "res://world/mtskheta/svetitskhoveli_full_exterior.tscn", "F5 uses the full exterior.")
	_check(_scene.find_children("*", "CharacterBody3D", true, false).filter(func(node: Node) -> bool: return node.name == "Xizane").size() == 1, "Only one playable Xizane is present.")
	_check(_scene.find_children("*", "WorldEnvironment", true, false).size() == 1, "Main scene retains a single world environment.")
	_check_assets()
	_check_collision_shapes()
	_check_ground_connection()
	_check_enclosure()
	await _check_gate_passage()
	await _check_facade_and_camera()
	await _check_credits()
	await _tap_key(KEY_R)
	await _ticks(12)
	_check(Vector2(_player.global_position.x - _spawn.x, _player.global_position.z - _spawn.z).length() < 0.1, "Physical R returns from the exterior to the original spawn.")
	_check(_player.is_on_floor(), "Reset places Xizane back on the course floor.")
	_check(not FileAccess.file_exists(_test_root.path_join("journal.json")), "Landmark exploration and attribution do not create story discoveries or journal writes.")
	await _finish()


func _check_assets() -> void:
	_check(_landmark.find_children("*", "Skeleton3D", true, false).is_empty(), "The static cathedral adds no skeleton.")
	_check(not _has_runtime_work(_landmark), "The landmark contains no runtime processing scripts or dynamic bodies.")
	_check(str(_landmark.get_meta("source_url", "")) == SOURCE_URL, "The packaged landmark retains its source attribution metadata.")
	_check(str(_landmark.get_meta("creator", "")) == "bumbeishvili" and str(_landmark.get_meta("license", "")) == "CC-BY-4.0", "The asset records its creator and license.")
	var first_material: ShaderMaterial
	var common_bounds := AABB()
	var previous_count := 1000000
	var counts: Array[int] = []
	for index in LOD_NAMES.size():
		var instance := _landmark.get_node_or_null("Visuals/" + LOD_NAMES[index]) as MeshInstance3D
		_check(instance != null and instance.mesh != null, "%s contains saved geometry." % LOD_NAMES[index])
		if instance == null or instance.mesh == null:
			continue
		_check(instance.mesh.get_surface_count() == 1, "%s uses one opaque material surface." % instance.name)
		_check(instance.skin == null, "%s is a static mesh without skinning data." % instance.name)
		if instance.mesh.get_surface_count() != 1:
			continue
		var material := instance.get_active_material(0) as ShaderMaterial
		_check(material != null and material.shader != null, "%s uses the shared limestone shader." % instance.name)
		if index == 0:
			first_material = material
			common_bounds = instance.custom_aabb
		else:
			_check(material == first_material, "Every LOD shares the same material and texture object.")
			_check(instance.custom_aabb.is_equal_approx(common_bounds), "All LODs share one AABB center for synchronized distance boundaries.")
		_check(instance.custom_aabb.encloses(instance.mesh.get_aabb()), "%s culling bounds contain its actual geometry." % instance.name)
		_check(instance.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED, "%s uses Compatibility-supported opaque switching." % instance.name)
		var expected_begin: float = [0.0, 60.0, 115.0][index]
		var expected_parent: NodePath = [NodePath("../LODMid"), NodePath("../LODFar"), NodePath("")][index]
		_check(is_equal_approx(instance.visibility_range_begin, expected_begin) and instance.visibility_range_end == 0, "%s has the expected distance threshold." % instance.name)
		_check(instance.visibility_parent == expected_parent, "%s falls back to the finer mesh inside its threshold." % instance.name)
		if index > 0:
			_check(is_equal_approx(instance.visibility_range_begin_margin, 3.0), "%s preserves its hysteresis margin." % instance.name)
		_check(instance.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Visual detail changes do not change the shadow caster.")
		var arrays := instance.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count := int((indices.size() if not indices.is_empty() else vertices.size()) / 3)
		counts.append(count)
		_check(count > 100 and count <= TRIANGLE_LIMITS[index] and count < previous_count, "%s stays within its decreasing geometry budget (%d triangles)." % [instance.name, count])
		previous_count = count
		_check(normals.size() == vertices.size() and uv.size() == vertices.size(), "%s supplies normals and UVs for each vertex." % instance.name)
		var valid := true
		for vertex in vertices.size():
			valid = valid and vertices[vertex].is_finite()
		for normal in normals:
			valid = valid and normal.is_finite() and absf(normal.length() - 1.0) < 0.03
		for coordinate in uv:
			valid = valid and coordinate.is_finite() and coordinate.x >= -0.001 and coordinate.x <= 1.001 and coordinate.y >= -0.001 and coordinate.y <= 1.001
		for vertex_index in indices:
			valid = valid and vertex_index >= 0 and vertex_index < vertices.size()
		_check(valid, "%s has finite, addressable textured geometry." % instance.name)
	if first_material != null:
		var texture := first_material.get_shader_parameter("limestone_atlas") as Texture2D
		_check(texture != null and texture.get_size() == Vector2(2464, 2464), "The whole landmark uses the authored 2464-pixel Living Fresco atlas.")
		if texture != null:
			var image := texture.get_image()
			_check(image != null and image.has_mipmaps(), "The runtime landmark texture includes distance-filtering mipmaps.")
			var config := ConfigFile.new()
			_check(config.load(texture.resource_path + ".import") == OK and config.get_value("params", "compress/mode", -1) == 2, "The texture import enables VRAM compression.")
	print("Cathedral LOD triangle counts: ", counts, "; common bounds: ", common_bounds)


func _has_runtime_work(node: Node) -> bool:
	if node.get_script() != null or node is RigidBody3D or node is CharacterBody3D:
		return true
	for child in node.get_children():
		if _has_runtime_work(child):
			return true
	return false


func _check_collision_shapes() -> void:
	var shapes := _landmark.find_children("*", "CollisionShape3D", true, false)
	_check(not shapes.is_empty() and shapes.size() <= 16, "The cathedral uses a small explicit set of exterior collision shapes.")
	var first := true
	for node in shapes:
		var collision := node as CollisionShape3D
		var body := collision.get_parent() as StaticBody3D
		_check(body != null and body.collision_layer == 1 and body.collision_mask == 0, "Cathedral collisions belong to the static world layer.")
		var simple := collision.shape is BoxShape3D or collision.shape is ConvexPolygonShape3D
		_check(simple and not collision.disabled, "Exterior collision uses simple active boxes or low-point convex prisms, not the scan triangle mesh.")
		var local_bounds := AABB()
		if collision.shape is BoxShape3D:
			var size := (collision.shape as BoxShape3D).size
			local_bounds = AABB(-size * 0.5, size)
		elif collision.shape is ConvexPolygonShape3D:
			var points := (collision.shape as ConvexPolygonShape3D).points
			_check(points.size() >= 4 and points.size() <= 12, "A convex footprint uses at most 12 authored points.")
			if points.is_empty():
				continue
			local_bounds = AABB(points[0], Vector3.ZERO)
			for point in points:
				_check(point.is_finite(), "Convex footprint points are finite.")
				local_bounds = local_bounds.expand(point)
		else:
			continue
		var bounds: AABB = collision.global_transform * local_bounds
		_collision_bounds = bounds if first else _collision_bounds.merge(bounds)
		first = false
	print("Cathedral static collision shapes: ", shapes.size(), "; bounds: ", _collision_bounds)


func _check_ground_connection() -> void:
	# Main course, seam, new approach and both interior paths. Coordinates in
	# the full exterior are transformed together with the cathedral and walls.
	var samples: Array[Vector3] = [Vector3(6, 0, -23.7), Vector3(6, 0, -24.1)]
	for local_point in [Vector3(90, 0, 16.1), Vector3(80, 0, 16.1), Vector3(53, 0, 16.1), Vector3(53, 0, 39), Vector3(25, 0, 39), Vector3(-70, 0, 0)]:
		samples.append(_exterior.to_global(local_point))
	for position in samples:
		var hit := _ray(position + Vector3.UP * 5.0, position - Vector3.UP * 3.0)
		_check(not hit.is_empty() and absf((hit.get("position", Vector3(0, -10, 0)) as Vector3).y) < 0.03, "Continuous floor at %s." % position)


func _check_enclosure() -> void:
	var enclosure := _exterior.get_node_or_null("Complex/Fortifications") as Node3D
	_check(enclosure != null, "The main scene contains the complete fortified enclosure.")
	if enclosure == null:
		return
	_check(enclosure.scene_file_path == "res://assets/environments/svetitskhoveli_full/fortifications.tscn", "Fortifications reuse the authored full asset.")
	_check(enclosure.get_node("Collision").get_child_count() == 27, "The enclosure uses its 27 static collision proxies.")
	for part in ["Stone", "Roofs", "Recesses", "WallChapel"]:
		var mesh := enclosure.get_node_or_null(part) as MeshInstance3D
		_check(mesh != null and mesh.mesh != null and mesh.mesh.get_surface_count() == 1, "%s retains its single-surface mesh." % part)
	_check(_ray(Vector3(6, 1, -23.0), _exterior.to_global(Vector3(53, 1, 16.1))).is_empty(), "The course and medieval gatehouse share an open approach.")
	var chapel_hit := _ray(_exterior.to_global(Vector3(80, 1, 39)), _exterior.to_global(Vector3(53, 1, 39)))
	_check(chapel_hit.get("collider") == enclosure.get_node("Collision"), "The wall chapel closes the second opening.")
	for z in [22.0, 43.0]:
		var wall_hit := _ray(_exterior.to_global(Vector3(80, 1, z)), _exterior.to_global(Vector3(53, 1, z)))
		var collider := wall_hit.get("collider") as Node
		_check(collider != null and enclosure.is_ancestor_of(collider), "Wall is solid at local Z=%s." % z)


func _check_gate_passage() -> void:
	await _approach(Vector3(6, 0.1, -20))
	Input.action_press(&"move_forward")
	# Walk the full distance at the base speed. Sprint stamina varies with loadout.
	await _ticks(980)
	Input.action_release(&"move_forward")
	var local_position := _exterior.to_local(_player.global_position)
	_check(local_position.x < 53.0 and absf(local_position.z - 16.1) < 0.20, "Real movement crosses the course seam and the full gatehouse into the courtyard.")
	_check(_player.is_on_floor() and absf(_player.global_position.y) < 0.10, "The approach and gate remain walkable without a floor drop.")
	await _ticks(12)


func _check_facade_and_camera() -> void:
	# The entire complex is rotated in main; derive world-space tests from
	# the unchanged cathedral's own coordinates, including its ground offset.
	var hit := _ray(_landmark.to_global(Vector3(0, 2.2, 30)), _landmark.to_global(Vector3(0, 2.2, -10)))
	var collider := hit.get("collider") as Node
	_check(collider != null and _landmark.is_ancestor_of(collider), "The courtyard approach reaches the cathedral facade.")
	if collider == null or not _landmark.is_ancestor_of(collider):
		return
	var facade: Vector3 = _landmark.to_local(hit["position"])
	await _approach(_landmark.to_global(Vector3(0, 1.3, facade.z + 3.0)))
	# Local -Z is world +X after the exterior's -90-degree rotation.
	_rig.rotation.y = -PI * 0.5
	await _ticks(3)
	Input.action_press(&"move_forward")
	await _ticks(100)
	Input.action_release(&"move_forward")
	var local_position := _landmark.to_local(_player.global_position)
	_check(_player.is_on_wall() and local_position.z > facade.z + 0.20 and local_position.z < facade.z + 0.85, "The original cathedral stops the moving player capsule.")
	_rig.rotation.y = PI * 0.5
	await _ticks(6)
	_check(_arm.get_hit_length() < _arm.spring_length - 0.2, "The camera retracts when orbited toward the cathedral wall.")
	_check_camera_clearance("front wall")
	for sample in [Vector2(-19.0, 10.797), Vector2(-18.5, 11.940), Vector2(-6.5, 12.470), Vector2(-6.0, 11.236)]:
		var projection_hit := _ray(_landmark.to_global(Vector3(sample.x, 2.5, 30)), _landmark.to_global(Vector3(sample.x, 2.5, -30)))
		var projection_collider := projection_hit.get("collider") as Node
		_check(projection_collider != null and _landmark.is_ancestor_of(projection_collider), "The south projection is solid at each measured source section.")
		if projection_collider != null and _landmark.is_ancestor_of(projection_collider):
			var local_hit := _landmark.to_local(projection_hit["position"])
			_check(absf(local_hit.z - sample.y) < 0.25, "The south projection collision follows the source wall within 25 cm.")
	await _approach(_landmark.to_global(Vector3(39, 1.3, facade.z - 4.0)))
	_rig.rotation.y = -PI * 0.5
	await _ticks(3)
	var start_z := _landmark.to_local(_player.global_position).z
	Input.action_press(&"move_forward")
	await _ticks(90)
	Input.action_release(&"move_forward")
	_check(_landmark.to_local(_player.global_position).z < start_z - 4.0 and _player.is_on_floor(), "The player can walk along the exterior side route.")
	_rig.rotation.y = PI
	await _ticks(6)
	_check_camera_clearance("side route")


func _check_camera_clearance(label: String) -> void:
	var sphere := SphereShape3D.new()
	sphere.radius = 0.18
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.collision_mask = 1
	query.exclude = [_player.get_rid()]
	query.transform = Transform3D(Basis.IDENTITY, _camera.global_position)
	_check(_player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty(), "The camera sphere stays outside solid geometry at the %s." % label)
	var focus: Vector3 = _rig.call("get_focus_position")
	_check(_ray(focus, _camera.global_position).is_empty(), "The %s does not cut the focus-to-camera sightline." % label)


func _check_credits() -> void:
	var credits := _scene.get_node_or_null("AssetCredits") as CanvasLayer
	_check(credits != null, "The game packages a visible source-credit interface.")
	if credits == null:
		return
	var panel := credits.get("panel") as PanelContainer
	_rig.call("release_mouse")
	await _tap_key(KEY_F9)
	_check(not panel.visible, "Released gameplay controls do not open the credit overlay.")
	_rig.call("capture_mouse")
	await _tap_key(KEY_F9)
	_check(panel.visible and bool(_rig.call("is_control_active")), "Physical F9 opens the read-only credits without suspending movement.")
	_check((credits.get("creator") as Label).text.contains("bumbeishvili"), "The game credits the original model creator.")
	_check((credits.get("source_url") as Label).text == SOURCE_URL and (credits.get("license_url") as Label).text == LICENSE_URL, "The source and license links are shipped in the game.")
	_check((credits.get("changes") as Label).text.contains("Modified"), "English credits disclose that the model was modified.")
	await _tap_key(KEY_F8)
	_check(str(_localization.get("current_locale")) == "ka", "Physical F8 can translate the open credits.")
	_check((credits.get("heading") as Label).text == String(TranslationServer.translate("Asset credits")) and (credits.get("heading") as Label).text != "Asset credits", "The attribution heading appears in Georgian.")
	_check((credits.get("creator") as Label).text.contains("bumbeishvili") and (credits.get("source_url") as Label).text == SOURCE_URL, "Translation preserves creator identity and source URL.")
	var rectangle := panel.get_global_rect()
	_check(Rect2(Vector2.ZERO, Vector2(root.size)).encloses(rectangle), "The complete Georgian credits panel fits the 1280 x 720 viewport.")
	# The controls only have a meaningful layout while the debug overlay is open.
	_scene.get_node("PrototypeHUD").call("_set_debug_visible", true)
	await _ticks(3)
	var controls := _scene.get_node("PrototypeHUD/Screen/BottomMargin/ControlsPanel") as Control
	_check(rectangle.end.y <= controls.get_global_rect().position.y, "Credits do not cover the bottom control hints.")
	_scene.get_node("PrototypeHUD").call("_set_debug_visible", false)
	print("Georgian credits rectangle: ", rectangle)
	await _tap_key(KEY_J)
	_check(not panel.visible and not bool(_rig.call("is_control_active")), "Opening the journal temporarily hides credits and retains the story control gate.")
	await _tap_key(KEY_F9)
	_check(not panel.visible, "F9 is ignored while the story panel is open.")
	await _tap_key(KEY_ESCAPE)
	_check(panel.visible and bool(_rig.call("is_control_active")), "Closing the journal restores the requested credit panel and gameplay controls.")
	await _tap_key(KEY_F9)
	_check(not panel.visible, "F9 closes the credit overlay after returning to exploration.")
	await _tap_key(KEY_F8)
	_check(str(_localization.get("current_locale")) == "en", "The fixture returns to English before final control checks.")


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.new()
	query.from = from
	query.to = to
	query.collision_mask = 1
	query.exclude = [_player.get_rid()]
	return _player.get_world_3d().direct_space_state.intersect_ray(query)


func _approach(position: Vector3) -> void:
	Input.action_release(&"move_forward")
	_player.global_position = position
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	_rig.call("reset_view")
	_rig.call("capture_mouse")
	await _ticks(12)


func _tap_key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _ticks(3)


func _ticks(count: int) -> void:
	for _tick in count:
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _remove_test_tree(path: String) -> void:
	if _test_root.is_empty() or not path.begins_with(_test_root):
		return
	var directory := DirAccess.open(path)
	if directory == null:
		return
	for filename in directory.get_files():
		DirAccess.remove_absolute(path.path_join(filename))
	for folder in directory.get_directories():
		_remove_test_tree(path.path_join(folder))
	DirAccess.remove_absolute(path)


func _finish() -> void:
	Input.action_release(&"move_forward")
	if is_instance_valid(_scene):
		_scene.queue_free()
		current_scene = null
		await _ticks(2)
	if is_instance_valid(_localization) and not _original_settings_path.is_empty():
		_localization.set("settings_path", _original_settings_path)
		_localization.call("set_language", _original_locale, false)
	_remove_test_tree(_test_root)
	_check(not DirAccess.dir_exists_absolute(_test_root), "The test removes its own isolated files.")
	if _failures.is_empty():
		print("PASS: Svetitskhoveli (LOD resource budgets/configuration, shared texture, simple collision, real gate/side traversal, camera clearance, reset, bilingual credits and story gate). Native rendered LOD transitions and hardware FPS require a graphical play test.")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: " + failure)
		quit(1)
