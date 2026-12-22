extends SceneTree
## Run: godot --headless --path . --script res://tests/humanoid_smoke.gd
## Integration and CPU skin checks; no claim of rendered GPU validation.

const MAIN_SCENE := "res://scenes/main/main.tscn"
const PLAYER_SCENE := "res://actors/player/player.tscn"
const VisualScript = preload("res://actors/humanoid/humanoid_visual.gd")
const SLOT_ACTIONS := {
	&"head": &"toggle_hat",
	&"right_hand": &"toggle_sword",
	&"left_hand": &"toggle_shield",
	&"garment": &"toggle_tunic",
}
const BODY_ACTIONS := [&"move_forward", &"move_backward", &"move_left", &"move_right", &"sprint", &"jump", &"reset_player"]

var _player: CharacterBody3D
var _visual: Node3D
var _equipment: Node
var _skeleton: Skeleton3D
var _tree: AnimationTree
var _camera_rig: Node
var _tunic: MeshInstance3D
var _failures: Array[String] = []
var _checked_vertices: int = 0
var _tunic_blended_vertices: int = 0
var _maximum_rest_error: float = 0.0
var _tunic_deformation: float = 0.0
var _covered_nodes: Array[StringName] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_failures.append("The playable scene could not be loaded.")
		_finish()
		return
	var scene := packed.instantiate()
	scene.get_node("PlayerSave").free()
	scene.get_node("StoryProgress").set("load_on_ready", false)
	root.add_child(scene)
	current_scene = scene
	_player = scene.get_node_or_null("Xizane") as CharacterBody3D
	if _player == null:
		_failures.append("The playable scene has no Xizane body.")
		_finish()
		return
	_visual = _player.get_node_or_null("VisualRoot") as Node3D
	_equipment = _player.get_node_or_null("EquipmentComponent")
	_skeleton = _player.get_node_or_null("VisualRoot/Skeleton3D") as Skeleton3D
	_tree = _player.get_node_or_null("VisualRoot/AnimationTree") as AnimationTree
	_camera_rig = _player.get_node_or_null("CameraRig")
	if _visual == null or _equipment == null or _skeleton == null or _tree == null or _camera_rig == null:
		_failures.append("The player is missing its integrated humanoid, equipment, skeleton, animation tree, or camera.")
		_finish()
		return
	_camera_rig.call("capture_mouse")
	_check(await _wait_for_ground(90), "The modular player settles on the existing course.")
	_check_standing_height()
	_check(_skeleton.get_bone_count() == 18, "The prototype uses its declared 18-bone humanoid rig.")
	_check(_count_type(_player, "Skeleton3D") == 1, "Body and outfit share a single skeleton per actor.")
	_check(_tree.active, "The integrated AnimationTree is active.")
	var animations := _visual.get_node("AnimationPlayer") as AnimationPlayer
	for clip in [&"idle", &"walk", &"run", &"airborne"]:
		_check(animations.has_animation(clip), "The authored animation library includes %s." % clip)
	for slot: StringName in SLOT_ACTIONS:
		_check(_equipment.call("get_equipped_item", slot) != null, "The initial loadout equips %s." % slot)
		_check(InputMap.has_action(SLOT_ACTIONS[slot]), "The equipment action for %s exists." % slot)
	var garment := _equipment.call("get_equipped_visual", &"garment") as Node3D
	if garment != null:
		var garment_meshes := _mesh_nodes(garment)
		if not garment_meshes.is_empty():
			_tunic = garment_meshes[0]
	if _tunic == null:
		_failures.append("The equipped garment has no skinned mesh.")
		_finish()
		return
	var item: Resource = _equipment.call("get_equipped_item", &"garment")
	var region_map: Dictionary = VisualScript.REGION_NODES
	for region: String in item.get("covered_regions"):
		_check(region_map.has(StringName(region)), "Garment coverage names an existing body region.")
		if region_map.has(StringName(region)):
			_covered_nodes.append(region_map[StringName(region)])
	_check_coverage(_visual, true)
	_check_shared_resources()
	for mesh in _mesh_nodes(_visual):
		if mesh.skin != null:
			_check_skin(mesh)
	_check(_checked_vertices > 100, "The skin validation inspects real authored mesh vertices.")
	_check(_tunic_blended_vertices > 0, "The tunic includes vertices influenced by multiple bones.")
	if not _failures.is_empty():
		_finish()
		return
	_check_attachment_bindings()
	await _check_animation_integration()
	await _check_equipment_lifecycle()
	await _check_rejected_replacement()
	await _check_actor_independence()
	print("Humanoid skin checks: vertices=%d, tunic multi-weight vertices=%d, maximum rest error=%.6f m, animated tunic displacement=%.3f m" % [_checked_vertices, _tunic_blended_vertices, _maximum_rest_error, _tunic_deformation])
	_finish()


