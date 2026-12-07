extends SceneTree
## Render fixed gameplay views from the main scene with the existing materials,
## lighting and player model. Run in a game window, not with --headless.

const MAIN := "res://scenes/main/main.tscn"
const INTERIOR := "res://assets/environments/svetitskhoveli_interior/interior.tscn"
const INDOOR_LIGHT := "res://assets/environments/svetitskhoveli_interior/interior_environment.tres"

var _frames := 60
var _profile := "performance"
var _camera: Camera3D
var _player: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run the benchmark with a rendered game window.")
		quit(1)
		return
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--frames="):
			_frames = clampi(argument.get_slice("=", 1).to_int(), 12, 600)
		elif argument == "--quality":
			_profile = "quality"
	var preferences := root.get_node_or_null("GameSettings")
	if preferences != null and preferences.has_method("apply_graphics_profile"):
		preferences.call("apply_graphics_profile", _profile)
	else:
		_profile = "previous defaults"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	root.size = Vector2i(1280, 720)
	var scene := (load(MAIN) as PackedScene).instantiate() as Node3D
	# No story events are triggered and the benchmark never saves settings.
	scene.get_node("StoryProgress").set("save_path", "user://benchmark_%s.json" % OS.get_process_id())
	root.add_child(scene)
	current_scene = scene
	_player = scene.get_node("Xizane") as Node3D
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	var exterior := scene.get_node("CathedralExterior") as Node3D
	_camera = Camera3D.new()
	_camera.fov = 65.0
	_camera.near = 0.08
	_camera.far = 220.0
	scene.add_child(_camera)
	_camera.make_current()
	print(JSON.stringify({
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_video_adapter_name(),
		"profile": _profile,
		"render_scale": root.scaling_3d_scale,
		"msaa": root.msaa_3d,
		"frames_per_view": _frames,
	}))
	await _sample("gate", exterior, Vector3(71, 3.0, 16.1), Vector3(40, 6, 16.1))
	await _sample("courtyard", exterior, Vector3(47, 4.1, 24), Vector3(4, 11, -1))
	await _sample("south_wall", exterior, Vector3(7.3, 2.6, 19.6), Vector3(7.1, 4, 11.4))
	var room := (load(INTERIOR) as PackedScene).instantiate() as Node3D
	room.position = Vector3(1024, 0, 1024)
	if _profile == "performance":
		room.get_node("RoomReflections").hide()
	scene.add_child(room)
	scene.get_node("Sun").hide()
	_camera.environment = load(INDOOR_LIGHT)
	await _sample("nave", room, Vector3(0, 2.55, 18.8), Vector3(0, 7.5, -21))
	current_scene = null
	scene.queue_free()
	await process_frame
	quit()


func _sample(label: String, space: Node3D, eye: Vector3, look: Vector3) -> void:
	_camera.global_position = space.to_global(eye)
	_camera.look_at(space.to_global(look))
	var forward := -_camera.global_basis.z
	forward.y = 0
	_player.global_position = _camera.global_position + forward.normalized() * 3.3
	_player.global_position.y = space.global_position.y + 0.03
	_player.rotation.y = atan2(-forward.x, -forward.z)
	# Allow initial probe capture, shader compilation and render-target allocation
	# before sampling sustained frame time.
	for index in range(13):
		await RenderingServer.frame_post_draw
	var times: Array[float] = []
	var start := Time.get_ticks_usec()
	for index in _frames:
		await RenderingServer.frame_post_draw
		var finish := Time.get_ticks_usec()
		times.append((finish - start) * 0.001)
		start = finish
	times.sort()
	var middle := times[times.size() / 2]
	var p95 := times[ceili(times.size() * 0.95) - 1]
	print(JSON.stringify({
		"view": label,
		"median_ms": snappedf(middle, 0.01),
		"p95_ms": snappedf(p95, 0.01),
		"draws": root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"primitives": root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
	}))
