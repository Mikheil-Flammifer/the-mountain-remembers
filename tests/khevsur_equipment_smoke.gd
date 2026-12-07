extends SceneTree
## Focused checks for the four authored, textured equipment assets.
## Run: godot --headless --path . --script res://tests/khevsur_equipment_smoke.gd
## CPU geometry/skin checks do not establish GPU rendering or frame rate.

const EquipmentItem = preload("res://items/equipment_item.gd")
const EquipmentComponent = preload("res://actors/components/equipment_component.gd")
const VISUAL_SCENE := preload("res://actors/humanoid/humanoid_visual.tscn")
const PLAYER_SCENE := preload("res://actors/player/player.tscn")
const SHARED_SKIN := preload("res://actors/humanoid/humanoid_skin.tres")
const ITEM_PATHS := [
	"res://items/definitions/khevsur_shield_riveted.tres",
	"res://items/definitions/khevsur_shield_dark.tres",
	"res://items/definitions/khevsur_male_tunic.tres",
	"res://items/definitions/khevsur_female_dress.tres",
]
const REGIONS := {
	"head": "Head", "torso": "Torso", "upper_arms": "UpperArms",
	"forearms": "Forearms", "hands": "Hands", "upper_legs": "UpperLegs",
	"lower_legs": "LowerLegs", "feet": "Feet",
}

var _failures: Array[String] = []
var _items: Array[EquipmentItem] = []
var _first: Node3D
var _second: Node3D
var _equipment: Node
var _other_equipment: Node
var _visual: Node3D
var _skeleton: Skeleton3D
var _surface_triangles: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for path in ITEM_PATHS:
		if not ResourceLoader.exists(path):
			_check(false, "Missing equipment definition: %s" % path)
			continue
		var item := load(path) as EquipmentItem
		_check(item != null, "%s loads as an equipment definition." % path)
		if item != null:
			_items.append(item)
	if _items.size() != 4:
		_finish()
		return
	_first = _make_actor("FirstActor")
	_second = _make_actor("SecondActor")
	_second.position = Vector3(3.0, 0.0, 1.0)
	_second.rotation.y = 0.5
	_equipment = _first.get_node("EquipmentComponent")
	_other_equipment = _second.get_node("EquipmentComponent")
	_visual = _first.get_node("VisualRoot") as Node3D
	_skeleton = _visual.get_node("Skeleton3D") as Skeleton3D
	for item in _items:
		await _check_item(item)
	_check(_items[0].visual_scene != _items[1].visual_scene, "The two shields have separate visual assets.")
	_check(_items[2].visual_scene != _items[3].visual_scene, "The two garments have separate visual assets.")
	await _check_variant_memory()
	await _check_player_input()
	print("Khevsur equipment triangles: %s" % str(_surface_triangles))
	_first.queue_free()
	_second.queue_free()
	await process_frame
	_finish()


func _make_actor(actor_name: String) -> Node3D:
	var actor := Node3D.new()
	actor.name = actor_name
	var visual := VISUAL_SCENE.instantiate() as Node3D
	visual.name = "VisualRoot"
	actor.add_child(visual)
	var equipment := EquipmentComponent.new()
	equipment.name = "EquipmentComponent"
	actor.add_child(equipment)
	root.add_child(actor)
	return actor


