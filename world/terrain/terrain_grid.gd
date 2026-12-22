@tool
extends RefCounted
## Per-region working copy. The survey and the walking route share the same
## UInt16 source, but only the playable valley refines and reshapes the grid.

const Data = preload("res://world/terrain/region_data.gd")
var cols := Data.WIDTH
var rows := Data.DEPTH
var spacing := Data.SPACING
var weights := PackedFloat32Array()
var heights := PackedFloat32Array()
var aragvi_weight := PackedFloat32Array()


func _init() -> void:
	var samples := Marshalls.base64_to_raw(Data.PACKED).decompress(cols * rows * 4, FileAccess.COMPRESSION_DEFLATE)
	assert(samples.size() == cols * rows * 4)
	heights.resize(cols * rows)
	weights.resize(cols * rows)
	for i in cols * rows:
		heights[i] = samples.decode_u16(i * 4) * 0.01
		weights[i] = samples.decode_u16(i * 4 + 2) / 65535.0


# Keep the survey grid untouched. Refine the working grid for the playable
# scene only, retaining the original UInt16 source and mask at grid knots.
func refine(factor: int) -> void:
	var width := (cols - 1) * factor + 1
	var depth := (rows - 1) * factor + 1
	var refined := PackedFloat32Array()
	var coverage := PackedFloat32Array()
	refined.resize(width * depth)
	coverage.resize(width * depth)
	for row in depth:
		var y := float(row) / factor
		var j := mini(int(y), rows - 2)
		for col in width:
			var x := float(col) / factor
			var i := mini(int(x), cols - 2)
			var k := j * cols + i
			var a := lerpf(heights[k], heights[k + 1], x - i)
			var b := lerpf(heights[k + cols], heights[k + cols + 1], x - i)
			refined[row * width + col] = lerpf(a, b, y - j)
			var nearest := roundi(y) * cols + roundi(x)
			coverage[row * width + col] = weights[nearest]
	cols = width
	rows = depth
	spacing /= factor
	heights = refined
	weights = coverage


func level_site(site: Vector3, half_size: Vector2, blend: float) -> void:
	# Include one extra grid step so every triangle under the site is level.
	var bounds := half_size + Vector2.ONE * spacing
	for row in rows:
		for col in cols:
			var p := Data.OFFSET + Vector2(col, row) * spacing
			var outside := ((p - Vector2(site.x, site.z)).abs() - bounds).max(Vector2.ZERO)
			var i := row * cols + col
			heights[i] = lerpf(site.y, heights[i], smoothstep(0.0, blend, outside.length()))


func is_playable(point: Vector2) -> bool:
	var cell := (point - Data.OFFSET) / spacing
	var x := roundi(cell.x)
	var y := roundi(cell.y)
	return x >= 0 and y >= 0 and x < cols and y < rows and weights[y * cols + x] == 1.0


# Use the same diagonal as the visible and collision triangles.
func surface(p: Vector2) -> Vector3:
	return Vector3(p.x, sample(p, heights), p.y)


func sample(p: Vector2, values: PackedFloat32Array) -> float:
	var grid := (p - Data.OFFSET) / spacing
	var i := floori(grid.y) * cols + floori(grid.x)
	var f := grid - grid.floor()
	if f.x + f.y <= 1.0:
		return values[i] * (1.0 - f.x - f.y) + values[i + 1] * f.x + values[i + cols] * f.y
	return values[i + cols + 1] * (f.x + f.y - 1.0) + values[i + cols] * (1.0 - f.x) + values[i + 1] * (1.0 - f.y)
