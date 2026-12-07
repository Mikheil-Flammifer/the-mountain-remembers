extends Node
## Language selection is separate from journal progress and immutable story data.
## Add a locale/catalog in project settings, then extend SUPPORTED_LOCALES.

signal language_changed(locale: String)

const SUPPORTED_LOCALES: Array[String] = ["en", "ka"]
const DEFAULT_LOCALE := "en"
const GEORGIAN_FONT_PATH := "res://localization/fonts/NotoSansGeorgian-Regular.ttf"

@export var settings_path: String = "user://settings.cfg"
var current_locale: String = DEFAULT_LOCALE
var last_save_error: Error = OK


func _ready() -> void:
	_install_font_fallback()
	var settings := ConfigFile.new()
	var requested := DEFAULT_LOCALE
	if settings.load(settings_path) == OK:
		requested = str(settings.get_value("interface", "language", DEFAULT_LOCALE))
	if not set_language(requested, false):
		set_language(DEFAULT_LOCALE, false)


func _input(event: InputEvent) -> void:
	# Do not let F8 interrupt keyboard capture in the settings menu.
	var settings := get_node_or_null("/root/GameSettings")
	if settings != null and settings.call("is_menu_open"):
		return
	# Language switching must also work while a dialogue/confirmation is open.
	if event.is_action_pressed("cycle_language") and not event.is_echo():
		cycle_language()
		get_viewport().set_input_as_handled()


func set_language(locale: String, persist: bool = true) -> bool:
	var normalized := TranslationServer.standardize_locale(locale).get_slice("_", 0)
	if not SUPPORTED_LOCALES.has(normalized):
		return false
	current_locale = normalized
	TranslationServer.set_locale(current_locale)
	get_tree().root.title = tr("The Mountain Remembers")
	language_changed.emit(current_locale)
	if persist:
		last_save_error = _save_preference()
		if last_save_error != OK:
			push_warning("Language changed for this session; the preference could not be saved (error %d)." % last_save_error)
	return true


func cycle_language() -> void:
	var index := SUPPORTED_LOCALES.find(current_locale)
	set_language(SUPPORTED_LOCALES[(index + 1) % SUPPORTED_LOCALES.size()])


func _save_preference() -> Error:
	var settings := ConfigFile.new()
	var load_error := settings.load(settings_path)
	# Preserve an existing unreadable settings file. A valid language still works
	# in memory; a failed write never touches story_progress_v1.json.
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		return load_error
	settings.set_value("interface", "language", current_locale)
	return settings.save(settings_path)


func _install_font_fallback() -> void:
	var georgian := load(GEORGIAN_FONT_PATH) as Font
	if georgian == null:
		push_error("The bundled Georgian UI font could not be loaded.")
		return
	# The built-in Latin font has no Georgian glyphs. Keep its appearance while
	# explicitly bundling Georgian support instead of relying on system fonts.
	var base := ThemeDB.fallback_font
	var existing := base.fallbacks
	if not existing.has(georgian):
		existing.append(georgian)
		base.fallbacks = existing
	ThemeDB.fallback_font = base
	ThemeDB.get_default_theme().default_font = base
