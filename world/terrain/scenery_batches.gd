@tool
extends RefCounted
## Accumulate local transforms, contact shadows and static collision in one pass.

const Layout = preload("res://world/terrain/valley_layout.gd")
const TerrainGrid = preload("res://world/terrain/terrain_grid.gd")
enum Kind { OAK, JUNIPER, THORN, BOULDER, GRASS, PEBBLE, WILLOW, POPLAR, JASMINE, STEPPE, HACKBERRY, CHICORY, SHINGLE }
const TREES := [Kind.OAK, Kind.JUNIPER, Kind.WILLOW, Kind.POPLAR, Kind.HACKBERRY]
const TILE := [84, 84, 65, 96, 40, 38, 84, 84, 65, 40, 84, 40, 32]
const RANGE := [175, 175, 95, 246, 58, 43, 175, 175, 95, 58, 175, 49, 36]
const ARAGVI_ROCK := [Color("51565b"), Color("747778"), Color("969793"), Color("626567"),
	Color("a09d95"), Color("8a8d8f"), Color("cccabe"), Color("865a49")]
const MTKVARI_ROCK := [Color("544638"), Color("75614d"), Color("4c4a47"), Color("796553"),
	Color("645444"), Color("86725d"), Color("5c5b57"), Color("453e39")]
const STONE_SCALE := 0.20
const STONES := [
	preload("res://assets/environments/minankari_stones/split_limestone.obj"),
	preload("res://assets/environments/minankari_stones/river_cobble.obj"),
	preload("res://assets/environments/minankari_stones/shale_shelf.obj"),
	preload("res://assets/environments/minankari_stones/honey_wedge.obj"),
	preload("res://assets/environments/minankari_stones/lichen_block.obj"),
	preload("res://assets/environments/minankari_stones/cleft_granite.obj"),
]
const STONE_MATERIAL := preload("res://assets/environments/minankari_stones/stone.tres")
var batches := {}
var solids := PackedVector3Array()
var meshes: Array[Mesh] = []
var rng: RandomNumberGenerator
var grid: TerrainGrid
# One metre per texel for static contact shadows on the landscape.
var shade_map := Image.create(2048, 1280, false, Image.FORMAT_R8)


func _init(terrain: TerrainGrid, random: RandomNumberGenerator) -> void:
	grid = terrain
	rng = random
	meshes.resize(Kind.size())


func commit(region: Node3D, grain: Texture2D) -> void:
	var distant := _distant_canopy(grain)
	var far_cells := {}
	for key in batches:
		if key.y == Kind.BOULDER or key.y == Kind.PEBBLE:
			_emit_stones(region, key, batches[key])
			continue
		_emit_batch(region, key, batches[key], meshes[key.y])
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
		_emit_batch(region, key, far_cells[key], distant, true)
	if not solids.is_empty():
		var collision := CollisionShape3D.new()
		var shell := ConcavePolygonShape3D.new()
		shell.set_faces(solids)
		shell.backface_collision = true
		collision.shape = shell
		region.get_node("Ground").add_child(collision)
	shade_map.generate_mipmaps()
	var contacts := ImageTexture.create_from_image(shade_map)
	region.get_node("Relief").material_override.set_shader_parameter("contacts", contacts)
	region.get_node("MtkvariAndAragvi").material_override.set_shader_parameter("contacts", contacts)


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


