extends SceneTree
## Standalone F6 entry must work without the main scene's story controller.

const PREVIEW = preload("res://world/mtskheta/svetitskhoveli_full_preview.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var preview := PREVIEW.instantiate()
	root.add_child(preview)
	current_scene = preview
	var player := preview.get_node("Xizane")
	var portal := preview.get_node("Exterior/InteriorPortal")
	var prompt := preview.get_node("PreviewControls/InteractionPrompt") as Label
	await _ticks(10)
	player.get_node("CameraRig").call("capture_mouse")
	var entrance := portal.get_node("Entrance") as Node3D
	var approach := portal.get_node("OutsideReturn") as Marker3D
	var direction := entrance.global_position - approach.global_position
	player.call("place_at", approach.global_position, atan2(-direction.x, -direction.z))
	await _ticks(24)
	player.get_node("InteractionComponent").call("refresh_target")
	if not prompt.visible or prompt.text.is_empty():
		push_error("The standalone preview must present the selected door")
		quit(1)
		return
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.keycode = KEY_E
		event.pressed = pressed
		Input.parse_input_event(event)
		await _ticks(3)
	# Fixed-FPS runs can advance many ticks before a background read finishes.
	var deadline := Time.get_ticks_msec() + 5000
	while player.get_node("CameraRig").is_modal_blocked() and Time.get_ticks_msec() < deadline:
		await process_frame
	await _ticks(3)
	if not portal.call("is_inside_cathedral") or prompt.visible:
		push_error("Preview entry failed or left the prompt visible")
		quit(1)
		return
	print("PASS: standalone cathedral prompt and physical E without StorySession.")
	quit(0)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
