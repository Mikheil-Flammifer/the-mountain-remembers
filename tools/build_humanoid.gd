extends SceneTree
## Offline authoring source for the small rig/outfit demonstration.
## Run: godot --headless --path . --script res://tools/build_humanoid.gd
## Generated text scenes are committed. The game never runs this builder.

const OUTPUT := "res://actors/humanoid/"
const RIG_ID := &"mountain_humanoid_v1"
const BONE_NAMES: Array[StringName] = [
	&"root", &"pelvis", &"spine", &"chest", &"neck", &"head",
	&"left_upper_arm", &"left_forearm", &"left_hand",
	&"right_upper_arm", &"right_forearm", &"right_hand",
	&"left_thigh", &"left_shin", &"left_foot",
	&"right_thigh", &"right_shin", &"right_foot",
]
const PARENTS: Array[int] = [-1, 0, 1, 2, 3, 4, 3, 6, 7, 3, 9, 10, 1, 12, 13, 1, 15, 16]
const REST_POSITIONS: Array[Vector3] = [
	Vector3(0, 0, 0), Vector3(0, 0.94, 0), Vector3(0, 1.10, 0),
	Vector3(0, 1.32, 0), Vector3(0, 1.47, 0), Vector3(0, 1.57, 0),
	Vector3(-0.215, 1.37, 0), Vector3(-0.30, 1.17, 0), Vector3(-0.345, 0.98, 0),
	Vector3(0.215, 1.37, 0), Vector3(0.30, 1.17, 0), Vector3(0.345, 0.98, 0),
	Vector3(-0.105, 0.94, 0), Vector3(-0.11, 0.51, 0), Vector3(-0.11, 0.12, 0),
	Vector3(0.105, 0.94, 0), Vector3(0.11, 0.51, 0), Vector3(0.11, 0.12, 0),
]
const SKIN_COLOR := Color("ae8168")
const LINEN := Color("aaa38b")
const SLATE := Color("52676a")
const EARTH := Color("655b49")
const LEATHER := Color("4b3930")
const HAIR := Color("342c29")
const IRON := Color("78838a")
const BRASS := Color("a88b50")

var _material: StandardMaterial3D
var _skin: Skin
var _triangle_total: int = 0


