@tool
extends RefCounted
## Regional silhouettes for the F5 valley. Each form is built once and instanced.
## Crown size, spread and branching habit are art direction, not survey data.

const BARK := Color("604432")
const GOLD := Color("ffcd46")
var rng := RandomNumberGenerator.new()
var builder := SurfaceTool.new()
var material := ShaderMaterial.new()
var unit: Array
var vertex_count := 0


func _init(grain: Texture2D) -> void:
	material.shader = preload("res://world/terrain/crowns.gdshader")
	material.set_shader_parameter("grain", grain)
	var sphere := SphereMesh.new()
	sphere.radial_segments = 6
	sphere.rings = 2
	sphere.radius = 1.0
	sphere.height = 2.0
	unit = sphere.get_mesh_arrays()


func _start(seed_value: int) -> void:
	rng.seed = seed_value
	vertex_count = 0
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_material(material)


func _vertex(p: Vector3, n: Vector3, pigment: Color, kind: float) -> void:
	builder.set_color(pigment)
	builder.set_normal(n)
	builder.set_uv(Vector2(kind, 0))
	builder.add_vertex(p)
	vertex_count += 1


func _branch(a: Vector3, b: Vector3, thickness: float) -> void:
	var axis := a.direction_to(b)
	var radial := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.95 else Vector3.RIGHT).normalized()
	var base := vertex_count
	for i in 5:
		var n := radial.rotated(axis, TAU * i / 5.0)
		_vertex(a + n * thickness, n, BARK, 0)
		_vertex(b + n * thickness * 0.39, n, BARK, 0)
	for i in 5:
		var j := base + i * 2
		var k := base + ((i + 1) % 5) * 2
		for index in [j, j+1, k, k, j+1, k+1]:
			builder.add_index(index)


func _clump(center: Vector3, radii: Vector3, tone: Color, droop := 0.0) -> void:
	var base := vertex_count
	for v: Vector3 in unit[Mesh.ARRAY_VERTEX]:
		var n := (v / radii).normalized()
		var delta := v * radii * rng.randf_range(0.86, 1.13)
		delta.y -= droop * (1.0 - v.y * v.y)
		_vertex(center + delta, n, tone * (0.86 + 0.22 * v.y), 1.0)
	for index in unit[Mesh.ARRAY_INDEX]:
		builder.add_index(base + index)


func _flower(p: Vector3, radius: float, color: Color) -> void:
	var base := vertex_count
	for v in [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3(-1,-0.7,-1)]:
		_vertex(p + v * radius, Vector3.UP, color, 2.0)
	for index in [0,1,2, 0,2,3, 0,3,1, 1,3,2]:
		builder.add_index(base + index)


func _finish(label: String) -> ArrayMesh:
	var mesh := builder.commit()
	mesh.resource_name = label
	return mesh


func broadleaf(label: String, tone: Color, height: float, spread: float, seed_value: int) -> ArrayMesh:
	_start(seed_value)
	var fork := Vector3(0.06, height * 0.34, -0.05)
	_branch(Vector3.DOWN * 0.32, fork, 0.245)
	for i in 8:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var tip := fork + dir * spread * rng.randf_range(0.55, 1.0) * (1.0 - i * 0.095)
		tip.y = height * (0.46 + i * 0.054)
		_branch(fork, tip, 0.124 - i * 0.008)
		_clump(tip, Vector3(spread * 0.76, height * 0.217, spread * 0.72), tone)
	return _finish(label)


func juniper() -> ArrayMesh:
	_start(17)
	# Low forks and asymmetric, wind-shaped sprays on the exposed hillside.
	var fork := Vector3(0.14, 0.85, 0.08)
	_branch(Vector3.DOWN * 0.33, fork, 0.19)
	for i in 7:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var tip := fork + dir * (1.52 - 0.21 * i) + Vector3(0.35, 0.35 + i * 0.42, 0)
		_branch(fork, tip, 0.09)
		_clump(tip, Vector3(1.05, 0.72 + 0.115*i, 0.91), Color("425937"))
	return _finish("Kartli juniper")


