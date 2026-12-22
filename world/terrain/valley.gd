@tool
extends "res://world/terrain/region.gd"

const Layout = preload("res://world/terrain/valley_layout.gd")
const ValleyRelief = preload("res://world/terrain/valley_relief.gd")
const RiverSurface = preload("res://world/terrain/river_surface.gd")
const TimberBridge = preload("res://world/terrain/timber_bridge.gd")
const GroundCover = preload("res://world/terrain/ground_cover.gd")
const ValleyPlanting = preload("res://world/terrain/valley_planting.gd")

const WATER := Layout.WATER
const PATH := Layout.PATH
const MTKVARI := Layout.MTKVARI
const ARAGVI := Layout.ARAGVI

@onready var _valley_fog: Color = $WorldEnvironment.environment.fog_light_color

var _safe_bank := Vector3.ZERO
var _overlook_weight := 0.0


func _ready() -> void:
	# All generated vertices are already in valley coordinates. A transform
	# saved on an inherited preview can otherwise lift the bed above the water.
	$Relief.transform = Transform3D.IDENTITY
	$Ground.transform = Transform3D.IDENTITY
	$Ground/Collision.transform = Transform3D.IDENTITY
	$MtkvariAndAragvi.transform = Transform3D.IDENTITY
	var relief := ValleyRelief.new()
	relief.shape($CathedralExterior.position, $Jvari.position)
	grid = relief
	_build_ground(true)
	$MtkvariAndAragvi.mesh = RiverSurface.build(grid)
	var grain := GroundCover.new().apply(self, PATH)
	ValleyPlanting.new().plant(self, grain, grid)
	TimberBridge.build($Crossing, grain)
	_safe_bank = $Xizane.position
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(_delta: float) -> void:
	var actor := $Xizane as CharacterBody3D
	_update_overlook($Jvari.position - actor.position)
	if $CathedralExterior/InteriorPortal.is_inside_cathedral():
		return
	# No swimming yet. Recover from deep water or walking off the mask edge.
	if actor.position.y < WATER - 1.0:
		actor.place_at(_safe_bank + Vector3.UP * 0.1, $Xizane/CameraRig.rotation.y)
	elif actor.is_on_floor() and actor.position.y > WATER + 1.0:
		_safe_bank = actor.position


func _update_overlook(to_church: Vector3) -> void:
	# Blend spatially on the open western slope. Orbiting in place never
	# changes the lens, and the normal wide view returns beside the church.
	var distance := to_church.length()
	var lip := smoothstep(0.0, 15.0, to_church.x)
	var weight := lip * (1.0 - smoothstep(30.0, 155.0, distance))
	if is_equal_approx(weight, _overlook_weight):
		return
	_overlook_weight = weight
	$Xizane/CameraRig.set_lens_scale(1.0 + 1.12 * weight)
	var air: Environment = $WorldEnvironment.environment
	air.fog_depth_end = lerpf(1400.0, 1780.0, weight)
	air.fog_depth_curve = lerpf(1.0, 2.1, weight)
	air.fog_light_color = _valley_fog.lerp(Color(0.46, 0.52, 0.61), weight)