func _check_item(item: EquipmentItem) -> void:
	var name_label := String(item.item_id)
	var garment := item.slot == &"garment"
	_check(item.slot == &"garment" or item.slot == &"left_hand", "%s uses the expected equipment slot." % name_label)
	var saved_coverage := item.covered_regions.duplicate()
	_check(bool(_equipment.call("equip", item)), "%s equips on the existing rig." % name_label)
	_check(bool(_other_equipment.call("equip", item)), "%s equips on a translated and rotated second actor." % name_label)
	var instance := _equipment.call("get_equipped_visual", item.slot) as Node3D
	var other_instance := _other_equipment.call("get_equipped_visual", item.slot) as Node3D
	if instance == null or other_instance == null:
		return
	_check(instance != other_instance, "%s instances belong to their respective actors." % name_label)
	var meshes := instance.find_children("*", "MeshInstance3D", true, false)
	var other_meshes := other_instance.find_children("*", "MeshInstance3D", true, false)
	_check(meshes.size() == 1 and other_meshes.size() == 1, "%s renders as one assembled mesh." % name_label)
	_check(instance.find_children("*", "Skeleton3D", true, false).is_empty(), "%s does not add a second skeleton." % name_label)
	_check(not _has_item_simulation(instance), "%s adds no scripted frame loop or physics body." % name_label)
	if meshes.size() != 1 or other_meshes.size() != 1:
		return
	var mesh := meshes[0] as MeshInstance3D
	var other_mesh := other_meshes[0] as MeshInstance3D
	_check(mesh.mesh != null, "%s contains saved mesh geometry." % name_label)
	if mesh.mesh == null:
		return
	_check(mesh.mesh == other_mesh.mesh, "%s shares its immutable mesh between actors." % name_label)
	_check(mesh.mesh.get_surface_count() == 1, "%s uses one material surface." % name_label)
	if mesh.mesh.get_surface_count() != 1:
		return
	var material := mesh.get_active_material(0) as StandardMaterial3D
	_check(material != null, "%s uses a standard Compatibility material." % name_label)
	if material != null:
		_check(material == other_mesh.get_active_material(0), "%s shares its immutable material between actors." % name_label)
		_check(material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "%s is opaque." % name_label)
		var texture := material.albedo_texture
		_check(texture != null, "%s has a real albedo texture." % name_label)
		if texture != null:
			_check(texture.get_width() >= 512 and texture.get_height() >= 512, "%s texture contains the intended 1K-scale artwork." % name_label)
			_check(texture.get_width() <= 1000 and texture.get_height() <= 1000, "%s runtime texture obeys the 1000-pixel cap." % name_label)
			_check(texture == (other_mesh.get_active_material(0) as StandardMaterial3D).albedo_texture, "%s shares its texture between actors." % name_label)
			var image := texture.get_image()
			_check(image != null and not image.is_empty(), "%s texture can be decoded." % name_label)
			if image != null:
				_check(image.has_mipmaps(), "%s texture includes mipmaps for distance filtering." % name_label)
	_check_geometry(mesh, name_label, 1800 if garment else 900)
	if garment:
		_check(mesh.skin == SHARED_SKIN and mesh.skin == other_mesh.skin, "%s reuses the body Skin resource." % name_label)
		_check(mesh.get_node_or_null(mesh.skeleton) == _skeleton, "%s resolves the actor's existing skeleton." % name_label)
		_check_skin(mesh, name_label)
		_check_coverage(_visual, item.covered_regions, name_label)
		await _check_deformation(mesh, name_label)
	else:
		_check(mesh.skin == null, "%s stays a rigid hand attachment." % name_label)
		var socket := instance.get_parent() as BoneAttachment3D
		_check(socket != null and socket.bone_name == "left_hand", "%s attaches to the left hand." % name_label)
		var bounds := mesh.mesh.get_aabb()
		_check(bounds.size.x < 0.20 and bounds.size.y > 0.18 and bounds.size.y < 0.70, "%s has a thin, hand-sized shield silhouette." % name_label)
		_check(absf(bounds.size.y - bounds.size.z) < 0.06, "%s has a round outline in the Y/Z plane." % name_label)
		_check(bounds.get_center().x < 0.0, "%s shield body sits outward from the left-hand grip." % name_label)
	_equipment.call("unequip", item.slot)
	await process_frame
	_check(_other_equipment.call("get_equipped_item", item.slot) == item, "%s removal does not change another actor's loadout." % name_label)
	_check(item.covered_regions == saved_coverage, "%s does not mutate shared coverage data." % name_label)
	if garment:
		_check_coverage(_visual, PackedStringArray(), name_label + " removed")
		_check_coverage(_second.get_node("VisualRoot") as Node3D, item.covered_regions, name_label + " second actor")
	_other_equipment.call("unequip", item.slot)
	await process_frame


