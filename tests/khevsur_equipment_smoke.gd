extends SceneTree
## Focused checks for the six Khevsurian textured equipment assets.
## Run: godot --headless --path . --script res://tests/khevsur_equipment_smoke.gd
## CPU geometry/skin checks do not establish GPU rendering or frame rate.

const EquipmentItem = preload("res://items/equipment_item.gd")
const ArmorDefinition = preload("res://data/armor_definition.gd")
const ShieldDefinition = preload("res://data/shield_definition.gd")
const VISUAL_SCENE := preload("res://actors/humanoid/humanoid_visual.tscn")
const PLAYER_SCENE := preload("res://actors/player/player.tscn")
const SHARED_SKIN := preload("res://actors/humanoid/humanoid_skin.tres")
const TRAVELLER_HAT := preload("res://items/definitions/traveller_hat.tres")
const ITEM_PATHS := [
	"res://items/definitions/khevsur_shield_riveted.tres",
	"res://items/definitions/khevsur_shield_dark.tres",
	"res://items/definitions/khevsur_male_tunic.tres",
	"res://items/definitions/khevsur_female_dress.tres",
	"res://items/definitions/khevsur_warrior_mail.tres",
	"res://items/definitions/khevsur_mail_coif.tres",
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
	if _items.size() != ITEM_PATHS.size():
		_finish()
		return
	_check_equipment_definitions()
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
	await _check_warrior_set()
	await _check_variant_memory()
	await _check_player_input()
	print("Khevsur equipment triangles: %s" % str(_surface_triangles))
	_first.queue_free()
	_second.queue_free()
	await process_frame
	_finish()


func _check_equipment_definitions() -> void:
	for item in _items:
		_check(not item.description.is_empty(), "%s has a shared item description." % item.item_id)
	for index in [0, 1]:
		var shield := _items[index] as ShieldDefinition
		_check(shield != null and shield.weight_kg > 0.0 and shield.defence > 0.0 and shield.stability > 0.0,
			"%s loads authored shield tuning." % _items[index].item_id)
	for index in [4, 5]:
		var armor := _items[index] as ArmorDefinition
		_check(armor != null and armor.weight_kg > 0.0 and armor.protection > 0.0 and not armor.materials.is_empty(),
			"%s loads authored armor tuning and materials." % _items[index].item_id)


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
	_check(item.slot in [&"garment", &"left_hand", &"head"], "%s uses the expected equipment slot." % name_label)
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
			_check(texture.get_width() == 1000 and texture.get_height() == 1000, "%s texture contains the intended 1000 x 1000 artwork." % name_label)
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
	elif item.slot == &"left_hand":
		_check(mesh.skin == null, "%s stays a rigid hand attachment." % name_label)
		var socket := instance.get_parent() as BoneAttachment3D
		_check(socket != null and socket.bone_name == "left_hand", "%s attaches to the left hand." % name_label)
		var bounds := mesh.mesh.get_aabb()
		_check(bounds.size.x < 0.20 and bounds.size.y > 0.18 and bounds.size.y < 0.70, "%s has a thin, hand-sized shield silhouette." % name_label)
		_check(absf(bounds.size.y - bounds.size.z) < 0.06, "%s has a round outline in the Y/Z plane." % name_label)
		_check(bounds.get_center().x < 0.0, "%s shield body sits outward from the left-hand grip." % name_label)
		var expected_diameter := 0.50 if item == _items[0] else 0.42
		_check(absf(bounds.size.y - expected_diameter) < 0.002 and absf(bounds.size.z - expected_diameter) < 0.002, "%s has the author-requested %.2f m gameplay diameter." % [name_label, expected_diameter])
		_check_grip_size(mesh, name_label)
	else:
		_check(mesh.skin == null, "%s stays a rigid head attachment." % name_label)
		var socket := instance.get_parent() as BoneAttachment3D
		_check(socket != null and socket.bone_name == "head", "%s attaches to the head without a second skeleton." % name_label)
		_check_open_face(mesh, instance, name_label)
		_check_coverage(_visual, PackedStringArray(), name_label)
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
	# Each UV island has its own vertices along the waist. The skirt and
	# torso must still meet after the spine and pelvis rotate separately.
	var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var waist := {}
	for i in vertices.size():
		if absf(vertices[i].y - .985) < .00001:
			var key := vertices[i].snapped(Vector3.ONE * .00001)
			if not waist.has(key):
				waist[key] = []
			waist[key].append(i)
	_check(waist.size() >= 16, "%s samples the full waist seam." % name_label)
	var widest_gap := 0.0
	var maximum_displacement := 0.0
	var finite := true
	for tick in 128:
		var grounded := tick < 96
		_visual.call("set_motion_state", 3.2 if tick < 48 else 5.5, grounded, 2.0 if not grounded else 0.0, 1.0 / 60.0)
		if tick % 8 != 0:
			continue
		_skeleton.force_update_all_bone_transforms()
		var posed := _skin_positions(mesh)
		for group: Array in waist.values():
			for i in group:
				widest_gap = maxf(widest_gap, posed[i].distance_to(posed[group[0]]))
		for vertex in posed.size():
			finite = finite and posed[vertex].is_finite() and posed[vertex].length() < 3.0
			maximum_displacement = maxf(maximum_displacement, rest[vertex].distance_to(posed[vertex]))
	_check(finite, "%s stays finite and bounded through walking, running, and airborne poses." % name_label)
	_check(widest_gap < .0001, "%s waist stays joined through all sampled poses." % name_label)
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


func _check_grip_size(mesh: MeshInstance3D, name_label: String) -> void:
	var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var minimum_y := INF
	var maximum_y := -INF
	var grip_vertices := 0
	for point in vertices:
		# The grip's outer face extends beyond the support straps at X = 0.008.
		if point.x > 0.015 and absf(point.z) < 0.0141:
			grip_vertices += 1
			minimum_y = minf(minimum_y, point.y)
			maximum_y = maxf(maximum_y, point.y)
	_check(grip_vertices >= 8, "%s retains a physical hand grip around its socket." % name_label)
	_check(absf(maximum_y - minimum_y - 0.114) < 0.002, "%s enlarges the face without enlarging the hand grip." % name_label)
	_check(minimum_y < 0.0 and maximum_y > 0.0, "%s grip still straddles the character's hand origin." % name_label)


func _check_open_face(mesh: MeshInstance3D, instance: Node3D, name_label: String) -> void:
	var arrays := mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var transform_to_head: Transform3D = instance.get_parent().global_transform.affine_inverse() * mesh.global_transform
	var triangle_count := int((indices.size() if not indices.is_empty() else vertices.size()) / 3)
	var visible_points := [Vector3(-0.043, 0.074, -0.09), Vector3(0.043, 0.074, -0.09), Vector3(0.0, 0.045, -0.10)]
	for point: Vector3 in visible_points:
		var start := Vector3(point.x, point.y, -0.40)
		var blocked := false
		for triangle in triangle_count:
			var a := transform_to_head * vertices[indices[triangle * 3] if not indices.is_empty() else triangle * 3]
			var b := transform_to_head * vertices[indices[triangle * 3 + 1] if not indices.is_empty() else triangle * 3 + 1]
			var c := transform_to_head * vertices[indices[triangle * 3 + 2] if not indices.is_empty() else triangle * 3 + 2]
			if Geometry3D.segment_intersects_triangle(start, point, a, b, c) != null:
				blocked = true
				break
		_check(not blocked, "%s preserves the mannequin's open face at %s." % [name_label, point])


func _check_warrior_set() -> void:
	_equipment.call("equip", _items[4])
	_equipment.call("equip", _items[5])
	await process_frame
	var coat: Node3D = _equipment.call("get_equipped_visual", &"garment")
	var coif: Node3D = _equipment.call("get_equipped_visual", &"head")
	if coat == null or coif == null:
		_check(false, "The warrior coat and coif can be worn together.")
		return
	var coat_mesh := coat.find_child("*", true, false) as MeshInstance3D
	var coif_mesh := coif.find_child("*", true, false) as MeshInstance3D
	if coat_mesh == null or coif_mesh == null:
		_check(false, "Both warrior items contain a renderable mesh.")
		return
	_check(_items[4].covered_regions == PackedStringArray(["torso", "upper_arms", "forearms"]), "Mail coat coverage keeps the face, hands, trousers, and boots visible.")
	_check(_items[5].covered_regions.is_empty(), "The open coif leaves the underlying head visible.")
	_check(coat_mesh.get_active_material(0) == coif_mesh.get_active_material(0), "The matching coat and coif share one external mail material and atlas.")
	_check_coverage(_visual, _items[4].covered_regions, "Complete warrior outfit")
	_equipment.call("unequip", &"garment")
	_check(_equipment.call("get_equipped_visual", &"head") == coif, "Removing the mail coat leaves the independently equipped coif in place.")
	_check_coverage(_visual, PackedStringArray(), "Coif alone")
	_equipment.call("unequip", &"head")
	await process_frame


func _check_variant_memory() -> void:
	_check(_equipment.has_method("cycle_slot"), "The equipment component exposes variant cycling.")
	if not _equipment.has_method("cycle_slot"):
		return
	for group in [[_items[0], _items[1]], [_items[2], _items[3], _items[4]], [TRAVELLER_HAT, _items[5]]]:
		var variants: Array[EquipmentItem] = []
		variants.assign(group)
		var slot: StringName = variants[0].slot
		_equipment.call("equip", variants[0])
		for step in range(1, variants.size() + 1):
			var expected: EquipmentItem = variants[step % variants.size()]
			var previous := _equipment.call("get_equipped_visual", slot) as Node3D
			var old_visual: WeakRef = weakref(previous)
			_equipment.call("cycle_slot", slot, variants)
			await process_frame
			_check(_equipment.call("get_equipped_item", slot) == expected, "Cycling %s visits and wraps all authored variants." % slot)
			_check(old_visual.get_ref() == null, "Cycling %s releases the replaced visual." % slot)
			_equipment.call("toggle_slot", slot)
			_check(_equipment.call("get_equipped_item", slot) == null, "Toggle removes the selected %s variant." % slot)
			_equipment.call("toggle_slot", slot)
			_check(_equipment.call("get_equipped_item", slot) == expected, "Toggle restores the selected %s variant." % slot)
			await process_frame
			if expected == TRAVELLER_HAT:
				var restored_hat: Node3D = _equipment.call("get_equipped_visual", slot)
				var hat_mesh := restored_hat.find_child("*", true, false) as MeshInstance3D
				_check(hat_mesh != null and hat_mesh.get_active_material(0) == load("res://actors/humanoid/palette.tres"), "The retained traveller hat still reuses the prototype palette.")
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
	_check(equipment.call("get_equipped_item", &"left_hand") == _items[0], "The player begins with the enlarged riveted shield.")
	_check(equipment.call("get_equipped_item", &"garment") == _items[4], "The player begins with the warrior mail coat for inspection.")
	_check(equipment.call("get_equipped_item", &"head") == _items[5], "The player begins with the matching coif instead of an overlapping hat.")
	for scenario in [
		[&"left_hand", KEY_LEFT, KEY_3, [_items[0], _items[1]]],
		[&"garment", KEY_6, KEY_4, [_items[4], _items[2], _items[3]]],
		[&"head", KEY_8, KEY_1, [_items[5], TRAVELLER_HAT]],
	]:
		var slot: StringName = scenario[0]
		var cycle_key: Key = scenario[1]
		var toggle_key: Key = scenario[2]
		var variants: Array = scenario[3]
		var original := equipment.call("get_equipped_visual", slot) as Node3D
		var original_reference: WeakRef = weakref(original)
		# Holding the physical key must cause one swap, not one swap per frame.
		await _tap_key(cycle_key, 8)
		_check(equipment.call("get_equipped_item", slot) == variants[1], "Physical key %s changes %s once while held." % [OS.get_keycode_string(cycle_key), slot])
		_check(original_reference.get_ref() == null, "Player input releases the replaced %s visual." % slot)
		await _tap_key(toggle_key)
		_check(equipment.call("get_equipped_item", slot) == null, "Physical toggle key removes the selected %s." % slot)
		await _tap_key(toggle_key)
		_check(equipment.call("get_equipped_item", slot) == variants[1], "Physical toggle key restores the selected %s variant." % slot)
		for step in range(2, variants.size() + 1):
			await _tap_key(cycle_key)
			_check(equipment.call("get_equipped_item", slot) == variants[step % variants.size()], "Physical cycle key visits and wraps every %s style." % slot)
		# Leave an alternate selected so later cursor gating is distinct from spawn.
		await _tap_key(cycle_key)
		_check(equipment.call("get_equipped_item", slot) == variants[1], "Physical cycle key can select the alternate %s again." % slot)
	var kept: Dictionary = {}
	for slot in [&"left_hand", &"garment", &"head"]:
		kept[slot] = equipment.call("get_equipped_visual", slot)
	camera.call("release_mouse")
	_check(not bool(camera.call("is_control_active")), "Releasing the cursor closes the player control gate.")
	for key in [KEY_LEFT, KEY_6, KEY_8, KEY_3, KEY_4, KEY_1]:
		await _tap_key(key)
	for slot in kept:
		_check(equipment.call("get_equipped_visual", slot) == kept[slot], "Released-cursor input cannot cycle or remove %s." % slot)
	camera.call("capture_mouse")
	await _physics_ticks(2)
	for slot in kept:
		_check(equipment.call("get_equipped_visual", slot) == kept[slot], "Recapturing controls does not replay blocked %s input." % slot)
	await _tap_key(KEY_LEFT)
	_check(equipment.call("get_equipped_item", &"left_hand") == _items[0], "Shield cycling resumes after controls are recaptured.")
	_check(equipment.call("get_equipped_item", &"garment") == _items[2], "Shield cycling leaves the selected garment unchanged.")
	await _tap_key(KEY_6)
	_check(equipment.call("get_equipped_item", &"garment") == _items[3], "Garment cycling resumes after controls are recaptured.")
	_check(equipment.call("get_equipped_item", &"left_hand") == _items[0], "Garment cycling leaves the selected shield unchanged.")
	await _tap_key(KEY_8)
	_check(equipment.call("get_equipped_item", &"head") == _items[5], "Head cycling resumes and restores the coif after controls are recaptured.")
	_check(equipment.call("get_equipped_item", &"garment") == _items[3], "Head cycling is independent of the selected garment.")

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
		print("PASS: Khevsur equipment (six assets, enlarged shield faces with unchanged grips, bounded geometry, 1000px textures, shared mail atlas, open-face coif, skin deformation, coverage, independent actors, all garment/head variants, physical player input and cursor gate).")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
		quit(1)