class MeshBuilder extends RefCounted:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	var skinned: bool = true

	func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color, wa: Dictionary, wb: Dictionary, wc: Dictionary) -> void:
		var normal := (c - a).cross(b - a).normalized()
		for item in [[a, wa], [b, wb], [c, wc]]:
			indices.append(vertices.size())
			vertices.append(item[0])
			normals.append(normal)
			colors.append(color)
			if skinned:
				var weight_map: Dictionary = item[1]
				var bone_keys: Array = weight_map.keys()
				assert(bone_keys.size() <= 4)
				for influence in 4:
					bones.append(int(bone_keys[influence]) if influence < bone_keys.size() else 0)
					weights.append(float(weight_map[bone_keys[influence]]) if influence < bone_keys.size() else 0.0)

	# Rings are [center, Vector2(x_radius,z_radius), weights], ordered bottom to top.
	func loft(rings: Array, color: Color, sides: int = 8, caps: bool = true, xform: Transform3D = Transform3D.IDENTITY) -> void:
		for ring_index in rings.size() - 1:
			var lower: Array = rings[ring_index]
			var upper: Array = rings[ring_index + 1]
			for side in sides:
				var t0 := TAU * float(side) / float(sides) + PI / float(sides)
				var t1 := TAU * float(side + 1) / float(sides) + PI / float(sides)
				var a: Vector3 = xform * (lower[0] + Vector3(cos(t0) * lower[1].x, 0, sin(t0) * lower[1].y))
				var b: Vector3 = xform * (lower[0] + Vector3(cos(t1) * lower[1].x, 0, sin(t1) * lower[1].y))
				var c: Vector3 = xform * (upper[0] + Vector3(cos(t1) * upper[1].x, 0, sin(t1) * upper[1].y))
				var d: Vector3 = xform * (upper[0] + Vector3(cos(t0) * upper[1].x, 0, sin(t0) * upper[1].y))
				triangle(a, b, c, color, lower[2], lower[2], upper[2])
				triangle(a, c, d, color, lower[2], upper[2], upper[2])
		if not caps:
			return
		for cap in [0, rings.size() - 1]:
			var ring: Array = rings[cap]
			for side in sides:
				var t0 := TAU * float(side) / float(sides) + PI / float(sides)
				var t1 := TAU * float(side + 1) / float(sides) + PI / float(sides)
				var a: Vector3 = xform * (ring[0] + Vector3(cos(t0) * ring[1].x, 0, sin(t0) * ring[1].y))
				var b: Vector3 = xform * (ring[0] + Vector3(cos(t1) * ring[1].x, 0, sin(t1) * ring[1].y))
				if cap == 0:
					triangle(xform * ring[0], b, a, color, ring[2], ring[2], ring[2])
				else:
					triangle(xform * ring[0], a, b, color, ring[2], ring[2], ring[2])

	func box(center: Vector3, size: Vector3, color: Color, weight_map: Dictionary, xform: Transform3D = Transform3D.IDENTITY) -> void:
		var corners: Array[Vector3] = []
		for p in [Vector3(-1,-1,-1), Vector3(1,-1,-1), Vector3(1,1,-1), Vector3(-1,1,-1),
				Vector3(-1,-1,1), Vector3(1,-1,1), Vector3(1,1,1), Vector3(-1,1,1)]:
			corners.append(xform * (center + p * size * 0.5))
		for quad in [[0,1,2,3], [5,4,7,6], [4,0,3,7], [1,5,6,2], [3,2,6,7], [4,5,1,0]]:
			triangle(corners[quad[0]], corners[quad[1]], corners[quad[2]], color, weight_map, weight_map, weight_map)
			triangle(corners[quad[0]], corners[quad[2]], corners[quad[3]], color, weight_map, weight_map, weight_map)

	func finish(material: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		if skinned:
			arrays[Mesh.ARRAY_BONES] = bones
			arrays[Mesh.ARRAY_WEIGHTS] = weights
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, material)
		return mesh


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT + "equipment"))
	_material = StandardMaterial3D.new()
	_material.resource_name = "Shared matte vertex palette"
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.92
	_material.metallic = 0.0
	var material_error := ResourceSaver.save(_material, OUTPUT + "palette.tres", ResourceSaver.FLAG_CHANGE_PATH)
	assert(material_error == OK, "Failed to save the shared palette.")
	_material = load(OUTPUT + "palette.tres") as StandardMaterial3D
	_skin = Skin.new()
	_skin.resource_name = "Mountain humanoid v1 named inverse binds"
	for index in BONE_NAMES.size():
		_skin.add_named_bind(BONE_NAMES[index], Transform3D(Basis.IDENTITY, -REST_POSITIONS[index]))
	var skin_error := ResourceSaver.save(_skin, OUTPUT + "humanoid_skin.tres", ResourceSaver.FLAG_CHANGE_PATH)
	assert(skin_error == OK, "Failed to save the shared skin.")
	_skin = load(OUTPUT + "humanoid_skin.tres") as Skin
	var visual := _build_humanoid()
	_save_scene(visual, OUTPUT + "humanoid_visual.tscn")
	_save_scene(_build_tunic(), OUTPUT + "equipment/tunic.tscn")
	_save_scene(_build_hat(), OUTPUT + "equipment/hat.tscn")
	_save_scene(_build_sword(), OUTPUT + "equipment/sword.tscn")
	_save_scene(_build_shield(), OUTPUT + "equipment/shield.tscn")
	print("Built humanoid + 4 equipment scenes. Total source triangles (all regions/items): %d" % _triangle_total)
	quit()


func _build_humanoid() -> Node3D:
	var visual := Node3D.new()
	visual.name = "HumanoidVisual"
	visual.set_script(load(OUTPUT + "humanoid_visual.gd"))
	visual.set_meta("rig_id", RIG_ID)
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	_add(visual, skeleton, visual)
	for index in BONE_NAMES.size():
		skeleton.add_bone(BONE_NAMES[index])
		skeleton.set_bone_parent(index, PARENTS[index])
		var offset := REST_POSITIONS[index]
		if PARENTS[index] >= 0:
			offset -= REST_POSITIONS[PARENTS[index]]
		skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, offset))
	skeleton.reset_bone_poses()
	var regions := Node3D.new()
	regions.name = "BodyRegions"
	_add(skeleton, regions, visual)
	_build_body(regions, visual)
	for entry in [["HeadSocket", "head"], ["RightHandSocket", "right_hand"], ["LeftHandSocket", "left_hand"]]:
		var socket := BoneAttachment3D.new()
		socket.name = entry[0]
		socket.bone_name = entry[1]
		_add(skeleton, socket, visual)
	var garment_socket := Node3D.new()
	garment_socket.name = "GarmentSocket"
	_add(visual, garment_socket, visual)
	_build_animation(visual)
	return visual


