class_name InteractionComponent
extends Node3D
## Cache local Area3D overlaps, then select a visible target at a modest rate.
## The story coordinator owns input and calls request_interaction().

const Interactable = preload("res://interaction/interactable.gd")
const DETECTION_RADIUS: float = 3.0
const TORSO_OFFSET := Vector3(0.0, 1.05, 0.0)
const POLL_INTERVAL: float = 0.1

signal target_changed(target: Interactable)
signal interacted(target: Interactable)

@export_range(0.5, 2.7, 0.1) var interaction_distance: float = 2.7
## The horizontal cone is measured from the actor along camera yaw. This also
## rejects objects behind the actor that a third-person camera could still see.
@export_range(15.0, 85.0, 1.0) var view_half_angle_degrees: float = 80.0

var _player: CharacterBody3D
var _camera_rig: Node3D
var _camera: Camera3D
var _nearby: Array[Interactable] = []
var _current_target: Interactable
var _poll_elapsed: float = 0.0
var _sight_query := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	if _player == null:
		push_error("InteractionComponent must be a child of a CharacterBody3D.")
		set_physics_process(false)
		return
	_camera_rig = _player.get_node_or_null("CameraRig") as Node3D
	_camera = _player.get_node_or_null("CameraRig/Pitch/SpringArm3D/Camera3D") as Camera3D
	if _camera_rig == null or _camera == null or not _camera_rig.has_method("is_control_active"):
		push_error("InteractionComponent requires the player's camera and control gate.")
		set_physics_process(false)
		return
	# Follow the body's current step and the camera's updated follow pose.
	process_physics_priority = _camera_rig.process_physics_priority + 2
	_sight_query.collision_mask = 1
	_sight_query.collide_with_areas = false
	_sight_query.hit_from_inside = true
	var detector := Area3D.new()
	detector.name = "NearbyTargets"
	detector.position = TORSO_OFFSET
	detector.collision_layer = 0
	detector.collision_mask = 4
	detector.monitoring = true
	detector.monitorable = false
	var sphere := SphereShape3D.new()
	sphere.radius = DETECTION_RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = sphere
	detector.add_child(collision)
	detector.area_entered.connect(_on_area_entered)
	detector.area_exited.connect(_on_area_exited)
	add_child(detector)
	_camera_rig.connect("control_state_changed", _on_control_state_changed)


func _physics_process(delta: float) -> void:
	_poll_elapsed += delta
	if _poll_elapsed >= POLL_INTERVAL:
		_poll_elapsed = fmod(_poll_elapsed, POLL_INTERVAL)
		refresh_target()


func get_current_target() -> Interactable:
	if is_instance_valid(_current_target):
		return _current_target
	return null


func refresh_target() -> void:
	if not _can_interact():
		_set_target(null)
		return
	var best: Interactable
	var best_score: float = INF
	# Signals maintain this small local list. A freed/unloaded target is removed
	# here defensively; no whole-scene discovery runs on a frame callback.
	for index in range(_nearby.size() - 1, -1, -1):
		var target: Interactable = _nearby[index]
		if not is_instance_valid(target) or not target.is_inside_tree():
			_nearby.remove_at(index)
			continue
		var score := _candidate_score(target)
		if target == _current_target:
			score *= 0.9
		if score < best_score:
			best = target
			best_score = score
	_set_target(best)


func request_interaction() -> bool:
	# Recheck the exact prompted target on this input event. Opening a different
	# target after a quick turn or teleport would contradict the visible prompt.
	var target := get_current_target()
	if not _can_interact() or target == null or not is_finite(_candidate_score(target)):
		_set_target(null)
		return false
	interacted.emit(target)
	return true


func _can_interact() -> bool:
	return is_instance_valid(_player) and is_instance_valid(_camera_rig) and is_instance_valid(_camera) \
		and _player.is_on_floor() and _camera_rig.call("is_control_active")


func _candidate_score(target: Interactable) -> float:
	if not is_instance_valid(target) or not target.is_available():
		return INF
	var origin := _player.global_position + TORSO_OFFSET
	var focus := target.get_focus_position()
	var offset := focus - origin
	var distance_squared := offset.length_squared()
	var maximum_squared := interaction_distance * interaction_distance
	if distance_squared > maximum_squared:
		return INF
	var horizontal := Vector3(offset.x, 0.0, offset.z)
	var forward := -_camera.global_basis.z
	forward.y = 0.0
	var alignment: float = 1.0
	if horizontal.length_squared() > 0.0001:
		alignment = horizontal.normalized().dot(forward.normalized())
		if alignment < cos(deg_to_rad(view_half_angle_degrees)):
			return INF
	if _camera.is_position_behind(focus):
		return INF
	var viewport_rect := _camera.get_viewport().get_visible_rect()
	if not viewport_rect.has_area():
		return INF
	var screen_position := _camera.unproject_position(focus)
	if not viewport_rect.has_point(screen_position):
		return INF
	_sight_query.from = origin
	_sight_query.to = focus
	var exclusions: Array[RID] = [_player.get_rid()]
	var target_body := target.get_body_rid()
	if target_body.is_valid():
		exclusions.append(target_body)
	_sight_query.exclude = exclusions
	if not get_world_3d().direct_space_state.intersect_ray(_sight_query).is_empty():
		return INF
	var screen_offset := (screen_position - viewport_rect.get_center()) / viewport_rect.size
	return (1.0 - alignment) * 0.6 + distance_squared / maximum_squared * 0.2 \
		+ screen_offset.length_squared() * 0.2


func _set_target(target: Interactable) -> void:
	if is_instance_valid(_current_target) and _current_target == target:
		return
	if _current_target == null and target == null:
		return
	_current_target = target
	target_changed.emit(target)


func _on_area_entered(area: Area3D) -> void:
	if area is Interactable and not _nearby.has(area):
		_nearby.append(area)


func _on_area_exited(area: Area3D) -> void:
	_nearby.erase(area)
	if area == _current_target:
		_set_target(null)


func _on_control_state_changed(active: bool) -> void:
	if not active:
		_set_target(null)
