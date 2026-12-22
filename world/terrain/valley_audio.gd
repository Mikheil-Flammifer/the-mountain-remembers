extends Node
## The camera sets stereo direction. The actor's distance to water sets loudness.
const Layout = preload("res://world/terrain/valley_layout.gd")
const Portal = preload("res://world/mtskheta/cathedral_portal.gd")
const Damping = preload("res://core/damping.gd")
const RIVER_RANGE := 170.0

@onready var _actor: CharacterBody3D = $"../Xizane"
@onready var _portal: Portal = $"../CathedralExterior/InteriorPortal"
@onready var _wind := _bed(preload("res://assets/audio/valley/wind.tres"))
@onready var _room := _bed(preload("res://assets/audio/valley/nave_air.tres"))
@onready var _mtkvari := _river(preload("res://assets/audio/valley/mtkvari.tres"))
@onready var _aragvi := _river(preload("res://assets/audio/valley/aragvi.tres"))


func _bed(clip: AudioStream) -> AudioStreamPlayer:
	var bed := AudioStreamPlayer.new()
	bed.stream = clip
	bed.bus = &"Ambience"
	bed.volume_db = -80.0
	add_child(bed)
	return bed


func _river(clip: AudioStream) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.stream = clip
	source.bus = &"Ambience"
	source.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	source.panning_strength = .65
	source.volume_db = -80.0
	add_child(source)
	return source


func _process(delta: float) -> void:
	var here := _actor.global_position
	var inside := _portal.is_inside_cathedral()
	var blend := Damping.weight(3.4, delta)
	var breeze := lerpf(.055, .088, smoothstep(80, 245, here.y))
	_fade(_wind, 0.0 if inside else breeze, blend)
	_fade(_room, .068 if inside else 0.0, blend)
	var main := 0.0
	var branch := 0.0
	if not inside:
		main = _river_gain(_mtkvari, Layout.MTKVARI, Layout.MTKVARI_RADIUS, here)
		branch = _river_gain(_aragvi, Layout.ARAGVI, Layout.ARAGVI_RADIUS, here)
	# Bound combined power at the confluence without ducking either river alone.
	var scale := .41 / maxf(1.0, sqrt(main * main + branch * branch))
	_fade(_mtkvari, main * scale, blend)
	_fade(_aragvi, branch * scale, blend)


func _river_gain(source: AudioStreamPlayer3D, line: Array, radius: float, here: Vector3) -> float:
	var point := Vector2(here.x, here.z)
	var centre := Layout.closest_point(point, line)
	var bank := _emitter(point, centre, radius)
	if source == _aragvi:
		for arm in Layout.BRAIDS:
			var side := _emitter(point, Layout.closest_point(point, arm), Layout.BRAID_RADIUS)
			if point.distance_squared_to(side) < point.distance_squared_to(bank):
				bank = side
	var water := Vector3(bank.x, Layout.WATER, bank.y)
	var distance := here.distance_to(water)
	if distance >= RIVER_RANGE:
		return 0.0
	source.global_position = water
	return (1.0 - smoothstep(75.0, RIVER_RANGE, distance)) / (1.0 + distance / 37.0)


# Aim a few metres into the channel, directly beneath the deck when crossing.
func _emitter(point: Vector2, centre: Vector2, radius: float) -> Vector2:
	return centre + (point - centre).limit_length(Layout.half_width(centre, radius) - 4.0)


# Both 2D room beds and 3D river emitters use linear gain. Retire silent decoders.
func _fade(voice: Node, target: float, blend: float) -> void:
	var gain := lerpf(voice.volume_linear, target, blend)
	if target == 0.0 and gain < .0003:
		if voice.playing:
			voice.stop()
		return
	voice.volume_linear = gain
	if not voice.playing:
		voice.play()
