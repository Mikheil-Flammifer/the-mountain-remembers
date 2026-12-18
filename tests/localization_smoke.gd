extends SceneTree
## Real English/Georgian UI, catalogue, font, and preference checks.
## All writes are redirected to a unique test folder before keyboard input.
## Run: godot --headless --path . --script res://tests/localization_smoke.gd

const MAIN := preload("res://scenes/main/main.tscn")
const MANAGER := preload("res://localization/manager.gd")
const WAYFARER := preload("res://data/dialogues/wayfarer.tres")
const TERMS := preload("res://localization/weapon_terms.gd")
const CATALOGUES := ["res://localization/messages.csv", "res://localization/weapon_parts.csv"]

var _failures: Array[String] = []
var _manager: Node
var _original_settings_path: String
var _original_locale: String
var _test_root: String
var _scene: Node3D
var _progress: Node
var _session: Node
var _ui: CanvasLayer
var _camera: Node
var _equipment: Node
var _details: CanvasLayer
var _catalogue_rows: Array[PackedStringArray] = []
var _progress_changes: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_manager = root.get_node_or_null("Localization")
	if _manager == null:
		_check(false, "The Localization autoload exists.")
		_finish()
		return
	_original_settings_path = str(_manager.get("settings_path"))
	_original_locale = str(_manager.get("current_locale"))
	_test_root = "user://localization_smoke_%s_%s" % [OS.get_process_id(),Time.get_ticks_usec()]
	_check(DirAccess.make_dir_recursive_absolute(_test_root) == OK, "The isolated localization directory is writable.")
	_manager.set("settings_path", _test_root + "/settings.cfg")
	var configuration := ConfigFile.new()
	configuration.set_value("audio", "volume", 0.75)
	_check(configuration.save(_test_root + "/settings.cfg") == OK, "The isolated preference fixture can be created.")
	_manager.call("set_language", "en", false)
	_check_catalogues()
	await _create_scene()
	_check_font_coverage()
	await _check_performance_panel()
	await _check_parts_panel()
	await _check_live_dialogue()
	await _check_live_journal()
	_check_preference_reload()
	_scene.queue_free()
	current_scene = null
	await _ticks(2)
	_manager.set("settings_path", _original_settings_path)
	_manager.call("set_language", _original_locale, false)
	_remove_test_tree(_test_root)
	_check(not DirAccess.dir_exists_absolute(_test_root), "The test removes only its own isolated data.")
	_finish()


func _check_catalogues() -> void:
	var keys: Dictionary = {}
	var format_pattern := RegEx.new()
	_check(format_pattern.compile("(?<!%)%[-+0 #]*[0-9]*(?:\\.[0-9]+)?[sdif]") == OK, "The placeholder validator compiles.")
	for path in CATALOGUES:
		var file := FileAccess.open(path,FileAccess.READ)
		_check(file != null, "%s is readable." % path)
		if file == null:
			continue
		_check(file.get_csv_line() == PackedStringArray(["keys","en","ka"]), "%s declares the two supported locales." % path)
		while not file.eof_reached():
			var row := file.get_csv_line()
			if row.size() == 1 and row[0].is_empty():
				continue
			_check(row.size() == 3, "%s contains complete three-column records." % path)
			if row.size() != 3:
				continue
			_check(not keys.has(row[0]), "Translation key occurs once: %s" % row[0])
			keys[row[0]] = true
			_check(not row[0].is_empty() and row[1] == row[0] and not row[2].strip_edges().is_empty(), "English keys and Georgian values are complete: %s" % row[0])
			var english_formats: Array[String] = []
			var georgian_formats: Array[String] = []
			for match_result in format_pattern.search_all(row[1]):
				english_formats.append(match_result.get_string())
			for match_result in format_pattern.search_all(row[2]):
				georgian_formats.append(match_result.get_string())
			_check(english_formats == georgian_formats, "Translation preserves format arguments: %s" % row[0])
			_catalogue_rows.append(row)
		file.close()
	_check(_catalogue_rows.size() >= 100, "The catalogue covers the existing interface and story text.")
	_manager.call("set_language", "ka", false)
	for row in _catalogue_rows:
		var translated := String(TranslationServer.translate(row[0]))
		if translated != row[2]:
			print("Catalogue mismatch: ",JSON.stringify({"key":row[0],"expected":row[2],"actual":translated}))
		_check(translated == row[2], "The imported Georgian catalogue resolves: %s" % row[0])
	_manager.call("set_language", "en", false)
	for row in _catalogue_rows:
		_check(String(TranslationServer.translate(row[0])) == row[1], "The imported English catalogue resolves: %s" % row[0])


