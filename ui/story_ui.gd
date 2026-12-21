extends CanvasLayer
## Story presentation only. The session owns input, progression, and mouse capture.

const InputLabels = preload("res://settings/input_labels.gd")

signal advance_requested
signal choice_requested(index: int)
signal close_requested
signal journal_requested
signal reset_journal_requested
signal retry_save_requested

var current_mode: StringName = &""
var choice_count: int = 0

@onready var screen: Control = $Screen
@onready var prompt_panel: PanelContainer = %PromptPanel
@onready var prompt_label: Label = %PromptLabel
@onready var objective_label: Label = %ObjectiveLabel
@onready var modal_backdrop: ColorRect = %ModalBackdrop
@onready var dialogue_panel: PanelContainer = %DialoguePanel
@onready var dialogue_badge: PanelContainer = %DialogueDraftBadge
@onready var speaker_label: Label = %SpeakerLabel
@onready var dialogue_text: Label = %DialogueText
@onready var dialogue_scroll: ScrollContainer = %DialogueScroll
@onready var choices_box: VBoxContainer = %ChoicesBox
@onready var continue_button: Button = %ContinueButton
@onready var journal_panel: PanelContainer = %JournalPanel
@onready var journal_badge: PanelContainer = %JournalDraftBadge
@onready var journal_entries: VBoxContainer = %JournalEntries
@onready var journal_scroll: ScrollContainer = %JournalScroll
@onready var save_status_label: Label = %SaveStatusLabel
@onready var journal_close_button: Button = %JournalCloseButton
@onready var reset_confirmation: ConfirmationDialog = $ResetConfirmation

var _prompt_text: String = ""
var _dialogue_generation: int = 0
var _layout_pending: bool = false
var _objective_source: String = ""
var _speaker_source: String = ""
var _dialogue_source: String = ""
var _choice_sources: Array[String] = []
var _save_status_source: String = ""


func _ready() -> void:
	screen.resized.connect(_request_layout)
	dialogue_panel.minimum_size_changed.connect(_request_layout)
	journal_panel.minimum_size_changed.connect(_request_layout)
	%JournalButton.pressed.connect(func() -> void: journal_requested.emit())
	continue_button.pressed.connect(_on_continue_pressed)
	%DialogueCloseButton.pressed.connect(func() -> void: close_requested.emit())
	journal_close_button.pressed.connect(func() -> void: close_requested.emit())
	%ResetJournalButton.pressed.connect(_on_reset_pressed)
	%RetrySaveButton.pressed.connect(func() -> void: retry_save_requested.emit())
	reset_confirmation.confirmed.connect(_on_reset_confirmed)
	var settings := get_node_or_null("/root/GameSettings")
	if settings != null:
		settings.connect("bindings_changed", _refresh_binding_hints)
	_capture_static_sources(screen)
	_refresh_translations()
	_layout_modals()
	close_modal()


func show_prompt(text: String) -> void:
	_prompt_text = text
	prompt_label.text = tr("%s  ·  %s") % [InputLabels.key_label(&"interact"), tr(text)] if not text.is_empty() else ""
	prompt_panel.visible = current_mode == &"" and not text.is_empty()


func show_objective(text: String) -> void:
	_objective_source = text
	objective_label.text = tr(text)
	$Screen/ObjectivePanel.visible = not text.is_empty() and current_mode != &"dialogue"


func show_dialogue(speaker: String, text: String, choices: Array[String], is_draft: bool = true) -> void:
	_speaker_source = speaker
	_dialogue_source = text
	_choice_sources = choices.duplicate()
	current_mode = &"dialogue"
	_dialogue_generation += 1
	choice_count = choices.size()
	$Screen/ObjectivePanel.hide()
	modal_backdrop.color.a = 0.05
	modal_backdrop.show()
	dialogue_panel.show()
	journal_panel.hide()
	prompt_panel.hide()
	dialogue_badge.visible = is_draft
	speaker_label.text = tr(speaker)
	dialogue_text.text = tr(text)
	dialogue_scroll.scroll_vertical = 0
	_clear_children(choices_box)
	for index in choices.size():
		var button := Button.new()
		button.text = tr("%d.  %s") % [index + 1, tr(choices[index])]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 42.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_choice_pressed.bind(index, _dialogue_generation))
		choices_box.add_child(button)
	continue_button.visible = choices.is_empty()
	choices_box.visible = not choices.is_empty()
	_request_layout()
	_focus_dialogue.call_deferred(_dialogue_generation)


func show_journal(entries: Array[Dictionary], save_status: String, is_draft: bool = true) -> void:
	current_mode = &"journal"
	_dialogue_generation += 1
	choice_count = 0
	modal_backdrop.color.a = 0.72
	modal_backdrop.show()
	dialogue_panel.hide()
	journal_panel.show()
	prompt_panel.hide()
	journal_badge.visible = is_draft
	%ResetJournalButton.visible = is_draft or not entries.is_empty()
	_clear_children(journal_entries)
	if entries.is_empty():
		var empty_label := Label.new()
		_set_source_label(empty_label, "No discoveries recorded yet.")
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_label.add_theme_color_override("font_color", Color(0.73, 0.78, 0.74))
		journal_entries.add_child(empty_label)
	else:
		for entry in entries:
			var heading := Label.new()
			_set_source_label(heading, str(entry.get("title", "Discovery")))
			heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			heading.add_theme_font_size_override("font_size", 21)
			heading.add_theme_color_override("font_color", Color(0.88, 0.75, 0.5))
			journal_entries.add_child(heading)
			var body := Label.new()
			_set_source_label(body, str(entry.get("body", "")))
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			journal_entries.add_child(body)
			var spacer := Control.new()
			spacer.custom_minimum_size.y = 10.0
			journal_entries.add_child(spacer)
	set_save_status(save_status)
	journal_scroll.scroll_vertical = 0
	_request_layout()
	_focus_journal.call_deferred()


