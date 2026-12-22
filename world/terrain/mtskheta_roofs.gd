@tool
extends RefCounted
## Small, closed exteriors give the cathedral and riverbanks a common scale.

const Scenery = preload("res://world/terrain/scenery_batches.gd")
const Layout = preload("res://world/terrain/valley_layout.gd")
# Pairs of endpoints for short groups of houses, leaving the gates and
# river approach open. These are artistic placements for the game.
const LANES := [
	[Vector2(-305, 105), Vector2(-142, 66)],
	[Vector2(-286, 37), Vector2(-138, 11)],
	[Vector2(-330, -12), Vector2(-135, -43)],
	[Vector2(-238, -66), Vector2(-153, -158)],
	[Vector2(-148, -111), Vector2(92, -138)],
	[Vector2(-181, -174), Vector2(81, -208)],
	[Vector2(-69, -240), Vector2(34, -382)],
	[Vector2(60, -403), Vector2(121, -225)],
	[Vector2(119, -165), Vector2(149, 47)],
	[Vector2(170, -90), Vector2(243, 41)],
	[Vector2(-362, -81), Vector2(-224, -174)],
	[Vector2(-312, -212), Vector2(-65, -279)],
	[Vector2(-177, -416), Vector2(-107, -268)],
	[Vector2(-73, -445), Vector2(75, -470)],
	[Vector2(183, -321), Vector2(233, -175)],
	[Vector2(90, 143), Vector2(260, 134)],
	[Vector2(103, -457), Vector2(251, -398)],
]


static func build(region: Node3D, scenery: Scenery, grain: Texture2D) -> void:
	for footprint: Transform3D in region.get_node("WestGate").get_meta("footprints"):
		_stamp_shadow(scenery.shade_map, footprint)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1741
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _house(grain)
	var shell := batch.mesh.get_faces()
	var lots: Array[Transform3D] = []
	for lane in LANES:
		var start: Vector2 = lane[0]
		var end: Vector2 = lane[1]
		var direction := start.direction_to(end)
		for side in [-1.0, 1.0]:
			var along := rng.randf_range(0, 12)
			while along < start.distance_to(end):
				var point: Vector2 = start + direction * along + direction.orthogonal() * side * rng.randf_range(9, 15)
				along += rng.randf_range(17, 26)
				if not _clear(point, scenery, lots):
					continue
				var yaw := -direction.angle() + rng.randf_range(-0.26, 0.26)
				var size := Vector3(rng.randf_range(0.8, 1.24), rng.randf_range(0.85, 1.3), rng.randf_range(0.8, 1.14))
				var pose := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), scenery.grid.surface(point))
				lots.append(pose)
				scenery.solids.append_array(pose * shell)
				_stamp_shadow(scenery.shade_map, pose)
	batch.instance_count = lots.size()
	for i in lots.size():
		batch.set_instance_transform(i, lots[i])
	var roofs := MultiMeshInstance3D.new()
	roofs.name = "MtskhetaRoofs"
	roofs.multimesh = batch
	region.add_child(roofs)


static func _stamp_shadow(image: Image, pose: Transform3D) -> void:
	var center := Vector2i(pose.origin.x, pose.origin.z) + Vector2i(512, 512)
	var local := pose.affine_inverse()
	for y in range(center.y - 9, center.y + 10):
		for x in range(center.x - 9, center.x + 10):
			var p := local * Vector3(x - 511.5, pose.origin.y, y - 511.5)
			var distance := maxf(absf(p.x) - 5.0, absf(p.z) - 3.5)
			var shade := 1.0 - smoothstep(-0.3, 1.6, distance)
			if shade > image.get_pixel(x, y).r:
				image.set_pixel(x, y, Color(shade, 0, 0))


static func _clear(p: Vector2, scenery: Scenery, lots: Array[Transform3D]) -> bool:
	if Layout.SETTLEMENT.grow(9).has_point(p):
		return false
	if Layout.distance_to_line(p, Layout.PATH) < 21 or Layout.bank_distance(p) < 35:
		return false
	for lot in lots:
		if p.distance_squared_to(Vector2(lot.origin.x, lot.origin.z)) < 17 * 17:
			return false
	var height := scenery.grid.surface(p).y
	for corner in [Vector2(-8,-8), Vector2(8,-8), Vector2(-8,8), Vector2(8,8)]:
		if absf(scenery.grid.surface(p + corner).y - height) > 1.42:
			return false
	# The contact map already marks all trees, scrub and large stones.
	var center := Vector2i(p) + Vector2i(512, 512)
	for y in range(center.y - 9, center.y + 10):
		for x in range(center.x - 9, center.x + 10):
			if scenery.shade_map.get_pixel(x, y).r > 0.13:
				return false
	return true


static func _house(grain: Texture2D) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var edge := [Vector3(-5, 2.65, 3.5), Vector3(5, 2.65, 3.5), Vector3(5, 2.65, -3.5), Vector3(-5, 2.65, -3.5)]
	for i in 4:
		var a: Vector3 = edge[i]
		var b: Vector3 = edge[(i + 1) % 4]
		var drop := Vector3.DOWN * 5.6
		for vertex in [a, b, a + drop, b, b + drop, a + drop]:
			mesh.add_vertex(vertex)
		var peak_a := Vector3(2.4 * signf(a.x), 3.08, 0)
		var peak_b := Vector3(2.4 * signf(b.x), 3.08, 0)
		for vertex in [a, peak_a, b]:
			mesh.add_vertex(vertex)
		if peak_a != peak_b:
			for vertex in [peak_a, peak_b, b]:
				mesh.add_vertex(vertex)
	mesh.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/terrain/mtskheta_roofs.gdshader")
	material.set_shader_parameter("grain", grain)
	mesh.set_material(material)
	return mesh.commit()
