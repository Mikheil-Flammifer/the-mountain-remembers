extends SceneTree
## Run with the Compatibility renderer. The dummy renderer cannot read back
## MultiMesh transforms and colors for serialization.

const Bake = preload("res://world/terrain/valley_bake.gd")
const Relief = preload("res://world/terrain/valley_relief.gd")
const River = preload("res://world/terrain/river_surface.gd")
const Planting = preload("res://world/terrain/valley_planting.gd")
const GroundCover = preload("res://world/terrain/ground_cover.gd")
const CELLS := 48


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Bake with --rendering-method gl_compatibility, without --headless.")
		quit(1)
		return
	# Keep the scene off-tree. No gameplay, save loading or previous bake.
	var region := (load("res://scenes/main/mtskheta.tscn") as PackedScene).instantiate()
	var data := Bake.new()
	var grid := Relief.new()
	grid.shape(region.get_node("CathedralExterior").position, region.get_node("Jvari").position)
	region.grid = grid
	data.cols = grid.cols
	data.spacing = grid.spacing
	data.heights = grid.heights
	data.weights = grid.weights
	data.aragvi_weight = grid.aragvi_weight
	var surface: Array = region.build_ground(true).commit_to_arrays()
	for row in range(0, grid.rows - 1, CELLS):
		for col in range(0, grid.cols - 1, CELLS):
			data.sections.append(_section(surface, grid, col, row))
	data.floor_shape = region.get_node("Ground/Collision").shape
	data.river = River.build(grid)
	data.ground = GroundCover.new().build(region.PATH, region.get_node("Crossing").position)
	region.get_node("Relief").material_override = data.ground
	Planting.new().plant(region, data.ground.get_shader_parameter("grain"), grid)
	data.obstacles = region.get_node("Ground/SceneryCollision").shape
	for name in ["Cypresses", "BroadleafTrees"]:
		data.orchard[name] = region.get_node("CathedralExterior/CourtyardPlanting/" + name).multimesh.mesh
	var groups := Node3D.new()
	groups.name = "Scenery"
	for child in region.get_children():
		if child is MultiMeshInstance3D:
			child.reparent(groups, false)
			child.owner = groups
	data.scenery = PackedScene.new()
	var error := data.scenery.pack(groups)
	if error == OK:
		error = ResourceSaver.save(data, Bake.PATH, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error(error_string(error))
	else:
		print("Baked %d sections, %d water vertices and %d scenery groups." % [
			data.sections.size(), data.river.surface_get_array_len(0), groups.get_child_count()])
	groups.free()
	region.free()
	quit(int(error != OK))


# Copy complete cells from the globally smoothed surface. Shared edge vertices
# have identical world positions, normals and sediment weights in either mesh.
func _section(source: Array, grid: Relief, x: int, z: int) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var local := {}
	for row in range(z, mini(z + CELLS, grid.rows - 1)):
		for col in range(x, mini(x + CELLS, grid.cols - 1)):
			var first := (row * (grid.cols - 1) + col) * 6
			for corner in range(first, first + 6):
				var i: int = source[Mesh.ARRAY_INDEX][corner]
				if not local.has(i):
					local[i] = vertices.size()
					vertices.append(source[Mesh.ARRAY_VERTEX][i])
					normals.append(source[Mesh.ARRAY_NORMAL][i])
					colors.append(source[Mesh.ARRAY_COLOR][i])
				indices.append(local[i])
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
