extends SceneTree
## Offline inspection: actual saved meshes, animation poses, UVs, and CPU skinning.
## Run: godot --headless --path . --script res://tools/export_equipment_preview.gd
## Output is ignored .godot/equipment_preview/poses.json; no player saves are used.

const Equipment = preload("res://actors/components/equipment_component.gd")
const EquipmentItem = preload("res://items/equipment_item.gd")
const OUTPUT := "res://.godot/equipment_preview/poses.json"
const PORTRAIT_ITEMS := [
	"khevsur_warrior_mail", "khevsur_mail_coif", "khevsur_male_tunic",
	"khevsur_female_dress", "traveller_hat", "traveller_tunic",
]
var _visual: Node3D
var _equipment: Node
var _poses: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var actor := Node3D.new()
	actor.name = "InspectionActor"
	_visual = (load("res://actors/humanoid/humanoid_visual.tscn") as PackedScene).instantiate()
	_visual.name = "VisualRoot"
	actor.add_child(_visual)
	_equipment = Equipment.new()
	_equipment.name = "EquipmentComponent"
	actor.add_child(_equipment)
	root.add_child(actor)
	for garment in ["khevsur_male_tunic", "khevsur_female_dress", "khevsur_warrior_mail"]:
		var definition := load("res://items/definitions/%s.tres" % garment)
		if definition == null or not _equipment.call("equip", definition):
			push_error("Cannot equip inspection garment: " + garment)
			quit(1)
			return
		await _pose(garment + "_idle", 0.0, true, 0.0, 42)
		await _pose(garment + "_walk", 3.2, true, 0.0, 26)
		await _pose(garment + "_run", 5.5, true, 0.0, 25)
		await _pose(garment + "_airborne", 2.0, false, 3.0, 14)
	# Check the complete outfit at its real equipped scale as well as isolated art.
	for item in ["khevsur_mail_coif", "georgian_curved_sword"]:
		if not _equipment.call("equip", load("res://items/definitions/%s.tres" % item)):
			push_error("Cannot equip inspection item: " + item)
			quit(1)
			return
	for shield in ["khevsur_shield_riveted", "khevsur_shield_dark"]:
		if not _equipment.call("equip", load("res://items/definitions/%s.tres" % shield)):
			push_error("Cannot equip inspection shield: " + shield)
			quit(1)
			return
		var label: String = "warrior_" + shield.trim_prefix("khevsur_shield_")
		await _pose(label + "_idle", 0.0, true, 0.0, 42)
		await _pose(label + "_walk", 3.2, true, 0.0, 26)
		await _pose(label + "_run", 5.5, true, 0.0, 25)
		await _pose(label + "_airborne", 2.0, false, 3.0, 14)
	for shield in ["khevsur_shield_riveted", "khevsur_shield_dark"]:
		var packed := load("res://actors/humanoid/equipment/%s.tscn" % shield) as PackedScene
		if packed == null:
			quit(1)
			return
		var instance := packed.instantiate() as Node3D
		instance.rotation.y = -PI / 2.0
		root.add_child(instance)
		var meshes: Array[Dictionary] = []
		for mesh in _meshes(instance):
			for surface in range(mesh.mesh.get_surface_count()):
				meshes.append(_surface(mesh, surface))
		_poses.append({"label": shield, "origin": [0.0, 0.0, 0.0], "meshes": meshes})
		instance.queue_free()
	for sword in ["georgian_curved_sword", "georgian_straight_sword"]:
		var packed := load("res://actors/humanoid/equipment/%s.tscn" % sword) as PackedScene
		if packed == null:
			quit(1)
			return
		var instance := packed.instantiate() as Node3D
		root.add_child(instance)
		var meshes: Array[Dictionary] = []
		for mesh in _meshes(instance):
			for surface in range(mesh.mesh.get_surface_count()):
				meshes.append(_surface(mesh, surface))
		_poses.append({"label": sword, "origin": [0.0, 0.0, 0.0], "meshes": meshes})
		instance.queue_free()
	if not (await _export_inventory_portraits()):
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT.get_base_dir()))
	var output := FileAccess.open(OUTPUT, FileAccess.WRITE)
	if output == null:
		push_error("Cannot write equipment inspection geometry.")
		quit(1)
		return
	output.store_string(JSON.stringify({"source": "Godot saved assets, actual animation, CPU skinning; not a Godot game screenshot", "poses": _poses}))
	output.close()
	print("Exported %d equipment/pose sets to %s" % [_poses.size(), ProjectSettings.globalize_path(OUTPUT)])
	actor.queue_free()
	await process_frame
	quit(0)


func _pose(label: String, speed: float, grounded: bool, vertical_speed: float, ticks: int) -> void:
	_visual.call("reset_motion")
	for _tick in range(ticks):
		_visual.call("set_motion_state", speed, grounded, vertical_speed, 1.0 / 60.0)
		await physics_frame
		await process_frame
	var meshes: Array[Dictionary] = []
	for mesh in _meshes(_visual):
		if not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			if mesh.mesh.surface_get_primitive_type(surface) == Mesh.PRIMITIVE_TRIANGLES:
				meshes.append(_surface(mesh, surface))
	_poses.append({"label": label, "origin": [0.0, 0.0, 0.0], "meshes": meshes})