func _create_scene() -> void:
	root.size = Vector2i(1280,720)
	_scene = MAIN.instantiate() as Node3D
	_progress = _scene.get_node("StoryProgress")
	_progress.set("save_path", _test_root + "/story.json")
	root.add_child(_scene)
	current_scene = _scene
	_ui = _scene.get_node("StoryUI") as CanvasLayer
	_session = _scene.get_node("StorySession")
	_camera = _scene.get_node("Xizane/CameraRig")
	_equipment = _scene.get_node("Xizane/EquipmentComponent")
	_details = _scene.get_node("WeaponDetails") as CanvasLayer
	_camera.call("capture_mouse")
	await _ticks(24)
	_check(bool(_camera.call("is_control_active")), "The actual main scene accepts captured gameplay controls.")


func _check_font_coverage() -> void:
	var label := _ui.get("dialogue_text") as Label
	var font := label.get_theme_font("font")
	var characters: Dictionary = {}
	for row in _catalogue_rows:
		for index in row[2].length():
			var codepoint := row[2].unicode_at(index)
			if (codepoint >= 0x10D0 and codepoint <= 0x10FF) or (codepoint >= 0x1C90 and codepoint <= 0x1CBF):
				characters[codepoint] = true
	_check(characters.size() >= 33, "The glyph check covers the modern Georgian alphabet used by the catalogue.")
	for codepoint: int in characters:
		_check(_font_has_char(font,codepoint), "The actual configured dialogue font chain provides Georgian codepoint %d." % codepoint)
	var bundled := load(MANAGER.GEORGIAN_FONT_PATH) as Font
	_check(bundled != null and font.fallbacks.has(bundled), "The UI explicitly uses the bundled Georgian font fallback.")
	print("Localization catalogue rows=%d; Georgian codepoints checked=%d" % [_catalogue_rows.size(),characters.size()])


func _font_has_char(font: Font, codepoint: int) -> bool:
	if font.has_char(codepoint):
		return true
	for fallback in font.fallbacks:
		if _font_has_char(fallback,codepoint):
			return true
	return false


func _check_performance_panel() -> void:
	var hud := _scene.get_node("PrototypeHUD")
	var panel := hud.get_node("%PerformanceDetails") as Label
	var equipment_summary := hud.get_node("%EquipmentStatus") as Label
	_check(equipment_summary.text.contains("Curved sword"), "The HUD formats the equipped item name in English.")
	_equipment.call("unequip", &"head")
	_check(equipment_summary.text.contains("Headgear off"), "Unequipping updates the UI summary through the equipment signal.")
	_equipment.call("toggle_slot", &"head")
	_check(not equipment_summary.text.contains("Headgear off"), "Re-equipping updates the summary without a polling loop.")
	var camera_zone := hud.get_node("%CameraDeadZoneOverlay") as Control
	_check(not panel.visible and not camera_zone.visible, "Performance details and the camera zone are hidden at startup.")
	await _tap_key(KEY_F3)
	_check(panel.visible and camera_zone.visible and panel.text.begins_with("Frame "), "F3 opens live performance details and the camera zone together.")
	if DisplayServer.get_name() == "headless":
		_check(panel.text.contains("CPU render —  ·  GPU —") and panel.text.contains("Visible draws —"),
			"Unavailable render times and draw counts appear as dashes in headless mode.")
	await _tap_key(KEY_F8)
	_check(panel.text.begins_with("კადრი ") and panel.text.contains("ვიდეომეხსიერება"), "The open performance panel translates in place.")
	_check(equipment_summary.text.contains(TranslationServer.translate(&"Curved sword"))
		and not equipment_summary.text.contains("Curved sword"),
		"The UI translates equipment names in place without changing component state.")
	_check(root.get_visible_rect().encloses(panel.get_global_rect()), "The Georgian performance details fit the gameplay viewport.")
	await _tap_key(KEY_F3)
	_check(not panel.visible and not camera_zone.visible, "A second F3 hides performance details and the camera zone.")
	await _tap_key(KEY_F8)