func _check_shared_resources() -> void:
	var palette := load("res://actors/humanoid/palette.tres") as Material
	var shared_skin: Skin
	var body_regions := _visual.get_node("Skeleton3D/BodyRegions")
	for mesh in _mesh_nodes(_visual):
		for surface in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(surface)
			_check(material != null, "%s has a surface material." % mesh.name)
			if body_regions.is_ancestor_of(mesh):
				_check(material == palette, "%s reuses the common prototype palette." % mesh.name)
			elif material != null:
				_check(not material.resource_path.is_empty() and load(material.resource_path) == material, "%s reuses its external equipment material resource." % mesh.name)
		if mesh.skin != null:
			if shared_skin == null:
				shared_skin = mesh.skin
			_check(mesh.skin == shared_skin, "%s reuses the exact common humanoid Skin resource." % mesh.name)
	_check(_tunic.skin == shared_skin, "Body regions and the equipped tunic share their immutable Skin resource.")


func _check_skin(mesh: MeshInstance3D) -> void:
	_check(mesh.get_node_or_null(mesh.skeleton) == _skeleton, "%s resolves the actor's existing skeleton." % mesh.name)
	var skin := mesh.skin
	_check(skin.get_bind_count() == _skeleton.get_bone_count(), "%s has the full rig's bind palette." % mesh.name)
	var bind_bones: Array[int] = []
	for bind in range(skin.get_bind_count()):
		var bone := _bind_bone(skin, bind, _skeleton)
		bind_bones.append(bone)
		_check(bone >= 0 and bone < _skeleton.get_bone_count(), "%s bind %d resolves a real rig bone." % [mesh.name, bind])
		_check(absf(skin.get_bind_pose(bind).basis.determinant()) > 0.0001, "%s bind %d is invertible." % [mesh.name, bind])
	var mesh_to_skeleton := _skeleton.global_transform.affine_inverse() * mesh.global_transform
	for surface in range(mesh.mesh.get_surface_count()):
		var arrays := mesh.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var influences := 8 if mesh.mesh.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
		if bones.size() != vertices.size() * influences or weights.size() != bones.size():
			_failures.append("%s has incompatible vertex/bone/weight array sizes." % mesh.name)
			continue
		var valid_weights := true
		var valid_indices := true
		var finite_positions := true
		for vertex_index in range(vertices.size()):
			var total_weight := 0.0
			var positive_weights := 0
			var rest_position := Vector3.ZERO
			for influence in range(influences):
				var entry := vertex_index * influences + influence
				var weight := weights[entry]
				if not is_finite(weight) or weight < 0.0:
					valid_weights = false
					continue
				total_weight += weight
				if weight <= 0.0:
					continue
				positive_weights += 1
				var bind := bones[entry]
				if bind < 0 or bind >= bind_bones.size() or bind_bones[bind] < 0:
					valid_indices = false
					continue
				var rest_transform := _skeleton.get_bone_global_rest(bind_bones[bind]) * skin.get_bind_pose(bind)
				rest_position += (rest_transform * vertices[vertex_index]) * weight
			valid_weights = valid_weights and absf(total_weight - 1.0) < 0.0001
			finite_positions = finite_positions and rest_position.is_finite()
			_maximum_rest_error = maxf(_maximum_rest_error, rest_position.distance_to(mesh_to_skeleton * vertices[vertex_index]))
			_checked_vertices += 1
			if mesh == _tunic and positive_weights > 1:
				_tunic_blended_vertices += 1
		_check(valid_indices, "%s vertex indices stay within the skin palette." % mesh.name)
		_check(valid_weights, "%s weights are finite, nonnegative, and normalized." % mesh.name)
		_check(finite_positions, "%s reconstructs finite rest positions." % mesh.name)
	_check(_maximum_rest_error < 0.001, "%s inverse binds reconstruct the authored rest geometry without an offset." % mesh.name)


