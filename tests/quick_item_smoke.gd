extends SceneTree
## Tests the authored pickup, quick-slot use, and saved collection through F5 controls.

const Main = preload("res://scenes/main/main.tscn")
const Player = preload("res://actors/player/player.gd")
const PICKUP_PATH := "DressingStand/FieldDressingPickup"
const ITEM_ID := &"field_dressing"
const RECEIPT_ID := &"courtyard_field_dressing"

var _scene: Node3D
var _player: Player
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var directory := "user://quick_item_smoke_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	_check(DirAccess.make_dir_recursive_absolute(directory) == OK, "The isolated test directory is writable.")
	var save_path := directory.path_join("journal.json")
	await _start_scene(save_path)
	_check(_hud_item_id().is_empty(), "The upper HUD slot starts empty.")
	await _tap(KEY_E)
	_check(_scene.has_node(PICKUP_PATH), "The item cannot be collected from spawn.")
	_player.place_at(Vector3(4.35, 0.03, 7.7), 0.0)
	await _ticks(14)
	var placed := _scene.get_node(PICKUP_PATH)
	_check(_player.interaction.get_current_target() == placed.get_node("InteractionTarget"),
		"The field dressing has a normal Interact prompt.")
	var loadout := _player.equipment.capture_loadout()
	await _tap(KEY_E)
	_check(not _scene.has_node(PICKUP_PATH) and _hud_item_id() == ITEM_ID,
		"Collecting the dressing removes its world visual and fills the quick slot.")
	_check(_player.equipment.capture_loadout() == loadout, "Collecting a regular item preserves equipped gear.")
	await _close_scene()

	await _start_scene(save_path)
	_check(not _scene.has_node(PICKUP_PATH) and _hud_item_id() == ITEM_ID,
		"The carried supply and removed pickup survive a restart.")
	await _tap(KEY_I)
	var panel := _scene.get_node("InventoryPanel")
	panel.select_category(&"items")
	var list := panel.get_node("%Items") as ItemList
	_check(panel.is_open() and list.item_count == 1 and list.get_item_metadata(0) == ITEM_ID
		and list.get_item_icon(0) != null and not panel.get_node("%EquipButton").is_visible_in_tree(),
		"The Items category shows the supply with its portrait and context.")
	_check(panel.get_node("%ItemDescription").text.contains("35"), "The inventory describes the authored healing effect.")
	await _tap(KEY_ESCAPE)
	await _ticks(6)
	await _tap(KEY_C)
	_check(_hud_item_id() == ITEM_ID and _player.stats.health == 100.0, "Full-health use keeps the dressing.")
	_player.stats.apply_damage(50.0)
	await _tap(KEY_J)
	await _tap(KEY_C)
	_check(_hud_item_id() == ITEM_ID and _player.stats.health == 50.0, "An open journal blocks quick-use.")
	await _tap(KEY_J)
	await _ticks(6)
	await _tap(KEY_C)
	_check(_hud_item_id().is_empty() and _player.stats.health == 85.0,
		"Quick-use restores 35 health and removes the dressing from the upper slot.")
	await _tap(KEY_C)
	_check(_player.stats.health == 85.0 and _player.inventory.has_collected(RECEIPT_ID),
		"Repeated input cannot heal again and the original pickup receipt stays recorded.")
	await _close_scene()

	await _start_scene(save_path)
	_check(_hud_item_id().is_empty() and not _scene.has_node(PICKUP_PATH)
		and _player.inventory.has_collected(RECEIPT_ID), "A used dressing and its world pickup stay gone after restart.")
	await _close_scene()
	for file in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	DirAccess.remove_absolute(directory)
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("PASS: field dressing (E pickup, Items portrait, HUD slot, C healing, modal gate, and persistence).")
	quit(0 if _failures.is_empty() else 1)


func _start_scene(save_path: String) -> void:
	_scene = Main.instantiate()
	_scene.get_node("StoryProgress").save_path = save_path
	root.add_child(_scene)
	current_scene = _scene
	_player = _scene.get_node("Xizane")
	_player.camera_rig.capture_mouse()
	await _ticks(12)


func _close_scene() -> void:
	_scene.queue_free()
	await process_frame
	await process_frame


func _hud_item_id() -> StringName:
	return _scene.get_node("PrototypeHUD").player_hud.get_quick_item_id()


func _tap(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _ticks(3)


func _ticks(count: int) -> void:
	for _tick in count:
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
