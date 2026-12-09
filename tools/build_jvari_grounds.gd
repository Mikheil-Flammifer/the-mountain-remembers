extends SceneTree
## Bake the Jvari grounds into a native Godot scene. Run with:
## godot --headless --path . --script res://tools/build_jvari_grounds.gd

const OUTPUT := "res://assets/environments/jvari/jvari_grounds.scn"
const HILL := Rect2(-51, -42, 104, 110)
const GRASS := Color("#6f733e")
const EARTH := Color("#9a7951")
const DUST := Color("#b29b73")
const BEDROCK := Color("#7c6c5a")
const SANDSTONE := Color("#a78f70")
const LIMESTONE := Color("#999779")

var _grounds := Node3D.new()
var _structures := StaticBody3D.new()
var _random := RandomNumberGenerator.new()
var _stone_grain: ImageTexture


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	_random.seed = 604
	_stone_grain = _painted_grain()
	_grounds.name = "JvariGrounds"
	_structures.name = "MasonryCollision"
	_structures.collision_mask = 0
	_owned_child(_structures)
	_build_hill()
	_build_enclosure()
	_build_minor_church()
	_build_church_threshold()
	_build_surface_details()
	_build_valley()
	var scene := PackedScene.new()
	var result := scene.pack(_grounds)
	if result == OK:
		result = ResourceSaver.save(scene, OUTPUT, ResourceSaver.FLAG_COMPRESS)
	_grounds.free()
	if result != OK:
		printerr("Could not save Jvari grounds: ", error_string(result))
	quit(result)


func _owned_child(node: Node, parent: Node = null) -> void:
	var container := parent if parent != null else _grounds
	container.add_child(node)
	node.owner = _grounds


func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


func _mesh(node_name: String, surface: SurfaceTool, casts_shadow: bool,
		two_sided := false, grain_scale := 0.0) -> ArrayMesh:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	if grain_scale > 0.0:
		material.albedo_texture = _stone_grain
		material.uv1_scale = Vector3(grain_scale, grain_scale, 1.0)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED if two_sided else BaseMaterial3D.CULL_BACK
	surface.set_material(material)
	surface.index()
	var mesh := surface.commit()
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	if not casts_shadow:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_owned_child(instance)
	return mesh


func _painted_grain() -> ImageTexture:
	var broad := FastNoiseLite.new()
	broad.seed = 429
	broad.frequency = 0.047
	var grit := FastNoiseLite.new()
	grit.seed = 862
	grit.frequency = 0.235
	var broad_image := broad.get_seamless_image(256, 256)
	var grit_image := grit.get_seamless_image(256, 256)
	var color := Image.create_empty(256, 256, false, Image.FORMAT_RGB8)
	for z in range(256):
		for x in range(256):
			var shade := 0.61 + broad_image.get_pixel(x, z).r * 0.36 + grit_image.get_pixel(x, z).r * 0.13
			color.set_pixel(x, z, Color(shade, shade * 0.985, shade * 0.963))
	color.generate_mipmaps()
	return ImageTexture.create_from_image(color)


func _vertex(surface: SurfaceTool, point: Vector3, color: Color, normal: Vector3, uv: Vector2) -> void:
	surface.set_color(color)
	surface.set_normal(normal)
	surface.set_uv(uv)
	surface.add_vertex(point)


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var axis := normal.abs()
	for point: Vector3 in [a, b, c]:
		var uv := Vector2(point.x, point.z)
		if axis.y < maxf(axis.x, axis.z):
			uv = Vector2(point.z if axis.x > axis.z else point.x, point.y)
		_vertex(surface, point, color, normal, uv)


func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangle(surface, a, b, c, color)
	_triangle(surface, a, c, d, color)


func _pigment(color: Color, amount: float) -> Color:
	var shade := _random.randf_range(1.0 - amount, 1.0 + amount)
	return Color(color.r * shade, color.g * shade, color.b * shade)


func _path_x(z: float) -> float:
	return 3.2 + 4.5 * sin(clampf((z - 20.0) / 36.0, 0.0, 1.0) * PI * 0.78)


func _edge(x: float, z: float) -> float:
	var west_lip := -24.0 + sin(z * 0.13) * 2.8
	return maxf(maxf(west_lip - x, x - 26.0), maxf(-z - 24.0, z - 55.0))


