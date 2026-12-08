extends SceneTree
## Export the saved runtime meshes for offline CPU inspection, not a game screenshot.
## godot --headless --path . --script res://tools/export_svetitskhoveli_preview.gd

const OUTPUT := "res://.godot/svetitskhoveli_preview/"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	if "--scan-reference" in OS.get_cmdline_user_args():
		var reference := MeshInstance3D.new()
		reference.mesh = load("res://assets/environments/svetitskhoveli/near.res")
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var error := document.append_from_scene(reference, state)
		if error == OK:
			error = document.write_to_filesystem(state, ProjectSettings.globalize_path(OUTPUT + "reference.gltf"))
		reference.free()
		quit(error)
		return
	var source := (load("res://world/mtskheta/svetitskhoveli_exterior.tscn") as PackedScene).instantiate()
	root.add_child(source)
	var inspection := Node3D.new()
	inspection.name = "SavedGodotExterior"
	root.add_child(inspection)
	var count := 0
	for node in source.find_children("*", "MeshInstance3D", true, false):
		if node.name in ["LODMid", "LODFar"]:
			continue
		var original := node as MeshInstance3D
		var copy := MeshInstance3D.new()
		copy.name = str(count) + "_" + str(original.name)
		copy.mesh = original.mesh
		copy.material_override = original.material_override
		inspection.add_child(copy)
		copy.transform = original.global_transform
		copy.owner = inspection
		count += 1
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	assert(document.append_from_scene(inspection, state) == OK)
	var path := ProjectSettings.globalize_path(OUTPUT + "exterior.glb")
	assert(document.write_to_filesystem(state, path) == OK)
	print("Exported %d actual saved exterior meshes to %s. Offline inspection, not a Godot screenshot." % [count, path])
	inspection.queue_free()
	source.queue_free()
	await process_frame
	quit(0)
