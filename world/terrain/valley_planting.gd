@tool
extends RefCounted
## Local species batches are culled by Godot. No individual scripts or frame loop.
enum Kind { OAK, JUNIPER, THORN, BOULDER, GRASS, PEBBLE, WILLOW, POPLAR, JASMINE, STEPPE, HACKBERRY, CHICORY }
const TREES := [Kind.OAK, Kind.JUNIPER, Kind.WILLOW, Kind.POPLAR, Kind.HACKBERRY]
const TILE := [84, 84, 65, 96, 40, 38, 84, 84, 65, 40, 84, 40]
const RANGE := [175, 175, 95, 246, 58, 43, 175, 175, 95, 58, 175, 49]
var rng := RandomNumberGenerator.new()
var grouping := FastNoiseLite.new()
var batches := {}
var solids := PackedVector3Array()
var meshes: Array[Mesh] = []
var region: Node3D
var path: Array
# One metre per texel for static contact shadows on the landscape.
var shade_map := Image.create(2048, 1280, false, Image.FORMAT_R8)


func plant(scene: Node3D, grain: Texture2D) -> void:
	region = scene
	path = region.PATH
	rng.seed = 17153
	grouping.seed = 3819
	grouping.frequency = 0.034
	var yard := region.get_node("CathedralExterior/CourtyardPlanting")
	var flora := preload("res://world/terrain/kartli_flora.gd").new(grain)
	var grass: Mesh = yard.get_node("Meadow_0_1").multimesh.mesh
	var rock := _limestone(grain)
	meshes.resize(Kind.size())
	meshes[Kind.OAK] = flora.broadleaf("Georgian oak", Color("5b702e"), 7.4, 2.52, 67)
	meshes[Kind.HACKBERRY] = flora.broadleaf("Caucasian hackberry", Color("7f843c"), 5.4, 1.91, 32)
	meshes[Kind.JUNIPER] = flora.juniper()
	meshes[Kind.WILLOW] = flora.willow()
	meshes[Kind.POPLAR] = flora.poplar()
	meshes[Kind.THORN] = flora.scrub(false)
	meshes[Kind.JASMINE] = flora.scrub(true)
	meshes[Kind.STEPPE] = flora.steppe()
	meshes[Kind.CHICORY] = flora.chicory()
	_vines(flora.grapevine())
	meshes[Kind.GRASS] = grass
	meshes[Kind.PEBBLE] = rock
	meshes[Kind.BOULDER] = rock
	# Keep the original courtyard transforms, trunk collisions and F6 asset.
	_orchard(yard.get_node("Cypresses"), flora.broadleaf("Willow-leaved pear", Color("96a26d"), 5.8, 1.6, 87))
	_orchard(yard.get_node("BroadleafTrees"), flora.broadleaf("Walnut", Color("728243"), 6.7, 2.62, 25))
	_woodland()
	_verges()
	_banks(region.MTKVARI, 58)
	_banks(region.ARAGVI, 39)
	var distant := _distant_canopy(grain)
	var far_cells := {}
	for key in batches:
		_emit_batch(key, batches[key])
		if key.y in TREES:
			# Merge distant crossed cards into large cells to limit draw calls.
			var cell := Vector3i(floori(key.x / 5.0), Kind.OAK, floori(key.z / 5.0))
			if not far_cells.has(cell):
				far_cells[cell] = []
			var bounds := meshes[key.y].get_aabb().size
			var shape := Vector3(bounds.x, bounds.y, bounds.z) / 6.6
			for placement: Transform3D in batches[key]:
				var proxy := placement.scaled_local(shape)
				far_cells[cell].append([proxy, key.y])
	for key in far_cells:
		_emit_batch(key, far_cells[key], distant)
	if not solids.is_empty():
		var collision := CollisionShape3D.new()
		var shell := ConcavePolygonShape3D.new()
		shell.set_faces(solids)
		shell.backface_collision = true
		collision.shape = shell
		region.get_node("Ground").add_child(collision)
	shade_map.generate_mipmaps()
	region.get_node("Relief").material_override.set_shader_parameter("contacts", ImageTexture.create_from_image(shade_map))


