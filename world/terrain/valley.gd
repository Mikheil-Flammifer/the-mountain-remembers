@tool
extends "res://world/terrain/region.gd"

# Hand-authored channel centres in metres, relative to the regional origin.
const MTKVARI := [Vector2(-900, 425), Vector2(-515, 365), Vector2(-225, 249),
	Vector2(35, 218), Vector2(250, 233), Vector2(400, 218), Vector2(506, 311),
	Vector2(604, 493), Vector2(777, 672), Vector2(882, 930)]
const ARAGVI := [Vector2(319, -900), Vector2(364, -544), Vector2(320, -295),
	Vector2(400, -62), Vector2(400, 218)]
const WATER := 51.0
const PATH := [Vector2(-57, -5), Vector2(-102, -5), Vector2(-113, 18),
	Vector2(-102, 73), Vector2(-77, 91), Vector2(54, 108), Vector2(193, 89),
	Vector2(285, 70), Vector2(515, 70), Vector2(625, 128), Vector2(706, 148),
	Vector2(843, 260), Vector2(952, 345), Vector2(1022, 394), Vector2(1052, 394)]
var _safe_bank := Vector3.ZERO


func _ready() -> void:
	super()
	_close_mask_edges()
	_build_water()
	_build_trail()
	_build_bridge()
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


func _distance_to_line(point: Vector2, line: Array) -> float:
	var best := INF
	for i in range(1, line.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(point, line[i - 1], line[i])
		best = minf(best, point.distance_squared_to(nearest))
	return sqrt(best)


func _shape_landscape() -> void:
	for row in D:
		for col in W:
			var p := Data.OFFSET + Vector2(col, row) * Data.SPACING
			var i := row * W + col
			var bank := minf(_distance_to_line(p, MTKVARI) - 58.0, _distance_to_line(p, ARAGVI) - 39.0)
			var channel := WATER - 3.0 + 6.0 * smoothstep(-24.0, 24.0, bank)
			heights[i] = lerpf(channel, maxf(heights[i], WATER + 2.0), smoothstep(20.0, 100.0, bank))
	# Bridge abutments, well clear of the confluence.
	_level_site(Vector3(296, 55, 70), Vector2(12, 8), 32.0)
	_level_site(Vector3(504, 55, 70), Vector2(12, 8), 32.0)
	_level_site($CathedralExterior.position, Vector2(94, 102), 65.0)
	_level_site($Jvari.position, Vector2(12, 10), 365.0)


# An edge used by just one ground triangle borders the unplayable shell.
func _close_mask_edges() -> void:
	var shape := $Ground/Collision.shape as ConcavePolygonShape3D
	var faces := shape.get_faces()
	var border := {}
	for i in range(0, faces.size(), 3):
		for k in 3:
			var a := faces[i + k]
			var b := faces[i + (k + 1) % 3]
			if not border.erase([b, a]):
				border[[a, b]] = true
	var up := Vector3.UP * 4.0
	for edge in border:
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		faces.append_array(PackedVector3Array([b, a, a + up, b, a + up, b + up]))
	shape.set_faces(faces)


func _build_water() -> void:
	# Only emit quads where the bed drops below the waterline. Terrain depth
	# clips the banks and joins the two rivers without overlapping surfaces.
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in D - 1:
		for col in W - 1:
			var i := row * W + col
			if minf(minf(heights[i], heights[i+1]), minf(heights[i+W], heights[i+W+1])) >= WATER:
				continue
			for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
				var p: Vector2 = Data.OFFSET + (Vector2(col, row) + corner) * Data.SPACING
				mesh.surface_set_normal(Vector3.UP)
				mesh.surface_add_vertex(Vector3(p.x, WATER, p.y))
	mesh.surface_end()
	$MtkvariAndAragvi.mesh = mesh


func _build_trail() -> void:
	var trail := ImmediateMesh.new()
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color("b39468")
	earth.roughness = 1.0
	earth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var curve := Curve2D.new()
	for p in PATH:
		curve.add_point(p)
	var length := curve.get_baked_length()
	for span in [Vector2(0, curve.get_closest_offset(Vector2(300, 70))),
			Vector2(curve.get_closest_offset(Vector2(500, 70)), length)]:
		trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, earth)
		var count := ceili(span.y - span.x)
		for i in count + 1:
			var s := lerpf(span.x, span.y, float(i) / count)
			var tangent := curve.sample_baked(minf(s + 3, length)) - curve.sample_baked(maxf(s - 3, 0))
			var across := tangent.normalized().orthogonal() * (1.75 + 0.12 * sin(s * 0.26))
			for side in [-1, 1]:
				var point := surface(curve.sample_baked(s) + across * side)
				trail.surface_set_normal(Vector3.UP)
				trail.surface_add_vertex(point + Vector3.UP * 0.045)
		trail.surface_end()
	$Trail.mesh = trail


func _build_bridge() -> void:
	# One instanced timber batch for the deck, supports and rails.
	var pieces: Array[Transform3D] = []
	for i in 400:
		pieces.append(Transform3D(Basis.from_scale(Vector3(0.49, 0.26, 5)), Vector3(i * 0.5 - 99.75, -0.13, 0)))
	for side in [-1, 1]:
		for x in range(-100, 101, 5):
			pieces.append(Transform3D(Basis.from_scale(Vector3(0.27, 9.4, 0.27)), Vector3(x, -3.55, side * 2.31)))
		for y in [-0.45, 0.54, 1.02]:
			pieces.append(Transform3D(Basis.from_scale(Vector3(200, 0.18, 0.22)), Vector3(0, y, side * 2.31)))
		_box(Vector3(0, 0.55, side * 2.31), Vector3(200, 1.1, 0.26))
	_box(Vector3(0, -0.25, 0), Vector3(200, 0.5, 5))
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("80593b")
	wood.roughness = 0.94
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = BoxMesh.new()
	batch.mesh.material = wood
	batch.instance_count = pieces.size()
	for i in pieces.size():
		batch.set_instance_transform(i, pieces[i])
	var beams := MultiMeshInstance3D.new()
	beams.multimesh = batch
	$Crossing.add_child(beams)


func _box(center: Vector3, size: Vector3) -> void:
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	hit.shape = box
	hit.position = center
	$Crossing.add_child(hit)
