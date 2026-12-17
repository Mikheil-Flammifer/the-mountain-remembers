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
	Vector2(-102, 73), Vector2(-77, 91), Vector2(-18, 97), Vector2(54, 108), Vector2(91, 109),
	Vector2(155, 91), Vector2(193, 89),
	Vector2(285, 70), Vector2(515, 70), Vector2(550, 78), Vector2(603, 114),
	Vector2(625, 128), Vector2(706, 148), Vector2(751, 174), Vector2(788, 224),
	Vector2(843, 260), Vector2(891, 312), Vector2(952, 345), Vector2(984, 380), Vector2(1022, 394), Vector2(1052, 394)]
var _safe_bank := Vector3.ZERO


func _ready() -> void:
	super()
	_close_mask_edges()
	_build_water()
	_dress_landscape()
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


# Keep the survey grid untouched. Refine the working grid for the playable
# scene only, retaining the original UInt16 source and mask at grid knots.
func _refine_grid(factor: int) -> void:
	var width := (cols - 1) * factor + 1
	var depth := (rows - 1) * factor + 1
	var refined := PackedFloat32Array()
	var coverage := PackedFloat32Array()
	refined.resize(width * depth)
	coverage.resize(width * depth)
	for row in depth:
		var y := float(row) / factor
		var j := mini(int(y), rows - 2)
		for col in width:
			var x := float(col) / factor
			var i := mini(int(x), cols - 2)
			var k := j * cols + i
			var a := lerpf(heights[k], heights[k + 1], x - i)
			var b := lerpf(heights[k + cols], heights[k + cols + 1], x - i)
			refined[row * width + col] = lerpf(a, b, y - j)
			var nearest := roundi(y) * cols + roundi(x)
			coverage[row * width + col] = weights[nearest]
	cols = width
	rows = depth
	spacing /= factor
	heights = refined
	weights = coverage


func _shape_landscape() -> void:
	_refine_grid(3)
	var rock := FastNoiseLite.new()
	rock.seed = 728
	rock.frequency = 0.009
	rock.fractal_octaves = 4
	var detail := FastNoiseLite.new()
	detail.seed = 1271
	detail.frequency = 0.033
	for row in rows:
		for col in cols:
			var p := Data.OFFSET + Vector2(col, row) * spacing
			var i := row * cols + col
			var a := rock.get_noise_2dv(p)
			var b := detail.get_noise_2dv(p)
			var trail := _distance_to_line(p, PATH)
			var wild := smoothstep(12.0, 98.0, trail)
			var bank := minf(_distance_to_line(p, MTKVARI) - 58.0, _distance_to_line(p, ARAGVI) - 39.0)
			bank += 15.0 * a + 5.0 * b
			var channel := WATER - 3.0 + 5.1 * smoothstep(-18.0, 13.0, bank)
			var base := maxf(heights[i], WATER + 3.0)
			var rugged := smoothstep(60.0, 140.0, base)
			base += wild * (a * (6.0 + 27.0 * rugged) + b * (1.2 + 4.8 * rugged))
			# A folded spur running NE beyond Jvari, with a steep west face.
			var spine := p.y - 380.0 + 0.68 * (p.x - 1069.0)
			var ridge := 1.0 - smoothstep(35.0, 345.0, absf(spine + 59.0 * a))
			var uplift := smoothstep(795.0, 1045.0, p.x) * ridge
			var crest := 252.0 + (p.x - 1069.0) * 0.13 + a * 32.0 + b * 4.0
			base = lerpf(base, maxf(base, crest), uplift)
			# Keep the ascent below the character's walkable grade.
			var approach := smoothstep(578.0, 1043.0, p.x)
			var grade := lerpf(55.0, 256.0, approach)
			if p.x > 490.0:
				base = lerpf(grade, base, smoothstep(13.0, 104.0, trail))
			heights[i] = lerpf(channel, maxf(base, WATER + 1.5), smoothstep(13.0, 72.0, bank))
			# Blend into the distant backdrop beyond the playable corridor.
			var rim := minf(minf(p.x + 835.0, 1576.0 - p.x), minf(p.y + 825.0, 887.0 - p.y))
			var backdrop := smoothstep(25.0, 220.0, 235.0 - rim) * smoothstep(60.0, 190.0, trail)
			heights[i] += backdrop * (72.0 + 45.0 * a + 9.0 * b)
			if absf(p.y - 70.0) < 25.0 and absf(p.x - 400.0) < 101.0:
				heights[i] = minf(heights[i], 54.65)
	_soften_ridges()
	_level_site(Vector3(289, 55, 70), Vector2(5, 5), 22.0)
	_level_site(Vector3(511, 55, 70), Vector2(5, 5), 22.0)
	_level_site($CathedralExterior.position, Vector2(94, 102), 65.0)
	_level_site($Jvari.position, Vector2(12, 10), 64.0)