func _check_geometry(mesh: MeshInstance3D, name_label: String, triangle_limit: int) -> void:
	var arrays := mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var triangle_count := int((indices.size() if not indices.is_empty() else vertices.size()) / 3)
	_surface_triangles[name_label] = triangle_count
	_check(triangle_count >= 80 and triangle_count <= triangle_limit, "%s stays within its authored triangle budget (%d <= %d)." % [name_label, triangle_count, triangle_limit])
	_check(normals.size() == vertices.size() and uv.size() == vertices.size(), "%s has normals and UVs for every vertex." % name_label)
	if normals.size() != vertices.size() or uv.size() != vertices.size():
		return
	var finite := true
	var valid_uv := true
	var valid_normals := true
	for index in vertices.size():
		finite = finite and vertices[index].is_finite()
		valid_uv = valid_uv and uv[index].is_finite() and uv[index].x >= -0.001 and uv[index].x <= 1.001 and uv[index].y >= -0.001 and uv[index].y <= 1.001
		valid_normals = valid_normals and normals[index].is_finite() and absf(normals[index].length() - 1.0) < 0.01
	_check(finite, "%s geometry is finite." % name_label)
	_check(valid_uv, "%s UVs remain inside its albedo atlas." % name_label)
	_check(valid_normals, "%s normals are finite and normalized." % name_label)
	var valid_indices := true
	var nondegenerate := true
	for index in indices:
		valid_indices = valid_indices and index >= 0 and index < vertices.size()
	_check(valid_indices, "%s triangle indices address real vertices." % name_label)
	if not valid_indices:
		return
	for triangle in triangle_count:
		var a := vertices[indices[triangle * 3] if not indices.is_empty() else triangle * 3]
		var b := vertices[indices[triangle * 3 + 1] if not indices.is_empty() else triangle * 3 + 1]
		var c := vertices[indices[triangle * 3 + 2] if not indices.is_empty() else triangle * 3 + 2]
		nondegenerate = nondegenerate and (b - a).cross(c - a).length_squared() > 1.0e-14
	_check(nondegenerate, "%s does not contain degenerate triangles." % name_label)


func _check_skin(mesh: MeshInstance3D, name_label: String) -> void:
	if mesh.skin == null:
		_check(false, "%s has a Skin resource." % name_label)
		return
	_check(mesh.skin.get_bind_count() == 18, "%s retains all 18 named rig binds." % name_label)
	var arrays := mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	_check(bones.size() == vertices.size() * 4 and weights.size() == bones.size(), "%s uses at most four skin influences per vertex." % name_label)
	if bones.size() != vertices.size() * 4 or weights.size() != bones.size():
		return
	var valid := true
	var rest_error := 0.0
	var blended_vertices := 0
	for vertex in vertices.size():
		var total := 0.0
		var active := 0
		var position := Vector3.ZERO
		for influence in 4:
			var index := vertex * 4 + influence
			var weight := weights[index]
			valid = valid and is_finite(weight) and weight >= 0.0
			total += weight
			if weight <= 0.0:
				continue
			active += 1
			var bind := bones[index]
			if bind < 0 or bind >= mesh.skin.get_bind_count():
				valid = false
				continue
			var bone := _skeleton.find_bone(mesh.skin.get_bind_name(bind))
			if bone < 0:
				valid = false
				continue
			position += (_skeleton.get_bone_global_rest(bone) * mesh.skin.get_bind_pose(bind) * vertices[vertex]) * weight
		valid = valid and absf(total - 1.0) < 0.0001
		blended_vertices += 1 if active > 1 else 0
		rest_error = maxf(rest_error, position.distance_to(vertices[vertex]))
	_check(valid, "%s weights are normalized, finite, and point to valid named bones." % name_label)
	_check(rest_error < 0.001, "%s inverse binds reconstruct the authored rest geometry." % name_label)
	_check(blended_vertices > 0, "%s includes blended skinning at joints." % name_label)


func _check_deformation(mesh: MeshInstance3D, name_label: String) -> void:
	if mesh.skin == null:
		return
	_visual.call("reset_motion")
	var rest := _skin_positions(mesh)
	var maximum_displacement := 0.0
	var finite := true
	for tick in 96:
		_visual.call("set_motion_state", 3.2 if tick < 48 else 5.5, true, 0.0, 1.0 / 60.0)
		if tick % 8 != 0:
			continue
		_skeleton.force_update_all_bone_transforms()
		var posed := _skin_positions(mesh)
		for vertex in posed.size():
			finite = finite and posed[vertex].is_finite() and posed[vertex].length() < 3.0
			maximum_displacement = maxf(maximum_displacement, rest[vertex].distance_to(posed[vertex]))
	_check(finite, "%s stays finite and bounded through walking and running poses." % name_label)
	_check(maximum_displacement > 0.025, "%s actually deforms with the character's movement." % name_label)
	_visual.call("reset_motion")
	await process_frame
	print("%s: maximum sampled animated displacement %.3f m" % [name_label, maximum_displacement])


