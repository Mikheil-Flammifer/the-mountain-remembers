extends SceneTree
## Verify the actual valley batches after importing the six stone meshes.

const Scenery = preload("res://world/terrain/scenery_batches.gd")
const Kind = Scenery.Kind
const Layout = preload("res://world/terrain/valley_layout.gd")
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func _run() -> void:
	var game := preload("res://scenes/main/mtskheta.tscn").instantiate()
	var progress := game.get_node("StoryProgress")
	progress.load_on_ready = false
	progress.save_path = "user://stone_test_%s.json" % OS.get_process_id()
	root.add_child(game)
	current_scene = game
	var counts := {Kind.BOULDER: {}, Kind.PEBBLE: {}}
	var gravel := game.get_node("Relief").material_override.get_shader_parameter("gravel") as Texture2D
	_check(gravel != null and gravel.get_image().has_mipmaps(), "Missing mipmapped bank gravel")
	var widths := [0.0, 0.0]
	var shingle_counts := [0, 0]
	var misplaced := 0
	var total := 0
	# Godot's dummy renderer returns an identity transform for every instance.
	var can_read_transforms := DisplayServer.get_name() != "headless"
	for node in game.get_children():
		if not node is MultiMeshInstance3D or node.material_override != Scenery.STONE_MATERIAL:
			continue
		var mm: MultiMesh = node.multimesh
		if node.visibility_range_end == Scenery.RANGE[Kind.SHINGLE]:
			_check(mm.mesh == Scenery.STONES[1], "Shingle must use the rounded river cobble")
			total += mm.instance_count
			if not can_read_transforms:
				continue
			for i in mm.instance_count:
				var stone: Transform3D = node.transform * mm.get_instance_transform(i)
				var p := Vector2(stone.origin.x, stone.origin.z)
				var height := stone.origin.y - Layout.WATER
				if height < -.20 or height > .83 or absf(stone.origin.y - game.surface(p).y) > .001:
					misplaced += 1
				# Sample separate reaches on either side of the confluence.
				if p.x < 240 or (p.y < 165 and p.x > 320):
					var river := int(p.x > 320)
					shingle_counts[river] += 1
					widths[river] += stone.basis.x.length() * mm.mesh.get_aabb().size.x
			continue
		var kind := Kind.PEBBLE if node.visibility_range_end == Scenery.RANGE[Kind.PEBBLE] else Kind.BOULDER
		_check(node.visibility_range_end == Scenery.RANGE[kind], "Unexpected stone range")
		_check(mm.mesh in Scenery.STONES, "Unknown stone mesh")
		counts[kind][mm.mesh] = counts[kind].get(mm.mesh, 0) + mm.instance_count
	_check(total > 0, "Missing riverbank batches")
	print("Bank pebbles: ", total)
	if can_read_transforms:
		_check(misplaced == 0, "Misplaced bank pebbles: %d" % misplaced)
		for river in 2:
			_check(shingle_counts[river] > 0, "Missing shingle on river %d" % river)
			widths[river] /= maxi(1, shingle_counts[river])
		_check(widths[1] > widths[0] * 1.25, "Aragvi shingle should be coarser than Mtkvari shingle")
		print("Mean cobble width in metres (Mtkvari, Aragvi): ", widths)
	var atlas := Scenery.STONE_MATERIAL.get_shader_parameter("paint") as Texture2D
	_check(atlas != null and atlas.get_image().has_mipmaps(), "Missing mipmapped stone atlas")
	for mesh: Mesh in Scenery.STONES:
		_check(mesh.get_surface_count() == 1, "Each stone needs one surface")
		var bounds := mesh.get_aabb()
		_check(bounds.position.y < 0 and bounds.end.y > 0 and bounds.end.y < 0.78, "Stone height mismatch")
		var boulders: int = counts[Kind.BOULDER].get(mesh, 0)
		var pebbles: int = counts[Kind.PEBBLE].get(mesh, 0)
		_check(boulders > 0 and pebbles > 0, "Unused stone " + mesh.resource_path)
		print(mesh.resource_path.get_file(), "  boulders ", boulders, "  pebbles ", pebbles)
	await preload("res://tests/valley_test_cleanup.gd").unload(game)
	quit(1 if failed else 0)
