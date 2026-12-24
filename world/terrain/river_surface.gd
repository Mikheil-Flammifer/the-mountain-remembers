@tool
extends RefCounted

const TerrainGrid = preload("res://world/terrain/terrain_grid.gd")
const Layout = preload("res://world/terrain/valley_layout.gd")
const WATER := Layout.WATER


# Bake a current in metres per second at each grid knot. The shader only
# interpolates this field, including the turns into and out of the braids.
static func current(p: Vector2) -> Vector3:
	var edges := Layout.banks(p)
	var tributary := minf(edges.y, edges.z) < edges.x
	var line := Layout.ARAGVI if tributary else Layout.MTKVARI
	if tributary and edges.z < edges.y:
		line = Layout.BRAIDS[0] if p.y < 70 else Layout.BRAIDS[1]
	var tangent := Vector2.ZERO
	var best := INF
	for i in range(1, line.size()):
		var a: Vector2 = line[i-1]
		var b: Vector2 = line[i]
		var distance := p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, a, b))
		if distance < best:
			best = distance
			tangent = a.direction_to(b)
	var speed := 1.15 + .32 * sin(.043 * p.y) if tributary else .90 + .27 * sin(.024 * (p.x + p.y))
	return Vector3(tangent.x * speed, tangent.y * speed, float(tributary))


static func build(grid: TerrainGrid) -> ArrayMesh:
	var cols := grid.cols
	var rows := grid.rows
	var heights := grid.heights
	# Only emit quads where the bed drops below the waterline. Terrain depth
	# clips the banks and joins the two rivers without overlapping surfaces.
	var mesh := ArrayMesh.new()
	var knots := {}
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var depths := PackedVector2Array()
	var currents := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in rows - 1:
		for col in cols - 1:
			var i := row * cols + col
			if minf(minf(heights[i], heights[i+1]), minf(heights[i+cols], heights[i+cols+1])) >= WATER:
				continue
			for index: int in [i, i+1, i+cols, i+1, i+cols+1, i+cols]:
				if not knots.has(index):
					var cell := Vector2(index % cols, floori(float(index) / cols))
					var p := TerrainGrid.Data.OFFSET + cell * grid.spacing
					var flow := current(p)
					knots[index] = vertices.size()
					vertices.append(Vector3(p.x, WATER, p.y))
					normals.append(Vector3.UP)
					depths.append(Vector2(WATER - heights[index], flow.z))
					currents.append(Vector2(flow.x, flow.y))
				indices.append(knots[index])
	if not indices.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = depths
		arrays[Mesh.ARRAY_TEX_UV2] = currents
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