func _check_attachment_bindings() -> void:
	var slots := {&"head": "head", &"right_hand": "right_hand", &"left_hand": "left_hand"}
	for slot: StringName in slots:
		var socket := _visual.call("get_equipment_socket", slot) as BoneAttachment3D
		_check(socket != null, "%s uses a rigid bone attachment." % slot)
		if socket == null:
			continue
		_check(socket.get_skeleton() == _skeleton and not socket.override_pose, "%s follows the shared skeleton without overriding its pose." % slot)
		_check(socket.bone_name == slots[slot], "%s attaches to the intended bone." % slot)
		var expected := _skeleton.global_transform * _skeleton.get_bone_global_pose(socket.bone_idx)
		_check(_transform_error(socket.global_transform, expected) < 0.005, "%s socket matches the current bone pose." % slot)


func _check_animation_integration() -> void:
	await _reset_fixture()
	var thigh := _skeleton.find_bone("left_thigh")
	var idle_rotation := _skeleton.get_bone_pose_rotation(thigh)
	var idle_tunic := _skin_positions(_tunic)
	var hand_socket := _visual.call("get_equipment_socket", &"right_hand") as BoneAttachment3D
	var initial_hand := hand_socket.transform
	var max_thigh_change := 0.0
	var max_hand_change := 0.0
	Input.action_press(&"move_forward")
	for tick in range(36):
		await _physics_ticks(1)
		max_thigh_change = maxf(max_thigh_change, idle_rotation.angle_to(_skeleton.get_bone_pose_rotation(thigh)))
		max_hand_change = maxf(max_hand_change, _transform_error(initial_hand, hand_socket.transform))
		if tick % 6 == 0:
			var animated := _skin_positions(_tunic)
			for vertex in range(animated.size()):
				_check(animated[vertex].is_finite() and animated[vertex].length() < 10.0, "Animated tunic positions remain finite and bounded.")
				_tunic_deformation = maxf(_tunic_deformation, idle_tunic[vertex].distance_to(animated[vertex]))
	var walking_speed: float = _visual.get("current_horizontal_speed")
	var walking_blend: float = _tree.get("parameters/Locomotion/blend_position")
	_check(walking_speed > 2.5 and walking_blend > 2.0, "Real walking speed reaches the locomotion blend.")
	_check(max_thigh_change > 0.1, "Walking changes a leg's actual skeletal pose.")
	_check(max_hand_change > 0.05, "Rigid hand equipment follows an animated bone.")
	_check(_tunic_deformation > 0.02, "The equipped tunic actually deforms with animation.")
	_check_attachment_bindings()
	Input.action_press(&"sprint")
	await _physics_ticks(36)
	var running_speed: float = _visual.get("current_horizontal_speed")
	var running_blend: float = _tree.get("parameters/Locomotion/blend_position")
	_check(running_speed > walking_speed + 1.0 and running_blend > walking_blend + 0.8, "Running advances the blend beyond the walking range.")
	_release_actions()
	await _reset_fixture()
	_player.global_position = Vector3(-9.0, 0.1, -21.0)
	_player.velocity = Vector3.ZERO
	await _physics_ticks(6)
	Input.action_press(&"move_forward")
	await _physics_ticks(100)
	_check(_player.is_on_wall(), "The wall-idle scenario reaches a real course wall while input remains pressed.")
	_check(float(_visual.get("current_horizontal_speed")) < 0.05, "A blocked actor reports negligible traveled speed to animation.")
	_check(float(_tree.get("parameters/Locomotion/blend_position")) < 0.15, "Held movement into a wall settles the animation back to idle.")
	_release_actions()
	await _reset_fixture()
	Input.action_press(&"jump")
	await _physics_ticks(9)
	Input.action_release(&"jump")
	_check(not _player.is_on_floor() and not bool(_visual.get("is_grounded")), "A real jump reaches the visual's airborne state.")
	_check(float(_tree.get("parameters/AirBlend/blend_amount")) > 0.5, "A real jump blends to the authored airborne pose.")
	print("Humanoid motion: walk=%.2f m/s, run=%.2f m/s, maximum leg rotation change=%.3f rad" % [walking_speed, running_speed, max_thigh_change])
	await _reset_fixture()


