extends SceneTree
## Offline courtyard vegetation builder. Run in Godot Compatibility with
## --script res://tools/build_svetitskhoveli_courtyard.gd.

const DIRECTORY := "res://assets/environments/svetitskhoveli_full/courtyard/"
const GRASS_MATERIAL := preload(DIRECTORY + "meadow.tres")
const CYPRESS := Color("#536437")
const LEAF := Color("#677840")
const BARK := Color("#68503b")
const GRASS := Color("#859250")

var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	# MultiMesh buffers are stored in the RenderingServer. The headless dummy
	# server would save their meshes and counts without instance transforms.
	if DisplayServer.get_name() == "headless":
		push_error("Export courtyard vegetation with the Compatibility renderer and a display.")
		quit(1)
		return
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY + "planting.json"))
	_rng.seed = 187318
	var garden := Node3D.new()
	garden.name = "CourtyardPlanting"
	var trunks := StaticBody3D.new()
	trunks.name = "TreeTrunks"
	trunks.collision_layer = 1
	trunks.collision_mask = 0
	_add_owned(garden, trunks, garden)
	_plant_trees(garden, trunks, "Cypresses", _cypress(), layout["cypress"], 0.18, 2.05)
	_plant_trees(garden, trunks, "BroadleafTrees", _broadleaf(), layout["broadleaf"], 0.25, 2.65)
	var entrance_path := PackedVector2Array()
	for point: Array in layout["west_entrance_path"]:
		entrance_path.append(Vector2(point[0], point[1]))
	_plant_meadow(garden, layout["meadow_patches"], entrance_path, layout["west_entrance_path_width"])
	var scene := PackedScene.new()
	var result := scene.pack(garden)
	if result == OK:
		result = ResourceSaver.save(scene, DIRECTORY + "courtyard_planting.tscn")
	garden.free()
	print("Saved courtyard planting" if result == OK else "Courtyard export failed: %s" % error_string(result))
	quit(0 if result == OK else 1)


func _plant_trees(garden: Node3D, trunks: StaticBody3D, label: String, mesh: ArrayMesh,
		positions: Array, trunk_radius: float, trunk_height: float) -> void:
	var wood := StandardMaterial3D.new()
	wood.vertex_color_use_as_albedo = true
	wood.vertex_color_is_srgb = true
	wood.roughness = 1.0
	wood.metallic_specular = 0.14
	mesh.surface_set_material(0, wood)
	var batch := _batch(garden, label, mesh, positions.size())
	for index in positions.size():
		var entry: Array = positions[index]
		var position := Vector3(entry[0], 0, entry[1])
		var uniform_scale: float = entry[2]
		var rotation := _rng.randf_range(0, TAU)
		var basis := Basis(Vector3.UP, rotation).scaled(Vector3.ONE * uniform_scale)
		batch.multimesh.set_instance_transform(index, Transform3D(basis, position))
		batch.multimesh.set_instance_color(index, Color(
			_rng.randf_range(0.90, 1.04), _rng.randf_range(0.91, 1.05), _rng.randf_range(0.87, 1.02)))
		var trunk := CollisionShape3D.new()
		trunk.name = "%s_%02d" % [label, index]
		var shape := CylinderShape3D.new()
		shape.radius = uniform_scale * trunk_radius
		shape.height = uniform_scale * trunk_height
		trunk.shape = shape
		trunk.position = position + Vector3.UP * shape.height * 0.5
		_add_owned(trunks, trunk, garden)