func _check_parts_panel() -> void:
	await _tap_key(KEY_F7)
	var panel := _details.get("panel") as PanelContainer
	_check(panel.visible and bool(_camera.call("is_control_active")), "F7 opens the read-only parts panel without blocking movement.")
	_check((_details.get("weapon_name") as Label).text == "Curved sword", "The parts panel names the initially equipped curved sword.")
	_check(_part_row_texts().has("• Spine"), "The curved sword includes its unsharpened spine label.")
	await _tap_key(KEY_RIGHT)
	_check((_details.get("weapon_name") as Label).text == "Straight sword", "The open panel updates when Right Arrow selects another sword.")
	_check(not _part_row_texts().has("• Spine"), "The straight double-edged sword does not claim a spine.")
	await _tap_key(KEY_F8)
	_check(_manager.get("current_locale") == "ka", "Physical F8 switches to Georgian.")
	_check((_details.get("heading") as Label).text == "იარაღის ნაწილები", "The open parts heading translates in place.")
	_check((_details.get("weapon_name") as Label).text == "სწორი მახვილი", "The selected sword name translates in place.")
	_check(_part_row_texts().has("• პირი") and not _part_row_texts().has("• ყუა"), "Translated anatomy remains correct for the selected straight sword.")
	var summary := (_scene.get_node("PrototypeHUD").get("equipment_status") as Label).text
	_check(summary.contains("სწორი მახვილი"), "The equipment summary refreshes with the language.")
	_check(summary.contains("ხევსურული ჯაჭვის პერანგი") and summary.contains("ხევსურული ჩაჩქანი"), "The default mail coat and headgear show their Georgian item names in the live HUD.")
	await _tap_key(KEY_F8)
	_check(_manager.get("current_locale") == "en", "A second F8 returns to English.")


func _check_live_dialogue() -> void:
	# Seed a real discovery so language changes can be checked against saved bytes.
	_check(bool(_progress.call("record_discovery", &"folded_note")), "The isolated journal records its fixture discovery.")
	var objective := _ui.get("objective_label") as Label
	_check(objective.text == "Ask the wayfarer about the unsigned sketch.", "The authored note objective reaches the English UI.")
	var before_ids: PackedStringArray = _progress.call("get_discoveries")
	var before_bytes := FileAccess.get_file_as_bytes(_test_root + "/story.json")
	_progress.connect("progress_changed", func() -> void: _progress_changes += 1)
	_check(bool(_session.call("start_dialogue",WAYFARER)), "The real authored dialogue opens.")
	await _ticks(3)
	var node_before: StringName = _session.call("get_current_node_id")
	var choices_before: Array = _session.call("get_available_choices")
	var choices_box := _ui.get("choices_box") as VBoxContainer
	var buttons_before := choices_box.get_children()
	_check(buttons_before.size() == 3, "The seeded discovery exposes the authored conditional choice.")
	var sword_before: Resource = _equipment.call("get_equipped_item", &"right_hand")
	await _tap_key(KEY_RIGHT)
	await _tap_key(KEY_F7)
	_check(_equipment.call("get_equipped_item", &"right_hand") == sword_before, "Dialogue blocks Right Arrow equipment changes.")
	_check(not (_details.get("panel") as PanelContainer).visible, "The parts panel stays hidden while dialogue is open.")
	await _tap_key(KEY_F8)
	_check(_manager.get("current_locale") == "ka", "F8 remains available during a story modal.")
	_check(objective.text == "მგზავრს ხელმოუწერელ ჩანახატზე ჰკითხე.", "The authored note objective translates in place.")
	_check((_ui.get("dialogue_text") as Label).text == String(TranslationServer.translate("Looking for someone?")), "The current dialogue text translates in place.")
	_check((_ui.get("speaker_label") as Label).text == String(TranslationServer.translate("Wayfarer")), "The current speaker label translates.")
	_check(_session.call("get_current_node_id") == node_before and _session.call("get_available_choices") == choices_before, "Language switching preserves dialogue position and available choices.")
	_check(choices_box.get_children() == buttons_before, "Language switching preserves existing choice controls and focus targets.")
	for index in choices_before.size():
		var expected := String(TranslationServer.translate("%d.  %s")) % [index+1,String(TranslationServer.translate(str(choices_before[index]["text"])))]
		_check((buttons_before[index] as Button).text == expected, "Choice %d uses the translated authored text." % index)
	_check(_progress.call("get_discoveries") == before_ids and _progress_changes == 0, "Language changes do not award discoveries again.")
	_check(FileAccess.get_file_as_bytes(_test_root + "/story.json") == before_bytes, "Language changes leave saved story IDs and journal bytes unchanged.")
	_session.call("close_modal")
	await _ticks(4)
	_check((_details.get("panel") as PanelContainer).visible, "F7 input blocked by dialogue does not toggle the panel's requested state.")
	_check(bool(_camera.call("is_control_active")), "Closing dialogue restores the existing control state.")


