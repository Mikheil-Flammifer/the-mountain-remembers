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
	var resource := load(FULL) as PackedScene
	if resource == null:
		push_error("Full complex failed to load")
		quit(1)
		return
	var compound := resource.instantiate() as Node3D
	root.add_child(compound)
	await physics_frame
	await physics_frame
	var cathedral := compound.get_node_or_null("Cathedral") as Node3D
	_check(cathedral != null and cathedral.scene_file_path == EXISTING, "The original cathedral is instanced, not duplicated.")
	var fort := compound.get_node_or_null("Fortifications") as Node3D
	if fort == null:
		push_error("Fortifications missing")
		quit(1)
		return
	var counts := [18528, 12, 138]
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
	_check(load(EXTERIOR) is PackedScene, "The reusable exterior loads.")
	_check(load(PREVIEW) is PackedScene, "The separate walkable preview loads.")
	compound.queue_free()
	if failures == 0:
		print("Svetitskhoveli full compound smoke checks passed; rendered review is separate.")
	quit(1 if failures else 0)