func _hill_height(x: float, z: float) -> float:
	var terrace := smoothstep(10.0, 24.0, absf(x)) * 0.48
	var foothill := smoothstep(17.0, 61.0, z) * 6.2
	var rim := maxf(smoothstep(38.0, 49.0, absf(x)),
		maxf(smoothstep(30.0, 41.0, -z), smoothstep(57.0, 66.0, z)))
	var outer := maxf(rim, smoothstep(0.0, 27.0, _edge(x, z)))
	var relief := sin(x * 0.69 + z * 0.41) * 0.42 + cos(z * 0.87 - x * 0.48) * 0.26
	var roughness := maxf(smoothstep(10.0, 19.0, absf(x)), smoothstep(17.0, 33.0, absf(z)))
	roughness *= smoothstep(1.2, 4.8, absf(x - _path_x(z))) if z > 15 else 1.0
	var top := terrace - foothill + relief * (roughness + outer * 1.5)
	if outer == 0.0:
		return top
	return lerpf(top, _valley_height(x, z) - 1.3, outer)


func _ground(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, _hill_height(x, z) + lift, z)


func _trail_distance(x: float, z: float) -> float:
	var approach := absf(x - _path_x(z)) if z >= 12.0 else 20.0
	var overlook := absf(z - (10.0 + x * 0.07)) if x < -4.0 and x > -24.0 else 20.0
	return minf(approach, overlook)


func _hill_color(x: float, z: float) -> Color:
	var mottling := sin(x * 0.32 + cos(z * 0.43)) * cos(z * 0.29 - x * 0.14)
	var detail := sin(x * 2.73 + z * 1.97) * cos(z * 1.11 - x * 2.07)
	var worn := 1.0 - smoothstep(0.6, 2.6, _trail_distance(x, z) + mottling * 0.58)
	var court := (1.0 - smoothstep(9.0, 19.0, absf(x))) * (1.0 - smoothstep(11.0, 18.0, absf(z - 5.0)))
	var cover := clampf(0.46 + mottling * 0.31 + detail * 0.12, 0.0, 1.0)
	var grassy := GRASS.lerp(EARTH, cover).lerp(DUST, maxf(worn * 0.84, court * 0.46))
	var cliff := BEDROCK.lerp(EARTH, 0.23 + mottling * 0.28)
	cliff = cliff.darkened(0.05 + (sin(_hill_height(x, z) * 1.15 + x * 0.22) + 1.0) * 0.07)
	return grassy.lerp(cliff, smoothstep(0.2, 9.0, _edge(x, z)))


func _hill_vertex(surface: SurfaceTool, x: float, z: float) -> void:
	var rise_x := _hill_height(x + 0.15, z) - _hill_height(x - 0.15, z)
	var rise_z := _hill_height(x, z + 0.15) - _hill_height(x, z - 0.15)
	var normal := Vector3(-rise_x, 0.3, -rise_z).normalized()
	_vertex(surface, _ground(x, z), _hill_color(x, z), normal, Vector2(x, z))


func _build_hill() -> void:
	var surface := _surface()
	for z_index in range(int(HILL.size.y) - 1):
		var z := HILL.position.y + z_index
		for x_index in range(int(HILL.size.x) - 1):
			var x := HILL.position.x + x_index
			_hill_vertex(surface, x, z)
			_hill_vertex(surface, x + 1, z)
			_hill_vertex(surface, x + 1, z + 1)
			_hill_vertex(surface, x, z)
			_hill_vertex(surface, x + 1, z + 1)
			_hill_vertex(surface, x, z + 1)
	var hill := _mesh("Hillside", surface, false, false, 0.43)
	var terrain := StaticBody3D.new()
	terrain.name = "HillsideCollision"
	terrain.collision_mask = 0
	_owned_child(terrain)
	var shape := CollisionShape3D.new()
	shape.shape = hill.create_trimesh_shape()
	_owned_child(shape, terrain)


func _masonry_box(center: Vector3, dimensions: Vector3, yaw := 0.0) -> void:
	var box := BoxShape3D.new()
	box.size = dimensions
	var shape := CollisionShape3D.new()
	shape.position = center
	shape.rotation.y = yaw
	shape.shape = box
	_owned_child(shape, _structures)


func _ring(center: Vector3, width: float, depth: float, yaw: float, bevel: float) -> PackedVector3Array:
	var x := width * 0.5
	var z := depth * 0.5
	var corners := PackedVector3Array([
		Vector3(-x + bevel, 0, -z), Vector3(x - bevel, 0, -z),
		Vector3(x, 0, -z + bevel), Vector3(x, 0, z - bevel),
		Vector3(x - bevel, 0, z), Vector3(-x + bevel, 0, z),
		Vector3(-x, 0, z - bevel), Vector3(-x, 0, -z + bevel),
	])
	var basis := Basis(Vector3.UP, yaw)
	for index in range(corners.size()):
		corners[index] = center + basis * corners[index]
	return corners


