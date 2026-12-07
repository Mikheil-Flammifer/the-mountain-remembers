extends SceneTree
## Run: godot --headless --path . --script res://tests/camera_follow_smoke.gd
## Checks projection/follow and real course collisions; it does not render images.

const MAIN_SCENE := "res://scenes/main/main.tscn"
const OPEN_POSITION := Vector3(0.0, 0.1, 8.0)

var _player: CharacterBody3D
var _rig: Node3D
var _camera: Camera3D
var _arm: SpringArm3D
var _failures: Array[String] = []
var _largest_inside_drift: float = 0.0
var _lateral_follow: float = 0.0
var _settled_screen_excess: float = 0.0
var _remaining_depth: float = 0.0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_failures.append("The playable main scene could not be loaded.")
		_finish()
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	_player = scene.get_node_or_null("Xizane") as CharacterBody3D
	if _player == null:
		_failures.append("The course has no playable Xizane body.")
		_finish()
		return
	_rig = _player.get_node_or_null("CameraRig") as Node3D
	_camera = _player.get_node_or_null("CameraRig/Pitch/SpringArm3D/Camera3D") as Camera3D
	_arm = _player.get_node_or_null("CameraRig/Pitch/SpringArm3D") as SpringArm3D
	if _rig == null or _camera == null or _arm == null:
		_failures.append("The actual camera rig is incomplete.")
		_finish()
		return
	for method in [&"get_dead_zone_rect", &"get_focus_position", &"get_focus_screen_position", &"reset_view"]:
		if not _rig.has_method(method):
			_failures.append("Missing public camera method: %s" % method)
	if not _failures.is_empty():
		_finish()
		return
	# Freeze only body movement. The real camera and physics world continue to
	# process, so controlled offsets isolate follow behavior from gravity/input.
	_player.set_physics_process(false)
	_player.velocity = Vector3.ZERO
	await _reset_fixture()
	_check(_zone().get_center().distance_to(Vector2(640.0, 360.0)) < 1.0, "The follow rectangle is centered in the 1280 x 720 viewport.")
	_check(_zone().has_point(_screen_focus()), "The initial focus is inside the follow rectangle.")

	await _check_lateral_follow()
	await _check_vertical_follow()
	await _check_depth_follow()
	await _check_reset_and_teleport()
	await _check_corner_clearance()
	await _check_rapid_orbit_extension()
	print("Camera follow: inside drift=%.5f m, lateral follow=%.2f m, settled excess=%.2f px, remaining depth=%.3f m" % [_largest_inside_drift, _lateral_follow, _settled_screen_excess, _remaining_depth])
	_finish()


func _check_lateral_follow() -> void:
	await _reset_fixture()
	var start := _rig.global_position
	var right := _camera.global_basis.x.normalized()
	_player.global_position += right * 0.2
	await _physics_ticks(12)
	var drift := _rig.global_position.distance_to(start)
	_largest_inside_drift = maxf(_largest_inside_drift, drift)
	_check(_zone().has_point(_screen_focus()), "A small lateral move remains inside the screen rectangle.")
	_check(drift < 0.003, "Small lateral movement does not translate the camera pivot.")

	_player.global_position += right * 1.3
	await _physics_ticks(1)
	var first_follow := (_rig.global_position - start).dot(right)
	_check(first_follow > 0.01 and first_follow < 1.2, "Crossing the rectangle starts gradual follow, without immediately snapping to the player.")
	await _physics_ticks(60)
	_lateral_follow = (_rig.global_position - start).dot(right)
	_settled_screen_excess = _screen_distance_outside_zone()
	_check(_lateral_follow > 0.5, "Sustained lateral displacement moves the camera through the world.")
	_check(_settled_screen_excess < 2.0, "After stopping, the focus settles at the rectangle edge within projection tolerance.")
	_check(_rig.global_position.distance_to(_focus()) > 0.1, "Following retains framing slack instead of recentering every stopped movement.")


