@tool
extends "res://world/terrain/region.gd"

const Layout = preload("res://world/terrain/valley_layout.gd")
const ValleyBake = preload("res://world/terrain/valley_bake.gd")
const TimberBridge = preload("res://world/terrain/timber_bridge.gd")
const GroundCover = preload("res://world/terrain/ground_cover.gd")

const WATER := Layout.WATER
const PATH := Layout.PATH
const MTKVARI := Layout.MTKVARI
const ARAGVI := Layout.ARAGVI

@onready var _valley_fog: Color = $WorldEnvironment.environment.fog_light_color

var _safe_bank := Vector3.ZERO
var _overlook_weight := 0.0
var _enabled_occlusion := false


func _ready() -> void:
	# All generated vertices are already in valley coordinates. A transform
	# saved on an inherited preview can otherwise lift the bed above the water.
	$Relief.transform = Transform3D.IDENTITY
	$Ground.transform = Transform3D.IDENTITY
	$Ground/Collision.transform = Transform3D.IDENTITY
	$MtkvariAndAragvi.transform = Transform3D.IDENTITY
	var bake := load(ValleyBake.PATH) as ValleyBake
	grid = bake.make_grid()
	var grain := bake.install(self)
	TimberBridge.build($Crossing, grain)
	if not Engine.is_editor_hint():
		_install_occluders()
	_safe_bank = $Xizane.position
	set_physics_process(not Engine.is_editor_hint())


func _install_occluders() -> void:
	# Keep the porch, gates, chapel, roofline and spaces between walls open.
	# The boxes inherit the exterior's visibility during interior visits.
	var complex := $CathedralExterior/Complex
	_occlude(complex.get_node("Cathedral"), Vector3(0, 9, 0), Vector3(36, 14, 16))
	var walls := complex.get_node("Fortifications/Collision")
	for wall in walls.get_children():
		if wall is CollisionShape3D and wall.name.match("Wall?_?") and wall.shape is BoxShape3D:
			# Wall faces deviate up to 0.65 m from the centre of the 2.1 m
			# footprint. Stay inside the lowest continuous stone band.
			var size := Vector3(wall.shape.size.x - 1.0, 3.5, 0.5)
			_occlude(wall, Vector3(0, 2.0 - wall.position.y, 0), size)
	_enabled_occlusion = not get_viewport().use_occlusion_culling
	get_viewport().use_occlusion_culling = true


func _occlude(parent: Node3D, center: Vector3, size: Vector3) -> void:
	var box := BoxOccluder3D.new()
	box.size = size
	var blocker := OccluderInstance3D.new()
	blocker.position = center
	blocker.occluder = box
	parent.add_child(blocker)


func _exit_tree() -> void:
	if _enabled_occlusion:
		get_viewport().use_occlusion_culling = false


func _physics_process(_delta: float) -> void:
	var actor := $Xizane as CharacterBody3D
	if $CathedralExterior/InteriorPortal.is_inside_cathedral():
		return
	_update_overlook(actor.position)
	_clear_hillside()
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