func _vines(mesh: Mesh) -> void:
	# Two short rows by the sun-facing outer wall, away from the gates.
	var vines := MultiMesh.new()
	vines.transform_format = MultiMesh.TRANSFORM_3D
	vines.mesh = mesh
	vines.instance_count = 36
	for i in vines.instance_count:
		var anchor := Vector2(-31.0 + (i % 18) * 2.18, 63.0 + floorf(i / 18.0) * 3.5)
		var basis := Basis(Vector3.UP, 0.08 * sin(i * 3.2)).scaled(Vector3.ONE * (1.0 + 0.09 * sin(i * 7.1)))
		var point: Vector3 = region.surface(anchor)
		vines.set_instance_transform(i, Transform3D(basis, point))
		_obstacle(point, 0.21, 1.4)
	var row := MultiMeshInstance3D.new()
	row.multimesh = vines
	row.visibility_range_end = 148
	region.add_child(row)


func _orchard(group: MultiMeshInstance3D, mesh: Mesh) -> void:
	var local := group.multimesh.duplicate() as MultiMesh
	local.mesh = mesh
	group.multimesh = local


func _distant_canopy(grain: Texture2D) -> ArrayMesh:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in [Vector3.RIGHT, Vector3.BACK]:
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			builder.set_uv(uv)
			builder.add_vertex(axis * (uv.x - 0.5) * 6.6 + Vector3.UP * (6.6 - uv.y * 6.2))
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/terrain/groves.gdshader")
	material.set_shader_parameter("grain",grain)
	builder.set_material(material)
	return builder.commit()


func _limestone(grain: Texture2D) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 7
	sphere.rings = 4
	sphere.radius = 1.0
	sphere.height = 2.0
	var arrays := sphere.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var v := vertices[i]
		var r := 1.0 + grouping.get_noise_3dv(v * 65.0) * 0.36
		vertices[i] = Vector3(v.x + v.y * 0.2, clampf(v.y, -0.72, 0.69), v.z) * r
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var builder := SurfaceTool.new()
	builder.create_from_arrays(arrays)
	builder.deindex()
	var points := builder.commit_to_arrays()[Mesh.ARRAY_VERTEX] as PackedVector3Array
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_smooth_group(-1)
	for point in points:
		builder.add_vertex(point)
	builder.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/terrain/limestone.gdshader")
	material.set_shader_parameter("grain", grain)
	builder.set_material(material)
	return builder.commit()


func _excluded(p: Vector2) -> bool:
	return (absf(p.x - 4.0) < 90 and absf(p.y + 6.0) < 85) or p.distance_squared_to(Vector2(1069, 380)) < 315 or (absf(p.x - 400) < 106 and absf(p.y - 70) < 5)


func _scatter(kind: int, pos: Vector3, scale: Vector3) -> void:
	var tile := float(TILE[kind])
	if kind in TREES or kind in [Kind.BOULDER, Kind.THORN, Kind.JASMINE]:
		var center := Vector2(pos.x+512, pos.z+512)
		var radius := clampf(scale.x * (3.9 if kind in [Kind.OAK, Kind.WILLOW] else 2.05), 1.35, 9.0)
		for y in range(int(center.y - radius), ceili(center.y + radius)):
			for x in range(int(center.x - radius), ceili(center.x + radius)):
				if x < 0 or y < 0 or x >= 2048 or y >= 1280:
					continue
				var f := 1.0 - smoothstep(0.0, radius, center.distance_to(Vector2(x+0.5,y+0.5)))
				if f > shade_map.get_pixel(x,y).r:
					shade_map.set_pixel(x,y,Color(f,0,0))
	if kind in TREES or kind == Kind.BOULDER:
		var p := Vector2(pos.x,pos.z)
		var grid: Vector2 = (p - region.Data.OFFSET) / region.spacing
		var index: int = roundi(grid.y) * region.cols + roundi(grid.x)
		if region.weights[index] == 1.0 and region._distance_to_line(p,path) > 3.0 + scale.x:
			if kind != Kind.BOULDER:
				_obstacle(pos, 0.15 * scale.x, 2.8 * scale.y)
			elif scale.y > 0.62:
				_obstacle(pos, minf(scale.x, scale.z) * 0.64, 0.59 * scale.y)
	var sector := Vector3i(floori(pos.x / tile), kind, floori(pos.z / tile))
	if not batches.has(sector):
		batches[sector] = []
	var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(scale)
	batches[sector].append(Transform3D(basis, pos))


