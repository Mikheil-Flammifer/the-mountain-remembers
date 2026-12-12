extends SceneTree
## Saved sword geometry, rig attachments, and the real player input path.
## Run: godot --headless --path . --script res://tests/georgian_swords_smoke.gd
## Pose clearance is sampled against a flat floor, not a combat collision test.

const EquipmentItem = preload("res://items/equipment_item.gd")
const EquipmentComponent = preload("res://actors/components/equipment_component.gd")
const WeaponDefinition = preload("res://data/weapon_definition.gd")
const PLAYER := preload("res://actors/player/player.tscn")
const VISUAL := preload("res://actors/humanoid/humanoid_visual.tscn")
const PICKUP := preload("res://items/world_pickups/equipment_pickup.tscn")
const TERMS := preload("res://localization/weapon_terms.gd")
const CURVED := preload("res://items/definitions/georgian_curved_sword.tres")
const STRAIGHT := preload("res://items/definitions/georgian_straight_sword.tres")
const TRAVELLER := preload("res://items/definitions/traveller_sword.tres")
const MAIL_COAT := preload("res://items/definitions/khevsur_warrior_mail.tres")

var _failures: Array[String] = []
var _fixture: Node3D
var _player: CharacterBody3D
var _visual: Node3D
var _equipment: Node
var _camera: Node
var _other_equipment: Node
var _metrics: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_create_fixture()
	_camera.call("capture_mouse")
	await _ticks(18)
	_check(_player.is_on_floor(), "The sword fixture reaches the flat floor.")
	_check(CURVED != STRAIGHT and CURVED.visual_scene != STRAIGHT.visual_scene, "The two swords are distinct definitions and scenes.")
	_check_definition(CURVED, &"georgian_curved_sword")
	_check_definition(STRAIGHT, &"georgian_straight_sword")
	_check_definition(TRAVELLER, &"traveller_sword")
	var starting_sword := _equipment.call("get_equipped_item", &"right_hand") as WeaponDefinition
	_check(starting_sword != null and starting_sword == CURVED, "The player starts with the authored curved WeaponDefinition.")
	for item: EquipmentItem in [CURVED, STRAIGHT]:
		await _check_item(item)
	await _check_player_input()
	await _check_equipment_pickup()
	_camera.call("release_mouse")
	_fixture.queue_free()
	await _ticks(2)
	print("Sword measurements: %s" % str(_metrics))
	if _failures.is_empty():
		print("PASS: Georgian swords (authored weapon stats, geometry, equipment attachments, sampled pose clearance, input, and world pickup transfer).")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
		quit(1)


func _create_fixture() -> void:
	_fixture = Node3D.new()
	_fixture.name = "SwordFixture"
	var floor_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12.0, 0.2, 12.0)
	collision.shape = box
	collision.position.y = -0.1
	floor_body.add_child(collision)
	_fixture.add_child(floor_body)
	_player = PLAYER.instantiate() as CharacterBody3D
	_player.position.y = 0.05
	_fixture.add_child(_player)
	var other := Node3D.new()
	other.position.x = 3.0
	var other_visual := VISUAL.instantiate() as Node3D
	other_visual.name = "VisualRoot"
	other.add_child(other_visual)
	_other_equipment = EquipmentComponent.new()
	_other_equipment.name = "EquipmentComponent"
	other.add_child(_other_equipment)
	_fixture.add_child(other)
	root.add_child(_fixture)
	_visual = _player.get_node("VisualRoot") as Node3D
	_equipment = _player.get_node("EquipmentComponent")
	_camera = _player.get_node("CameraRig")


func _check_definition(item: EquipmentItem, id: StringName) -> void:
	var weapon := item as WeaponDefinition
	_check(weapon != null, "%s authors a WeaponDefinition Resource." % id)
	if weapon == null:
		return
	_check(weapon.item_id == id and weapon.slot == &"right_hand", "%s retains its item ID and equipment slot." % id)
	for value: float in [weapon.damage, weapon.weight_kg, weapon.reach_m, weapon.stamina_cost]:
		_check(is_finite(value) and value >= 0.0, "%s has a finite nonnegative tuning value." % id)