func _check_equipment_lifecycle() -> void:
	_check_grips(_visual, false, false)
	var baseline_nodes := _count_nodes(_player)
	var baseline_bodies := _count_type(_player, "PhysicsBody3D")
	_check(baseline_bodies == 1, "Equipped clothing and weapons add no separate physics bodies.")
	_check(not _equipment.is_processing() and not _equipment.is_physics_processing(), "Equipment changes are event-driven rather than a per-frame component loop.")
	for cycle in range(3):
		for slot: StringName in SLOT_ACTIONS:
			var previous := _equipment.call("get_equipped_visual", slot) as Node3D
			var previous_reference: WeakRef = weakref(previous)
			await _tap_action(SLOT_ACTIONS[slot])
			_check(_equipment.call("get_equipped_item", slot) == null, "Input removes %s on toggle cycle %d." % [slot, cycle])
			_check_grips(_visual, slot == &"left_hand", slot == &"right_hand")
			_check(_equipment.call("get_equipped_visual", slot) == null and previous_reference.get_ref() == null, "Removing %s releases its scene instance." % slot)
			if slot == &"garment":
				_check_coverage(_visual, false)
			await _tap_action(SLOT_ACTIONS[slot])
			var equipped := _equipment.call("get_equipped_visual", slot) as Node3D
			_check(equipped != null, "Input restores %s on toggle cycle %d." % [slot, cycle])
			_check_grips(_visual, false, false)
			var socket := _visual.call("get_equipment_socket", slot) as Node3D
			_check(socket.get_child_count() == 1, "The %s socket contains exactly one equipped visual." % slot)
			_check(not _has_per_frame_script(equipped), "%s adds no per-item processing loop." % slot)
			if slot == &"garment":
				_check_coverage(_visual, true)
			_check(_count_nodes(_player) == baseline_nodes, "Repeated equipment toggles preserve the actor node count.")
			_check(_count_type(_player, "PhysicsBody3D") == baseline_bodies, "Repeated equipment toggles preserve the physics body count.")
	_camera_rig.call("release_mouse")
	var kept_hat := _equipment.call("get_equipped_visual", &"head") as Node3D
	await _tap_action(&"toggle_hat")
	_check(_equipment.call("get_equipped_visual", &"head") == kept_hat, "Equipment input is ignored while the cursor is released.")
	_camera_rig.call("capture_mouse")


func _check_grips(visual: Node3D, left_free: bool, right_free: bool) -> void:
	var hands := visual.get_node("Skeleton3D/BodyRegions/Hands") as MeshInstance3D
	var left := hands.find_blend_shape_by_name(&"RelaxLeft")
	var right := hands.find_blend_shape_by_name(&"RelaxRight")
	_check(left >= 0 and right >= 0, "Both hand poses exist on the player mesh.")
	if left >= 0 and right >= 0:
		_check(hands.get_blend_shape_value(left) == float(left_free), "Only an empty left hand relaxes.")
		_check(hands.get_blend_shape_value(right) == float(right_free), "Only an empty right hand relaxes.")


