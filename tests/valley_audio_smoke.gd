extends SceneTree
## Run headless at 60 Hz. Check scene wiring, contact timing, and regional fades.
const Soundscape = preload("res://world/terrain/valley_audio.gd")
const Steps = preload("res://world/terrain/valley_footsteps.gd")
const Player = preload("res://actors/player/player.gd")

var _failures: Array[String] = []
var _contacts: Array[StringName] = []
var _actor: Player
var _steps: Steps


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := (load("res://scenes/main/mtskheta.tscn") as PackedScene).instantiate()
	var progress := game.get_node("StoryProgress")
	progress.load_on_ready = false
	progress.save_path = "user://audio_%s.json" % OS.get_process_id()
	root.add_child(game)
	current_scene = game
	var mix: Soundscape = game.get_node("ValleyAudio")
	_steps = game.get_node("Footsteps")
	_actor = game.get_node("Xizane")
	_actor.visual_root.foot_planted.connect(_on_contact)
	_actor.camera_rig.capture_mouse()
	await _ticks(90)
	_check(_contacts.is_empty(), "Silent idle spawn")
	_check(mix._wind.playing and not mix._room.playing, "Outdoor ambience")
	var valley_wind := mix._wind.volume_linear
	_check(valley_wind > .04 and valley_wind < .06, "Subtle valley breeze")
	_check(mix._wind.bus == &"Ambience" and mix._aragvi.bus == &"Ambience", "Ambience routing")
	_check(mix._wind.stream.loop and mix._room.stream.loop and mix._aragvi.stream.loop and mix._mtkvari.stream.loop, "Looping ambience")
	var aragvi_length := mix._aragvi.stream.get_length()
	var mtkvari_length := mix._mtkvari.stream.get_length()
	_check(minf(aragvi_length, mtkvari_length) > 25.0 and not is_equal_approx(aragvi_length, mtkvari_length),
		"Long river loops with staggered repeats at the confluence")
	for takes in Steps.CLIPS.values():
		_check(takes.size() == 4, "Four takes per surface")
		for clip in takes:
			_check(clip.packet_sequence.sampling_rate == 48000, "Native footstep sample rate")
			_check(not clip.loop and clip.get_length() > .2, "One-shot footstep")
	var ground := game.get_node("Ground")
	_check(_steps.surface_at(Vector3(-55,61,-5), ground, Vector3.UP) == &"stone", "Gate setts")
	_check(_steps.surface_at(Vector3(125,61,64), ground, Vector3.UP) == &"grass", "Meadow")
	_check(_steps.surface_at(Vector3(285,55,70), ground, Vector3.UP) == &"earth", "Worn trail")
	_check(_steps.surface_at(Vector3(35,52,158), ground, Vector3.UP) == &"gravel", "Gravel shore")
	_check(_steps.surface_at(Vector3(35,50.9,165), ground, Vector3.UP) == &"water", "Shallows")

	_actor.place_at(Vector3(400,55.05,70), -PI/2)
	await _ticks(90)
	_check(mix._aragvi.playing and mix._aragvi.volume_linear > .32, "Aragvi on bridge")
	_check(mix._aragvi.global_position.distance_to(Vector3(400,51,70)) < .1, "Emitter under deck")
	_check(mix._mtkvari.volume_linear < .35 * mix._aragvi.volume_linear, "Distant Mtkvari")
	Input.action_press("move_forward")
	await _ticks(65)
	Input.action_release("move_forward")
	await _ticks(45)
	_check(_contacts.size() >= 3 and _contacts.size() <= 5 and _contacts.count(&"timber") == _contacts.size(), "Wooden strides")
	_contacts.clear()
	_actor.camera_rig.rotation.y += PI
	await _ticks(35)
	_check(_contacts.is_empty(), "Silent camera orbit")
	Input.action_press("jump")
	await _ticks(10)
	Input.action_release("jump")
	_check(not _actor.is_on_floor() and _contacts.is_empty(), "No airborne steps")
	await _ticks(90)
	_check(_contacts.size() == 1, "One landing")

	_actor.place_at(game.surface(Vector2(35,155)) + Vector3.UP * .1, 0)
	await _ticks(135)
	_check(mix._mtkvari.volume_linear > .22 and not mix._aragvi.playing, "Mtkvari at bank")
	_actor.place_at(game.surface(Vector2(1022,394)) + Vector3.UP * .1, 0)
	await _ticks(150)
	_check(not mix._mtkvari.playing and not mix._aragvi.playing, "High ridge beyond river range")
	_check(mix._wind.volume_linear > valley_wind and mix._wind.volume_linear < .09, "Gentle ridge wind")
	_actor.reset_to_spawn()
	await _ticks(10)
	await mix._portal._enter()
	await _ticks(22)
	_check(mix._room.playing and mix._wind.playing, "Crossfade at doorway")
	await _ticks(130)
	_check(not mix._wind.playing and mix._room.playing, "Interior hush")
	_contacts.clear()
	Input.action_press("move_forward")
	await _ticks(55)
	Input.action_release("move_forward")
	_check(_contacts.count(&"nave") >= 2, "Reverberant stone inside")
	mix._portal._leave()
	await _ticks(150)
	_check(mix._wind.playing and not mix._room.playing, "Outdoor sound restored")
	await preload("res://tests/valley_test_cleanup.gd").unload(game)
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("PASS: valley foot contacts, materials, 3D rivers, elevation, portal crossfades.")
	quit(0 if _failures.is_empty() else 1)


func _on_contact(point: Vector3, collider: Object, normal: Vector3, _strength: float) -> void:
	var material := _steps.surface_at(point, collider, normal)
	_contacts.append(material)
	var last := _steps._voices[_steps._next - 1]
	for offset in [2, 3]:
		_check(last.stream != _steps._voices[_steps._next - offset].stream, "Vary consecutive strides")
	_check(last.bus == &"SFX" and last.stream in Steps.CLIPS[material], "Contact routed to SFX")
	_check(last.global_position.distance_to(point) < .01, "Contact at boot")
	_check(last.attenuation_model == AudioStreamPlayer3D.ATTENUATION_DISABLED and is_equal_approx(last.max_db, -16.0),
		"Retracting the camera cannot boost the player's footfalls")
	_check(last.volume_linear >= .09 and last.volume_linear <= .158, "Footstep levels from walking to hard landings")


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