func _check_live_journal() -> void:
	await _tap_key(KEY_J)
	var entries := _ui.get("journal_entries") as VBoxContainer
	var nodes_before := entries.get_children()
	var first_before := (nodes_before[0] as Label).text
	var before_ids: PackedStringArray = _progress.call("get_discoveries")
	var before_bytes := FileAccess.get_file_as_bytes(_test_root + "/story.json")
	await _tap_key(KEY_F8)
	_check(_manager.get("current_locale") == "en", "F8 can switch language while the journal is open.")
	_check(entries.get_children() == nodes_before and (nodes_before[0] as Label).text != first_before, "The open journal translates its existing entries without rebuilding them.")
	_check((_ui.get("save_status_label") as Label).text == "Journal saved.", "The journal's formatted save status follows the selected language.")
	_check(_progress.call("get_discoveries") == before_ids and FileAccess.get_file_as_bytes(_test_root + "/story.json") == before_bytes, "Journal language changes preserve discovery IDs and saved bytes.")
	_session.call("close_modal")
	await _ticks(3)
	await _tap_key(KEY_F8)
	_check(_manager.get("current_locale") == "ka", "The persisted preference fixture ends in Georgian.")


func _check_preference_reload() -> void:
	var settings := ConfigFile.new()
	_check(settings.load(_test_root + "/settings.cfg") == OK, "F8 saves the preference to the isolated settings file.")
	_check(settings.get_value("interface","language","") == "ka", "The stored language code is Georgian.")
	_check(settings.get_value("audio","volume",0.0) == 0.75, "Saving language preserves unrelated settings.")
	var before_bytes := FileAccess.get_file_as_bytes(_test_root + "/settings.cfg")
	_check(not bool(_manager.call("set_language","unsupported-locale")), "An unsupported language is rejected.")
	_check(_manager.get("current_locale") == "ka" and FileAccess.get_file_as_bytes(_test_root + "/settings.cfg") == before_bytes, "A rejected language preserves the active and persisted preference.")
	var reloaded := MANAGER.new()
	reloaded.settings_path = _test_root + "/settings.cfg"
	root.add_child(reloaded)
	_check(reloaded.current_locale == "ka" and TranslationServer.get_locale() == "ka", "A fresh manager reloads the saved Georgian preference.")
	reloaded.set_process_input(false)
	reloaded.queue_free()


func _part_row_texts() -> Array[String]:
	var labels: Array[String] = []
	for child in (_details.get("part_rows") as VBoxContainer).get_children():
		if child is Label:
			labels.append(child.text)
	return labels


func _tap_key(key: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _ticks(2)


func _ticks(count: int) -> void:
	for tick in count:
		await physics_frame
		await process_frame


func _remove_test_tree(path: String) -> void:
	if not path.begins_with(_test_root) or _test_root.is_empty():
		return
	var directory := DirAccess.open(path)
	if directory == null:
		return
	for entry in directory.get_files():
		DirAccess.remove_absolute(path.path_join(entry))
	for entry in directory.get_directories():
		_remove_test_tree(path.path_join(entry))
	DirAccess.remove_absolute(path)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("PASS: localization (catalogues, Georgian glyphs, performance panel, equipment controls, live dialogue and journal, unchanged story IDs, isolated preference reload).")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
		quit(1)
