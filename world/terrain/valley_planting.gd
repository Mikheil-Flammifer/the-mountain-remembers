@tool
extends RefCounted
## Choose species and placements using the authored route and local habitat.

const Layout = preload("res://world/terrain/valley_layout.gd")
const TerrainGrid = preload("res://world/terrain/terrain_grid.gd")
const SceneryBatches = preload("res://world/terrain/scenery_batches.gd")
const Kind = SceneryBatches.Kind
const PATH := Layout.PATH
var grid: TerrainGrid
var scenery: SceneryBatches
var rng := RandomNumberGenerator.new()
var grouping := FastNoiseLite.new()


func plant(region: Node3D, grain: Texture2D, terrain: TerrainGrid) -> void:
	grid = terrain
	scenery = SceneryBatches.new(grid, rng)
	var meshes := scenery.meshes
	rng.seed = 17153
	grouping.seed = 3819
	grouping.frequency = 0.034
	var yard := region.get_node("CathedralExterior/CourtyardPlanting")
	var flora := preload("res://world/terrain/kartli_flora.gd").new(grain)
	var grass: Mesh = yard.get_node("Meadow_0_1").multimesh.mesh
	var rock := _limestone(grain)
	meshes[Kind.OAK] = flora.broadleaf("Georgian oak", Color("5b702e"), 7.4, 2.52, 67)
	meshes[Kind.HACKBERRY] = flora.broadleaf("Caucasian hackberry", Color("7f843c"), 5.4, 1.91, 32)
	meshes[Kind.JUNIPER] = flora.juniper()
	meshes[Kind.WILLOW] = flora.willow()
	meshes[Kind.POPLAR] = flora.poplar()
	meshes[Kind.THORN] = flora.scrub(false)
	meshes[Kind.JASMINE] = flora.scrub(true)
	meshes[Kind.STEPPE] = flora.steppe()
	meshes[Kind.CHICORY] = flora.chicory()
	_vines(region, flora.grapevine())
	meshes[Kind.GRASS] = grass
	meshes[Kind.PEBBLE] = rock
	meshes[Kind.BOULDER] = rock
	# Keep the original courtyard transforms, trunk collisions and F6 asset.
	_orchard(yard.get_node("Cypresses"), flora.broadleaf("Willow-leaved pear", Color("96a26d"), 5.8, 1.6, 87))
	_orchard(yard.get_node("BroadleafTrees"), flora.broadleaf("Walnut", Color("728243"), 6.7, 2.62, 25))
	_woodland()
	_verges()
	_banks(Layout.MTKVARI, Layout.MTKVARI_RADIUS)
	_banks(Layout.ARAGVI, Layout.ARAGVI_RADIUS)
	preload("res://world/terrain/mtskheta_roofs.gd").build(region, scenery, grain)
	scenery.commit(region, grain)


func _vines(region: Node3D, mesh: Mesh) -> void:
	# Two short rows by the sun-facing outer wall, away from the gates.
	var vines := MultiMesh.new()
	vines.transform_format = MultiMesh.TRANSFORM_3D
	vines.mesh = mesh
	vines.instance_count = 36
	for i in vines.instance_count:
		var anchor := Vector2(-31.0 + (i % 18) * 2.18, 63.0 + floorf(i / 18.0) * 3.5)
		var basis := Basis(Vector3.UP, 0.08 * sin(i * 3.2)).scaled(Vector3.ONE * (1.0 + 0.09 * sin(i * 7.1)))
		var point: Vector3 = grid.surface(anchor)
		vines.set_instance_transform(i, Transform3D(basis, point))
		scenery.obstacle(point, 0.21, 1.4)
	var row := MultiMeshInstance3D.new()
	row.multimesh = vines
	row.visibility_range_end = 148
	region.add_child(row)


func _orchard(group: MultiMeshInstance3D, mesh: Mesh) -> void:
	var local := group.multimesh.duplicate() as MultiMesh
	local.mesh = mesh
	group.multimesh = local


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


# Prefer open steppe and juniper on Jvari's exposed spur. Keep the main
# river terraces distinct from both the dry woods and the higher oak belt.
func _dry(p: Vector2, y: float) -> bool:
	return (p.x > 640.0 and p.y > 25.0 and y > 74.0) or (y > 89.0 and grouping.get_noise_2dv(p * 0.24) > 0.13)