# Shared static collision only for substantial objects in the playable mask.
func _obstacle(pos: Vector3, radius: float, height: float) -> void:
	var previous := pos + Vector3.RIGHT * radius
	var top := pos + Vector3.UP * height
	for i in range(1, 7):
		var next := pos + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0) * radius
		var a := previous + Vector3.UP * height * 0.82
		var b := next + Vector3.UP * height * 0.82
		var c := previous - Vector3.UP
		var d := next - Vector3.UP
		solids.append_array(PackedVector3Array([a,b,c,b,d,c,top,b,a]))
		previous = next


# Prefer open steppe and juniper on Jvari's exposed spur. Keep the main
# river terraces distinct from both the dry woods and the higher oak belt.
func _dry(p: Vector2, y: float) -> bool:
	return (p.x > 640.0 and p.y > 25.0 and y > 74.0) or (y > 89.0 and grouping.get_noise_2dv(p * 0.24) > 0.13)


func _tree_kind(p: Vector2, y: float) -> int:
	if y < 60.0 and minf(region._distance_to_line(p,region.MTKVARI) - 58.0,
			region._distance_to_line(p,region.ARAGVI) - 39.0) < 41.0:
		return Kind.WILLOW if y < 55.0 else Kind.POPLAR
	if _dry(p, y):
		return Kind.JUNIPER
	return Kind.OAK if y > 115 or grouping.get_noise_2dv(p*0.4) > 0.0 else Kind.HACKBERRY


func _woodland() -> void:
	# Seed groves, leaving clear sightlines across the valley and both gates.
	for i in 500:
		var center := Vector2(rng.randf_range(-380, 1320), rng.randf_range(-315, 685))
		if grouping.get_noise_2dv(center * 0.33) < -0.12:
			continue
		for j in 14:
			var p := center + Vector2(rng.randfn(0, 22), rng.randfn(0, 18))
			if _excluded(p) or region._distance_to_line(p, path) < 6.5:
				continue
			var ground: Vector3 = region.surface(p)
			if ground.y < 51.9:
				continue
			var size := rng.randf_range(0.78, 1.41)
			if ground.y > 130 and rng.randf() < 0.35:
				_scatter(Kind.BOULDER, ground, (Vector3(4.5, 6.9, 5.0) if ground.y > 152.0 else Vector3(1.2,0.83,1.15)) * size)
			else:
				var kind := _tree_kind(p, ground.y)
				if kind == Kind.JUNIPER and rng.randf() < 0.52:
					continue
				_scatter(kind, ground - Vector3.UP * 0.33, Vector3(1, rng.randf_range(0.83,1.4), 1) * size)


func _verges() -> void:
	for i in range(1, path.size()):
		var a: Vector2 = path[i-1]
		var b: Vector2 = path[i]
		var across := (a - b).normalized().orthogonal()
		for j in ceili(a.distance_to(b) * 12):
			var center := a.lerp(b, rng.randf())
			var sign_side := 1.0 if rng.randf() < 0.5 else -1.0
			var distance := 1.55 + pow(rng.randf(), 2.5) * 21.0
			var p: Vector2 = center + across * sign_side * distance
			if _excluded(p):
				continue
			var ground: Vector3 = region.surface(p)
			if ground.y < 51.25:
				continue
			var size := rng.randf_range(0.48, 1.28)
			var cover := grouping.get_noise_2dv(p)
			var dry := _dry(p, ground.y)
			if distance > 9 and j % 24 == 0 and cover > (0.14 if dry else -0.05):
				_scatter(_tree_kind(p,ground.y), ground - Vector3.UP * 0.16, Vector3.ONE * size)
			elif distance > 4 and j % 7 == 0:
				_scatter(Kind.BOULDER, ground, Vector3(1.18,0.62,0.87) * size)
			elif distance > 3 and j % 6 == 0 and cover > -0.12:
				var shrub := Kind.JASMINE if j % 24 == 0 else Kind.THORN
				_scatter(shrub, ground, Vector3.ONE * size)
			elif cover > -0.21:
				_scatter(Kind.STEPPE if dry else Kind.GRASS, ground - Vector3.UP * 0.035, Vector3(1.8,1.25,1.8) * size)
			if j % 29 == 0 and distance < 6 and cover > -0.3:
				_scatter(Kind.CHICORY, ground, Vector3.ONE * size)
			if j % 3 == 0:
				var q: Vector2 = center + across * sign_side * rng.randf_range(0.45, 3.7)
				_scatter(Kind.PEBBLE, region.surface(q), Vector3(0.115,0.063,0.09) * size)


