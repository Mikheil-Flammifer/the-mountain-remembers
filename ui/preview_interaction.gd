extends Label
## Standalone previews route interactions here. The game has its own controller.

const InteractionComponent = preload("res://actors/components/interaction_component.gd")
const InputLabels = preload("res://settings/input_labels.gd")
const Interactable = preload("res://interaction/interactable.gd")

@export var interaction: InteractionComponent

var _source := ""


func _ready() -> void:
	interaction.target_changed.connect(_on_target_changed)
	var settings := get_node_or_null("/root/GameSettings")
	if settings != null:
		settings.connect("bindings_changed", _refresh)
	_on_target_changed(interaction.get_current_target())


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo() and interaction.request_interaction():
		get_viewport().set_input_as_handled()


func _on_target_changed(target: Interactable) -> void:
	_source = target.prompt_text if is_instance_valid(target) else ""
	_refresh()


func _refresh() -> void:
	visible = not _source.is_empty()
	text = tr("%s  ·  %s") % [InputLabels.key_label(&"interact"), tr(_source)] if visible else ""
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	position.y += 100


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()