func _check_rejected_replacement() -> void:
	var previous_item: Resource = _equipment.call("get_equipped_item", &"garment")
	var previous_visual := _equipment.call("get_equipped_visual", &"garment") as Node3D
	var definition_script := load("res://items/equipment_item.gd") as Script
	var invalid: Resource = definition_script.new()
	invalid.set("item_id", &"test_invalid_garment")
	invalid.set("slot", &"garment")
	_check(not bool(_equipment.call("equip", invalid)), "An item with no visual scene is rejected.")
	var incompatible := Node3D.new()
	incompatible.name = "IncompatibleGarment"
	var incompatible_scene := PackedScene.new()
	_check(incompatible_scene.pack(incompatible) == OK, "The incompatible replacement fixture can be packed.")
	incompatible.free()
	invalid.set("visual_scene", incompatible_scene)
	invalid.set("slot", &"invalid_slot")
	_check(not bool(_equipment.call("equip", invalid)), "An unrecognized equipment slot is rejected.")
	invalid.set("slot", &"garment")
	_check(not bool(_equipment.call("equip", invalid)), "A garment without the compatible skin contract is rejected.")
	await _physics_ticks(2)
	_check(_equipment.call("get_equipped_item", &"garment") == previous_item, "Rejected replacement preserves the equipped item definition.")
	_check(_equipment.call("get_equipped_visual", &"garment") == previous_visual and is_instance_valid(previous_visual), "Rejected replacement preserves the existing garment instance.")
	var socket := _visual.call("get_equipment_socket", &"garment") as Node3D
	_check(socket.get_child_count() == 1, "Rejected replacement leaves no extra child in the garment socket.")
	_check_coverage(_visual, true)