func _check_item(item: EquipmentItem) -> void:
	var label := String(item.item_id)
	_check(item.slot == &"right_hand", "%s uses the right-hand slot." % label)
	_check(item.covered_regions.is_empty(), "%s does not hide body regions." % label)
	for part in item.part_ids:
		_check(TERMS.PART_LABELS.has(part), "%s anatomy ID %s has a known label." % [label, part])
	for part in ["blade", "grip", "guard", "pommel", "fuller", "edge", "point"]:
		_check(item.part_ids.has(part), "%s declares the visible %s feature." % [label, part])
	_check(item.part_ids.has("spine") == (item == CURVED), "Only the single-edged curved sword declares an unsharpened spine.")
	var saved_parts := item.part_ids.duplicate()
	_check(bool(_equipment.call("equip", item)) and bool(_other_equipment.call("equip", item)), "%s equips on both actors." % label)
	await _ticks(2)
	var instance := _equipment.call("get_equipped_visual", &"right_hand") as Node3D
	var other := _other_equipment.call("get_equipped_visual", &"right_hand") as Node3D
	if instance == null or other == null:
		return
	var meshes := instance.find_children("*", "MeshInstance3D", true, false)
	var other_meshes := other.find_children("*", "MeshInstance3D", true, false)
	_check(meshes.size() == 1 and other_meshes.size() == 1, "%s uses one assembled mesh per actor." % label)
	_check(instance != other and not _has_extra_simulation(instance), "%s has separate actor instances without extra simulation." % label)
	if meshes.size() != 1 or other_meshes.size() != 1:
		return
	var mesh := meshes[0] as MeshInstance3D
	var other_mesh := other_meshes[0] as MeshInstance3D
	_check(mesh.skin == null and mesh.mesh == other_mesh.mesh, "%s is rigid and shares immutable mesh geometry." % label)
	_check(mesh.mesh.get_surface_count() == 1, "%s has one material surface." % label)
	if mesh.mesh.get_surface_count() != 1:
		return
	var material := mesh.get_active_material(0) as StandardMaterial3D
	_check(material != null and material == other_mesh.get_active_material(0), "%s shares a standard material." % label)
	if material != null:
		_check(material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "%s is opaque." % label)
		var texture := material.albedo_texture
		_check(texture != null and texture.get_size() == Vector2(1000,1000), "%s uses its 1000px texture." % label)
		if texture != null:
			var image := texture.get_image()
			_check(image != null and not image.is_empty() and image.has_mipmaps(), "%s texture decodes with mipmaps." % label)
	var arrays := mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var triangles := indices.size() / 3
	_check(triangles >= 100 and triangles <= 1000, "%s stays within the sword triangle budget." % label)
	_check(uv.size() == vertices.size() and normals.size() == vertices.size(), "%s has complete UV and normal arrays." % label)
	var valid := uv.size() == vertices.size() and normals.size() == vertices.size()
	if valid:
		for index in vertices.size():
			valid = valid and vertices[index].is_finite() and uv[index].is_finite() and normals[index].is_finite()
			valid = valid and absf(normals[index].length() - 1.0) < 0.01
			valid = valid and uv[index].x >= 0.0 and uv[index].x <= 1.0 and uv[index].y >= 0.0 and uv[index].y <= 1.0
	_check(valid, "%s vertices, normals and atlas UVs are finite and valid." % label)
	var valid_indices := true
	for index in indices:
		valid_indices = valid_indices and index >= 0 and index < vertices.size()
	_check(valid_indices, "%s triangles reference existing vertices." % label)
	if valid_indices:
		for offset in range(0, indices.size(), 3):
			var a := vertices[indices[offset]]
			var b := vertices[indices[offset+1]]
			var c := vertices[indices[offset+2]]
			var area_squared := (b-a).cross(c-a).length_squared()
			_check(area_squared > 1.0e-16, "%s triangle %d has nonzero area (cross-product squared %s)." % [label,offset/3,str(area_squared)])
	var bounds := mesh.mesh.get_aabb()
	_check(bounds.size.y > 0.75 and bounds.size.y < 1.10 and bounds.size.z < 0.08, "%s has a bounded sword silhouette." % label)
	var socket := instance.get_parent() as BoneAttachment3D
	_check(socket != null and socket.bone_name == "right_hand" and not socket.override_pose, "%s follows the intended hand bone." % label)
	var pose_heights := await _sample_poses(mesh, socket, item)
	_metrics[label] = {"triangles":triangles, "minimum_world_y_by_pose":pose_heights}
	_equipment.call("unequip", &"right_hand")
	await _ticks(2)
	_check(_other_equipment.call("get_equipped_item", &"right_hand") == item, "%s removal preserves the other actor's equipment." % label)
	_check(item.part_ids == saved_parts, "%s does not mutate shared anatomy metadata." % label)
	_other_equipment.call("unequip", &"right_hand")


func _sample_poses(mesh: MeshInstance3D, socket: BoneAttachment3D, item: EquipmentItem) -> Dictionary:
	var results: Dictionary = {}
	if socket == null:
		return results
	_player.set_physics_process(false)
	var skeleton := _visual.get_node("Skeleton3D") as Skeleton3D
	var arrays := mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for pose in [["idle",0.0,true,0.0], ["walk",3.2,true,0.0], ["run",5.5,true,0.0], ["airborne",3.2,false,5.0]]:
		_visual.call("reset_motion")
		var minimum_y := INF
		var valid := true
		var attachment_error := 0.0
		for sample_index in 24:
			_visual.call("set_motion_state", pose[1], pose[2], pose[3], 1.0/30.0)
			skeleton.force_update_all_bone_transforms()
			await process_frame
			var expected := skeleton.global_transform * skeleton.get_bone_global_pose(socket.bone_idx)
			attachment_error = maxf(attachment_error, _transform_error(socket.global_transform, expected))
			for vertex in vertices:
				var point := mesh.global_transform * vertex
				valid = valid and point.is_finite() and point.length() < 5.0
				minimum_y = minf(minimum_y, point.y)
		_check(valid and attachment_error < 0.005, "%s %s pose keeps the rigid attachment finite and on its bone." % [item.item_id,pose[0]])
		if pose[2]:
			_check(minimum_y >= -0.005, "%s %s sword clears the flat floor (minimum %.4f m)." % [item.item_id,pose[0],minimum_y])
		results[pose[0]] = snappedf(minimum_y,0.0001)
	_visual.call("reset_motion")
	_player.set_physics_process(true)
	await _ticks(2)
	return results