func _build_body(regions: Node3D, visual: Node3D) -> void:
	var mesh := MeshBuilder.new()
	mesh.loft([_r(0,1.43,.067,.065,{4:1.0}), _r(0,1.57,.065,.06,{4:0.25,5:0.75})], SKIN_COLOR)
	mesh.loft([_r(0,1.51,.075,.073,{5:1.0}), _r(0,1.58,.113,.099,{5:1.0}),
		_r(0,1.68,.108,.10,{5:1.0}), _r(0,1.74,.076,.078,{5:1.0})], SKIN_COLOR)
	mesh.loft([_r(0,1.69,.109,.101,{5:1.0}), _r(0,1.75,.079,.081,{5:1.0})], HAIR)
	mesh.box(Vector3(0,1.615,-.104), Vector3(.036,.059,.055), SKIN_COLOR.darkened(.08), {5:1.0})
	for side in [-1,1]:
		mesh.box(Vector3(side * .112,1.616,0), Vector3(.025,.059,.041), SKIN_COLOR, {5:1.0})
		mesh.box(Vector3(side * .043,1.644,-.093), Vector3(.019,.012,.012), HAIR, {5:1.0})
	_mesh_node("Head", mesh, regions, visual, true)

	mesh = MeshBuilder.new()
	mesh.loft([_r(0,.87,.183,.109,{1:1.0}), _r(0,1.01,.17,.11,{1:.55,2:.45}),
		_r(0,1.21,.20,.12,{2:.6,3:.4}), _r(0,1.36,.221,.105,{3:1.0}),
		_r(0,1.43,.086,.076,{3:.7,4:.3})], LINEN)
	_mesh_node("Torso", mesh, regions, visual, true)

	mesh = MeshBuilder.new()
	for side in [-1,1]:
		var arm := 6 if side == -1 else 9
		mesh.loft([_r(side*.30,1.155,.061,.06,{arm:.35,arm+1:.65}),
			_r(side*.27,1.255,.068,.065,{arm:.9,arm+1:.1}),
			_r(side*.215,1.385,.078,.079,{3:.3,arm:.7})], LINEN)
	_mesh_node("UpperArms", mesh, regions, visual, true)

	mesh = MeshBuilder.new()
	for side in [-1,1]:
		var arm := 6 if side == -1 else 9
		mesh.loft([_r(side*.345,.98,.043,.045,{arm+1:.45,arm+2:.55}),
			_r(side*.325,1.07,.054,.055,{arm+1:1.0}),
			_r(side*.30,1.17,.061,.06,{arm:.35,arm+1:.65})], SKIN_COLOR)
	_mesh_node("Forearms", mesh, regions, visual, true)

	mesh = MeshBuilder.new()
	for side in [-1,1]:
		var hand := 8 if side == -1 else 11
		mesh.loft([_r(side*.351,.886,.044,.033,{hand:1.0}),
			_r(side*.35,.941,.053,.04,{hand:1.0}), _r(side*.345,.991,.045,.043,{hand:1.0})], SKIN_COLOR)
	_mesh_node("Hands", mesh, regions, visual, true)

	mesh = MeshBuilder.new()
	for side in [-1,1]:
		var thigh := 12 if side == -1 else 15
		mesh.loft([_r(side*.109,.65,.086,.09,{thigh:1.0}),
			_r(side*.105,.88,.091,.108,{1:.2,thigh:.8}),
			_r(side*.105,.98,.089,.101,{1:.65,thigh:.35})], EARTH)
	_mesh_node("UpperLegs", mesh, regions, visual, true)

	mesh = MeshBuilder.new()
	for side in [-1,1]:
		var shin := 13 if side == -1 else 16
		mesh.loft([_r(side*.11,.15,.049,.052,{shin:.7,shin+1:.3}),
			_r(side*.11,.33,.063,.064,{shin:1.0}),
			_r(side*.11,.51,.072,.075,{shin-1:.4,shin:.6}),
			_r(side*.109,.67,.086,.09,{shin-1:1.0})], EARTH)
	_mesh_node("LowerLegs", mesh, regions, visual, true)

	mesh = MeshBuilder.new()
	for side in [-1,1]:
		var foot := 14 if side == -1 else 17
		mesh.loft([[Vector3(side*.11,.0,-.06),Vector2(.068,.155),{foot:1.0}],
			[Vector3(side*.11,.085,-.055),Vector2(.07,.15),{foot:1.0}],
			_r(side*.11,.155,.063,.075,{foot:1.0}),
			_r(side*.11,.27,.062,.062,{foot-1:.45,foot:.55})], LEATHER)
	_mesh_node("Feet", mesh, regions, visual, true)