func _export_inventory_portraits() -> bool:
	_visual.call("reset_motion")
	for item_id: String in PORTRAIT_ITEMS:
		var definition := load("res://items/definitions/%s.tres" % item_id) as EquipmentItem
		if definition == null or not _equipment.call("equip", definition):
			push_error("Cannot equip inventory portrait item: " + item_id)
			return false
		# Sample the idle rig and export only the equipped item's geometry.
		_visual.call("set_motion_state", 0.0, true, 0.0, 1.0 / 60.0)
		await process_frame
		var visual := _equipment.call("get_equipped_visual", definition.slot) as Node3D
		var meshes: Array[Dictionary] = []
		for mesh in _meshes(visual):
			for surface in range(mesh.mesh.get_surface_count()):
				if mesh.mesh.surface_get_primitive_type(surface) == Mesh.PRIMITIVE_TRIANGLES:
					meshes.append(_surface(mesh, surface))
		if meshes.is_empty():
			push_error("No inventory portrait geometry for: " + item_id)
			return false
		_poses.append({"label": item_id, "origin": [0.0, 0.0, 0.0], "meshes": meshes})
	return true


func _surface(mesh: MeshInstance3D, surface: int) -> Dictionary:
	var arrays := mesh.mesh.surface_get_arrays(surface)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var raw_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var raw_colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var raw_uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var raw_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var positions: Array[Array] = []
	var normals: Array[Array] = []
	var colors: Array[Array] = []
	var uvs: Array[Array] = []
	var triangles: Array[Array] = []
	var bones: PackedInt32Array
	var weights: PackedFloat32Array
	var skeleton: Skeleton3D
	var influences := 4
	if mesh.skin != null:
		bones = arrays[Mesh.ARRAY_BONES]
		weights = arrays[Mesh.ARRAY_WEIGHTS]
		skeleton = mesh.get_node(mesh.skeleton) as Skeleton3D
		influences = 8 if mesh.mesh.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
	for vertex in range(vertices.size()):
		var position := Vector3.ZERO
		var normal := Vector3.ZERO
		if mesh.skin != null:
			for influence in range(influences):
				var entry := vertex * influences + influence
				if weights[entry] <= 0.0:
					continue
				var bind := bones[entry]
				var bind_name := mesh.skin.get_bind_name(bind)
				var bone := skeleton.find_bone(bind_name) if not bind_name.is_empty() else mesh.skin.get_bind_bone(bind)
				var transform := skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind)
				position += (transform * vertices[vertex]) * weights[entry]
				if raw_normals.size() == vertices.size():
					normal += (transform.basis.inverse().transposed() * raw_normals[vertex]) * weights[entry]
			position = skeleton.global_transform * position
			normal = (skeleton.global_basis.inverse().transposed() * normal).normalized()
		else:
			position = mesh.global_transform * vertices[vertex]
			if raw_normals.size() == vertices.size():
				normal = (mesh.global_basis.inverse().transposed() * raw_normals[vertex]).normalized()
		positions.append(_vector(position))
		if raw_uvs.size() == vertices.size():
			uvs.append([raw_uvs[vertex].x, raw_uvs[vertex].y])
		if raw_normals.size() == vertices.size():
			normals.append(_vector(normal))
		if raw_colors.size() == vertices.size():
			colors.append(_color(raw_colors[vertex]))
	if raw_indices.is_empty():
		for vertex in range(0, vertices.size(), 3):
			triangles.append([vertex, vertex + 1, vertex + 2])
	else:
		for index in range(0, raw_indices.size(), 3):
			triangles.append([raw_indices[index], raw_indices[index + 1], raw_indices[index + 2]])
	var material := mesh.get_active_material(surface) as BaseMaterial3D
	var base_color := material.albedo_color if material != null else Color.WHITE
	var roughness := material.roughness if material != null else 1.0
	return {
		"name": "%s/%s/surface_%d" % [mesh.get_parent().name, mesh.name, surface],
		"vertices": positions,
		"triangles": triangles,
		"normals": normals,
		"colors": colors,
		"uvs": uvs,
		"material": {"base_color": _color(base_color), "roughness": roughness,
			"metallic": material.metallic if material != null else 0.0,
			"texture": ProjectSettings.globalize_path(material.albedo_texture.resource_path) if material != null and material.albedo_texture != null else "",
			"vertex_color": material.vertex_color_use_as_albedo if material != null else false},
	}


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		found.append(node)
	for child in node.get_children():
		found.append_array(_meshes(child))
	return found


func _vector(value: Vector3) -> Array:
	return [value.x, value.y, value.z]


func _color(value: Color) -> Array:
	return [value.r, value.g, value.b, value.a]