func _stone(surface: SurfaceTool, center: Vector3, size: Vector3, yaw: float, color: Color) -> void:
	var bevel := minf(size.x, size.z) * 0.12
	var floor_ring := _ring(center, size.x, size.z, yaw, bevel)
	var top_ring := _ring(center + Vector3.UP * size.y, size.x * 0.98, size.z * 0.96, yaw, bevel)
	for i in range(8):
		var next := (i + 1) % 8
		_quad(surface, floor_ring[i], floor_ring[next], top_ring[next], top_ring[i], color.darkened(0.07))
		if i >= 1 and i <= 6:
			_triangle(surface, top_ring[0], top_ring[i], top_ring[next], color)


func _wall_core(surface: SurfaceTool, start: Vector2, finish: Vector2, depth: float,
		height: float, color: Color) -> void:
	var direction := (finish - start).normalized()
	var edge := Vector2(direction.y, -direction.x) * depth * 0.4
	var a := _ground(start.x + edge.x, start.y + edge.y, -0.19)
	var b := _ground(finish.x + edge.x, finish.y + edge.y, -0.19)
	var c := _ground(finish.x - edge.x, finish.y - edge.y, -0.19)
	var d := _ground(start.x - edge.x, start.y - edge.y, -0.19)
	var ridge := Vector3.UP * (height + 0.07)
	_quad(surface, a, b, b + ridge, a + ridge, color)
	_quad(surface, b, c, c + ridge, b + ridge, color)
	_quad(surface, c, d, d + ridge, c + ridge, color)
	_quad(surface, d, a, a + ridge, d + ridge, color)
	_quad(surface, a + ridge, b + ridge, c + ridge, d + ridge, color)


func _wall(surface: SurfaceTool, start: Vector2, finish: Vector2, depth: float, height: float,
		mortar: Color, ragged: bool) -> void:
	var length := start.distance_to(finish)
	var direction := (finish - start) / length
	var midpoint := start.lerp(finish, 0.5)
	var yaw := atan2(-direction.y, direction.x)
	var lower := minf(_hill_height(start.x, start.y), _hill_height(finish.x, finish.y)) - 0.16
	var upper := maxf(_hill_height(start.x, start.y), _hill_height(finish.x, finish.y)) + height
	_masonry_box(Vector3(midpoint.x, (lower + upper) * 0.5, midpoint.y),
		Vector3(length, upper - lower, depth * 0.94), yaw)
	var courses := roundi(height / 0.38)
	var course_height := height / courses
	_wall_core(surface, start, finish, depth, height - (0.22 if ragged else 0.07), mortar.darkened(0.25))
	for course in range(courses):
		var offset := 0.0
		while offset < length - 0.015:
			var width := minf(_random.randf_range(0.47, 1.31), length - offset)
			var point := start + direction * (offset + width * 0.5)
			var settle := _random.randf_range(-0.035, 0.032)
			var base := _ground(point.x, point.y, course * course_height - 0.13 + settle)
			var tone := mortar.lerp(GRASS, _random.randf_range(0.0, 0.28) if course == 0 else 0.02)
			var chip := _random.randf_range(-0.15, 0.045) if ragged and course == courses - 1 else 0.0
			_stone(surface, base, Vector3(width + 0.015, course_height + 0.025 + chip,
				depth * _random.randf_range(0.89, 1.10)), yaw, _pigment(tone, 0.22))
			offset += width