func _build_tunic() -> Node3D:
	var item := Node3D.new()
	item.name = "Tunic"
	item.set_meta("compatible_rig", RIG_ID)
	var mesh := MeshBuilder.new()
	# Lower left/right panels follow their own thigh. Blending opposite thighs
	# at the hem would cancel the swing and let the moving knee pierce the cloth.
	var ring_data := [
		[.60,.246,.143], [.82,.221,.139], [1.015,.192,.137],
		[1.20,.215,.142], [1.36,.241,.129], [1.44,.094,.087],
	]
	var sides := 12
	for r in ring_data.size() - 1:
		for side in sides:
			var angle0 := TAU * float(side) / sides + PI / sides
			var angle1 := TAU * float(side + 1) / sides + PI / sides
			var points: Array[Vector3] = []
			for index in [r,r,r+1,r+1]:
				var a := angle0 if points.size() in [0,3] else angle1
				points.append(Vector3(cos(a)*ring_data[index][1], ring_data[index][0], sin(a)*ring_data[index][2]))
			mesh.triangle(points[0],points[1],points[2],SLATE,_cloth_weights(points[0]),_cloth_weights(points[1]),_cloth_weights(points[2]))
			mesh.triangle(points[0],points[2],points[3],SLATE,_cloth_weights(points[0]),_cloth_weights(points[2]),_cloth_weights(points[3]))
	for side in [-1,1]:
		var arm := 6 if side == -1 else 9
		mesh.loft([_r(side*.308,1.12,.078,.077,{arm:.2,arm+1:.8}),
			_r(side*.273,1.26,.087,.084,{arm:.9,arm+1:.1}),
			_r(side*.216,1.397,.097,.096,{3:.3,arm:.7})],SLATE)
		mesh.loft([_r(side*.308,1.115,.079,.078,{arm:.2,arm+1:.8}),
			_r(side*.304,1.151,.08,.079,{arm:.35,arm+1:.65})],LINEN.darkened(.08))
	mesh.loft([_r(0,.988,.203,.145,{1:.6,2:.4}),_r(0,1.055,.201,.147,{1:.35,2:.65})],LEATHER,12)
	mesh.box(Vector3(0,1.023,-.145),Vector3(.057,.057,.012),BRASS,{1:.5,2:.5})
	_mesh_node("TunicMesh", mesh, item, item, true)
	return item


func _cloth_weights(point: Vector3) -> Dictionary:
	if point.y < .9:
		var thigh_weight := lerpf(1.0,.30,inverse_lerp(.60,.9,point.y))
		var thigh := 12 if point.x < 0.0 else 15
		return {1:1.0-thigh_weight,thigh:thigh_weight}
	if point.y < 1.08:
		return {1:.55,2:.45}
	if point.y < 1.3:
		return {2:.55,3:.45}
	return {3:.85,4:.15}


func _build_hat() -> Node3D:
	# HeadSocket origin is the head bone (rest Y=1.57 m); +Y points up.
	var item := Node3D.new()
	item.name = "Hat"
	var mesh := MeshBuilder.new()
	mesh.skinned = false
	mesh.loft([_r(0,.135,.152,.143,{}),_r(0,.165,.152,.143,{})],LEATHER,12)
	mesh.loft([_r(0,.16,.119,.112,{}),_r(0,.265,.103,.101,{}),_r(0,.285,.078,.077,{})],EARTH,12)
	mesh.loft([_r(0,.166,.121,.114,{}),_r(0,.198,.116,.111,{})],LEATHER,12)
	_mesh_node("HatMesh",mesh,item,item,false)
	return item


