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

func _check_cathedral_shell(cathedral: Node3D) -> void:
	for lod_name in ["LODNear", "LODMid", "LODFar"]:
		var detail := cathedral.get_node("Visuals/" + lod_name) as MeshInstance3D
		var shell := detail.mesh.generate_triangle_mesh()
		# A ray through the arch must reach its masonry back. Alongside it,
		# the pier is closer to the roof edge. Check both sides at all LODs.
		for sign_z in [-1.0, 1.0]:
			var recess := shell.intersect_segment(Vector3(13.37, 19.8, 7.3 * sign_z), Vector3(13.37, 19.8, 4.5 * sign_z))
			var pier := shell.intersect_segment(Vector3(11.10, 20.1, 7.3 * sign_z), Vector3(11.10, 20.1, 4.5 * sign_z))
			_check(not recess.is_empty() and absf(recess.position.z) < 5.45, "%s has a recessed arcade back." % lod_name)
			_check(not pier.is_empty() and absf(pier.position.z) > 5.6, "%s keeps a solid arcade pier." % lod_name)
			var vault := shell.intersect_segment(Vector3(13.37, 19.8, 5.55 * sign_z), Vector3(13.37, 22.1, 5.55 * sign_z))
			_check(not vault.is_empty() and vault.position.y < 21.1, "%s closes the arcade above the opening." % lod_name)
			# Test the visible mesh itself. The old scan needed a second backing box.
			for x in range(-22, 19, 2):
				for y in [1.35, 3.0, 7.0, 12.6]:
					var side := shell.intersect_segment(Vector3(x, y, sign_z * 16.0), Vector3(x, y, sign_z * 10.0))
					_check(not side.is_empty(), "%s closes the aisle at (%s, %s) on side %s." % [lod_name, x, y, sign_z])
			var middle := -0.58 if sign_z < 0 else -1.165
			var shaft := shell.intersect_segment(Vector3(middle + 3.40, 8, sign_z * 16), Vector3(middle + 3.40, 8, sign_z * 10))
			var field := shell.intersect_segment(Vector3(middle + 2.80, 8, sign_z * 16), Vector3(middle + 2.80, 8, sign_z * 10))
			_check(not shaft.is_empty() and not field.is_empty() and absf(shaft.position.z) > absf(field.position.z) + 0.25, "%s keeps the transept arch proud of the wall." % lod_name)
		var sill := shell.intersect_segment(Vector3(-27, 1.36, -5), Vector3(-22.5, 1.36, -5))
		_check(not sill.is_empty(), "%s retains foundation masonry at courtyard level." % lod_name)
		var east := shell.intersect_segment(Vector3(-27, 21.0, -2.48), Vector3(-22.8, 21.0, -2.48))
		_check(not east.is_empty(), "%s closes the east façade above the carved window." % lod_name)
		var drum_center := Vector3(-0.73, 32.0, -1.30)
		var slit_axis := Vector3(cos(deg_to_rad(6.25)), 0, sin(deg_to_rad(6.25)))
		var pier_axis := Vector3(cos(deg_to_rad(15.0)), 0, sin(deg_to_rad(15.0)))
		var slit := shell.intersect_segment(drum_center + slit_axis * 7.2, drum_center + slit_axis * 5.4)
		var drum_pier := shell.intersect_segment(drum_center + pier_axis * 7.2, drum_center + pier_axis * 5.4)
		if lod_name == "LODFar":
			_check(not slit.is_empty() and slit.position.distance_to(drum_center) > 5.95, "The far dome uses a solid bay with a baked slit.")
		else:
			_check(not slit.is_empty() and slit.position.distance_to(drum_center) < 5.85, "%s models the central drum slit behind its stone reveals." % lod_name)
		_check(not drum_pier.is_empty() and drum_pier.position.distance_to(drum_center) > 5.95, "%s keeps solid stone beside the drum slit." % lod_name)
		var dome_roof := shell.intersect_segment(Vector3(3.27, 50.2, -1.3), Vector3(3.27, 37.0, -1.3))
		_check(not dome_roof.is_empty() and dome_roof.position.y > 41.0, "%s contains the conical roof slope." % lod_name)

		# Probe the upper crossing and lower valleys where the roof had holes.
		for sample in [
			Vector3(-7.48, 26.8, -2.48), Vector3(6.02, 27.0, -0.48),
			Vector3(-8.48, 23.6, 4.52), Vector3(-5.98, 24.8, 3.52),
			Vector3(9.52, 17.5, 6.52), Vector3(8.02, 18.2, -7.02),
		]:
			var roof := shell.intersect_segment(Vector3(sample.x, 32.0, sample.z), sample)
			_check(not roof.is_empty(), "%s seals the roof junction at %s." % [lod_name, sample])
		for x in [-5.0, -2.0, 0.0, 4.0, 9.0]:
			var footing := shell.intersect_segment(Vector3(x, 1.25, 13.2), Vector3(x, 1.25, 10.5))
			_check(not footing.is_empty(), "%s closes the south foundation at x=%s." % [lod_name, x])
		var north_footing := shell.intersect_segment(Vector3(-1.0, 1.25, -15.0), Vector3(-1.0, 1.25, -12.9))
		_check(not north_footing.is_empty(), "%s closes the broken north foundation." % lod_name)
		var leftover := shell.intersect_segment(Vector3(-4.0, 1.75, 16.0), Vector3(-4.0, 1.75, 12.2))
		_check(leftover.is_empty(), "%s has no stray scan geometry beyond the south footing." % lod_name)
		var moulding := shell.intersect_segment(Vector3(-25.0, 10.0, -5.88), Vector3(-22.8, 10.0, -5.88))
		var wall := shell.intersect_segment(Vector3(-25.0, 10.0, -5.45), Vector3(-22.8, 10.0, -5.45))
		_check(not moulding.is_empty() and not wall.is_empty() and moulding.position.x < wall.position.x - 0.19, "%s gives the carved east arch real relief." % lod_name)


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
	if cathedral != null:
		_check_cathedral_shell(cathedral)
	var shadow := cathedral.get_node_or_null("ShadowShell") as MeshInstance3D
	_check(shadow != null and shadow.mesh != null and shadow.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "One solid shadow-only mesh covers all cathedral detail levels.")
	var fort := compound.get_node_or_null("Fortifications") as Node3D
	if fort == null:
		push_error("Fortifications missing")
		quit(1)
		return
	var counts := [11000, 12, 138, 2500]
	var names := ["Stone", "Roofs", "Recesses", "WallChapel"]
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
	var facade := cathedral.get_node("Visuals/LODNear").material_override as ShaderMaterial
	var chapel_material := fort.get_node("WallChapel").material_override as ShaderMaterial
	var wall_material := fort.get_node("Stone").material_override as ShaderMaterial
	_check(chapel_material.get_shader_parameter("limestone_atlas") == facade.get_shader_parameter("limestone_atlas"), "The chapel keeps the painted stone, roof and door atlas.")
	_check(facade.get_shader_parameter("sandstone") and not wall_material.get_shader_parameter("sandstone"), "Only the cathedral uses the warm sandstone tint.")
	for parameter in ["sandstone", "ground_tint", "bounce_height", "bounce_strength"]:
		_check(chapel_material.get_shader_parameter(parameter) == wall_material.get_shader_parameter(parameter), "Chapel matches enclosure for %s" % parameter)
	_check(facade.get_shader_parameter("sanctuary_frame") and not chapel_material.get_shader_parameter("sanctuary_frame"), "Only the cathedral has a dark red sanctuary frame.")
	var body := fort.get_node_or_null("Collision") as StaticBody3D
	_check(body != null and body.get_child_count() == 27 and body.collision_layer == 1, "The compound uses 27 static collision proxies.")
	var world := compound.get_world_3d()
	_check(_ray(world, Vector3(80, 1, 16.1), Vector3(53, 1, 16.1)).is_empty(), "Main gateway is open.")
	var chapel := body.get_node("WallChapel") as CollisionShape3D
	for z in [37.0, 39.0, 41.0]:
		for start in [80.0, 53.0]:
			var hit := _ray(world, Vector3(start, 1, z), Vector3(64.56, 1, z))
			_check(hit.get("collider") == body and body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) == chapel, "Chapel blocks both approaches across the former gateway.")
	_check(_ray(world, Vector3(56, 1, 31), Vector3(56, 1, 47)).is_empty(), "The path beside the chapel is clear.")
	_check(not _ray(world, Vector3(80, 1, 22), Vector3(53, 1, 22)).is_empty(), "Main gate pier is solid.")
	_check(not _ray(world, Vector3(80, 1, 43), Vector3(53, 1, 43)).is_empty(), "Chapel corner is solid.")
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
	var portal := exterior.get_node("InteriorPortal") as Node3D
	_check(portal.position.distance_to(Vector3(28.98, 0, 0.57)) < 0.15, "The portal is centered on the rear door of the western porch.")
	var entrance := portal.get_node("Entrance") as Node3D
	_check(_ray(world, Vector3(38, 1.10, 0.97), entrance.global_position).is_empty(), "The western threshold is reachable from the porch mouth.")
	var approach := PackedVector2Array([Vector2(54, 16.1), Vector2(47.5, 10.6), Vector2(41, 3.9), Vector2(36.2, 0.89)])
	for index in range(1, approach.size()):
		var a := approach[index - 1]
		var b := approach[index]
		_check(_ray(world, Vector3(a.x, 1, a.y), Vector3(b.x, 1, b.y)).is_empty(), "The worn approach to the western porch is clear.")
	for batch in exterior.get_node("CourtyardPlanting").get_children():
		var mesh_batch := batch as MultiMeshInstance3D
		if mesh_batch != null and str(mesh_batch.name).begins_with("Meadow_"):
			_check(mesh_batch.multimesh.instance_count > 0 and mesh_batch.visibility_range_end <= 48.0 and mesh_batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Grass batches have a short range and omit shadow passes.")
	_check(load(PREVIEW) is PackedScene, "The separate walkable preview loads.")
	exterior.queue_free()
	if failures == 0:
		print("Svetitskhoveli full compound smoke checks passed; rendered review is separate.")
	quit(1 if failures else 0)
