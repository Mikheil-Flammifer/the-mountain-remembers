extends Camera3D
## A single cut for the duration of a conversation. Leave the spring arm alone.

const CameraRig = preload("res://actors/player/third_person_camera.gd")
const Interactable = preload("res://interaction/interactable.gd")

var _exploration: Camera3D
var _player_visual: Node3D
var _speaker_visual: Node3D
var _label: Label3D
var _player_yaw: float
var _speaker_yaw: float
var _label_visible: bool


func frame_speakers(rig: CameraRig, target: Interactable) -> void:
	var player := rig.get_parent() as CharacterBody3D
	var speaker := target.get_parent() as Node3D
	var player_eyes := player.global_position + Vector3.UP * 1.65
	var speaker_eyes := target.get_focus_position() + target.global_basis * target.gaze_offset
	var separation := (speaker_eyes - player_eyes).slide(Vector3.UP)
	var gap := separation.length()
	if gap < 0.01:
		return
	var toward := separation / gap
	var side := toward.cross(Vector3.UP)
	var middle := (player_eyes + speaker_eyes) * 0.5
	var distance := maxf(1.8, gap * 1.38)
	# Bias the aim toward the nearer actor to balance perspective. Aim low
	# enough to keep both eye lines in the upper third, above even three replies.
	var aim := middle - separation * 0.04 - Vector3.UP * distance * 0.15
	var actors: Array[RID] = [player.get_rid(), target.get_body_rid()]
	for flank: Vector3 in [side, -side]:
		var eye := middle + (flank * 0.97 - toward * 0.24) * distance
		if not _clear_view(eye, player_eyes, speaker_eyes, rig.spring_arm.collision_mask, actors):
			continue
		_exploration = rig.camera
		far = _exploration.far
		environment = _exploration.environment
		look_at_from_position(eye, aim)
		reset_physics_interpolation()
		_face_each_other(player, speaker, toward)
		make_current()
		return


func _face_each_other(player: Node3D, speaker: Node3D, toward: Vector3) -> void:
	_player_visual = player.get_node("VisualRoot")
	_speaker_visual = speaker.get_node("VisualRoot")
	_label = speaker.get_node("NameLabel")
	_player_yaw = _player_visual.rotation.y
	_speaker_yaw = _speaker_visual.rotation.y
	_label_visible = _label.visible
	_label.hide()
	_player_visual.global_rotation.y = atan2(-toward.x, -toward.z)
	_speaker_visual.global_rotation.y = atan2(toward.x, toward.z)


func _clear_view(eye: Vector3, a: Vector3, b: Vector3, mask: int, exclude: Array[RID]) -> bool:
	var space := get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = 0.15
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.collision_mask = mask
	query.transform.origin = eye
	if not space.intersect_shape(query, 1).is_empty():
		return false
	var ray := PhysicsRayQueryParameters3D.create(eye, a, mask, exclude)
	ray.hit_from_inside = true
	if not space.intersect_ray(ray).is_empty():
		return false
	ray.to = b
	return space.intersect_ray(ray).is_empty()


func finish() -> void:
	if not is_instance_valid(_exploration):
		return
	_exploration.make_current()
	_exploration = null
	_player_visual.rotation.y = _player_yaw
	if is_instance_valid(_speaker_visual):
		_speaker_visual.rotation.y = _speaker_yaw
	if is_instance_valid(_label):
		_label.visible = _label_visible