func _build_sword() -> Node3D:
	# HandSocket origin is the grip center. Blade extends along local -Y.
	var item := Node3D.new()
	item.name = "Sword"
	var mesh := MeshBuilder.new()
	mesh.skinned = false
	mesh.loft([_r(0,-.84,.001,.001,{}),_r(0,-.71,.028,.010,{}),
		_r(0,-.10,.032,.012,{})],IRON,4)
	mesh.box(Vector3(0,-.075,0),Vector3(.21,.026,.04),IRON.darkened(.12),{})
	mesh.loft([_r(0,-.057,.022,.022,{}),_r(0,.08,.022,.022,{})],LEATHER,8)
	mesh.loft([_r(0,.078,.032,.03,{}),_r(0,.113,.027,.026,{})],IRON,8)
	_mesh_node("SwordMesh",mesh,item,item,false)
	return item


func _build_shield() -> Node3D:
	# LeftHandSocket origin is the grip. The shield face points along local -X.
	var item := Node3D.new()
	item.name = "Shield"
	var mesh := MeshBuilder.new()
	mesh.skinned = false
	var rotation := Transform3D(Basis(Vector3.FORWARD, -PI / 2.0),Vector3(-.065,.02,0))
	mesh.loft([_r(0,-.018,.267,.267,{}),_r(0,.020,.267,.267,{})],LEATHER,16,true,rotation)
	mesh.loft([_r(0,.021,.243,.243,{}),_r(0,.028,.243,.243,{})],Color("817259"),16,true,rotation)
	mesh.loft([_r(0,.029,.074,.074,{}),_r(0,.071,.047,.047,{}),_r(0,.083,.013,.013,{})],IRON,12,true,rotation)
	_mesh_node("ShieldMesh",mesh,item,item,false)
	return item


func _build_animation(visual: Node3D) -> void:
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	var library := AnimationLibrary.new()
	for name in [&"RESET",&"idle",&"walk",&"run",&"airborne"]:
		library.add_animation(name,_animation_clip(name))
	player.add_animation_library(&"",library)
	_add(visual,player,visual)
	var blend_tree := AnimationNodeBlendTree.new()
	var locomotion := AnimationNodeBlendSpace1D.new()
	locomotion.min_space = 0.0
	locomotion.max_space = 5.5
	locomotion.value_label = "Actual horizontal speed (m/s)"
	locomotion.sync_mode = AnimationNodeBlendSpace1D.SYNC_MODE_CYCLIC_MUTABLE
	for entry in [[&"idle",0.0],[&"walk",3.2],[&"run",5.5]]:
		var clip := AnimationNodeAnimation.new()
		clip.animation = entry[0]
		locomotion.add_blend_point(clip,entry[1],-1,entry[0])
	blend_tree.add_node(&"Locomotion",locomotion,Vector2(-650,0))
	blend_tree.add_node(&"GaitSpeed",AnimationNodeTimeScale.new(),Vector2(-400,0))
	var airborne := AnimationNodeAnimation.new()
	airborne.animation = &"airborne"
	blend_tree.add_node(&"Airborne",airborne,Vector2(-400,180))
	blend_tree.add_node(&"AirBlend",AnimationNodeBlend2.new(),Vector2(-150,0))
	blend_tree.add_node(&"ResetSeek",AnimationNodeTimeSeek.new(),Vector2(60,0))
	blend_tree.connect_node(&"GaitSpeed",0,&"Locomotion")
	blend_tree.connect_node(&"AirBlend",0,&"GaitSpeed")
	blend_tree.connect_node(&"AirBlend",1,&"Airborne")
	blend_tree.connect_node(&"ResetSeek",0,&"AirBlend")
	blend_tree.connect_node(&"output",0,&"ResetSeek")
	var tree := AnimationTree.new()
	tree.name = "AnimationTree"
	tree.tree_root = blend_tree
	tree.anim_player = ^"../AnimationPlayer"
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.active = true
	_add(visual,tree,visual)


func _animation_clip(clip_name: StringName) -> Animation:
	var animation := Animation.new()
	animation.resource_name = clip_name
	animation.length = 2.4 if clip_name == &"idle" else (.70 if clip_name == &"walk" else .58)
	if clip_name == &"RESET" or clip_name == &"airborne":
		animation.length = 1.0
	animation.loop_mode = Animation.LOOP_LINEAR
	var frames := 8 if clip_name in [&"walk",&"run"] else 4
	if clip_name == &"RESET" or clip_name == &"airborne":
		frames = 1
	for bone in BONE_NAMES.size():
		var track := animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(track,NodePath("Skeleton3D:" + String(BONE_NAMES[bone])))
		for frame in frames + 1:
			var phase := float(frame) / frames
			var pose := _pose(clip_name,phase)
			var euler: Vector3 = pose.get(bone,Vector3.ZERO)
			animation.rotation_track_insert_key(track,phase * animation.length,Quaternion.from_euler(euler))
	var pelvis_track := animation.add_track(Animation.TYPE_POSITION_3D)
	animation.track_set_path(pelvis_track,^"Skeleton3D:pelvis")
	for frame in frames + 1:
		var phase := float(frame) / frames
		var offset := Vector3.ZERO
		if clip_name in [&"walk",&"run"]:
			offset.y = (-.025 - cos(phase*TAU*2.0)*.032) if clip_name == &"walk" else (-.06 - cos(phase*TAU*2.0)*.07)
		animation.position_track_insert_key(pelvis_track,phase*animation.length,REST_POSITIONS[1] + offset)
	return animation


