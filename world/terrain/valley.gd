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

var _safe_bank := Vector3.ZERO


func _ready() -> void:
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
	if $CathedralExterior/InteriorPortal.is_inside_cathedral():
		return
	# No swimming yet. Recover from deep water or walking off the mask edge.
	if actor.position.y < WATER - 1.0:
		actor.place_at(_safe_bank + Vector3.UP * 0.1, $Xizane/CameraRig.rotation.y)
	elif actor.is_on_floor() and actor.position.y > WATER + 1.0:
		_safe_bank = actor.position