func _check_vertical_follow() -> void:
	await _reset_fixture()
	# A level camera separates vertical framing from the independent depth rule.
	var pitch := _rig.get_node("Pitch") as Node3D
	pitch.rotation.x = 0.0
	await _physics_ticks(2)
	var start := _rig.global_position
	_player.global_position.y += 0.15
	await _physics_ticks(12)
	var drift := _rig.global_position.distance_to(start)
	_largest_inside_drift = maxf(_largest_inside_drift, drift)
	_check(drift < 0.003, "Small vertical motion inside the box leaves the camera pivot still.")
	_player.global_position.y += 1.0
	await _physics_ticks(60)
	_check(_rig.global_position.y - start.y > 0.4, "Larger vertical movement starts following beyond the vertical margin.")
	_check(_screen_distance_outside_zone() < 2.0, "Vertical follow settles the focus back to the rectangle edge.")


func _check_depth_follow() -> void:
	await _reset_fixture()
	var start := _rig.global_position
	var depth_axis := _camera.global_basis.z.normalized()
	_player.global_position += depth_axis * 0.15
	await _physics_ticks(12)
	var drift := _rig.global_position.distance_to(start)
	_largest_inside_drift = maxf(_largest_inside_drift, drift)
	_check(drift < 0.003, "Small camera-depth movement is absorbed by depth slack.")
	_player.global_position += depth_axis * 0.8
	await _physics_ticks(60)
	_remaining_depth = absf((_focus() - _rig.global_position).dot(depth_axis))
	var slack: float = _rig.get("depth_slack")
	_check((_rig.global_position - start).dot(depth_axis) > 0.3, "The camera follows larger depth movement even with the focus centered on screen.")
	_check(_remaining_depth <= slack + 0.02, "Depth lag converges to the configured allowance.")
	_check(_zone().grow(1.0).has_point(_screen_focus()), "Depth correction preserves the centered screen focus.")


func _check_reset_and_teleport() -> void:
	await _reset_fixture()
	_player.global_position.x += 1.5
	await _physics_ticks(6)
	_check(_rig.global_position.distance_to(_focus()) > 0.1, "Reset scenario first establishes real follow lag.")
	_rig.call("reset_view")
	_check(_rig.global_position.distance_to(_focus()) < 0.003, "Reset recenters the detached camera pivot immediately.")
	_player.global_position += Vector3(-7.0, 0.0, 0.0)
	await _physics_ticks(1)
	_check(_rig.global_position.distance_to(_focus()) < 0.003, "A large discontinuous move recenters the camera instead of sweeping across the map.")
	_check(_zone().grow(1.0).has_point(_screen_focus()), "After teleporting, the focus remains framed.")


func _check_corner_clearance() -> void:
	# Move around the outside of the actual CameraWall/CameraBackWall corner.
	# Every body position is clear of their collision; only the camera can lag
	# across the corner. Use approximately running speed, not teleport jumps.
	await _reset_fixture(Vector3(12.0, 0.1, -8.5))
	_rig.rotation.y = PI * 0.5
	await _physics_ticks(4)
	var shape := SphereShape3D.new()
	shape.radius = 0.18
	var sphere_query := PhysicsShapeQueryParameters3D.new()
	sphere_query.shape = shape
	sphere_query.collision_mask = 1
	sphere_query.exclude = [_player.get_rid()]
	var ray_query := PhysicsRayQueryParameters3D.new()
	ray_query.collision_mask = 1
	ray_query.exclude = [_player.get_rid()]
	var overlaps := 0
	var blocked_views := 0
	var maximum_lag := 0.0
	var shortest_arm := _arm.spring_length
	for section in range(2):
		var step := Vector3(0.0, 0.0, -0.074) if section == 0 else Vector3(-0.08, 0.0, 0.0)
		var count := 50 if section == 0 else 35
		for _tick in range(count):
			_player.global_position += step
			await _physics_ticks(1)
			var space := _player.get_world_3d().direct_space_state
			sphere_query.transform = Transform3D(Basis.IDENTITY, _camera.global_position)
			if not space.intersect_shape(sphere_query, 1).is_empty():
				overlaps += 1
			ray_query.from = _focus()
			ray_query.to = _camera.global_position
			if not space.intersect_ray(ray_query).is_empty():
				blocked_views += 1
			maximum_lag = maxf(maximum_lag, _focus().distance_to(_rig.global_position))
			shortest_arm = minf(shortest_arm, _arm.get_hit_length())
	_check(maximum_lag > 0.1, "The corner route exercises a camera with nonzero follow lag.")
	_check(shortest_arm < _arm.spring_length - 0.2, "The camera arm actually retracts against course geometry during the corner route.")
	_check(overlaps == 0, "The camera's clearance sphere does not intersect course walls while following around the corner.")
	_check(blocked_views == 0, "Course walls do not cut the focus-to-camera line during the corner route.")
	print("Camera corner route: max lag=%.2f m, shortest arm=%.2f m, sphere overlaps=%d, blocked views=%d" % [maximum_lag, shortest_arm, overlaps, blocked_views])