func _plant_meadow(garden: Node3D, patches: Array, entrance_path: PackedVector2Array,
		path_width: float) -> void:
	var mesh := _grass_clump()
	mesh.surface_set_material(0, GRASS_MATERIAL)
	var sectors := {}
	for entry in patches:
		var center := Vector2(entry[0], entry[1])
		var radius := Vector2(entry[2], entry[3])
		var sector := Vector2i(floori((center.x + 57) / 28), floori((center.y + 44) / 28))
		if not sectors.has(sector):
			sectors[sector] = []
		for index in int(entry[4]):
			var theta := _rng.randf_range(0, TAU)
			var offset := Vector2(cos(theta), sin(theta)) * radius * sqrt(_rng.randf())
			var point := center + offset
			var span := _rng.randf_range(0.52, 1.27)
			var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(
				Vector3(span, _rng.randf_range(0.51, 1.28), span))
			var transform := Transform3D(basis, Vector3(point.x, 0.013, point.y))
			var dry := _rng.randf_range(0.0, 0.9) * clampf(offset.length() / radius.length(), 0.1, 1.0)
			var tint := Color(0.80, 0.89, 0.84).lerp(Color(1.32, 1.00, 0.72), dry)
			if not _on_entrance_path(point, entrance_path, path_width):
				sectors[sector].append([transform, tint])
	for sector: Vector2i in sectors:
		var entries: Array = sectors[sector]
		var batch := _batch(garden, "Meadow_%s_%s" % [sector.x, sector.y], mesh, entries.size())
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.visibility_range_end = 48.0
		batch.visibility_range_end_margin = 7.0
		# Pad the culling box for the small vertex-only movement of the blade tips.
		batch.extra_cull_margin = 0.17
		for index in entries.size():
			batch.multimesh.set_instance_transform(index, entries[index][0])
			batch.multimesh.set_instance_color(index, entries[index][1])