func _build_enclosure() -> void:
	var surface := _surface()
	# The enclosure runs along the approach and fragments into a low overlook parapet.
	_wall(surface, Vector2(-20, 13), Vector2(-15, 19), 0.92, 1.38, SANDSTONE, true)
	_wall(surface, Vector2(-15, 19), Vector2(-0.1, 21), 1.05, 2.0, SANDSTONE, true)
	_wall(surface, Vector2(6.5, 21), Vector2(17, 19), 1.03, 2.19, SANDSTONE, true)
	_wall(surface, Vector2(17, 19), Vector2(22, 12), 0.99, 1.62, SANDSTONE, true)
	_wall(surface, Vector2(22, 12), Vector2(22, 4), 0.92, 1.45, SANDSTONE, true)
	_wall(surface, Vector2(21, -4), Vector2(18, -11), 0.96, 1.13, SANDSTONE, true)
	_wall(surface, Vector2(16, -22), Vector2(9, -22.7), 0.94, 1.24, SANDSTONE, true)
	_wall(surface, Vector2(9, -22.7), Vector2(6, -23), 1.17, 2.58, SANDSTONE, true)
	_wall(surface, Vector2(6, -23), Vector2(6, -20.8), 1.07, 2.25, SANDSTONE, true)
	_wall(surface, Vector2(5, -23), Vector2(-2, -22), 0.92, 1.55, SANDSTONE, true)
	_wall(surface, Vector2(-22, 11), Vector2(-22.6, 5), 0.84, 1.02, SANDSTONE, true)
	_wall(surface, Vector2(-22.6, 5), Vector2(-23, 0), 0.83, 0.89, SANDSTONE, true)
	_wall(surface, Vector2(-23, 0), Vector2(-21.4, -1.6), 0.90, 1.31, SANDSTONE, true)
	_build_gate(surface)
	_mesh("EnclosureAndGate", surface, true, false, 0.83)


func _build_gate(surface: SurfaceTool) -> void:
	const CENTER := 3.2
	const Z := 21.0
	const SPRING := 2.15
	const INNER := 1.65
	const OUTER := 2.30
	var level := _hill_height(CENTER, Z)
	for sign_x: float in [-1.0, 1.0]:
		var x := CENTER + 2.47 * sign_x
		_wall(surface, Vector2(x - 0.85, Z), Vector2(x + 0.85, Z), 1.62, SPRING + 0.28, SANDSTONE, false)
		_stone(surface, Vector3(x, level + SPRING - 0.25, Z),
			Vector3(1.78, 0.27, 1.72), 0.0, SANDSTONE.lightened(0.05))
	for i in range(11):
		var angle_a := PI * i / 11.0 + 0.005
		var angle_b := PI * (i + 1) / 11.0 - 0.005
		var arc_a := Vector3(cos(angle_a), sin(angle_a), 0)
		var arc_b := Vector3(cos(angle_b), sin(angle_b), 0)
		var face := Vector3(CENTER, level + SPRING, Z + 0.76)
		var back := Vector3(0, 0, -1.52)
		var a := face + INNER * arc_a
		var b := face + INNER * arc_b
		var c := face + OUTER * arc_b
		var d := face + OUTER * arc_a
		var color := _pigment(SANDSTONE, 0.14)
		_quad(surface, a, b, c, d, color)
		_quad(surface, d + back, c + back, b + back, a + back, color)
		_quad(surface, a + back, b + back, b, a, color.darkened(0.12))
		_quad(surface, c + back, d + back, d, c, color.lightened(0.07))
		_quad(surface, d, d + back, a + back, a, color.darkened(0.08))
		_quad(surface, b + back, c + back, c, b, color.darkened(0.08))
	_masonry_box(Vector3(CENTER, level + 4.14, Z), Vector3(1.7, 0.58, 1.40))


func _build_minor_church() -> void:
	var surface := _surface()
	# Small Jvari stands north of the main church. The dimensions are approximate
	# and the simple exterior roof is a period-inspired interpretation.
	var x := 3.5
	var z := -15.2
	_stone(surface, _ground(x, z, -0.30), Vector3(8.8, 0.52, 6.1), 0.0, LIMESTONE.darkened(0.14))
	_wall(surface, Vector2(x - 4.15, z - 2.75), Vector2(x + 4.15, z - 2.75), 0.62, 3.6, LIMESTONE, false)
	_wall(surface, Vector2(x - 4.15, z + 2.75), Vector2(x - 0.59, z + 2.75), 0.62, 3.6, LIMESTONE, false)
	_wall(surface, Vector2(x + 0.59, z + 2.75), Vector2(x + 4.15, z + 2.75), 0.62, 3.6, LIMESTONE, false)
	_wall(surface, Vector2(x - 4.15, z - 2.75), Vector2(x - 4.15, z + 2.75), 0.64, 3.6, LIMESTONE, false)
	_wall(surface, Vector2(x + 4.15, z - 2.75), Vector2(x + 4.15, z + 2.75), 0.64, 3.6, LIMESTONE, false)
	_masonry_box(Vector3(x, 1.42, z + 2.66), Vector3(1.4, 3.2, 0.46))
	_stone(surface, Vector3(x, 0.07, z + 2.71), Vector3(1.23, 2.08, 0.22), 0.0, Color("#493b2b"))
	_stone(surface, Vector3(x, 2.13, z + 2.85), Vector3(1.60, 0.27, 0.76), 0.0, SANDSTONE)
	_stone(surface, Vector3(x, 2.39, z + 2.72), Vector3(1.24, 1.11, 0.55), 0.0, LIMESTONE)
	_stone(surface, _ground(x, z + 3.17, -0.14), Vector3(2.05, 0.26, 0.79), 0.0, SANDSTONE)
	_gable_roof(surface, Vector3(x, 3.48, z), 8.95, 6.03, 1.72)
	# Short north and south porticos give the little church its cruciform footprint.
	for side: float in [-1.0, 1.0]:
		var front := z + side * 4.17
		for offset: float in [-1.26, 1.26]:
			var column := x + offset
			_wall(surface, Vector2(column - 0.29, front), Vector2(column + 0.29, front),
				0.67, 2.58, LIMESTONE, false)
		_portico_roof(surface, Vector3(x, 2.46, z + side * 3.43))
	# Remnants of a low dwelling wall next to the chapel.
	_wall(surface, Vector2(-9, -14), Vector2(-9.3, -21), 0.85, 0.78, SANDSTONE, true)
	_wall(surface, Vector2(-9.3, -21), Vector2(-4.0, -21.6), 0.88, 0.80, SANDSTONE, true)
	_mesh("NorthernChapelAndRuins", surface, true, false, 0.83)


