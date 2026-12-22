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
	_update_overlook(actor.position)
	_clear_hillside()
	if $CathedralExterior/InteriorPortal.is_inside_cathedral():
		return
	# No swimming yet. Recover from deep water or walking off the mask edge.
	if actor.position.y < WATER - 1.0:
		actor.place_at(_safe_bank + Vector3.UP * 0.1, $Xizane/CameraRig.rotation.y)
	elif actor.is_on_floor() and actor.position.y > WATER + 1.0:
		_safe_bank = actor.position


func _update_overlook(player: Vector3) -> void:
	# Spread the lens change across the valley so it never outruns the
	# approach to Svetitskhoveli. Project along the valley to ignore turns.
	var town: Vector3 = $CathedralExterior.position
	var axis: Vector3 = $Jvari.position - town
	var along := (player - town).dot(axis.normalized())
	var lip := smoothstep(0.0, 15.0, $Jvari.position.x - player.x)
	# Equal ratios of distance give similar changes in apparent size.
	var weight := lip * smoothstep(log(150.0), log(axis.length() - 30.0), log(maxf(along, 150.0)))
	if is_equal_approx(weight, _overlook_weight):
		return
	_overlook_weight = weight
	$Xizane/CameraRig.set_lens_scale(1.0 + 1.12 * weight)
	var air: Environment = $WorldEnvironment.environment
	air.fog_depth_end = lerpf(1400.0, 1780.0, weight)
	air.fog_depth_curve = lerpf(1.0, 2.1, weight)
	air.fog_light_color = _valley_fog.lerp(Color(0.46, 0.52, 0.61), weight)


func _clear_hillside() -> void:
	# A long boom aimed back into the hill would collapse against the ground.
	# Lift the boom first, leaving the spring arm's actual collision sweep intact.
	var rig := $Xizane/CameraRig
	var arm := rig.spring_arm as SpringArm3D
	var lift := 0.0
	if _overlook_weight > 0.0:
		var focus: Vector3 = rig.get_focus_position()
		var tip: Vector3 = focus + rig.pitch_pivot.global_basis.z * arm.spring_length
		var point := Vector2(tip.x, tip.z)
		if grid.is_playable(point):
			var ground := surface(point).y
			var clearance := ground + .9 - tip.y
			lift = clampf(atan2(clearance, arm.spring_length), 0.0, deg_to_rad(16.0))
			lift *= smoothstep(0.0, 1.0, ground - focus.y)
			lift *= smoothstep(0.0, .4, _overlook_weight)
	arm.rotation.x = -lift
	# Keep some upward aim toward the skyline without changing the user's pitch.
	rig.camera.rotation.x = lift * .5
