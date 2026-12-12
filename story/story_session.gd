extends Node
## Coordinates authored dialogue, local discoveries, UI, and the control gate.
## Scene components communicate here instead of owning each other's state.

const DialogueDefinition = preload("res://data/dialogue_definition.gd")
const StoryProgress = preload("res://story/story_progress.gd")
const StoryUI = preload("res://ui/story_ui.gd")
const CameraRig = preload("res://actors/player/third_person_camera.gd")
const InteractionComponent = preload("res://actors/components/interaction_component.gd")
const Interactable = preload("res://interaction/interactable.gd")
const JOURNAL = preload("res://story/journal_catalog.tres")
const CHOICE_KEYS := [KEY_1, KEY_2, KEY_3]

signal mode_changed(mode: StringName)

@onready var progress: StoryProgress = $"../StoryProgress"
@onready var ui: StoryUI = $"../StoryUI"
@onready var camera_rig: CameraRig = $"../Xizane/CameraRig"
@onready var interaction: InteractionComponent = $"../Xizane/InteractionComponent"

var _mode: StringName = &""
var _dialogue: DialogueDefinition
var _dialogue_nodes: Dictionary = {}
var _current_node_id: StringName
var _choices: Array[Dictionary] = []


func _ready() -> void:
	interaction.target_changed.connect(_on_target_changed)
	interaction.interacted.connect(_on_interacted)
	ui.advance_requested.connect(advance_dialogue)
	ui.choice_requested.connect(choose_dialogue)
	ui.close_requested.connect(close_modal)
	ui.journal_requested.connect(open_journal)
	ui.reset_journal_requested.connect(_on_reset_requested)
	ui.retry_save_requested.connect(_on_retry_save_requested)
	progress.progress_changed.connect(_refresh_progress)
	progress.persistence_changed.connect(_refresh_save_status)
	_refresh_progress()
	_refresh_save_status()
	_on_target_changed(interaction.get_current_target())


func _input(event: InputEvent) -> void:
	if event.is_echo() or ui.is_confirmation_open():
		return
	# Settings owns the same control gate while no story panel is open.
	if _mode.is_empty() and camera_rig.is_modal_blocked():
		return
	if not _mode.is_empty():
		if event.is_action_pressed("release_mouse"):
			close_modal()
			get_viewport().set_input_as_handled()
			return
		# Choice numbers stay independent of equipment bindings.
		if _mode == &"dialogue" and not _choices.is_empty() and event is InputEventKey and event.pressed:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			var choice_index := CHOICE_KEYS.find(code)
			if choice_index >= 0:
				choose_dialogue(choice_index)
				get_viewport().set_input_as_handled()
				return
		if event.is_action_pressed("open_journal"):
			if _mode == &"journal":
				close_modal()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact"):
			if _mode == &"dialogue" and _choices.is_empty():
				advance_dialogue()
			get_viewport().set_input_as_handled()
		# Enter, Tab, arrow keys, and pointer events belong to the focused UI.
		return
	if event.is_action_pressed("open_journal"):
		open_journal()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and interaction.request_interaction():
		get_viewport().set_input_as_handled()


func start_dialogue(data: Resource) -> bool:
	if not _mode.is_empty() or camera_rig.is_modal_blocked() or not data is DialogueDefinition:
		return false
	var definition := data as DialogueDefinition
	var graph := definition.get_nodes()
	var errors := definition.validate_nodes(graph)
	if not errors.is_empty():
		push_warning("Cannot open dialogue: " + "; ".join(errors))
		return false
	var entry := definition.entry
	if not definition.repeat_entry.is_empty() and progress.has_discovery(definition.repeat_discovery):
		entry = definition.repeat_entry
	if not _begin_modal(&"dialogue", definition, graph):
		return false
	_enter_node(entry)
	return true


func advance_dialogue() -> bool:
	if _mode != &"dialogue" or not _choices.is_empty():
		return false
	var node: Dictionary = _dialogue_nodes[String(_current_node_id)]
	_follow_link(StringName(node.get("next", "")))
	return true


func choose_dialogue(index: int) -> bool:
	if _mode != &"dialogue" or index < 0 or index >= _choices.size():
		return false
	_follow_link(StringName(_choices[index].get("next", "")))
	return true


func open_journal() -> bool:
	if not _mode.is_empty() or not _begin_modal(&"journal"):
		return false
	_refresh_journal()
	return true


func close_modal() -> void:
	if _mode.is_empty():
		return
	ui.close_modal()
	_mode = &""
	_dialogue = null
	_dialogue_nodes.clear()
	_current_node_id = &""
	_choices.clear()
	camera_rig.release_control_block(self)
	interaction.refresh_target()
	mode_changed.emit(_mode)


func get_mode() -> StringName:
	return _mode


func get_current_node_id() -> StringName:
	return _current_node_id


func get_available_choices() -> Array[Dictionary]:
	return _choices.duplicate(true)


func _begin_modal(mode: StringName, dialogue: DialogueDefinition = null, graph: Dictionary = {}) -> bool:
	if not camera_rig.try_block_controls(self):
		return false
	_mode = mode
	_dialogue = dialogue
	_dialogue_nodes = graph
	ui.show_prompt("")
	mode_changed.emit(_mode)
	return true


func _enter_node(node_id: StringName) -> void:
	_current_node_id = node_id
	var node: Dictionary = _dialogue_nodes[String(node_id)]
	_choices.clear()
	var labels: Array[String] = []
	for choice: Dictionary in node.get("choices", []):
		var requirement := StringName(choice.get("requires", ""))
		if requirement.is_empty() or progress.has_discovery(requirement):
			_choices.append(choice.duplicate(true))
			labels.append(str(choice["text"]))
	ui.show_dialogue(str(node.get("speaker", "")), str(node["text"]), labels, _dialogue.is_draft)
	# Reading this node earns its discoveries. Closing the greeting earns none.
	for discovery in node.get("discoveries", PackedStringArray()):
		progress.record_discovery(StringName(discovery))


func _follow_link(next_id: StringName) -> void:
	if next_id.is_empty():
		close_modal()
	else:
		_enter_node(next_id)


func _on_target_changed(target: Interactable) -> void:
	if not _mode.is_empty() or not is_instance_valid(target):
		ui.show_prompt("")
	else:
		ui.show_prompt(target.prompt_text)


func _on_interacted(target: Interactable) -> void:
	# Non-dialogue doorway targets belong to their scene-local controller.
	if target.dialogue != null:
		start_dialogue(target.dialogue)


func _refresh_progress() -> void:
	ui.show_objective(JOURNAL.get_objective(progress.get_discoveries()))
	if _mode == &"journal":
		_refresh_journal()


func _refresh_save_status() -> void:
	ui.set_save_status(progress.get_status_text())


func _refresh_journal() -> void:
	ui.show_journal(JOURNAL.get_entries(progress.get_discoveries()), progress.get_status_text(), true)


func _on_reset_requested() -> void:
	if _mode == &"journal":
		progress.reset_progress()
		_refresh_progress()
		_refresh_save_status()


func _on_retry_save_requested() -> void:
	if _mode == &"journal":
		progress.save_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		# UI keeps the current dialogue/choice/scroll state; only formatted save
		# status and the active target need to be fetched again in the new locale.
		_refresh_save_status()
		_on_target_changed(interaction.get_current_target())