func _check_actor_independence() -> void:
	var second := (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterBody3D
	second.position = Vector3(-6.0, 0.1, 10.0)
	current_scene.add_child(second)
	second.set_physics_process(false)
	second.get_node("CameraRig").set_physics_process(false)
	(second.get_node("CameraRig/Pitch/SpringArm3D/Camera3D") as Camera3D).current = false
	(_player.get_node("CameraRig/Pitch/SpringArm3D/Camera3D") as Camera3D).current = true
	var second_visual := second.get_node("VisualRoot") as Node3D
	var second_equipment := second.get_node("EquipmentComponent")
	second_equipment.call("unequip", &"right_hand")
	second_equipment.call("unequip", &"left_hand")
	_check_grips(second_visual, true, true)
	_check_grips(_visual, false, false)
	var first_definition: Resource = _equipment.call("get_equipped_item", &"garment")
	var second_definition: Resource = second_equipment.call("get_equipped_item", &"garment")
	var saved_coverage: PackedStringArray = first_definition.get("covered_regions").duplicate()
	_check(first_definition == second_definition, "Actors share the immutable outfit definition resource.")
	_check(_equipment.call("get_equipped_visual", &"garment") != second_equipment.call("get_equipped_visual", &"garment"), "Actors own separate equipped scene instances.")
	_equipment.call("unequip", &"garment")
	await _physics_ticks(2)
	_check_coverage(_visual, false)
	_check_coverage(second_visual, true)
	_check(second_equipment.call("get_equipped_item", &"garment") == second_definition, "One actor's outfit removal leaves the other actor equipped.")
	_check(first_definition.get("covered_regions") == saved_coverage, "Equipping and removing clothing does not mutate shared coverage metadata.")
	_equipment.call("equip", first_definition)
	var first_blend: float = _tree.get("parameters/Locomotion/blend_position")
	for _tick in range(30):
		second_visual.call("set_motion_state", 5.5, true, 0.0, 1.0 / 60.0)
	var second_tree := second_visual.get_node("AnimationTree") as AnimationTree
	_check(float(second_tree.get("parameters/Locomotion/blend_position")) > 4.5, "The second actor can advance its own running animation.")
	_check(absf(float(_tree.get("parameters/Locomotion/blend_position")) - first_blend) < 0.001, "One actor's animation parameters do not mutate another actor's tree.")
	second.queue_free()
	await _physics_ticks(2)


func _check_standing_height() -> void:
	var soles := INF
	var crown := -INF
	for vertex in _skin_positions(_skeleton.get_node("BodyRegions/Feet")):
		soles = minf(soles, _skeleton.to_global(vertex).y)
	for vertex in _skin_positions(_skeleton.get_node("BodyRegions/Head")):
		crown = maxf(crown, _skeleton.to_global(vertex).y)
	_check(absf(crown - soles - 1.75) < 0.005, "Xizane stands 1.75 m tall without headgear.")
	for path in ["CollisionShape3D", "BodyHurtbox/CollisionShape3D"]:
		var collider := _player.get_node(path) as CollisionShape3D
		var half_height := (collider.shape as CapsuleShape3D).height * 0.5
		_check(absf(collider.to_global(Vector3.DOWN * half_height).y - soles) < 0.005
			and absf(collider.to_global(Vector3.UP * half_height).y - crown) < 0.005,
			"%s spans the standing body from soles to crown." % path)


func _check_coverage(visual: Node3D, covered: bool) -> void:
	for region in _covered_nodes:
		var mesh := visual.get_node("Skeleton3D/BodyRegions/%s" % region) as MeshInstance3D
		_check(mesh.visible != covered, "%s visibility matches tunic coverage." % region)
	var head := visual.get_node("Skeleton3D/BodyRegions/Head") as MeshInstance3D
	_check(head.visible, "The tunic leaves the uncovered head visible.")


func _skin_positions(mesh: MeshInstance3D) -> PackedVector3Array:
	var positions := PackedVector3Array()
	var skin := mesh.skin
	for surface in range(mesh.mesh.get_surface_count()):
		var arrays := mesh.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var influences := 8 if mesh.mesh.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
		for vertex_index in range(vertices.size()):
			var position := Vector3.ZERO
			for influence in range(influences):
				var entry := vertex_index * influences + influence
				if weights[entry] <= 0.0:
					continue
				var bind := bones[entry]
				var bone := _bind_bone(skin, bind, _skeleton)
				position += (_skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(bind) * vertices[vertex_index]) * weights[entry]
			positions.append(position)
	return positions


func _bind_bone(skin: Skin, bind: int, skeleton: Skeleton3D) -> int:
	var name := skin.get_bind_name(bind)
	return skeleton.find_bone(name) if not name.is_empty() else skin.get_bind_bone(bind)


func _mesh_nodes(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		found.append(node)
	for child in node.get_children():
		found.append_array(_mesh_nodes(child))
	return found


func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total


func _count_type(node: Node, type_name: String) -> int:
	var total := 1 if node.is_class(type_name) else 0
	for child in node.get_children():
		total += _count_type(child, type_name)
	return total


func _has_per_frame_script(node: Node) -> bool:
	if node.is_processing() or node.is_physics_processing():
		return true
	for child in node.get_children():
		if _has_per_frame_script(child):
			return true
	return false


func _transform_error(a: Transform3D, b: Transform3D) -> float:
	return a.origin.distance_to(b.origin) + a.basis.x.distance_to(b.basis.x) + a.basis.y.distance_to(b.basis.y) + a.basis.z.distance_to(b.basis.z)


func _tap_action(action: StringName) -> void:
	Input.action_press(action)
	await _physics_ticks(1)
	Input.action_release(action)
	await _physics_ticks(2)


func _reset_fixture() -> void:
	_release_actions()
	_player.call("reset_to_spawn")
	_camera_rig.call("capture_mouse")
	await _physics_ticks(4)
	_check(await _wait_for_ground(90), "The animation scenario resets to grounded spawn.")


func _wait_for_ground(maximum: int) -> bool:
	for _tick in range(maximum):
		await _physics_ticks(1)
		if _player.is_on_floor():
			return true
	return false


func _physics_ticks(count: int) -> void:
	for _tick in range(count):
		await physics_frame
		await process_frame


func _release_actions() -> void:
	for action in BODY_ACTIONS:
		Input.action_release(action)
	for action in SLOT_ACTIONS.values():
		Input.action_release(action)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish() -> void:
	_release_actions()
	if _failures.is_empty():
		print("PASS: humanoid integration smoke (shared rig, bind/weight data, deformation, locomotion, wall idle, airborne, attachments, coverage, equipment lifecycle, actor independence).")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
		quit(1)