func scatter(kind: int, pos: Vector3, scale: Vector3, stone_scale: float = STONE_SCALE) -> void:
	# Consume the usual yaw even in reserved yards to preserve the riverbank seed.
	if Layout.SETTLEMENT.has_point(Vector2(pos.x, pos.z)):
		rng.randf()
		return
	# Scale once before calculating contact shadows, collision and the mesh transform.
	if kind == Kind.BOULDER or kind == Kind.PEBBLE:
		scale *= stone_scale
	var tile := float(TILE[kind])
	if kind in TREES or kind in [Kind.BOULDER, Kind.THORN, Kind.JASMINE]:
		var center := Vector2(pos.x+512, pos.z+512)
		var min_radius := 1.35 * stone_scale if kind == Kind.BOULDER else 1.35
		var radius := clampf(scale.x * (3.9 if kind in [Kind.OAK, Kind.WILLOW] else 2.05), min_radius, 9.0)
		for y in range(int(center.y - radius), ceili(center.y + radius)):
			for x in range(int(center.x - radius), ceili(center.x + radius)):
				if x < 0 or y < 0 or x >= 2048 or y >= 1280:
					continue
				var f := 1.0 - smoothstep(0.0, radius, center.distance_to(Vector2(x+0.5,y+0.5)))
				if f > shade_map.get_pixel(x,y).r:
					shade_map.set_pixel(x,y,Color(f,0,0))
	if kind in TREES or kind == Kind.BOULDER:
		var p := Vector2(pos.x,pos.z)
		if grid.is_playable(p) and Layout.distance_to_line(p, Layout.PATH) > 3.0 + scale.x:
			if kind != Kind.BOULDER:
				obstacle(pos, 0.15 * scale.x, 2.8 * scale.y)
			elif scale.y > 0.62:
				obstacle(pos, minf(scale.x, scale.z) * 0.64, 0.59 * scale.y)
	var sector := Vector3i(floori(pos.x / tile), kind, floori(pos.z / tile))
	if not batches.has(sector):
		batches[sector] = []
	var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(scale)
	batches[sector].append(Transform3D(basis, pos))


# Shared static collision only for substantial objects in the playable mask.
func obstacle(pos: Vector3, radius: float, height: float) -> void:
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


# Keep the original transforms and culling tiles. Use three forms per tile
# and alternate sets on neighbouring tiles to limit the extra draw calls.
func _emit_stones(region: Node3D, key: Vector3i, items: Array) -> void:
	var groups := [[], [], []]
	for placement: Transform3D in items:
		# No random draws here. Other scenery shares the seeded generator.
		groups[posmod(hash(placement.origin), groups.size())].append(placement)
	var offset := posmod(key.x + key.z + int(key.y == Kind.PEBBLE), 2)
	for i in groups.size():
		if not groups[i].is_empty():
			_emit_batch(region, key, groups[i], STONES[2 * i + offset])


func _emit_batch(region: Node3D, key: Vector3i, items: Array, mesh: Mesh, proxy := false) -> void:
	var kind := key.y
	var tile := float(TILE[kind]) * (5.0 if proxy else 1.0)
	var origin := Vector3((key.x + 0.5) * tile, 0, (key.z + 0.5) * tile)
	for item in items:
		origin.y += item[0].origin.y if proxy else item.origin.y
	origin.y /= items.size()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = items.size()
	for i in items.size():
		var placement: Transform3D = items[i][0] if proxy else items[i]
		var point := placement.origin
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
		var color := Color(shade, shade * rng.randf_range(0.91,1.04), shade * 0.94)
		if kind == Kind.SHINGLE or (kind == Kind.BOULDER and point.y < Layout.WATER + 1.5):
			var mix_weight := grid.sample(Vector2(point.x, point.z), grid.aragvi_weight)
			var rock := posmod(hash(point), ARAGVI_ROCK.size())
			color = MTKVARI_ROCK[rock].lerp(ARAGVI_ROCK[rock], mix_weight)
			if kind == Kind.BOULDER:
				color = color.darkened(.12)
			color.a = .5 # River palette, retaining the shared atlas relief.
		batch.set_instance_color(i, color)
	var cluster := MultiMeshInstance3D.new()
	cluster.multimesh = batch
	if kind in [Kind.BOULDER, Kind.PEBBLE, Kind.SHINGLE]:
		cluster.material_override = STONE_MATERIAL
	cluster.position = origin
	cluster.visibility_range_end = RANGE[kind]
	cluster.visibility_range_end_margin = 8.0
	if proxy:
		cluster.visibility_range_begin = 0.0
		cluster.visibility_range_end = 1340.0
		cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind in [Kind.GRASS, Kind.PEBBLE, Kind.SHINGLE, Kind.THORN, Kind.JASMINE, Kind.STEPPE, Kind.CHICORY]:
		cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	region.add_child(cluster)