func _skin_positions(mesh: MeshInstance3D) -> PackedVector3Array:
	var arrays := mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var positions := PackedVector3Array()
	if bones.size() != vertices.size() * 4 or weights.size() != bones.size():
		return positions
	for vertex in vertices.size():
		var position := Vector3.ZERO
		for influence in 4:
			var index := vertex * 4 + influence
			if weights[index] <= 0.0:
				continue
			var bind := bones[index]
			if bind < 0 or bind >= mesh.skin.get_bind_count():
				continue
			var bone := _skeleton.find_bone(mesh.skin.get_bind_name(bind))
			if bone >= 0:
				position += (_skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind) * vertices[vertex]) * weights[index]
		positions.append(position)
	return positions


func _check_coverage(visual: Node3D, expected: PackedStringArray, name_label: String) -> void:
	for key: String in REGIONS:
		var region := visual.get_node("Skeleton3D/BodyRegions/%s" % REGIONS[key]) as MeshInstance3D
		_check(region.visible == not expected.has(key), "%s correctly shows or hides body region %s." % [name_label, key])


func _check_variant_memory() -> void:
	_check(_equipment.has_method("cycle_slot"), "The equipment component exposes variant cycling.")
	if not _equipment.has_method("cycle_slot"):
		return
	for pair in [[_items[0], _items[1]], [_items[2], _items[3]]]:
		var variants: Array[EquipmentItem] = [pair[0], pair[1]]
		var slot: StringName = variants[0].slot
		_equipment.call("equip", variants[0])
		var previous := _equipment.call("get_equipped_visual", slot) as Node3D
		var old_visual: WeakRef = weakref(previous)
		_equipment.call("cycle_slot", slot, variants)
		await process_frame
		_check(_equipment.call("get_equipped_item", slot) == variants[1], "Cycling %s selects the other authored variant." % slot)
		_check(old_visual.get_ref() == null, "Cycling %s releases the replaced visual." % slot)
		_equipment.call("toggle_slot", slot)
		_check(_equipment.call("get_equipped_item", slot) == null, "Toggle removes the selected %s variant." % slot)
		_equipment.call("toggle_slot", slot)
		_check(_equipment.call("get_equipped_item", slot) == variants[1], "Toggle restores the selected %s variant." % slot)
		_equipment.call("cycle_slot", slot, variants)
		await process_frame
		_check(_equipment.call("get_equipped_item", slot) == variants[0], "Cycling %s wraps to the first variant." % slot)
		var socket := _visual.call("get_equipment_socket", slot) as Node3D
		_check(socket.get_child_count() == 1, "Cycling %s leaves one visible equipment instance." % slot)
		_equipment.call("unequip", slot)
		await process_frame


func _has_item_simulation(node: Node) -> bool:
	if node is CollisionObject3D or node.is_processing() or node.is_physics_processing():
		return true
	for child in node.get_children():
		if _has_item_simulation(child):
			return true
	return false