func _on_entrance_path(point: Vector2, path: PackedVector2Array, width: float) -> bool:
	for index in range(1, path.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(point, path[index - 1], path[index])
		if point.distance_squared_to(nearest) < width * width:
			return true
	return false


func _batch(garden: Node3D, label: String, mesh: ArrayMesh, count: int) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	batch.name = label
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = count
	batch.multimesh = multimesh
	_add_owned(garden, batch, garden)
	return batch


func _add_owned(parent: Node, child: Node, owner_node: Node) -> void:
	parent.add_child(child)
	child.owner = owner_node


func _cypress() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(tool, Vector3.ZERO, [[0.0,.22],[.48,.14],[2.03,.10]], 7, Vector2.ONE, BARK, .028)
	_loft(tool, Vector3(0,.4,0), [[.40,.55],[1.35,1.14],[2.5,1.42],[4.0,1.35],
		[5.4,1.08],[6.45,.73],[7.23,.39],[7.76,.065]], 11, Vector2(.93,1.09), CYPRESS, .17)
	_loft(tool, Vector3(.78,1.2,.35), [[.35,.30],[1.05,.71],[2.29,.68],[3.41,.45],[4.22,.035]],
		8, Vector2(1,.82), CYPRESS.lightened(.035), .12)
	_loft(tool, Vector3(-.58,.95,-.58), [[.40,.23],[1.23,.75],[2.48,.63],[3.72,.29],[4.16,.043]],
		8, Vector2(.93,1), CYPRESS.darkened(.06), .12)
	return tool.commit()


func _broadleaf() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft(tool, Vector3.ZERO, [[0,.29],[.55,.23],[1.9,.19],[3.9,.095]], 7, Vector2.ONE, BARK, .03)
	_loft(tool, Vector3(.23,2.8,.0), [[.0,.63],[.75,1.69],[1.63,2.08],[2.44,1.71],[3.0,.92],[3.25,.07]],
		10, Vector2(1,1.05), LEAF, .18)
	_loft(tool, Vector3(-1.42,2.28,.43), [[.0,.37],[.58,1.27],[1.20,1.53],[1.9,1.00],[2.28,.042]],
		9, Vector2(1.12,.91), LEAF.darkened(.035), .16)
	_loft(tool, Vector3(1.38,2.38,-.77), [[.0,.35],[.54,1.19],[1.39,1.42],[2.0,.87],[2.38,.09]],
		9, Vector2(1.10,1.04), LEAF.lightened(.025), .16)
	_loft(tool, Vector3(.77,2.7,1.28), [[.0,.37],[.66,1.21],[1.37,1.58],[2.04,.77],[2.47,.08]],
		9, Vector2(1,.93), LEAF, .19)
	return tool.commit()


func _loft(tool: SurfaceTool, origin: Vector3, profile: Array, sides: int,
		ellipse: Vector2, pigment: Color, irregularity: float) -> void:
	var rings: Array[PackedVector3Array] = []
	var shades: Array[PackedColorArray] = []
	var normals: Array[PackedVector3Array] = []
	for row in profile.size():
		var ring := PackedVector3Array()
		var colors := PackedColorArray()
		var height: float = profile[row][0]
		var radius: float = profile[row][1]
		var rise := float(row) / float(profile.size() - 1)
		for side in sides:
			var angle := TAU * (side + 0.39 * (row % 2)) / sides
			var rim := radius * _rng.randf_range(1.0 - irregularity, 1.0 + irregularity)
			var wobble := _rng.randf_range(-irregularity, irregularity) * minf(radius, 1.2)
			ring.append(origin + Vector3(
				cos(angle) * rim * ellipse.x + rise * .13, height + wobble, sin(angle) * rim * ellipse.y))
			# Broad baked value shifts keep the crowns readable even outside sun shadows.
			var light := lerpf(.78, 1.14, rise) + .07 * sin(angle + 1.35) + _rng.randf_range(-.056, .056)
			colors.append(Color(pigment.r * light, pigment.g * light, pigment.b * light))
		rings.append(ring)
		shades.append(colors)
	for row in rings.size():
		var row_normals := PackedVector3Array()
		for i in sides:
			var vertical := rings[mini(row + 1, rings.size() - 1)][i] - rings[maxi(row - 1, 0)][i]
			var tangent := rings[row][(i + 1) % sides] - rings[row][(i + sides - 1) % sides]
			row_normals.append(vertical.cross(tangent).normalized())
		normals.append(row_normals)
	for row in rings.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			var outward := rings[row][i] + rings[row][j] - 2.0 * origin
			outward.y = 0.0
			_triangle(tool, [rings[row][i], rings[row][j], rings[row + 1][j]],
				[shades[row][i], shades[row][j], shades[row + 1][j]], outward, [],
				[normals[row][i], normals[row][j], normals[row + 1][j]])
			_triangle(tool, [rings[row][i], rings[row + 1][j], rings[row + 1][i]],
				[shades[row][i], shades[row + 1][j], shades[row + 1][i]], outward, [],
				[normals[row][i], normals[row + 1][j], normals[row + 1][i]])
	for row in [0, rings.size() - 1]:
		var up := Vector3.DOWN if row == 0 else Vector3.UP
		for i in range(1, sides - 1):
			_triangle(tool, [rings[row][0], rings[row][i], rings[row][i + 1]],
				[shades[row][0], shades[row][i], shades[row][i + 1]], up)


func _grass_clump() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in 8:
		var angle := TAU * blade / 8.0 + _rng.randf_range(-.27, .27)
		var side := Vector3(cos(angle), 0, sin(angle))
		var stem := side * _rng.randf_range(.03, .20)
		var across := Vector3(-side.z, 0, side.x) * _rng.randf_range(.021,.047)
		var height := _rng.randf_range(.24, .50)
		var middle := stem + Vector3.UP * height * .53 + side * .065
		var tip := stem + Vector3.UP * height + side * _rng.randf_range(.12,.23)
		var base := GRASS.darkened(.31)
		var mid := GRASS.lerp(Color("#ac9b55"), _rng.randf_range(.0,.45))
		var top := mid.lightened(.16)
		_triangle(tool, [stem - across, stem + across, middle + across * .62],
			[base,base,mid], side, [Vector2.ZERO,Vector2.RIGHT,Vector2(1,.53)])
		_triangle(tool, [stem - across, middle + across * .62, middle - across * .62],
			[base,mid,mid], side, [Vector2.ZERO,Vector2(1,.53),Vector2(0,.53)])
		_triangle(tool, [middle - across * .62, middle + across * .62, tip],
			[mid,mid,top], side, [Vector2(0,.53),Vector2(1,.53),Vector2(.5,1)])
	return tool.commit()


func _triangle(tool: SurfaceTool, points: Array[Vector3], colors: Array[Color],
		outward: Vector3, uv: Array[Vector2] = [], smooth: Array[Vector3] = []) -> void:
	var normal := (points[2] - points[0]).cross(points[1] - points[0]).normalized()
	var front := normal.dot(outward) >= 0
	var face_normal := normal if front else -normal
	for index: int in ([0,1,2] if front else [0,2,1]):
		tool.set_normal(face_normal if smooth.is_empty() else face_normal.lerp(smooth[index], .78).normalized())
		tool.set_color(colors[index])
		if not uv.is_empty():
			tool.set_uv(uv[index])
		tool.add_vertex(points[index])
