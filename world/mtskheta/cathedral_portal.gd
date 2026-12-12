extends Node3D
## Local doorway into an independently loaded interior. The same player,
## equipment, story state, settings and camera persist across the transition.

signal interior_entered()

const Interactable = preload("res://interaction/interactable.gd")
const InputLabels = preload("res://settings/input_labels.gd")
const RegionLighting = preload("res://world/lighting/region_lighting.gd")
const SceneLoading = preload("res://infrastructure/scene_loader.gd")
const InteriorEnvironment = preload("res://assets/environments/svetitskhoveli_interior/interior_environment.tres")
const INTERIOR_PATH := "res://assets/environments/svetitskhoveli_interior/interior.tscn"
const INTERIOR_OFFSET := Vector3(1024, 0, 1024)

@onready var entrance: Interactable = $Entrance
@onready var outside_return: Marker3D = $OutsideReturn
@onready var entrance_sign: Label3D = $EntranceSign
@onready var _scene_loader: SceneLoading = get_node("/root/SceneLoader") as SceneLoading

var _scene: Node
var _player: CharacterBody3D
var _rig: Node3D
var _interaction: Node3D
var _camera: Camera3D
var _sun: DirectionalLight3D
var _old_environment: Environment
var _old_sun_visible := true
var _interior: Node3D
var _interior_request: SceneLoading.SceneRequest
var _player_near_door := false
var _settings: Node
var _busy := false
var _has_story := false
var _fade: ColorRect
var _preview_prompt: Label
var _preview_source := ""


func _ready() -> void:
	entrance_sign.text = tr("Cathedral entrance")
	$PreloadRange.body_entered.connect(_on_preload_range_entered)
	$PreloadRange.body_exited.connect(_on_preload_range_exited)
	_resolve.call_deferred()


func _resolve() -> void:
	_scene = get_tree().current_scene
	if _scene == null:
		return
	_player = _scene.get_node_or_null("Xizane") as CharacterBody3D
	if _player == null:
		return
	_rig = _player.get_node("CameraRig") as Node3D
	_camera = _rig.get_node("Pitch/SpringArm3D/Camera3D") as Camera3D
	_interaction = _player.get_node("InteractionComponent") as Node3D
	_sun = _scene.get_node_or_null("Sun") as DirectionalLight3D
	_has_story = _scene.has_node("StorySession")
	_interaction.connect("interacted", _on_interacted)
	_player.connect("returned_to_spawn", _on_returned_to_spawn)
	_settings = get_node_or_null("/root/GameSettings")
	if _settings != null:
		_settings.connect("graphics_profile_changed", _refresh_reflections)
	var layer := CanvasLayer.new()
	layer.name = "CathedralTransition"
	layer.layer = 90
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.hide()
	layer.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Main StoryUI already presents selected targets. The standalone F6
	# preview has no StorySession, so it gets a simple localized prompt.
	if not _has_story:
		var prompts := CanvasLayer.new()
		prompts.layer = 10
		add_child(prompts)
		_preview_prompt = Label.new()
		_preview_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_preview_prompt.add_theme_font_size_override("font_size", 23)
		_preview_prompt.add_theme_color_override("font_color", Color(0.94, 0.87, 0.70))
		_preview_prompt.add_theme_color_override("font_outline_color", Color(0.06, 0.055, 0.045))
		_preview_prompt.add_theme_constant_override("outline_size", 7)
		_preview_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prompts.add_child(_preview_prompt)
		_preview_prompt.hide()
		_interaction.connect("target_changed", _on_preview_target)
		if _settings != null:
			_settings.connect("bindings_changed", _refresh_preview)


func is_inside_cathedral() -> bool:
	return is_instance_valid(_interior)


func _input(event: InputEvent) -> void:
	if _has_story or not is_instance_valid(_interaction) or _busy:
		return
	if event.is_action_pressed("interact") and not event.is_echo() and _interaction.call("request_interaction"):
		get_viewport().set_input_as_handled()


func _on_interacted(target: Interactable) -> void:
	if _busy or not is_instance_valid(_rig):
		return
	if target == entrance and not is_inside_cathedral():
		_transition(true)
	elif is_inside_cathedral() and target == _interior.get_node_or_null("Exit"):
		_transition(false)


