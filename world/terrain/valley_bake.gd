@tool
extends Resource
## Immutable output of tools/terrain/bake_valley.gd. Only scene nodes and
## per-visit state are recreated when entering the valley.

const TerrainGrid = preload("res://world/terrain/terrain_grid.gd")
const PATH := "res://world/terrain/valley.res"

@export var cols: int
@export var spacing: float
@export var heights: PackedFloat32Array
@export var weights: PackedFloat32Array
@export var aragvi_weight: PackedFloat32Array
@export var sections: Array[ArrayMesh]
@export var ground: ShaderMaterial
@export var river: ArrayMesh
@export var floor_shape: ConcavePolygonShape3D
@export var obstacles: ConcavePolygonShape3D
@export var scenery: PackedScene
@export var orchard: Dictionary[String, Mesh]


func make_grid() -> TerrainGrid:
	var grid := TerrainGrid.new()
	grid.cols = cols
	grid.rows = heights.size() / cols
	grid.spacing = spacing
	grid.heights = heights
	grid.weights = weights
	grid.aragvi_weight = aragvi_weight
	return grid


func install(region: Node3D) -> Texture2D:
	var relief := region.get_node("Relief") as MeshInstance3D
	# Inherited F6 scenes can contain an old, editor-saved full mesh.
	relief.mesh = null
	var court := region.get_node("CathedralExterior/Ground/Mesh") as MeshInstance3D
	var material := ground.duplicate() as ShaderMaterial
	material.set_shader_parameter("courtyard", court.material_override.albedo_texture)
	court.hide()
	relief.material_override = material
	for mesh in sections:
		var section := MeshInstance3D.new()
		section.mesh = mesh
		section.material_override = material
		section.cast_shadow = relief.cast_shadow
		relief.add_child(section)
	var grain := material.get_shader_parameter("grain") as Texture2D
	var sky: ShaderMaterial = region.get_node("WorldEnvironment").environment.sky.sky_material
	sky.set_shader_parameter("grain", grain)
	var water := region.get_node("MtkvariAndAragvi") as MeshInstance3D
	water.mesh = river
	water.material_override.set_shader_parameter("grain", grain)
	water.material_override.set_shader_parameter("contacts", material.get_shader_parameter("contacts"))
	region.get_node("Ground/Collision").shape = floor_shape
	var collision := CollisionShape3D.new()
	collision.name = "SceneryCollision"
	collision.shape = obstacles
	region.get_node("Ground").add_child(collision)
	var yard := region.get_node("CathedralExterior/CourtyardPlanting")
	for tree in orchard:
		var group := yard.get_node(tree) as MultiMeshInstance3D
		group.multimesh = group.multimesh.duplicate()
		group.multimesh.mesh = orchard[tree]
	var batches := scenery.instantiate()
	for batch in batches.get_children():
		batch.owner = null
		batch.reparent(region, false)
	batches.free()
	return grain
