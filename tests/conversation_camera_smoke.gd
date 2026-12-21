extends SceneTree
## Exercise the real F5 approach, a close rear approach and blocked views.

const Player = preload("res://actors/player/player.gd")

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game := preload("res://scenes/main/mtskheta.tscn").instantiate()
	var progress := game.get_node("StoryProgress")
	progress.load_on_ready = false
	progress.save_path = "user://conversation_camera_%s.json" % OS.get_process_id()
	root.add_child(game)
	current_scene = game
	var player: Player = game.get_node("Xizane")
	var rig := player.camera_rig
	var speaker := game.get_node("Monk") as Node3D
	var priest := game.get_node("Priest") as Node3D
	var story := game.get_node("StorySession")
	var hud := game.get_node("PrototypeHUD") as CanvasLayer
	var panel := game.get_node("StoryUI/%DialoguePanel") as Control
	var label := speaker.get_node("NameLabel") as Label3D
	var head := speaker.global_position + Vector3.UP * 1.65
	rig.capture_mouse()
	await _settle()
	var opening := rig.camera.global_transform
	var view := root.get_visible_rect()
	var face := rig.camera.unproject_position(head)
	var other := rig.camera.unproject_position(priest.global_position + Vector3.UP * 1.65)
	_check(rig.camera.current and view.has_point(face) and view.has_point(other)
			and face.x > other.x and other.x > view.size.x * 0.55,
			"The monk and priest should be distinct to the right of Xizane.")
	for actor in [speaker, priest]:
		_check(not actor.get_node("InteractionTarget").is_available(), "Clergy have no authored lines yet.")
		_check(actor.get_node("VisualRoot/Skeleton3D/BodyRegions/Torso").mesh != null, "Clergy have a baked appearance.")
	for prop in ["StoryCorner", "EquipmentStand", "DressingStand", "PracticeTarget", "ShieldDrill", "RestPoint"]:
		var node := game.get_node(prop) as Node3D
		_check(not node.is_visible_in_tree() and not node.can_process(), prop + " should be inactive in F5.")
	var legacy := PackedStringArray(["folded_note", "witness_lead"])
	_check(story.journal.get_entries(legacy).is_empty() and story.journal.get_objective(legacy).is_empty()
			and progress.training_discoveries.is_empty(), "Old discoveries should have no F5 story or training effects.")

	# Supply an interaction in the test only. No draft words are attached in F5.
	var fixture := speaker.get_node("InteractionTarget")
	fixture.dialogue = preload("res://data/dialogues/wayfarer.tres")
	fixture.enabled = true
	label.show()

	Input.action_press("move_forward")
	Input.action_press("move_right")
	for tick in 160:
		await physics_frame
		if player.interaction.get_current_target() != null:
			break
	Input.action_release("move_forward")
	Input.action_release("move_right")
	await _settle()
	var target := player.interaction.get_current_target()
	_check(target == fixture, "Walking diagonally reaches the monk.")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var default_zoom := rig.spring_arm.spring_length
	root.push_input(wheel)
	rig.pitch_pivot.rotation.x = -0.2
	await _settle()
	_check(rig.spring_arm.spring_length < default_zoom, "The test should start dialogue zoomed in.")
	var facing := player.visual_root.rotation
	var orbit := rig.rotation
	var pitch := rig.pitch_pivot.rotation
	var zoom := rig.spring_arm.spring_length
	_check(player.interaction.request_interaction(), "The greeting should open.")
	await _settle()
	var shot := root.get_camera_3d()
	_check(shot != rig.camera and not label.visible and not hud.visible and rig.is_modal_blocked(),
			"The conversation should replace the gameplay view and hide its overlays.")
	_check_composition(shot, player, head, panel)
	story.choose_dialogue(1)
	await _settle()
	_check(rig.camera.current and label.visible and hud.visible and rig.is_control_active(),
			"Leaving the greeting should restore the gameplay view.")
	_check(facing.is_equal_approx(player.visual_root.rotation) and orbit.is_equal_approx(rig.rotation)
			and pitch.is_equal_approx(rig.pitch_pivot.rotation) and is_equal_approx(zoom, rig.spring_arm.spring_length),
			"Closing the shot should preserve facing, orbit and zoom.")

	player.place_at(speaker.global_position + Vector3(0, 0.06, -0.8), PI)
	await _settle()
	var visual := speaker.get_node("VisualRoot") as Node3D
	var original := visual.global_basis
	_check(player.interaction.request_interaction(), "The rear approach should allow conversation.")
	await _settle()
	_check_composition(root.get_camera_3d(), player, head, panel)
	_check((-visual.global_basis.z).dot(Vector3.FORWARD) > 0.99, "The speaker should turn toward Xizane.")
	story.close_modal()
	_check(visual.global_basis.is_equal_approx(original), "The speaker should resume the idle facing.")

	for side in [-1.0, 1.0]:
		_add_wall(game, head + Vector3(side, 0, -0.4))
		await _settle()
		_check(player.interaction.request_interaction(), "A side wall should allow dialogue.")
		if side < 0.0:
			_check(shot.current and shot.global_position.x > head.x, "The camera should use the clear flank.")
		else:
			_check(rig.camera.current, "Two blocked views should leave exploration active.")
		story.close_modal()
	player.reset_to_spawn()
	await _settle()
	_check(rig.camera.global_transform.is_equal_approx(opening), "Reset should restore the opening composition.")
	for id in legacy:
		progress.record_discovery(id)
	story.open_journal()
	_check(rig.camera.current, "The journal should retain the gameplay camera.")
	var ui := game.get_node("StoryUI")
	_check(not ui.journal_badge.visible and not ui.get_node("%ResetJournalButton").visible
			and ui.journal_entries.get_child(0).text == tr("No discoveries recorded yet."),
			"Legacy discoveries should not expose the course journal or a misleading reset action.")
	story.close_modal()
	_check(not ui.get_node("Screen/ObjectivePanel").visible and progress.get_discoveries() == legacy
			and progress.get_training_points() == 0, "Keep old IDs without reviving course hints or rewards.")
	await preload("res://tests/valley_test_cleanup.gd").unload(game)
	if not _failed:
		print("PASS: courtyard framing, dialogue composition, clearance and restoration.")
	quit(1 if _failed else 0)


func _check_composition(camera: Camera3D, player: Player, head: Vector3, panel: Control) -> void:
	var a := camera.unproject_position(player.global_position + Vector3.UP * 1.65)
	var b := camera.unproject_position(head)
	var view := root.get_visible_rect()
	_check(panel.visible and view.encloses(panel.get_global_rect()) and view.has_point(a) and view.has_point(b)
			and absf(a.x - b.x) > view.size.x * 0.25 and maxf(a.y, b.y) < panel.position.y - 50,
			"Both faces should be separated and clear of the dialogue panel.")


func _add_wall(game: Node, center: Vector3) -> void:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.2, 2.0, 2.0)
	collision.shape = box
	body.add_child(collision)
	game.add_child(body)
	body.global_position = center


func _settle() -> void:
	for tick in 15:
		await physics_frame
	await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		_failed = true
