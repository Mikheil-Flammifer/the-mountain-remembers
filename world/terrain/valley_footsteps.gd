extends Node
## Map grounded boot contacts to the materials of the playable Mtskheta scene.

const Layout = preload("res://world/terrain/valley_layout.gd")
const Portal = preload("res://world/mtskheta/cathedral_portal.gd")
const Motion = preload("res://actors/player/appearance/xizane_motion.gd")
const CLIPS := {
	&"earth": [
		preload("res://assets/audio/valley/earth_0.tres"), preload("res://assets/audio/valley/earth_1.tres"),
		preload("res://assets/audio/valley/earth_2.tres"), preload("res://assets/audio/valley/earth_3.tres"),
	],
	&"grass": [
		preload("res://assets/audio/valley/grass_0.tres"), preload("res://assets/audio/valley/grass_1.tres"),
		preload("res://assets/audio/valley/grass_2.tres"), preload("res://assets/audio/valley/grass_3.tres"),
	],
	&"stone": [
		preload("res://assets/audio/valley/stone_0.tres"), preload("res://assets/audio/valley/stone_1.tres"),
		preload("res://assets/audio/valley/stone_2.tres"), preload("res://assets/audio/valley/stone_3.tres"),
	],
	&"nave": [
		preload("res://assets/audio/valley/nave_0.tres"), preload("res://assets/audio/valley/nave_1.tres"),
		preload("res://assets/audio/valley/nave_2.tres"), preload("res://assets/audio/valley/nave_3.tres"),
	],
	&"timber": [
		preload("res://assets/audio/valley/timber_0.tres"), preload("res://assets/audio/valley/timber_1.tres"),
		preload("res://assets/audio/valley/timber_2.tres"), preload("res://assets/audio/valley/timber_3.tres"),
	],
	&"gravel": [
		preload("res://assets/audio/valley/gravel_0.tres"), preload("res://assets/audio/valley/gravel_1.tres"),
		preload("res://assets/audio/valley/gravel_2.tres"), preload("res://assets/audio/valley/gravel_3.tres"),
	],
	&"water": [
		preload("res://assets/audio/valley/water_0.tres"), preload("res://assets/audio/valley/water_1.tres"),
		preload("res://assets/audio/valley/water_2.tres"), preload("res://assets/audio/valley/water_3.tres"),
	],
}
# Local XZ of the worn gate routes in build_svetitskhoveli_courtyard_surfaces.py.
const WEST := [Vector2(91,16.1), Vector2(54,16.1), Vector2(47.5,10.6), Vector2(41,3.9), Vector2(36.2,.89)]
const NORTH := [Vector2(91,39), Vector2(27,39), Vector2(24,20), Vector2(28,16.1), Vector2(54,16.1)]
const SIDE := [Vector2(24,20), Vector2(-24,19), Vector2(-32.7,9), Vector2(-32,0)]

@onready var _portal: Portal = $"../CathedralExterior/InteriorPortal"
@onready var _cathedral: Node3D = $"../CathedralExterior"
@onready var _bridge: StaticBody3D = $"../Crossing"
@onready var _motion: Motion = $"../Xizane/VisualRoot"
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	# Allow previous impacts and indoor reflections to ring through the next step.
	for i in 6:
		var voice := AudioStreamPlayer3D.new()
		voice.bus = &"SFX"
		# Xizane's own boots stay quiet when the spring arm retracts.
		# Retain 3D panning and gentle distance falloff without near-field boost.
		voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		voice.max_distance = 24.0
		voice.max_db = -16.0
		add_child(voice)
		_voices.append(voice)
	_motion.foot_planted.connect(_play)


func surface_at(point: Vector3, collider: Object, normal: Vector3) -> StringName:
	if _portal.is_inside_cathedral():
		return &"nave"
	if collider == _bridge:
		return &"timber"
	if point.y <= Layout.WATER:
		return &"water"
	if point.y < Layout.WATER + 2.0:
		return &"gravel"
	var local := _cathedral.to_local(point)
	var yard := Vector2(local.x, local.z)
	if absf(local.x - 64.0) < 6.0 and (absf(local.z - 16.1) < 2.7 or absf(local.z - 39.0) < 2.7):
		return &"stone"
	var pos := Vector2(point.x, point.z)
	if not Layout.bridge_trail_gap(_bridge.position).has_point(pos) and Layout.distance_to_line(pos, Layout.PATH) < 2.0:
		return &"earth"
	if Layout.SETTLEMENT.has_point(pos):
		for lane in Layout.LANES:
			if Layout.distance_to_line(pos, lane) < 1.45:
				return &"earth"
	if absf(local.x) < 95 and absf(local.z) < 90:
		if Layout.distance_to_line(yard, WEST) < 2.25 or Layout.distance_to_line(yard, NORTH) < 1.9 \
				or Layout.distance_to_line(yard, SIDE) < 1.3:
			return &"earth"
		if absf(local.x) < 32 and absf(local.z) < 14:
			return &"stone"
	return &"gravel" if normal.y < .85 else &"grass"


func _play(point: Vector3, collider: Object, normal: Vector3, strength: float) -> void:
	var surface := surface_at(point, collider, normal)
	var voice := _voices[_next]
	voice.global_position = point
	# Skip both recent contacts so the same recording doesn't recur on every other stride.
	var choices: Array = CLIPS[surface].duplicate()
	choices.erase(_voices[_next - 1].stream)
	choices.erase(_voices[_next - 2].stream)
	voice.stream = choices[_random.randi_range(0, choices.size() - 1)]
	voice.pitch_scale = _random.randf_range(.98, 1.02)
	voice.volume_linear = lerpf(.07, .157, clampf(strength, 0.0, 1.0)) * _random.randf_range(.9, 1.0)
	voice.play()
	_next = (_next + 1) % _voices.size()
