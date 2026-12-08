extends SceneTree
## Separate compound smoke test: no player saves or story state are touched.
const FULL := "res://assets/environments/svetitskhoveli_full/svetitskhoveli_full.tscn"
const EXISTING := "res://assets/environments/svetitskhoveli/svetitskhoveli.tscn"
const PREVIEW := "res://world/mtskheta/svetitskhoveli_full_preview.tscn"
const EXTERIOR := "res://world/mtskheta/svetitskhoveli_full_exterior.tscn"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _ray(world: World3D, from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return world.direct_space_state.intersect_ray(query)

func _run() -> void:
	var resource := load(EXTERIOR) as PackedScene
	if resource == null:
		push_error("Full exterior failed to load")
		quit(1)
		return
	var exterior := resource.instantiate() as Node3D
	root.add_child(exterior)
	var compound := exterior.get_node("Complex") as Node3D
	_check(compound.scene_file_path == FULL, "The exterior uses the shared full complex.")
	await physics_frame
	await physics_frame
	var cathedral := compound.get_node_or_null("Cathedral") as Node3D
	_check(cathedral != null and cathedral.scene_file_path == EXISTING, "The original cathedral is instanced, not duplicated.")
	var shadow := cathedral.get_node_or_null("ShadowShell") as MeshInstance3D
	_check(shadow != null and shadow.mesh != null and shadow.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "One solid shadow-only mesh covers all cathedral detail levels.")
	var backing := cathedral.get_node_or_null("WallBacking") as MeshInstance3D
	_check(backing != null and backing.mesh != null, "The lower scan has recessed masonry behind it.")
	var fort := compound.get_node_or_null("Fortifications") as Node3D
	if fort == null:
		push_error("Fortifications missing")
		quit(1)
		return
	var counts := [11000, 12, 138]
	var names := ["Stone", "Roofs", "Recesses"]
	for i in range(names.size()):
		var part := fort.get_node_or_null(names[i]) as MeshInstance3D
		_check(part != null and part.mesh != null, "%s is present" % names[i])
		if part == null or part.mesh == null:
			continue
		_check(part.mesh.get_surface_count() == 1, "%s uses one surface" % names[i])
		var triangles := 0
		for surface in range(part.mesh.get_surface_count()):
			var arrays := part.mesh.surface_get_arrays(surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			triangles += int((indices.size() if not indices.is_empty() else vertices.size()) / 3.0)
		_check(triangles > 0 and triangles <= counts[i], "%s meets geometry budget" % names[i])
	var body := fort.get_node_or_null("Collision") as StaticBody3D
	_check(body != null and body.get_child_count() == 29 and body.collision_layer == 1, "The compound uses 29 static collision proxies.")
	var world := compound.get_world_3d()
	_check(_ray(world, Vector3(80, 1, 16.1), Vector3(53, 1, 16.1)).is_empty(), "Main gateway is open.")
	_check(_ray(world, Vector3(80, 1, 39), Vector3(53, 1, 39)).is_empty(), "Second gateway is open.")
	_check(not _ray(world, Vector3(80, 1, 22), Vector3(53, 1, 22)).is_empty(), "Main gate pier is solid.")
	_check(not _ray(world, Vector3(80, 1, 43), Vector3(53, 1, 43)).is_empty(), "Second gate pier is solid.")
	_check(not _ray(world, Vector3(-78, 1, 65.4), Vector3(-53, 1, 65.4)).is_empty(), "Round tower is solid.")
	var porch := _ray(world, Vector3(39, 2, 0.8), Vector3(26, 2, 0.8))
	_check(not porch.is_empty() and absf(porch.position.x - 29.0) < .22, "The open west porch leads back to the narthex door.")
	for z in [-2.89, 4.35]:
		var pier := _ray(world, Vector3(39, 2, z), Vector3(33, 2, z))
		_check(not pier.is_empty() and absf(pier.position.x - 36.3) < .30, "Both western porch piers are solid.")
	for z in [-10.0, 10.0]:
		_check(_ray(world, Vector3(39, 2, z), Vector3(30, 2, z)).is_empty(), "The aisle ends step back from the narrower porch.")
	var trees := exterior.get_node("CourtyardPlanting/TreeTrunks") as StaticBody3D
	var tree_hit := _ray(world, Vector3(38, 1, 23), Vector3(40, 1, 23))
	_check(trees.get_child_count() == 20 and tree_hit.get("collider") == trees, "Tree trunks provide simple physical obstacles.")
	_check(_ray(world, Vector3(7.1, 1, 16.8), Vector3(7.1, 1, 12.25)).is_empty(), "Planting leaves the south doorway approach clear.")
	for batch in exterior.get_node("CourtyardPlanting").get_children():
		var mesh_batch := batch as MultiMeshInstance3D
		if mesh_batch != null and str(mesh_batch.name).begins_with("Meadow_"):
			_check(mesh_batch.multimesh.instance_count > 0 and mesh_batch.visibility_range_end <= 48.0 and mesh_batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Grass batches have a short range and omit shadow passes.")
	_check(load(PREVIEW) is PackedScene, "The separate walkable preview loads.")
	exterior.queue_free()
	if failures == 0:
		print("Svetitskhoveli full compound smoke checks passed; rendered review is separate.")
	quit(1 if failures else 0)
