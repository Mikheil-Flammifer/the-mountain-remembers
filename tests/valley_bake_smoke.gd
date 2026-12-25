extends SceneTree
## Compare every cached cell with the original continuous valley surface.

const Bake = preload("res://world/terrain/valley_bake.gd")
const Relief = preload("res://world/terrain/valley_relief.gd")
const River = preload("res://world/terrain/river_surface.gd")
var failed := false


func _initialize() -> void:
	var region := (load("res://scenes/main/mtskheta.tscn") as PackedScene).instantiate()
	_check(not ResourceLoader.has_cached("res://world/lighting/kartli_sky.tres"),
		"The valley must not load the unused development course sky")
	var bake := load(Bake.PATH) as Bake
	var grid := Relief.new()
	grid.shape(region.get_node("CathedralExterior").position, region.get_node("Jvari").position)
	region.grid = grid
	_check(grid.cols == bake.cols and is_equal_approx(grid.spacing, bake.spacing)
		and grid.heights == bake.heights and grid.weights == bake.weights
		and grid.aragvi_weight == bake.aragvi_weight, "Valley grid has changed. Rebuild valley.res.")
	var whole: ArrayMesh = region.build_ground(true).commit()
	_check(region.get_node("Ground/Collision").shape.get_faces() == bake.floor_shape.get_faces(),
		"Playable collision differs from the source")
	_check_sections(whole.surface_get_arrays(0), bake.sections)
	_check_water(grid, bake.river)
	for key in ["grain", "gravel", "trail", "contacts"]:
		var texture := bake.ground.get_shader_parameter(key) as Texture2D
		_check(texture != null and texture.get_image().has_mipmaps(), "Missing mipmaps for " + key)
	region.free()
	if not failed:
		print("Verified %d sections, %d terrain triangles and %d shared river vertices." % [
			bake.sections.size(), whole.surface_get_array_index_len(0) / 3, bake.river.surface_get_array_len(0)])
	quit(int(failed))


func _check_sections(whole: Array, sections: Array[ArrayMesh]) -> void:
	var knots := {}
	var cells := {}
	var indices: PackedInt32Array = whole[Mesh.ARRAY_INDEX]
	for i in whole[Mesh.ARRAY_VERTEX].size():
		knots[whole[Mesh.ARRAY_VERTEX][i]] = i
	for i in range(0, indices.size(), 6):
		cells[indices[i]] = i
	_check(sections.size() > 1, "Terrain must be independently culled")
	for mesh in sections:
		var part := mesh.surface_get_arrays(0)
		var remap := PackedInt32Array()
		for i in part[Mesh.ARRAY_VERTEX].size():
			var source: int = knots.get(part[Mesh.ARRAY_VERTEX][i], -1)
			if source < 0 or part[Mesh.ARRAY_NORMAL][i] != whole[Mesh.ARRAY_NORMAL][source] \
					or part[Mesh.ARRAY_COLOR][i] != whole[Mesh.ARRAY_COLOR][source]:
				_check(false, "Section vertex, shading or sediment differs from the continuous terrain")
				return
			remap.append(source)
		var local: PackedInt32Array = part[Mesh.ARRAY_INDEX]
		for i in range(0, local.size(), 6):
			var start: int = cells.get(remap[local[i]], -1)
			if start < 0:
				_check(false, "Duplicated or unknown terrain cell")
				return
			for k in 6:
				_check(remap[local[i+k]] == indices[start+k], "Ground diagonal or winding changed")
			cells.erase(remap[local[i]])
	_check(cells.is_empty(), "Missing terrain cells")


func _check_water(grid: Relief, mesh: ArrayMesh) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var seen := {}
	for i in vertices.size():
		var p := Vector2(vertices[i].x, vertices[i].z)
		var cell := ((p - grid.Data.OFFSET) / grid.spacing).round()
		var flow := River.current(p)
		var depth := River.WATER - grid.heights[int(cell.y) * grid.cols + int(cell.x)]
		_check(not seen.has(cell) and vertices[i].y == River.WATER, "Invalid or repeated river vertex")
		_check(arrays[Mesh.ARRAY_TEX_UV][i] == Vector2(depth, flow.z)
			and arrays[Mesh.ARRAY_TEX_UV2][i] == Vector2(flow.x, flow.y), "Depth or flow changed")
		seen[cell] = true
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var cursor := 0
	for row in grid.rows - 1:
		for col in grid.cols - 1:
			var i := row * grid.cols + col
			var h := grid.heights
			if minf(minf(h[i], h[i+1]), minf(h[i+grid.cols], h[i+grid.cols+1])) >= River.WATER:
				continue
			for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
				var p: Vector2 = grid.Data.OFFSET + (Vector2(col, row) + corner) * grid.spacing
				if cursor >= indices.size() or vertices[indices[cursor]] != Vector3(p.x, River.WATER, p.y):
					_check(false, "River coverage or winding changed")
					return
				cursor += 1
	_check(cursor == indices.size() and cursor > vertices.size(), "River index count mismatch")


func _check(condition: bool, message: String) -> void:
	if not condition and not failed:
		failed = true
		push_error(message)