func _build_church_threshold() -> void:
	# The south side of the existing scan is incomplete below the porch.
	# Recess these stones behind the scanned silhouette and keep its arch.
	var surface := _surface()
	for course in range(4):
		for block in range(11):
			var x := -6.65 + block * 0.52 + 0.14 * (course % 2)
			_stone(surface, Vector3(x, -0.09 + 0.43 * course, 5.87),
				Vector3(0.54, 0.46, 0.85), 0.0, _pigment(SANDSTONE.lightened(0.09), 0.15))
		for block in range(8):
			var x := 1.44 + block * 0.53 + 0.14 * (course % 2)
			_stone(surface, Vector3(x, -0.09 + 0.43 * course, 5.53),
				Vector3(0.55, 0.46, 0.85), 0.0, _pigment(SANDSTONE.lightened(0.10), 0.15))
	for board in range(8):
		var x := -1.27 + board * 0.28
		_stone(surface, Vector3(x, 0.10, 5.95), Vector3(0.29, 2.86, 0.19),
			0.0, _pigment(Color("#4f3d2c"), 0.15))
	_stone(surface, Vector3(-0.27, -0.06, 6.78), Vector3(2.81, 0.28, 2.37), 0.0, SANDSTONE)
	_mesh("RecessedChurchThreshold", surface, true, false, 0.83)


func _portico_roof(surface: SurfaceTool, center: Vector3) -> void:
	const WIDTH := 1.68
	const DEPTH := 1.12
	var a := center + Vector3(-WIDTH, 0, -DEPTH)
	var b := center + Vector3(WIDTH, 0, -DEPTH)
	var c := center + Vector3(WIDTH, 0, DEPTH)
	var d := center + Vector3(-WIDTH, 0, DEPTH)
	var front := center + Vector3(0, 0.79, -DEPTH)
	var back := center + Vector3(0, 0.79, DEPTH)
	var tile := Color("#805d42")
	_quad(surface, a, front, back, d, tile)
	_quad(surface, front, b, c, back, tile.lightened(0.08))
	_triangle(surface, a, b, front, LIMESTONE)
	_triangle(surface, d, back, c, LIMESTONE)


func _gable_roof(surface: SurfaceTool, center: Vector3, width: float, depth: float, rise: float, courses := 8, tiles := 12) -> void:
	var west := center.x - width / 2
	var east := center.x + width / 2
	var north := center.z - depth / 2
	var south := center.z + depth / 2
	var ridge := center.y + rise
	_triangle(surface, Vector3(west, center.y, north), Vector3(west, ridge, center.z),
		Vector3(west, center.y, south), LIMESTONE.darkened(0.12))
	_triangle(surface, Vector3(east, center.y, south), Vector3(east, ridge, center.z),
		Vector3(east, center.y, north), LIMESTONE)
	for side: float in [-1.0, 1.0]:
		for course in range(courses):
			var t0 := float(course) / courses
			var t1 := float(course + 1) / courses
			var z0 := center.z + side * depth * 0.5 * t0
			var z1 := center.z + side * depth * 0.5 * t1
			var y0 := ridge - rise * t0
			var y1 := ridge - rise * t1
			for tile in range(tiles):
				var x0 := lerpf(west, east, float(tile) / tiles)
				var x1 := lerpf(west, east, float(tile + 1) / tiles)
				var a := Vector3(x0, y0, minf(z0, z1))
				var b := Vector3(x1, y0, a.z)
				var c := Vector3(x1, y1, maxf(z0, z1))
				var d := Vector3(x0, y1, c.z)
				if side < 0:
					a.y = y1
					b.y = y1
					c.y = y0
					d.y = y0
				_quad(surface, a, b, c, d, _pigment(Color("#7e563d"), 0.19))