func willow() -> ArrayMesh:
	_start(51)
	var fork := Vector3(0.24, 2.04, -0.12)
	_branch(Vector3.DOWN * 0.52, fork, 0.33)
	for i in 7:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var tip := fork + dir * rng.randf_range(1.0, 2.65) + Vector3.UP * (2.05 + i * 0.38)
		_branch(fork, tip, 0.155)
		_clump(tip, Vector3(1.86, 1.63, 1.76), Color("718866"), 0.45)
		_clump(tip + dir * 1.25 - Vector3.UP * 1.18, Vector3(0.76, 1.84, 0.71), Color("758e6c"), 0.36)
	return _finish("White willow")


func poplar() -> ArrayMesh:
	_start(55)
	_branch(Vector3.DOWN * 0.48, Vector3.UP * 9.7, 0.26)
	for i in 7:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var tip := dir * (1.32 - 0.155 * i) + Vector3.UP * (4.0 + i * 0.97)
		_branch(Vector3.UP * (tip.y - 2.1), tip, 0.092)
		_clump(tip, Vector3(1.32, 2.52, 1.28), Color("637c36"))
	return _finish("Black poplar")


func scrub(jasmine: bool) -> ArrayMesh:
	_start(137 if jasmine else 83)
	for i in 5:
		var tip := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * rng.randf_range(0.28,0.78)
		tip.y = rng.randf_range(0.47, 0.9)
		_branch(Vector3.DOWN * 0.18, tip, 0.04)
		_clump(tip, Vector3(0.64,0.54,0.6), Color("78843d") if jasmine else Color("777433"))
		if jasmine:
			for k in 4:
				_flower(tip + Vector3(rng.randf_range(-0.31,0.31),0.49,rng.randf_range(-0.31,0.31)), 0.052, GOLD)
		else:
			_branch(tip, tip * 1.61, 0.017)
	return _finish("Wild jasmine" if jasmine else "Christ's thorn")


func steppe() -> ArrayMesh:
	_start(612)
	for i in 21:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var base := axis * rng.randf_range(0.01,0.15)
		var tip := base + axis * rng.randf_range(0.04,0.29) + Vector3.UP * rng.randf_range(0.24,0.64)
		var side := axis.cross(Vector3.UP) * 0.025
		_vertex(base-side,Vector3.UP,Color("7b702f"),1)
		_vertex(base+side,Vector3.UP,Color("867637"),1)
		_vertex(tip,Vector3.UP,Color("ddbc72"),1)
		var end := vertex_count
		for j in range(end-3,end):
			builder.add_index(j)
		if i % 5 == 0:
			_flower(tip,0.029,Color("ffe2aa"))
	return _finish("Golden steppe bunchgrass")


func grapevine() -> ArrayMesh:
	_start(1521)
	_branch(Vector3.DOWN * 0.15, Vector3(0.02, 1.6, 0), 0.058)
	var fork := Vector3(0.10, 0.67, 0.03)
	_branch(Vector3(0.18,-0.1,0), fork, 0.065)
	for side in [-1, 1]:
		var end := Vector3(side * 0.89, 1.17, 0.11)
		_branch(fork, end, 0.043)
		for k in 3:
			var p := fork.lerp(end, 0.18 + 0.34*k)
			_clump(p + Vector3.UP * 0.27, Vector3(0.39,0.39,0.42), Color("607333"))
			for j in 5:
				_flower(p + Vector3(0,-j*0.038,0.22), 0.078-j*0.009, Color("48354a"))
	return _finish("Kartli grapevine")


func chicory() -> ArrayMesh:
	_start(151)
	for i in 3:
		var tip := Vector3.RIGHT.rotated(Vector3.UP, i*2.4) * 0.16
		tip.y = rng.randf_range(0.34,0.60)
		_branch(Vector3.DOWN * 0.03,tip,0.012)
		for j in 6:
			_flower(tip + Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6.0)*0.035, 0.022, Color("95abeb"))
	return _finish("Chicory")
