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


static func build(grid: TerrainGrid) -> ImmediateMesh:
	var cols := grid.cols
	var rows := grid.rows
	var heights := grid.heights
	# Only emit quads where the bed drops below the waterline. Terrain depth
	# clips the banks and joins the two rivers without overlapping surfaces.
	var mesh := ImmediateMesh.new()
	var currents := {}
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rows - 1:
		for col in cols - 1:
			var i := row * cols + col
			if minf(minf(heights[i], heights[i+1]), minf(heights[i+cols], heights[i+cols+1])) >= WATER:
				continue
			for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
				var p: Vector2 = TerrainGrid.Data.OFFSET + (Vector2(col, row) + corner) * grid.spacing
				var index := i + int(corner.x) + int(corner.y) * cols
				if not currents.has(index):
					currents[index] = current(p)
				var flow: Vector3 = currents[index]
				mesh.surface_set_uv(Vector2(WATER - heights[index], flow.z))
				mesh.surface_set_uv2(Vector2(flow.x, flow.y))
				mesh.surface_set_normal(Vector3.UP)
				mesh.surface_add_vertex(Vector3(p.x, WATER, p.y))
	mesh.surface_end()
	return mesh