func _banks(line: Array, width: float) -> void:
	for i in range(1, line.size()):
		var a: Vector2 = line[i-1]
		var b: Vector2 = line[i]
		var across := (b-a).normalized().orthogonal()
		for j in ceili(a.distance_to(b) * 4.2):
			var side := 1 if j % 2 == 0 else -1
			var p := a.lerp(b, rng.randf()) + across * side * rng.randf_range(width-12, width+29)
			if p.x < -440 or p.y < -330 or p.y > 755 or _excluded(p) or region._distance_to_line(p, path) < 4:
				continue
			var ground: Vector3 = region.surface(p)
			if ground.y < 49.8:
				continue
			var size := rng.randf_range(0.3, 1.47)
			if ground.y < 52.3 or j % 8 == 0:
				_scatter(Kind.BOULDER, ground, Vector3(1.35,0.78,1.0) * size)
			elif j % 10 == 0:
				var kind := Kind.WILLOW if ground.y < 54.0 else Kind.POPLAR
				_scatter(kind, ground - Vector3.UP * 0.19, Vector3.ONE * maxf(size, 0.69))
			elif j % 5 == 0:
				_scatter(Kind.GRASS, ground - Vector3.UP * 0.08, Vector3(2.6,3.0,2.6) * size)
			else:
				_scatter(Kind.GRASS, ground - Vector3.UP * 0.08, Vector3(1.9,2.6,1.9) * size)


func _emit_batch(key: Vector3i, items: Array, proxy: Mesh = null) -> void:
	var kind := key.y
	var tile := float(TILE[kind]) * (5.0 if proxy else 1.0)
	var origin := Vector3((key.x + 0.5) * tile, 0, (key.z + 0.5) * tile)
	for item in items:
		origin.y += item[0].origin.y if proxy else item.origin.y
	origin.y /= items.size()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = proxy if proxy else meshes[kind]
	batch.instance_count = items.size()
	for i in items.size():
		var placement: Transform3D = items[i][0] if proxy else items[i]
		placement.origin -= origin
		batch.set_instance_transform(i, placement)
		if proxy:
			var tint := Color.WHITE
			match items[i][1]:
				Kind.WILLOW: tint = Color(0.93, 1, 0.92)
				Kind.JUNIPER: tint = Color(0.37,0.46,0.42)
				_: tint = Color(0.63,0.70,0.41)
			batch.set_instance_color(i, tint)
			continue
		var shade := rng.randf_range(0.66, 0.96)
		batch.set_instance_color(i, Color(shade, shade * rng.randf_range(0.91,1.04), shade * 0.94))
	var cluster := MultiMeshInstance3D.new()
	cluster.multimesh = batch
	cluster.position = origin
	cluster.visibility_range_end = RANGE[kind]
	cluster.visibility_range_end_margin = 8.0
	if proxy:
		cluster.visibility_range_begin = 0.0
		cluster.visibility_range_end = 1340.0
		cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind in [Kind.GRASS, Kind.PEBBLE, Kind.THORN, Kind.JASMINE, Kind.STEPPE, Kind.CHICORY]:
		cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	region.add_child(cluster)