func _slab(surface: SurfaceTool, point: Vector2, radius: Vector2, yaw: float, height: float, color: Color) -> void:
	var outline := PackedVector3Array()
	for i in range(6):
		var phase := TAU * i / 6.0
		var delta := Vector2(cos(phase) * radius.x, sin(phase) * radius.y).rotated(yaw)
		delta *= _random.randf_range(0.83, 1.12)
		outline.append(_ground(point.x + delta.x, point.y + delta.y, height))
	var center := _ground(point.x, point.y, height + 0.015)
	for i in range(outline.size()):
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		_triangle(surface, center, a, b, color)
		_quad(surface, a - Vector3.UP * height, b - Vector3.UP * height, b, a, color.darkened(0.16))


func _build_surface_details() -> void:
	var stone := _surface()
	# Loosely fitted flags fan from the gate into the forecourt.
	for row in range(13):
		for column in range(8):
			if _random.randf() < 0.16:
				continue
			var center := Vector2((column - 3.5) * 0.86 + 2.8, 8.5 + row * 0.92)
			center += Vector2(_random.randf_range(-0.16, 0.16), _random.randf_range(-0.12, 0.12))
			_slab(stone, center, Vector2(0.44, 0.44), _random.randf_range(-0.25, 0.25),
				0.036, _pigment(SANDSTONE, 0.16))
	for i in range(84):
		var z := _random.randf_range(21, 54)
		var x := _path_x(z) + _random.randf_range(-2.25, 2.25)
		var spread := _random.randf_range(0.14, 0.42)
		_slab(stone, Vector2(x, z), Vector2(spread, spread * 0.73), _random.randf() * TAU,
			0.065, _pigment(EARTH.lerp(SANDSTONE, 0.72), 0.25))
	for cluster: Vector2 in [Vector2(-17, 15), Vector2(20, 8), Vector2(19, -8), Vector2(-8, -20), Vector2(-20, 4)]:
		for i in range(9):
			var point := cluster + Vector2(_random.randfn(0.0, 1.0), _random.randfn(0.0, 1.0))
			var size := _random.randf_range(0.16, 0.49)
			_stone(stone, _ground(point.x, point.y, -0.09), Vector3(size * 1.3, size * 0.7, size),
				_random.randf() * TAU, _pigment(SANDSTONE, 0.24))
	for i in range(73):
		var z := _random.randf_range(-30, 57)
		var x := (-24.0 if i % 3 != 0 else 25.0) + _random.randf_range(-7.5, 7.5)
		if (_edge(x, z) < 1.2 or _trail_distance(x, z) < 2.6
				or (x < -18.0 and z > -4.0 and z < 14.0)):
			continue
		var size := _random.randf_range(0.73, 3.7)
		_outcrop(stone, _ground(x, z, -size * 0.40), size)
	_mesh("FlagstonesAndScree", stone, false, false, 0.75)

	var vegetation := _surface()
	for i in range(1320):
		var x := _random.randf_range(-35, 36)
		var z := _random.randf_range(-34, 63)
		if (_trail_distance(x, z) < 2.55 or (absf(x) < 10.5 and absf(z) < 11.0)
				or (x > -1 and x < 8 and z > -19.0 and z < -11.8)):
			continue
		var coverage := sin(x * 0.52 + z * 0.26) * cos(z * 0.63 - x * 0.13)
		if coverage > 0.32:
			continue
		var height := _random.randf_range(0.16, 0.46)
		var color := _pigment(Color("#9b9151").lerp(Color("#c3a875"), _random.randf()), 0.18)
		for blade in range(4):
			var yaw := _random.randf() * TAU
			var axis := Vector3(cos(yaw), 0.0, sin(yaw))
			var base := _ground(x, z, -0.12) + axis * _random.randf_range(0.04, 0.25)
			var tip := base + Vector3.UP * height + axis.cross(Vector3.UP) * height * 0.48
			_triangle(vegetation, base - axis * 0.044, tip, base + axis * 0.044, color)
	_mesh("DryHillGrass", vegetation, false, true)

	var scrub := _surface()
	for point: Vector2 in [Vector2(-9, 13), Vector2(13, 12), Vector2(16, 6), Vector2(-15, 4),
			Vector2(-15, -10), Vector2(17, -10), Vector2(-12, 27), Vector2(17, 30), Vector2(16, 40),
			Vector2(-7, 39), Vector2(-4, 52), Vector2(22, 48), Vector2(21, -15), Vector2(-19, 23)]:
		_add_scrub(scrub, _ground(point.x, point.y), _random.randf_range(0.65, 1.58))
	_mesh("HawthornAndScrub", scrub, true)


