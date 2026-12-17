@tool
extends Node3D

const Data = preload("res://world/terrain/region_data.gd")
const W := Data.WIDTH
const D := Data.DEPTH
var samples: PackedByteArray
var heights := PackedFloat32Array()


func _ready() -> void:
	samples = Marshalls.base64_to_raw(Data.PACKED).decompress(W * D * 4, FileAccess.COMPRESSION_DEFLATE)
	assert(samples.size() == W * D * 4)
	# Fit the foundations before deriving normals, collision and survey heights.
	heights.resize(W * D)
	for i in W * D:
		heights[i] = samples.decode_u16(i * 4) * 0.01
	_shape_landscape()
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()
	for row in D:
		for col in W:
			var i := row * W + col
			var p := Data.OFFSET + Vector2(col, row) * Data.SPACING
			var y := _height(i)
			vertices.append(Vector3(p.x, y, p.y))
			var tint := Color("638263").lerp(Color("c6ae7a"), smoothstep(61.0, 168.0, y))
			tint = tint.lerp(Color("a59580"), smoothstep(160.0, 235.0, y))
			colors.append(Color("455851").lerp(tint, 0.32 + 0.68 * _weight(i)))
			if row == 0 or col == 0:
				continue
			var a := i - W - 1
			var b := i - W
			var c := i - 1
			for tri in [[a,b,c], [b,i,c]]:
				indices.append_array(PackedInt32Array(tri))
				if _weight(tri[0]) == 1.0 and _weight(tri[1]) == 1.0 and _weight(tri[2]) == 1.0:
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
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	tool.set_material(material)
	$Relief.mesh = tool.commit()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	$Ground/Collision.shape = shape


func _shape_landscape() -> void:
	_level_site($Svetitskhoveli.position, Vector2(74, 90), 85.0)
	_level_site($Jvari.position, Vector2(12, 10), 210.0)


func _level_site(site: Vector3, half_size: Vector2, blend: float) -> void:
	# Include one extra grid step so every triangle under the site is level.
	var bounds := half_size + Vector2.ONE * Data.SPACING
	for row in D:
		for col in W:
			var p := Data.OFFSET + Vector2(col, row) * Data.SPACING
			var outside := ((p - Vector2(site.x, site.z)).abs() - bounds).max(Vector2.ZERO)
			var i := row * W + col
			heights[i] = lerpf(site.y, heights[i], smoothstep(0.0, blend, outside.length()))


func _weight(i: int) -> float:
	return samples.decode_u16(i * 4 + 2) / 65535.0


func _height(i: int) -> float:
	return heights[i]


# Use the same diagonal as the visible and collision triangles.
func surface(p: Vector2) -> Vector3:
	var grid := (p - Data.OFFSET) / Data.SPACING
	var i := floori(grid.y) * W + floori(grid.x)
	var f := grid - grid.floor()
	var y: float
	if f.x + f.y <= 1.0:
		y = _height(i) * (1.0 - f.x - f.y) + _height(i + 1) * f.x + _height(i + W) * f.y
	else:
		y = _height(i + W + 1) * (f.x + f.y - 1.0) + _height(i + W) * (1.0 - f.x) + _height(i + 1) * (1.0 - f.y)
	return Vector3(p.x, y, p.y)
