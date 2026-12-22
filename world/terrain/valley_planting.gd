@tool
extends RefCounted
## Choose species and placements using the authored route and local habitat.

const Layout = preload("res://world/terrain/valley_layout.gd")
const TerrainGrid = preload("res://world/terrain/terrain_grid.gd")
const Flora = preload("res://world/terrain/kartli_flora.gd")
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
	var flora := Flora.new(grain)
	var grass: Mesh = yard.get_node("Meadow_0_1").multimesh.mesh
	meshes[Kind.OAK] = flora.broadleaf("Georgian oak", Color("5b702e"), 7.4, 2.52, 67)
	meshes[Kind.HACKBERRY] = flora.broadleaf("Caucasian hackberry", Color("7f843c"), 5.4, 1.91, 32)
	meshes[Kind.JUNIPER] = flora.juniper()
	meshes[Kind.WILLOW] = flora.willow()
	meshes[Kind.POPLAR] = flora.poplar()
	meshes[Kind.THORN] = flora.scrub(false)
	meshes[Kind.JASMINE] = flora.scrub(true)
	meshes[Kind.STEPPE] = flora.steppe()
	meshes[Kind.CHICORY] = flora.chicory()
	var vine := flora.grapevine()
	_vines(region, vine)
	meshes[Kind.GRASS] = grass
	# Keep the original courtyard transforms, trunk collisions and F6 asset.
	_orchard(yard.get_node("Cypresses"), flora.broadleaf("Willow-leaved pear", Color("96a26d"), 5.8, 1.6, 87))
	_orchard(yard.get_node("BroadleafTrees"), flora.broadleaf("Walnut", Color("728243"), 6.7, 2.62, 25))
	_woodland()
	_verges()
	_banks(Layout.MTKVARI, Layout.MTKVARI_RADIUS)
	_banks(Layout.ARAGVI, Layout.ARAGVI_RADIUS)
	for line in Layout.BRAIDS:
		_banks(line, Layout.BRAID_RADIUS)
	_shoals()
	preload("res://world/terrain/mtskheta_roofs.gd").build(region, scenery, grain)
	_gardens(region, flora, vine)
	# Add the close shoreline detail last so the seeded woodland, gardens
	# and all existing batches retain their positions and colours.
	meshes[Kind.SHINGLE] = SceneryBatches.STONES[1]
	var state := rng.state
	_shingle(Layout.MTKVARI, Layout.MTKVARI_RADIUS)
	_shingle(Layout.ARAGVI, Layout.ARAGVI_RADIUS)
	for line in Layout.BRAIDS:
		_shingle(line, Layout.BRAID_RADIUS)
	rng.state = state
	scenery.commit(region, grain)


func _gardens(region: Node3D, flora: Flora, vine: Mesh) -> void:
	# Small orchard groups. Keep the gate axis and the southward bend clear.
	_garden_group(region, flora.broadleaf("Walnut", Color("889034"), 6.7, 2.48, 25), [
		Vector2(-68,-10), Vector2(-83,4), Vector2(-110,-15), Vector2(-117,26),
		Vector2(-104,36), Vector2(-93,18), Vector2(-128,6)], 2.8)
	_garden_group(region, flora.broadleaf("Autumn pear", Color("c48b38"), 5.2, 1.91, 87), [
		Vector2(-85,-10), Vector2(-99,-12), Vector2(-71,2), Vector2(-87,3),
		Vector2(-105,18), Vector2(-118,9), Vector2(-104,24), Vector2(-118,-17)], 2.8)
	_garden_group(region, vine, [Vector2(-80,3), Vector2(-78,3), Vector2(-87,7),
		Vector2(-87,10), Vector2(-87,13), Vector2(-104,22), Vector2(-104,26),
		Vector2(-104,31), Vector2(-120,12), Vector2(-120,14)], 1.4)
	# Leave irregular clumps of dry grass where fences shelter the verge.
	var tufts: Array[Vector2] = []
	for center in [Vector2(-72,-8), Vector2(-80,-8), Vector2(-85,-10), Vector2(-79,1),
			Vector2(-85,0), Vector2(-89,0), Vector2(-96,0), Vector2(-108,-10),
			Vector2(-112,-8), Vector2(-112,-2), Vector2(-118,11), Vector2(-118,23),
			Vector2(-106,22), Vector2(-106,34), Vector2(-99,-11), Vector2(-71,3)]:
		for i in 14:
			var offset := Vector2(cos(i*2.4)*1.8, sin(i*2.4)*.74) * sqrt(i/14.0)
			tufts.append(center + offset)
	_garden_group(region, scenery.meshes[Kind.STEPPE], tufts, 0.0)


func _garden_group(region: Node3D, mesh: Mesh, points: Array[Vector2], height: float) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = points.size()
	for i in points.size():
		var ground := grid.surface(points[i])
		var scale := 1.0 + .11 * sin(i * 7.0)
		if height > 0:
			scenery.obstacle(ground, .19, height)
		else:
			scale = .67 + .29 * cos(i * 4.8)
		var basis := Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * scale)
		batch.set_instance_transform(i, Transform3D(basis, ground))
	var group := MultiMeshInstance3D.new()
	group.multimesh = batch
	group.visibility_range_end = 215 if height > 0 else 65
	if height == 0:
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	region.add_child(group)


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


