@tool
extends Node3D
## Build the visible mesh and its playable collision from the same grid.

const TerrainGrid = preload("res://world/terrain/terrain_grid.gd")
var grid: TerrainGrid


func _ready() -> void:
	grid = TerrainGrid.new()
	grid.level_site($Svetitskhoveli.position, Vector2(74, 90), 85.0)
	grid.level_site($Jvari.position, Vector2(12, 10), 210.0)
	var tool := build_ground(false)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	tool.set_material(material)
	$Relief.mesh = tool.commit()


func surface(point: Vector2) -> Vector3:
	return grid.surface(point)


func build_ground(close_edges: bool) -> SurfaceTool:
	var cols := grid.cols
	var rows := grid.rows
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()
	for row in rows:
		for col in cols:
			var i := row * cols + col
			var p := TerrainGrid.Data.OFFSET + Vector2(col, row) * grid.spacing
			var y := grid.heights[i]
			vertices.append(Vector3(p.x, y, p.y))
			var tint := Color("638263").lerp(Color("c6ae7a"), smoothstep(61.0, 168.0, y))
			tint = tint.lerp(Color("a59580"), smoothstep(160.0, 235.0, y))
			colors.append(Color("455851").lerp(tint, 0.32 + 0.68 * grid.weights[i]))
			if not grid.aragvi_weight.is_empty():
				colors[i].a = grid.aragvi_weight[i]
			if row == 0 or col == 0:
				continue
			var a := i - cols - 1
			var b := i - cols
			var c := i - 1
			for tri in [[a,b,c], [b,i,c]]:
				indices.append_array(PackedInt32Array(tri))
				if grid.weights[tri[0]] == 1.0 and grid.weights[tri[1]] == 1.0 and grid.weights[tri[2]] == 1.0:
					for k in tri:
						faces.append(vertices[k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_normals()
	var shape := ConcavePolygonShape3D.new()
	if close_edges:
		_close_mask_edges(faces)
	shape.set_faces(faces)
	$Ground/Collision.shape = shape
	return tool


# An edge used by just one ground triangle borders the unplayable shell.
func _close_mask_edges(faces: PackedVector3Array) -> void:
	var border := {}
	for i in range(0, faces.size(), 3):
		for k in 3:
			var a := faces[i + k]
			var b := faces[i + (k + 1) % 3]
			if not border.erase([b, a]):
				border[[a, b]] = true
	var up := Vector3.UP * 4.0
	for edge in border:
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		faces.append_array(PackedVector3Array([b, a, a + up, b, a + up, b + up]))
