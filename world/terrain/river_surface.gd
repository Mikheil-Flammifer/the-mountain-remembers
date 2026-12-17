@tool
extends RefCounted

const TerrainGrid = preload("res://world/terrain/terrain_grid.gd")
const Layout = preload("res://world/terrain/valley_layout.gd")
const WATER := Layout.WATER


static func build(grid: TerrainGrid) -> ImmediateMesh:
	var cols := grid.cols
	var rows := grid.rows
	var heights := grid.heights
	# Only emit quads where the bed drops below the waterline. Terrain depth
	# clips the banks and joins the two rivers without overlapping surfaces.
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rows - 1:
		for col in cols - 1:
			var i := row * cols + col
			if minf(minf(heights[i], heights[i+1]), minf(heights[i+cols], heights[i+cols+1])) >= WATER:
				continue
			for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
				var p: Vector2 = TerrainGrid.Data.OFFSET + (Vector2(col, row) + corner) * grid.spacing
				var bed := heights[i + int(corner.x) + int(corner.y) * cols]
				mesh.surface_set_color(Color(clampf(0.5 + (WATER - bed) / 12.0, 0.0, 1.0), 0, 0))
				mesh.surface_set_normal(Vector3.UP)
				mesh.surface_add_vertex(Vector3(p.x, WATER, p.y))
	mesh.surface_end()
	return mesh