func _check_player_input() -> void:
	_equipment.call("equip", CURVED)
	_camera.call("capture_mouse")
	await _tap_key(KEY_RIGHT,8)
	var selected := _equipment.call("get_equipped_item", &"right_hand") as WeaponDefinition
	_check(selected != null and selected == STRAIGHT, "Holding Right Arrow selects the straight WeaponDefinition exactly once.")
	await _tap_key(KEY_2)
	_check(_equipment.call("get_equipped_item", &"right_hand") == null, "Key 2 removes the selected sword.")
	await _tap_key(KEY_2)
	_check(_equipment.call("get_equipped_item", &"right_hand") == STRAIGHT, "Key 2 restores the last selected sword.")
	await _tap_key(KEY_RIGHT)
	selected = _equipment.call("get_equipped_item", &"right_hand") as WeaponDefinition
	_check(selected != null and selected == CURVED, "Right Arrow wraps to the curved WeaponDefinition.")
	var kept := _equipment.call("get_equipped_visual", &"right_hand") as Node3D
	_camera.call("release_mouse")
	await _tap_key(KEY_RIGHT)
	await _tap_key(KEY_2)
	_check(_equipment.call("get_equipped_visual", &"right_hand") == kept, "Released controls block sword cycling and toggling.")
	_camera.call("capture_mouse")
	await _ticks(2)
	_check(_equipment.call("get_equipped_item", &"right_hand") == CURVED, "Recapture does not replay blocked sword input.")


func _check_equipment_pickup() -> void:
	var pickup := PICKUP.instantiate()
	pickup.definition = STRAIGHT
	_fixture.add_child(pickup)
	var anchor := pickup.get_node("VisualAnchor")
	_check(pickup.can_collect() and anchor.get_child_count() == 1
		and anchor.get_child(0).scene_file_path == STRAIGHT.visual_scene.resource_path,
		"A rigid pickup displays the model from its shared equipment definition.")
	_check(not pickup.is_processing() and not pickup.is_physics_processing(), "A set-down pickup uses no tick.")
	var reject := func(_item: EquipmentItem) -> bool: return false
	_check(not pickup.try_collect(reject) and pickup.can_collect(), "An unsuccessful transfer leaves the pickup available.")
	var equip := Callable(_equipment, "equip")
	var accept := func(item: EquipmentItem) -> bool:
		_check(item == STRAIGHT, "The receiver gets the unchanged equipment definition.")
		_check(not pickup.try_collect(equip), "A reentrant collection is rejected.")
		return equip.call(item)
	_check(pickup.try_collect(accept) and _equipment.call("get_equipped_item", &"right_hand") == STRAIGHT,
		"The normal equipment component can accept a pickup.")
	_check(not pickup.try_collect(equip), "A collected pickup rejects another transfer before deletion.")
	await process_frame
	_check(not is_instance_valid(pickup), "The world entity is freed after a successful transfer.")

	var garment := PICKUP.instantiate()
	garment.definition = MAIL_COAT
	_fixture.add_child(garment)
	_check(not garment.can_collect(), "A skinned garment needs a separate world model.")
	garment.queue_free()
	var dressed_pickup := PICKUP.instantiate()
	dressed_pickup.definition = MAIL_COAT
	dressed_pickup.world_visual = CURVED.visual_scene
	_fixture.add_child(dressed_pickup)
	_check(dressed_pickup.can_collect(), "A garment with a standalone world model is eligible for transfer.")


func _has_extra_simulation(node: Node) -> bool:
	if node is CollisionObject3D or node is Skeleton3D or node.is_processing() or node.is_physics_processing():
		return true
	for child in node.get_children():
		if _has_extra_simulation(child):
			return true
	return false


func _transform_error(a: Transform3D, b: Transform3D) -> float:
	return a.origin.distance_to(b.origin)+a.basis.x.distance_to(b.basis.x)+a.basis.y.distance_to(b.basis.y)+a.basis.z.distance_to(b.basis.z)


func _tap_key(key: Key, hold_ticks: int = 1) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _ticks(hold_ticks if pressed else 2)


func _ticks(count: int) -> void:
	for tick in count:
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