func _transition(entering: bool) -> void:
	if not _rig.call("try_block_controls", self):
		return
	_busy = true
	_fade.show()
	if DisplayServer.get_name() != "headless":
		var fade_in := create_tween()
		fade_in.tween_property(_fade, "modulate:a", 1.0, 0.18)
		await fade_in.finished
	# Physics scene changes and teleport happen outside the input callback.
	_finish_transition.call_deferred(entering)


func _finish_transition(entering: bool) -> void:
	if entering:
		await _enter()
	else:
		_leave()
	if not is_inside_tree():
		return
	# Give the spring arm and new collision objects a physics tick before
	# exposing the new view or restoring movement.
	await get_tree().physics_frame
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		var fade_out := create_tween()
		fade_out.tween_property(_fade, "modulate:a", 0.0, 0.24)
		await fade_out.finished
	_fade.hide()
	_busy = false
	_release_unused_request()
	if is_instance_valid(_rig):
		_rig.call("release_control_block", self)
	if entering and is_inside_cathedral():
		interior_entered.emit()


func _on_preload_range_entered(body: Node3D) -> void:
	if body == _player:
		_player_near_door = true
		_request_interior()


func _on_preload_range_exited(body: Node3D) -> void:
	if body == _player:
		_player_near_door = false
		_release_unused_request()


func _request_interior() -> void:
	if _interior_request == null or _interior_request.has_failed():
		_interior_request = _scene_loader.request_scene(INTERIOR_PATH)


func _release_unused_request() -> void:
	if _interior_request == null or _player_near_door or _busy or is_inside_cathedral():
		return
	_scene_loader.keep_scene_warm(_interior_request)
	_interior_request = null


func _enter() -> void:
	_request_interior()
	var interior_asset := await _interior_request.wait_for_scene()
	if not is_inside_tree():
		return
	if interior_asset == null:
		push_error("Svetitskhoveli interior could not be loaded.")
		return
	_interior = interior_asset.instantiate() as Node3D
	_refresh_reflections()
	_interior.position = INTERIOR_OFFSET
	_scene.add_child(_interior)
	_old_environment = _camera.environment
	_camera.environment = RegionLighting.with_indirect_light(InteriorEnvironment)
	if is_instance_valid(_sun):
		_old_sun_visible = _sun.visible
		_sun.hide()
	entrance.enabled = false
	entrance_sign.hide()
	var arrival := _interior.get_node("Arrival") as Marker3D
	var inward := -arrival.global_basis.z
	_player.call("place_at", arrival.global_position, atan2(-inward.x, -inward.z))


func _refresh_reflections() -> void:
	if is_inside_cathedral():
		_interior.get_node("RoomReflections").visible = _settings == null or not _settings.performance_graphics


func _leave() -> void:
	place_at_outside_return(_player)
	_remove_interior()


## Places the actor at the western threshold facing out through the porch.
func place_at_outside_return(actor: CharacterBody3D) -> void:
	var direction := outside_return.global_position - entrance.global_position
	var yaw := atan2(-direction.x, -direction.z)
	actor.call("place_at", outside_return.global_position, yaw)


func _remove_interior() -> void:
	if not is_inside_cathedral():
		return
	_camera.environment = _old_environment
	if is_instance_valid(_sun):
		_sun.visible = _old_sun_visible
	entrance.enabled = true
	entrance_sign.show()
	_interior.queue_free()
	_interior = null
	_release_unused_request()


func _on_returned_to_spawn() -> void:
	# R and automatic fall recovery retain their original meaning indoors.
	_remove_interior()


func _on_preview_target(target: Interactable) -> void:
	_preview_source = target.prompt_text if is_instance_valid(target) else ""
	_refresh_preview()


func _refresh_preview() -> void:
	if not is_instance_valid(_preview_prompt):
		return
	_preview_prompt.text = tr("%s  ·  %s") % [InputLabels.key_label(&"interact"), tr(_preview_source)] if not _preview_source.is_empty() else ""
	_preview_prompt.visible = not _preview_source.is_empty()
	_preview_prompt.reset_size()
	_preview_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_preview_prompt.position.y += 100


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		entrance_sign.text = tr("Cathedral entrance")
		_refresh_preview()