func _outcrop(surface: SurfaceTool, center: Vector3, size: float) -> void:
	var yaw := _random.randf() * TAU
	var lower := _ring(center, size * 1.4, size, yaw, size * 0.27)
	var upper := _ring(center + Vector3(0.12, size * 0.77, -0.13), size * 1.17, size * 0.77, yaw, size * 0.24)
	var color := _pigment(BEDROCK.lerp(SANDSTONE, 0.32), 0.28)
	for i in range(8):
		var lean := (upper[i] - center) * _random.randf_range(0.77, 1.12)
		upper[i] = center + lean + Vector3.UP * size * _random.randf_range(-0.16, 0.20)
	for i in range(8):
		var next := (i + 1) % 8
		_quad(surface, lower[i], lower[next], upper[next], upper[i], _pigment(color, 0.11))
		if i > 0 and i < 7:
			_triangle(surface, upper[0], upper[i], upper[next], _pigment(color, 0.08))


func _add_scrub(surface: SurfaceTool, origin: Vector3, scale: float) -> void:
	var trunk := Color("#69543a")
	_stone(surface, origin - Vector3.UP * 0.19, Vector3(0.28, 1.80, 0.21) * scale, 0.4, trunk)
	for cluster in range(10):
		var angle := _random.randf() * TAU
		var reach := _random.randf_range(0.13, 1.17) * scale
		var center := origin + Vector3(cos(angle) * reach, 2.2 * scale - reach * 0.52, sin(angle) * reach)
		var size := _random.randf_range(0.45, 1.02) * scale
		var start := _random.randf() * TAU
		var crown := _ring(center, size * 2.17, size * 1.91, start, size * 0.47)
		var top := center + Vector3(size * 0.19, size * 0.65, size * 0.08)
		var bottom := center - Vector3.UP * size * 0.60
		for index in range(crown.size()):
			var outward := crown[index] - center
			var variation := _random.randf_range(0.73, 1.20)
			crown[index] = center + outward * variation + Vector3.UP * size * _random.randf_range(-0.14, 0.18)
		var color := _pigment(Color("#58613a").lerp(Color("#93824a"), _random.randf()), 0.22)
		for i in range(crown.size()):
			var next := (i + 1) % crown.size()
			_triangle(surface, crown[i], crown[next], top, _pigment(color, 0.13))
			_triangle(surface, crown[next], crown[i], bottom, color.darkened(0.14))


func _mtkvari_x(z: float) -> float:
	return -167.0 + 20.0 * sin((z + 16.0) * 0.025) + 11.0 * sin((z + 16.0) * 0.011)


func _aragvi_x(z: float) -> float:
	var distance := maxf(-16.0 - z, 0.0)
	return -167.0 + distance * 0.37 + 13.0 * sin(distance * 0.036)


func _river_depth(x: float, z: float) -> float:
	var main := absf(x - _mtkvari_x(z)) / 10.8
	var tributary := absf(x - _aragvi_x(z)) / 7.2 if z <= -16.0 else main
	return minf(main, tributary)


func _valley_height(x: float, z: float) -> float:
	var river := _river_depth(x, z)
	var bank := smoothstep(0.95, 2.2, river)
	var rolling := sin(x * 0.026 + z * 0.015) * cos(z * 0.032)
	var hills := smoothstep(11.0, 25.0, river) * (25.0 + 29.0 * rolling)
	var east_ridge := smoothstep(40.0, 178.0, x) * (37.0 + sin(z * 0.035) * 22.0)
	var far_ridges := smoothstep(120.0, 320.0, absf(z)) * (30.0 + 25.0 * sin(x * 0.059 + z * 0.014))
	var west_ridge := smoothstep(220.0, 430.0, -x) * (34.0 + cos(z * 0.021) * 28.0)
	var near_cut := smoothstep(40.0, 102.0, absf(x)) * smoothstep(52.0, 120.0, absf(z - 11.0))
	return -59.0 + bank * (6.3 + (hills + east_ridge + far_ridges + west_ridge) *
		maxf(near_cut, smoothstep(48.0, 185.0, absf(x))) + rolling * 2.5)