func _excluded(p: Vector2) -> bool:
	var bridge := absf(p.x - 400) < Layout.BRIDGE_HALF_SPAN + 6 and absf(p.y - 70) < 5
	var court := absf(p.x - 4.0) < 90 and absf(p.y + 6.0) < 85
	return bridge or court or p.distance_squared_to(Vector2(1069, 380)) < 315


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


# Submerged stones form short gravel tongues in the clear reaches. Keep them
# below collision size, in the existing local stone batches.
func _shoals() -> void:
	for center: Vector2 in [Vector2(391,23), Vector2(412,40), Vector2(393,89),
			Vector2(409,96), Vector2(391,127), Vector2(444,161), Vector2(359,-45)]:
		for i in 52:
			var p := center + Vector2(rng.randfn(0, 2.6), rng.randfn(0, 4.2))
			var ground := grid.surface(p)
			if ground.y < Layout.WATER - .97 or ground.y > Layout.WATER - .21:
				continue
			var size := rng.randf_range(.15, .51)
			scenery.scatter(Kind.BOULDER, ground, Vector3(1.14,.68,1) * size, 1.0)


# Little pockets of rounded stones straddle the waterline. Sample each
# stone against the triangles so clusters follow the slope of a gravel bar.
func _shingle(line: Array, width: float) -> void:
	var coarse := width != Layout.MTKVARI_RADIUS
	for i in range(1, line.size()):
		var a: Vector2 = line[i-1]
		var b: Vector2 = line[i]
		var across := a.direction_to(b).orthogonal()
		for j in ceili(a.distance_to(b) * (2.1 if coarse else 1.65)):
			var center := a.lerp(b, rng.randf())
			var side := 1 if j % 2 == 0 else -1
			var distance := Layout.half_width(center, width) + rng.randf_range(-1.25, 5.75)
			var patch := center + across * side * distance
			if patch.x < -440 or patch.y < -330 or patch.y > 755 or _excluded(patch):
				continue
			for k in rng.randi_range(5, 13):
				var p := patch + Vector2(rng.randfn(0, .74), rng.randfn(0, .74))
				var ground := grid.surface(p)
				if ground.y < Layout.WATER - .19 or ground.y > Layout.WATER + .82:
					continue
				var size := .046 + pow(rng.randf(), 1.8) * (.18 if coarse else .084)
				var flat := rng.randf_range(.24, .74) if coarse else rng.randf_range(.38, .60)
				var scale := Vector3(1, flat, rng.randf_range(.64, 1.0)) * size
				scenery.scatter(Kind.SHINGLE, ground, scale)


func _banks(line: Array, width: float) -> void:
	for i in range(1, line.size()):
		var a: Vector2 = line[i-1]
		var b: Vector2 = line[i]
		var across := (b-a).normalized().orthogonal()
		for j in ceili(a.distance_to(b) * 4.2):
			var side := 1 if j % 2 == 0 else -1
			var center := a.lerp(b, rng.randf())
			var radius := Layout.half_width(center, width)
			var p := center + across * side * rng.randf_range(maxf(radius - 12, 0), radius + 29)
			if p.x < -440 or p.y < -330 or p.y > 755 or _excluded(p) or Layout.distance_to_line(p, PATH) < 4:
				continue
			var ground: Vector3 = grid.surface(p)
			if ground.y < 49.8:
				continue
			var size := rng.randf_range(0.3, 1.47)
			if ground.y < 52.3 or j % 8 == 0:
				# Keep a few full-size rocks rooted in the bank and shallow bed.
				# Even the lowest crown rises at least 0.52 m at size 1.
				var depth := Layout.WATER - ground.y
				var exposed := size >= 1.0 and depth >= -0.28 and depth <= 0.42
				var stone_scale := 1.0 if exposed else SceneryBatches.STONE_SCALE
				var shape := Vector3(1.35, .78, 1.0)
				if width == Layout.MTKVARI_RADIUS:
					# Mostly buried in sediment, with the occasional exposed rock.
					shape = Vector3(.73, .32, .61)
					stone_scale = .82 if exposed and j % 3 == 0 else SceneryBatches.STONE_SCALE
				scenery.scatter(Kind.BOULDER, ground, shape * size, stone_scale)
			elif j % 10 == 0:
				var kind := Kind.WILLOW if ground.y < 54.0 else Kind.POPLAR
				scenery.scatter(kind, ground - Vector3.UP * 0.19, Vector3.ONE * maxf(size, 0.69))
			elif j % 5 == 0:
				scenery.scatter(Kind.GRASS, ground - Vector3.UP * 0.08, Vector3(2.6,3.0,2.6) * size)
			else:
				scenery.scatter(Kind.GRASS, ground - Vector3.UP * 0.08, Vector3(1.9,2.6,1.9) * size)