# A single, light tent filter removes sharp changes across adjacent faces.
# Leave the route, banks and lowlands at the original gameplay height.
func _soften_ridges() -> void:
	var source := heights.duplicate()
	for row in range(1, rows - 1):
		for col in range(1, cols - 1):
			var i := row * cols + col
			if source[i] <= 83.0:
				continue
			var p := Data.OFFSET + Vector2(col, row) * spacing
			var weight := smoothstep(83.0, 132.0, source[i]) * smoothstep(17.0, 50.0, _distance_to_line(p, PATH))
			var cross_sum := source[i-1] + source[i+1] + source[i-cols] + source[i+cols]
			var corners := source[i-cols-1] + source[i-cols+1] + source[i+cols-1] + source[i+cols+1]
			var smoothed := (4.0 * source[i] + 2.0 * cross_sum + corners) / 16.0
			heights[i] = lerpf(source[i], smoothed, 0.62 * weight)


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
	for row in rows - 1:
		for col in cols - 1:
			var i := row * cols + col
			if minf(minf(heights[i], heights[i+1]), minf(heights[i+cols], heights[i+cols+1])) >= WATER:
				continue
			for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
				var p: Vector2 = Data.OFFSET + (Vector2(col, row) + corner) * spacing
				var bed := heights[i + int(corner.x) + int(corner.y) * cols]
				mesh.surface_set_color(Color(clampf(0.5 + (WATER - bed) / 12.0, 0.0, 1.0), 0, 0))
				mesh.surface_set_normal(Vector3.UP)
				mesh.surface_add_vertex(Vector3(p.x, WATER, p.y))
	mesh.surface_end()
	$MtkvariAndAragvi.mesh = mesh


func _dress_landscape() -> void:
	var materials := preload("res://world/terrain/ground_cover.gd").new()
	materials.apply(self)
	preload("res://world/terrain/valley_planting.gd").new().plant(self, $Relief.material_override.get_shader_parameter("grain"))


func _build_bridge() -> void:
	# One instanced timber batch for the deck, supports and rails.
	var pieces: Array[Transform3D] = []
	for i in 400:
		pieces.append(Transform3D(Basis.from_scale(Vector3(0.499, 0.26, 5)), Vector3(i * 0.5 - 99.75, -0.13, 0)))
	for side in [-1, 1]:
		for x in range(-100, 101, 5):
			pieces.append(Transform3D(Basis.from_scale(Vector3(0.27, 9.4, 0.27)), Vector3(x, -3.55, side * 2.31)))
		for y in [-0.45, 0.54, 1.02]:
			pieces.append(Transform3D(Basis.from_scale(Vector3(200, 0.18, 0.22)), Vector3(0, y, side * 2.31)))
		_box(Vector3(0, 0.55, side * 2.31), Vector3(200, 1.1, 0.26))
	_box(Vector3(0, -0.25, 0), Vector3(200, 0.5, 5))
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://world/terrain/oak.gdshader")
	wood.set_shader_parameter("grain", $Relief.material_override.get_shader_parameter("grain"))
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
