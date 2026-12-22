extends SceneTree
## Headless F5 traversal. Run with --fixed-fps 10 to batch physics steps.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	if path != "res://scenes/main/mtskheta.tscn":
		_fail("Unexpected F5 scene: " + path)
		return
	var game := (load(path) as PackedScene).instantiate()
	var progress := game.get_node("StoryProgress")
	progress.load_on_ready = false
	progress.save_path = "user://valley_walk_%s.json" % OS.get_process_id()
	root.add_child(game)
	current_scene = game
	for i in 25:
		await physics_frame
	var actor := game.get_node("Xizane") as CharacterBody3D
	var rig := actor.get_node("CameraRig") as Node3D
	if not actor.is_on_floor() or not actor.is_ancestor_of(root.get_camera_3d()):
		_fail("Expected grounded player and active third-person camera")
		return
	var spawn := actor.position
	var camera := root.get_camera_3d()
	var normal_fov := camera.fov
	var air: Environment = game.get_node("WorldEnvironment").environment
	var normal_color := air.fog_light_color
	var normal_haze := Vector2(air.fog_depth_end, air.fog_depth_curve)
	var arm := rig.get_node("Pitch/SpringArm3D") as SpringArm3D
	var normal_length := arm.spring_length
	var cathedral: Vector3 = game.get_node("CathedralExterior").position
	var jvari: Vector3 = game.get_node("Jvari").position
	if not _has_skyline(air, cathedral - jvari):
		_fail("Missing elevated ranges across the Jvari overlook")
		return
	if not is_equal_approx(jvari.y - cathedral.y, 196.0):
		_fail("Expected a 196 m rise from Svetitskhoveli to Jvari")
		return
	for site: Vector3 in [cathedral, jvari]:
		if absf(game.surface(Vector2(site.x, site.z)).y - site.y) > 0.01:
			_fail("Foundation off the terrain at %s" % site)
			return
	var join: Vector2 = game.Layout.CONFLUENCE
	for point in [Vector2(35, 218), Vector2(400, 70), Vector2(604, 493), join, Vector2(470, -490)]:
		if game.surface(point).y >= game.WATER:
			_fail("Missing riverbed at %s" % point)
			return
	# The shallow tributary should be fordable, including its actual collision.
	var shallows: Vector3 = game.surface(Vector2(400, 40))
	actor.place_at(shallows + Vector3.UP * .12, 0.0)
	for i in 25:
		await physics_frame
	if not actor.is_on_floor() or actor.position.distance_to(shallows) > .1:
		_fail("Aragvi shallows did not support the player")
		return
	for pool in [Vector2(400,164), Vector2(146,241)]:
		actor.place_at(Vector3(pool.x, game.WATER + .1, pool.y), 0.0)
		for i in 55:
			await physics_frame
		if actor.position.distance_to(spawn) > 0.5:
			_fail("Deep water recovery failed at %s" % pool)
			return
	var deck: Vector3 = game.get_node("Crossing").position
	var trail: Image = game.get_node("Relief").material_override.get_shader_parameter("trail").get_image()
	var center := Vector2i(Vector2(deck.x, deck.z) + game.GroundCover.TRAIL_OFFSET)
	var span := int(game.Layout.BRIDGE_HALF_SPAN)
	for x in range(-span, span):
		for z in range(-5, 5):
			if trail.get_pixel(center.x + x, center.y + z).r > 0.0:
				_fail("Road painted on the ground under the timber bridge")
				return
	for x in [-span - 1, span]:
		if trail.get_pixel(center.x + x, center.y).r < .8:
			_fail("Missing road at the bridge entrance")
			return
	var crossed_deck := false
	rig.capture_mouse()
	Input.action_press("move_forward")
	for goal in game.PATH:
		var frames := 0
		while true:
			var offset: Vector2 = goal - Vector2(actor.position.x, actor.position.z)
			if offset.length() < 0.7:
				break
			frames += 1
			if frames > 6000:
				_fail("Blocked on approach to %s at %s" % [goal, actor.position])
				return
			rig.rotation.y = atan2(-offset.x, -offset.y)
			await physics_frame
			if actor.position.distance_to(deck) < 1.0:
				crossed_deck = true
	Input.action_release("move_forward")
	if not crossed_deck:
		_fail("Expected the walk to cross the timber deck above the river")
		return
	if actor.position.distance_to(jvari) > 25.0:
		_fail("Trail missed Jvari")
		return
	# Check the actual terrain, including the unplayable, non-colliding shell.
	var eye := actor.position + Vector3.UP * 1.65
	for target: Vector3 in [cathedral + Vector3.UP * 8, Vector3(join.x, game.WATER, join.y)]:
		for metre in range(1, int(eye.distance_to(target))):
			var ray_point := eye.move_toward(target, metre)
			if game.surface(Vector2(ray_point.x, ray_point.z)).y >= ray_point.y:
				_fail("Ridge blocks view toward %s at %s" % [target, ray_point])
				return
	var framing := normal_length * tan(deg_to_rad(normal_fov) * 0.5)
	if camera.fov >= normal_fov or not is_equal_approx(framing, arm.spring_length * tan(deg_to_rad(camera.fov) * 0.5)):
		_fail("Expected a longer lens with matching player framing")
		return
	var overlook_fov := camera.fov
	var overlook_length := arm.spring_length
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	rig._unhandled_input(wheel)
	rig.rotation.y += PI
	for i in 3:
		await physics_frame
	if arm.spring_length >= overlook_length or absf(camera.fov - overlook_fov) > 0.1:
		_fail("Zoom or free orbit failed at Jvari")
		return
	actor.place_at(spawn, 0.0)
	for i in 3:
		await physics_frame
	if not is_equal_approx(camera.fov, normal_fov) or not is_equal_approx(arm.spring_length, normal_length):
		_fail("Normal lens did not return in Mtskheta")
		return
	if not normal_haze.is_equal_approx(Vector2(air.fog_depth_end, air.fog_depth_curve)) or not air.fog_light_color.is_equal_approx(normal_color):
		_fail("Normal haze did not return in Mtskheta")
		return
	await preload("res://tests/valley_test_cleanup.gd").unload(game)
	print("Verified F5 spawn, shallows, both pool recoveries, bridge, 196 m rise, sightlines and framing.")
	quit(0)


func _has_skyline(air: Environment, toward_town: Vector3) -> bool:
	var sky := air.sky.sky_material as ShaderMaterial
	var strip := sky.get_shader_parameter("horizon") as Texture2D if sky else null
	if strip == null:
		return false
	var image := strip.get_image()
	if image.is_compressed() and image.decompress() != OK:
		return false
	var pixels := image.get_width() / 360.0
	var bearing := fposmod(rad_to_deg(atan2(toward_town.x, -toward_town.z)), 360.0)
	# Check the high flanks, the river saddle and the line through the cathedral.
	for sample in [Vector2(235, 7), Vector2(270, 2), Vector2(bearing, 4), Vector2(310, 7)]:
		var x := roundi(sample.x * pixels)
		var y := roundi(image.get_height() * 0.5 - sample.y * pixels)
		if image.get_pixel(x, y).a < 0.5 or image.get_pixel(x, 0).a > 0.5:
			return false
	return true


func _fail(message: String) -> void:
	Input.action_release("move_forward")
	push_error(message)
	quit(1)