func _check_player_input() -> void:
	# Use the real player and physical key mappings, without loading story saves.
	var fixture := Node3D.new()
	fixture.name = "EquipmentInputFixture"
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12.0, 0.2, 12.0)
	floor_shape.shape = box
	floor_shape.position.y = -0.1
	floor_body.add_child(floor_shape)
	fixture.add_child(floor_body)
	var player := PLAYER_SCENE.instantiate() as CharacterBody3D
	player.position.y = 0.05
	fixture.add_child(player)
	root.add_child(fixture)
	var camera := player.get_node("CameraRig")
	var equipment := player.get_node("EquipmentComponent")
	camera.call("capture_mouse")
	await _physics_ticks(16)
	_check(player.is_on_floor(), "The real player input fixture stands on its floor.")
	_check(bool(camera.call("is_control_active")), "Captured player controls permit equipment input.")
	_check(equipment.call("get_equipped_item", &"left_hand") == _items[0], "The player begins with the riveted shield.")
	_check(equipment.call("get_equipped_item", &"garment") == _items[2], "The player begins with the men's tunic.")
	for scenario in [
		[&"left_hand", KEY_5, KEY_3, _items[0], _items[1]],
		[&"garment", KEY_6, KEY_4, _items[2], _items[3]],
	]:
		var slot: StringName = scenario[0]
		var cycle_key: Key = scenario[1]
		var toggle_key: Key = scenario[2]
		var first: EquipmentItem = scenario[3]
		var second: EquipmentItem = scenario[4]
		var original := equipment.call("get_equipped_visual", slot) as Node3D
		var original_reference: WeakRef = weakref(original)
		# Holding the physical key must cause one swap, not one swap per frame.
		await _tap_key(cycle_key, 8)
		_check(equipment.call("get_equipped_item", slot) == second, "Physical key %s changes %s once while held." % [OS.get_keycode_string(cycle_key), slot])
		_check(original_reference.get_ref() == null, "Player input releases the replaced %s visual." % slot)
		await _tap_key(toggle_key)
		_check(equipment.call("get_equipped_item", slot) == null, "Physical toggle key removes the selected %s." % slot)
		await _tap_key(toggle_key)
		_check(equipment.call("get_equipped_item", slot) == second, "Physical toggle key restores the selected %s variant." % slot)
		await _tap_key(cycle_key)
		_check(equipment.call("get_equipped_item", slot) == first, "Physical cycle key wraps the %s styles." % slot)
		# Leave the alternate selected to make the later cursor-gate check distinct
		# from the player's initial loadout.
		await _tap_key(cycle_key)
		_check(equipment.call("get_equipped_item", slot) == second, "Physical cycle key can select the alternate %s again." % slot)
	var kept_shield := equipment.call("get_equipped_visual", &"left_hand") as Node3D
	var kept_garment := equipment.call("get_equipped_visual", &"garment") as Node3D
	camera.call("release_mouse")
	_check(not bool(camera.call("is_control_active")), "Releasing the cursor closes the player control gate.")
	for key in [KEY_5, KEY_6, KEY_3, KEY_4]:
		await _tap_key(key)
	_check(equipment.call("get_equipped_visual", &"left_hand") == kept_shield, "Released-cursor input cannot cycle or remove the shield.")
	_check(equipment.call("get_equipped_visual", &"garment") == kept_garment, "Released-cursor input cannot cycle or remove the garment.")
	camera.call("capture_mouse")
	await _physics_ticks(2)
	_check(equipment.call("get_equipped_item", &"left_hand") == _items[1] and equipment.call("get_equipped_item", &"garment") == _items[3], "Recapturing controls does not replay blocked equipment input.")
	await _tap_key(KEY_5)
	_check(equipment.call("get_equipped_item", &"left_hand") == _items[0], "Shield cycling resumes after controls are recaptured.")
	_check(equipment.call("get_equipped_item", &"garment") == _items[3], "Shield cycling leaves the selected garment unchanged.")
	await _tap_key(KEY_6)
	_check(equipment.call("get_equipped_item", &"garment") == _items[2], "Garment cycling resumes after controls are recaptured.")
	_check(equipment.call("get_equipped_item", &"left_hand") == _items[0], "Garment cycling leaves the selected shield unchanged.")
	camera.call("release_mouse")
	fixture.queue_free()
	await _physics_ticks(2)


func _tap_key(key: Key, hold_ticks: int = 1) -> void:
	var pressed := InputEventKey.new()
	pressed.physical_keycode = key
	pressed.keycode = key
	pressed.pressed = true
	Input.parse_input_event(pressed)
	await _physics_ticks(hold_ticks)
	var released := InputEventKey.new()
	released.physical_keycode = key
	released.keycode = key
	released.pressed = false
	Input.parse_input_event(released)
	await _physics_ticks(2)


func _physics_ticks(count: int) -> void:
	for tick in count:
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("PASS: Khevsur equipment (four assets, bounded geometry, 1000px textures, shared resources, bindings, skin deformation, coverage, independent actors, variant memory, physical player input and cursor gate).")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
		quit(1)
