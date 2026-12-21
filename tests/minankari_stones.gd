extends SceneTree
## Verify the actual valley batches after importing the six stone meshes.

const Scenery = preload("res://world/terrain/scenery_batches.gd")
const Kind = Scenery.Kind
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
	for node in game.get_children():
		if not node is MultiMeshInstance3D or node.material_override != Scenery.STONE_MATERIAL:
			continue
		var mm: MultiMesh = node.multimesh
		var kind := Kind.PEBBLE if node.visibility_range_end == Scenery.RANGE[Kind.PEBBLE] else Kind.BOULDER
		_check(node.visibility_range_end == Scenery.RANGE[kind], "Unexpected stone range")
		_check(mm.mesh in Scenery.STONES, "Unknown stone mesh")
		counts[kind][mm.mesh] = counts[kind].get(mm.mesh, 0) + mm.instance_count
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