func _valley_vertex(surface: SurfaceTool, x: float, z: float) -> void:
	var height := _valley_height(x, z)
	var rise_x := _valley_height(x + 1.0, z) - _valley_height(x - 1.0, z)
	var rise_z := _valley_height(x, z + 1.0) - _valley_height(x, z - 1.0)
	var normal := Vector3(-rise_x, 2.0, -rise_z).normalized()
	var fields := sin(x * 0.093 - z * 0.10) * sin(x * 0.067 + z * 0.051)
	var groves := sin(x * 0.21 + cos(z * 0.136)) * cos(z * 0.16)
	var ridge := smoothstep(-48.0, 12.0, height)
	var color := Color("#948851").lerp(Color("#4d6142"), clampf(0.53 + fields * 0.46 + groves * 0.26, 0, 1))
	color = color.lerp(Color("#8e8269"), ridge * 0.74)
	color = Color("#b0a181").lerp(color, smoothstep(0.9, 2.1, _river_depth(x, z)))
	_vertex(surface, Vector3(x, height, z), color, normal, Vector2(x, z))


func _build_valley() -> void:
	var surface := _surface()
	var columns := range(-462, -234, 12) + range(-234, 60, 6) + range(60, 337, 12)
	var rows := range(-408, -204, 12) + range(-204, 204, 6) + range(204, 421, 12)
	for row in range(rows.size() - 1):
		var z: float = rows[row]
		var next_z: float = rows[row + 1]
		for column in range(columns.size() - 1):
			var x: float = columns[column]
			var next_x: float = columns[column + 1]
			_valley_vertex(surface, x, z)
			_valley_vertex(surface, next_x, z)
			_valley_vertex(surface, next_x, next_z)
			_valley_vertex(surface, x, z)
			_valley_vertex(surface, next_x, next_z)
			_valley_vertex(surface, x, next_z)
	_mesh("KartliValley", surface, false, false, 0.027)

	var water := _surface()
	_river(water, false, 21.2, -56.2, Color("#668789"))
	_river(water, true, 14.1, -56.10, Color("#839c88"))
	_mesh("MtkvariAndAragvi", water, false)

	var town := _surface()
	# Small, low-detail historical silhouettes occupy the far side of the confluence.
	for i in range(68):
		var x := _random.randf_range(-211, -190)
		var z := _random.randf_range(-37, 30)
		if _river_depth(x, z) < 1.95:
			continue
		var y := _valley_height(x, z)
		var width := _random.randf_range(1.8, 3.4)
		var depth := _random.randf_range(1.6, 2.6)
		var height := _random.randf_range(1.45, 2.3)
		_stone(town, Vector3(x, y - 0.5, z), Vector3(width, height, depth), 0, _pigment(SANDSTONE, 0.18))
		_gable_roof(town, Vector3(x, y + height - 0.5, z), width * 1.13, depth * 1.18, height * 0.48, 1, 1)
	var landmark := Vector3(-204, _valley_height(-204, 2), 2)
	_stone(town, landmark - Vector3.UP * 0.5, Vector3(8.2, 4.2, 4.4), 0, SANDSTONE)
	_gable_roof(town, landmark + Vector3.UP * 3.7, 8.9, 5.1, 1.62, 1, 1)
	_stone(town, landmark + Vector3.UP * 3.4, Vector3(2.65, 3.1, 2.65), 0, SANDSTONE)
	_gable_roof(town, landmark + Vector3.UP * 6.5, 2.95, 3.05, 1.35, 1, 1)
	_mesh("DistantMtskheta", town, false)


func _river(surface: SurfaceTool, tributary: bool, half_width: float, level: float, color: Color) -> void:
	var end := -16 if tributary else 414
	for z in range(-408, end, 5):
		var next := mini(z + 5, end)
		var x0 := _aragvi_x(z) if tributary else _mtkvari_x(z)
		var x1 := _aragvi_x(next) if tributary else _mtkvari_x(next)
		for strip in range(5):
			var u := lerpf(-half_width, half_width, strip / 5.0)
			var v := lerpf(-half_width, half_width, (strip + 1) / 5.0)
			var ripple := sin(z * 0.20 + strip * 0.8) * 0.042
			_quad(surface, Vector3(x0 + u, level, z), Vector3(x0 + v, level, z),
				Vector3(x1 + v, level, next), Vector3(x1 + u, level, next), color.lightened(0.09 + ripple))