func _pose(clip_name: StringName, phase: float) -> Dictionary:
	var pose: Dictionary = {}
	if clip_name == &"RESET":
		return pose
	if clip_name == &"idle":
		pose[3] = Vector3(sin(phase*TAU)*.012,0,0)
		pose[5] = Vector3(0,sin(phase*TAU)*.016,0)
		pose[6] = Vector3(-.035,0,-.035)
		pose[9] = Vector3(-.035,0,.035)
		pose[7] = Vector3(.10,0,0)
		pose[10] = Vector3(.10,0,0)
		return pose
	if clip_name == &"airborne":
		pose[3] = Vector3(-.09,0,0)
		pose[6] = Vector3(-.22,0,-.17)
		pose[9] = Vector3(-.22,0,.17)
		pose[7] = Vector3(.45,0,0)
		pose[10] = Vector3(.45,0,0)
		pose[12] = Vector3(.36,0,0)
		pose[15] = Vector3(-.12,0,0)
		pose[13] = Vector3(-.65,0,0)
		pose[16] = Vector3(-.45,0,0)
		pose[14] = Vector3(.16,0,0)
		pose[17] = Vector3(.30,0,0)
		return pose
	var running := clip_name == &"run"
	var swing := cos(phase * TAU)
	var amplitude := .83 if running else .53
	var flex := 1.35 if running else .82
	var left_thigh := swing * amplitude
	var right_thigh := -swing * amplitude
	var left_knee := -.08 - maxf(-sin(phase*TAU),0.0) * flex
	var right_knee := -.08 - maxf(sin(phase*TAU),0.0) * flex
	pose[1] = Vector3(0,-swing*.035,0)
	pose[3] = Vector3(-.075 if running else -.015,swing*.055,0)
	pose[5] = Vector3(0,-swing*.025,0)
	pose[12] = Vector3(left_thigh,0,0)
	pose[15] = Vector3(right_thigh,0,0)
	pose[13] = Vector3(left_knee,0,0)
	pose[16] = Vector3(right_knee,0,0)
	pose[14] = Vector3(clampf(-left_thigh-left_knee,-.65,.7),0,0)
	pose[17] = Vector3(clampf(-right_thigh-right_knee,-.65,.7),0,0)
	pose[6] = Vector3(-left_thigh*.65,0,-.06)
	pose[9] = Vector3(-right_thigh*.65,0,.06)
	pose[7] = Vector3(.60 if running else .18,0,0)
	pose[10] = Vector3(.60 if running else .18,0,0)
	return pose


func _r(x: float, y: float, radius_x: float, radius_z: float, weights: Dictionary) -> Array:
	return [Vector3(x,y,0),Vector2(radius_x,radius_z),weights]


func _mesh_node(node_name: String, builder: MeshBuilder, parent: Node3D, owner_root: Node3D, skinned: bool) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	mesh.mesh = builder.finish(_material)
	mesh.mesh.resource_name = node_name
	if skinned:
		mesh.skin = _skin
		mesh.skeleton = ^"../.." if parent.name == &"BodyRegions" else NodePath("")
	_add(parent,mesh,owner_root)
	_triangle_total += builder.indices.size() / 3
	print("  %s: %d triangles, 1 surface" % [node_name,builder.indices.size()/3])
	return mesh


func _add(parent: Node, child: Node, scene_owner: Node) -> void:
	parent.add_child(child)
	child.owner = scene_owner


func _save_scene(scene_root: Node3D, path: String) -> void:
	var packed := PackedScene.new()
	var pack_error := packed.pack(scene_root)
	assert(pack_error == OK,"Failed to pack " + path)
	var save_error := ResourceSaver.save(packed,path)
	assert(save_error == OK,"Failed to save " + path)
	scene_root.free()