func _tree_kind(p: Vector2, y: float) -> int:
	if y < 60.0 and Layout.bank_distance(p) < 41.0:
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
			var trail := Layout.distance_to_line(p, PATH)
			if _excluded(p) or trail < 6.5:
				continue
			var ground: Vector3 = grid.surface(p)
			if ground.y < 51.9:
				continue
			var size := rng.randf_range(0.78, 1.41)
			if ground.y > 130 and rng.randf() < 0.35:
				# Keep the large outcrops off the sightline at the west lip.
				var lip := 1.0 - smoothstep(15.0, 58.0, trail)
				var terrace := 1.0 - smoothstep(38.0, 85.0, p.distance_to(Vector2(1069, 380)))
				size *= 1.0 - 0.84 * smoothstep(190.0, 235.0, ground.y) * maxf(lip, terrace)
				scenery.scatter(Kind.BOULDER, ground, (Vector3(4.5, 6.9, 5.0) if ground.y > 152.0 else Vector3(1.2,0.83,1.15)) * size)
			else:
				var kind := _tree_kind(p, ground.y)
				if kind == Kind.JUNIPER and rng.randf() < 0.52:
					continue
				scenery.scatter(kind, ground - Vector3.UP * 0.33, Vector3(1, rng.randf_range(0.83,1.4), 1) * size)


func _verges() -> void:
	for i in range(1, PATH.size()):
		var a: Vector2 = PATH[i-1]
		var b: Vector2 = PATH[i]
		var across := (a - b).normalized().orthogonal()
		for j in ceili(a.distance_to(b) * 12):
			var center := a.lerp(b, rng.randf())
			var sign_side := 1.0 if rng.randf() < 0.5 else -1.0
			var distance := 1.55 + pow(rng.randf(), 2.5) * 21.0
			var p: Vector2 = center + across * sign_side * distance
			if _excluded(p):
				continue
			var ground: Vector3 = grid.surface(p)
			if ground.y < 51.25:
				continue
			var size := rng.randf_range(0.48, 1.28)
			# Low wind-pruned scrub keeps the view open on the summit trail.
			size *= 1.0 - 0.48 * smoothstep(185.0, 235.0, ground.y)
			var cover := grouping.get_noise_2dv(p)
			var dry := _dry(p, ground.y)
			if distance > 9 and j % 24 == 0 and cover > (0.14 if dry else -0.05):
				scenery.scatter(_tree_kind(p,ground.y), ground - Vector3.UP * 0.16, Vector3.ONE * size)
			elif distance > 4 and j % 7 == 0:
				scenery.scatter(Kind.BOULDER, ground, Vector3(1.18,0.62,0.87) * size)
			elif distance > 3 and j % 6 == 0 and cover > -0.12:
				var shrub := Kind.JASMINE if j % 24 == 0 else Kind.THORN
				scenery.scatter(shrub, ground, Vector3.ONE * size)
			elif cover > -0.21:
				scenery.scatter(Kind.STEPPE if dry else Kind.GRASS, ground - Vector3.UP * 0.035, Vector3(1.8,1.25,1.8) * size)
			if j % 29 == 0 and distance < 6 and cover > -0.3:
				scenery.scatter(Kind.CHICORY, ground, Vector3.ONE * size)
			if j % 3 == 0:
				var q: Vector2 = center + across * sign_side * rng.randf_range(0.45, 3.7)
				scenery.scatter(Kind.PEBBLE, grid.surface(q), Vector3(0.115,0.063,0.09) * size)


func _banks(line: Array, width: float) -> void:
	for i in range(1, line.size()):
		var a: Vector2 = line[i-1]
		var b: Vector2 = line[i]
		var across := (b-a).normalized().orthogonal()
		for j in ceili(a.distance_to(b) * 4.2):
			var side := 1 if j % 2 == 0 else -1
			var center := a.lerp(b, rng.randf())
			var radius := Layout.mouth_width(center, width)
			var p := center + across * side * rng.randf_range(radius - 12, radius + 29)
			if p.x < -440 or p.y < -330 or p.y > 755 or _excluded(p) or Layout.distance_to_line(p, PATH) < 4:
				continue
			var ground: Vector3 = grid.surface(p)
			if ground.y < 49.8:
				continue
			var size := rng.randf_range(0.3, 1.47)
			if ground.y < 52.3 or j % 8 == 0:
				scenery.scatter(Kind.BOULDER, ground, Vector3(1.35,0.78,1.0) * size)
			elif j % 10 == 0:
				var kind := Kind.WILLOW if ground.y < 54.0 else Kind.POPLAR
				scenery.scatter(kind, ground - Vector3.UP * 0.19, Vector3.ONE * maxf(size, 0.69))
			elif j % 5 == 0:
				scenery.scatter(Kind.GRASS, ground - Vector3.UP * 0.08, Vector3(2.6,3.0,2.6) * size)
			else:
				scenery.scatter(Kind.GRASS, ground - Vector3.UP * 0.08, Vector3(1.9,2.6,1.9) * size)