func set_save_status(text: String) -> void:
	_save_status_source = text
	save_status_label.text = tr(text)


func close_modal() -> void:
	current_mode = &""
	choice_count = 0
	_dialogue_generation += 1
	reset_confirmation.hide()
	$Screen/ObjectivePanel.visible = not _objective_source.is_empty()
	modal_backdrop.hide()
	dialogue_panel.hide()
	journal_panel.hide()
	prompt_panel.visible = not _prompt_text.is_empty()
	var focus := screen.get_viewport().gui_get_focus_owner()
	if focus != null and screen.is_ancestor_of(focus):
		focus.release_focus()


func is_confirmation_open() -> bool:
	return reset_confirmation.visible


func _on_continue_pressed() -> void:
	if current_mode == &"dialogue" and choice_count == 0:
		advance_requested.emit()


func _on_choice_pressed(index: int, generation: int) -> void:
	if current_mode == &"dialogue" and generation == _dialogue_generation and index < choice_count:
		choice_requested.emit(index)


func _on_reset_pressed() -> void:
	if current_mode != &"journal":
		return
	reset_confirmation.popup_centered(Vector2i(460, 180))
	reset_confirmation.get_cancel_button().grab_focus()


func _on_reset_confirmed() -> void:
	if current_mode == &"journal":
		reset_journal_requested.emit()


func _focus_dialogue(generation: int) -> void:
	if current_mode != &"dialogue" or generation != _dialogue_generation:
		return
	if choice_count > 0:
		(choices_box.get_child(0) as Button).grab_focus()
	else:
		continue_button.grab_focus()


func _focus_journal() -> void:
	if current_mode == &"journal" and not is_confirmation_open():
		journal_close_button.grab_focus()


func _clear_children(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _request_layout() -> void:
	if _layout_pending:
		return
	_layout_pending = true
	_layout_modals.call_deferred()


func _layout_modals() -> void:
	_layout_pending = false
	var available := screen.size
	var panel_width := minf(780.0, maxf(320.0, available.x - 48.0))
	var panel_height := minf(490.0, maxf(320.0, available.y - 100.0))
	journal_panel.size = Vector2(panel_width, panel_height)
	journal_panel.position = (available - journal_panel.size) * 0.5

	# Keep faces clear above the replies. The scroll area reserves two lines.
	dialogue_panel.size = Vector2(minf(960.0, available.x - 48.0), dialogue_panel.get_combined_minimum_size().y)
	dialogue_panel.position = Vector2((available.x - dialogue_panel.size.x) * 0.5,
			available.y - dialogue_panel.size.y - 20.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_translations()


func _set_source_label(label: Label, source: String) -> void:
	label.set_meta("translation_source", source)
	label.text = tr(source)


func _capture_static_sources(node: Node) -> void:
	if (node is Label or node is Button) and not node in [prompt_label, objective_label, speaker_label, dialogue_text, save_status_label]:
		node.set_meta("translation_source", str(node.get("text")))
	for child in node.get_children():
		_capture_static_sources(child)


func _translate_source_controls(node: Node) -> void:
	if node.has_meta("translation_source"):
		node.set("text", tr(str(node.get_meta("translation_source"))))
	for child in node.get_children():
		_translate_source_controls(child)


func _refresh_translations() -> void:
	# Update presentation in place: do not re-enter a dialogue node, award its
	# discoveries again, reset the scroll, or steal the current keyboard focus.
	_translate_source_controls(screen)
	_refresh_binding_hints()
	prompt_label.text = tr("%s  ·  %s") % [InputLabels.key_label(&"interact"), tr(_prompt_text)] if not _prompt_text.is_empty() else ""
	objective_label.text = tr(_objective_source)
	speaker_label.text = tr(_speaker_source)
	dialogue_text.text = tr(_dialogue_source)
	if current_mode == &"dialogue":
		for index in mini(_choice_sources.size(), choices_box.get_child_count()):
			(choices_box.get_child(index) as Button).text = tr("%d.  %s") % [index + 1, tr(_choice_sources[index])]
	save_status_label.text = tr(_save_status_source)
	reset_confirmation.title = tr("Reset journal")
	reset_confirmation.dialog_text = tr("Clear all recorded discoveries?\nThis starts a new journal.")
	reset_confirmation.ok_button_text = tr("Reset journal")
	reset_confirmation.cancel_button_text = tr("Keep journal")
	_request_layout()


func _refresh_binding_hints() -> void:
	%JournalButton.text = tr("Journal  [%s]") % InputLabels.key_label(&"open_journal")
	continue_button.text = tr("Continue  [%s / Enter]") % InputLabels.key_label(&"interact")
	journal_close_button.text = tr("Close  [%s / Esc]") % InputLabels.key_label(&"open_journal")
	prompt_label.text = tr("%s  ·  %s") % [InputLabels.key_label(&"interact"), tr(_prompt_text)] if not _prompt_text.is_empty() else ""
	_request_layout()
