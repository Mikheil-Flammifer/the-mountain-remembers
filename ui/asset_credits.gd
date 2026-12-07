extends CanvasLayer
## Read-only source attribution shipped with the game, with no modal or frame work.

const SOURCE_URL := "https://sketchfab.com/3d-models/svetitskhoveli-cathedral-mtskheta-georgia-22362072fe5d4bd08ea78e89df4b3e4c"
const LICENSE_URL := "https://creativecommons.org/licenses/by/4.0/"
const CREATOR := "bumbeishvili"
const JVARI_CREATOR := "Mikhail Volkov"
const JVARI_SOURCE_URL := "https://sketchfab.com/3d-models/jvari-monastery-georgia-unesco-world-heritage-6d0b08cb79d14b0a96fd152e5e272b9d"

@export var jvari_preview := false

@onready var panel: PanelContainer = $Panel
@onready var heading: Label = $Panel/Rows/Heading
@onready var model_title: Label = $Panel/Rows/ModelTitle
@onready var creator: Label = $Panel/Rows/Creator
@onready var source_heading: Label = $Panel/Rows/SourceHeading
@onready var source_url: Label = $Panel/Rows/SourceURL
@onready var license_heading: Label = $Panel/Rows/LicenseHeading
@onready var license_url: Label = $Panel/Rows/LicenseURL
@onready var changes: Label = $Panel/Rows/Changes
@onready var hint: Label = $Panel/Rows/Hint

var _camera: Node
var _requested_visible := false
var _story_mode: StringName = &""


func _ready() -> void:
	_resolve_actor.call_deferred()
	_refresh()


func _resolve_actor() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	_camera = scene.get_node_or_null("Xizane/CameraRig")
	var story := scene.get_node_or_null("StorySession")
	if story != null:
		if story.has_signal("mode_changed"):
			story.connect("mode_changed", _on_story_mode_changed)
		if story.has_method("get_mode"):
			_story_mode = story.call("get_mode")
	_refresh()


func _input(event: InputEvent) -> void:
	if is_instance_valid(_camera) and _camera.call("is_modal_blocked"):
		return
	if not InputMap.has_action("toggle_asset_credits"):
		return
	if not event.is_action_pressed("toggle_asset_credits") or event.is_echo():
		return
	# Story panels temporarily hide credits without changing the user's choice.
	if not _story_mode.is_empty():
		return
	if not _requested_visible:
		if not is_instance_valid(_camera) or not _camera.has_method("is_control_active"):
			return
		if not _camera.call("is_control_active"):
			return
	_requested_visible = not _requested_visible
	_refresh()
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _on_story_mode_changed(mode: StringName) -> void:
	_story_mode = mode
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	panel.visible = _requested_visible and _story_mode.is_empty()
	heading.text = tr("Asset credits")
	model_title.text = tr("Jvari Monastery, Mtskheta, Georgia") if jvari_preview else tr("Svetitskhoveli Cathedral, Mtskheta, Georgia")
	creator.text = tr("Original model by %s") % (JVARI_CREATOR if jvari_preview else CREATOR)
	source_heading.text = tr("Source model")
	source_url.text = JVARI_SOURCE_URL if jvari_preview else SOURCE_URL
	license_heading.text = tr("License: CC BY 4.0")
	license_url.text = LICENSE_URL
	changes.text = tr("Modified for The Mountain Remembers: exterior cropped, meshes simplified, atlas optimized and restyled, approximate stone infill and plain cross added.") if jvari_preview else tr("Modified for The Mountain Remembers: cropped, simplified, historically cleaned and restyled; scan-traced enclosure approximated.")
	hint.text = tr("F9 hides this panel")