func _check_rapid_orbit_extension() -> void:
	# A short arm can extend during the same tick as a mouse turn. Checking only
	# the previous camera distance misses a wall farther along that new view.
	await _reset_fixture(Vector3(11.9, 0.1, -12.2))
	_rig.rotation.y = -PI * 0.25
	await _physics_ticks(5)
	for _tick in range(9):
		_player.global_position.x -= 0.08
		await _physics_ticks(1)
	var compressed_length := _arm.get_hit_length()
	_check(compressed_length > 0.0 and compressed_length < 1.2, "The rapid-orbit scenario starts with an arm compressed by the real corner.")
	_rig.call("capture_mouse")
	var turn := InputEventMouseMotion.new()
	var sensitivity: float = _rig.get("mouse_sensitivity")
	turn.screen_relative = Vector2(-PI * 0.25 / sensitivity, 0.0)
	turn.relative = turn.screen_relative
	Input.parse_input_event(turn)
	var shape := SphereShape3D.new()
	shape.radius = 0.18
	var sphere_query := PhysicsShapeQueryParameters3D.new()
	sphere_query.shape = shape
	sphere_query.collision_mask = 1
	var ray_query := PhysicsRayQueryParameters3D.new()
	ray_query.collision_mask = 1
	var overlaps := 0
	var blocked_views := 0
	for _tick in range(6):
		await _physics_ticks(1)
		var space := _player.get_world_3d().direct_space_state
		sphere_query.transform = Transform3D(Basis.IDENTITY, _camera.global_position)
		if not space.intersect_shape(sphere_query, 1).is_empty():
			overlaps += 1
		ray_query.from = _focus()
		ray_query.to = _camera.global_position
		if not space.intersect_ray(ray_query).is_empty():
			blocked_views += 1
	_check(absf(wrapf(_rig.rotation.y, -PI, PI)) < 0.01, "A synthetic mouse turn reaches the intended new camera direction.")
	_check(overlaps == 0, "The camera clearance sphere remains clear after a rapid turn from a compressed arm.")
	_check(blocked_views == 0, "A rapid orbit does not expose one tick of wall occlusion while the arm can extend.")
	print("Camera rapid orbit: initial arm=%.2f m, sphere overlaps=%d, blocked views=%d" % [compressed_length, overlaps, blocked_views])


func _reset_fixture(position: Vector3 = OPEN_POSITION) -> void:
	_player.global_position = position
	_player.velocity = Vector3.ZERO
	_rig.call("reset_view")
	await _physics_ticks(4)


func _focus() -> Vector3:
	return _rig.call("get_focus_position")


func _screen_focus() -> Vector2:
	return _rig.call("get_focus_screen_position")


func _zone() -> Rect2:
	return _rig.call("get_dead_zone_rect")


func _screen_distance_outside_zone() -> float:
	var point := _screen_focus()
	var zone := _zone()
	return point.distance_to(point.clamp(zone.position, zone.end))


func _physics_ticks(count: int) -> void:
	for _tick in range(count):
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("PASS: camera follow smoke (in-zone hold, damped lateral/vertical follow, depth slack, reset/teleport, corner clearance, rapid orbit).")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
		quit(1)
