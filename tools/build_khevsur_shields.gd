extends SceneTree
## Offline recipe for two Khevsurian-inspired shield adaptations.
## Run after importing textures: godot --headless --path . --script res://tools/build_khevsur_shields.gd
## Saved native scenes have no runtime generation, scripts, skin, or item physics.

const OUTPUT := "res://actors/humanoid/equipment/"
const MATERIALS := "res://assets/equipment/materials/"
const TEXTURES := "res://assets/equipment/textures/"
const CENTER_Y := 0.02
const SIDES := 32
const RIVETED_DIAMETER := 0.50
const DARK_DIAMETER := 0.42
const GRIP_LENGTH := 0.114


class ShieldMesh extends RefCounted:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func triangle(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, outward: Vector3, tint: Color = Color.WHITE) -> void:
		var normal := (c - a).cross(b - a).normalized()
		if normal.dot(outward) < 0.0:
			var swap := b
			b = c
			c = swap
			var uv_swap := ub
			ub = uc
			uc = uv_swap
			normal = -normal
		for entry in [[a, ua], [b, ub], [c, uc]]:
			indices.append(vertices.size())
			vertices.append(entry[0])
			normals.append(normal)
			uvs.append(entry[1])
			colors.append(tint)

	func box(center: Vector3, size: Vector3, tint: Color) -> void:
		var corners: Array[Vector3] = []
		for point in [Vector3(-1,-1,-1),Vector3(1,-1,-1),Vector3(1,1,-1),Vector3(-1,1,-1),
				Vector3(-1,-1,1),Vector3(1,-1,1),Vector3(1,1,1),Vector3(-1,1,1)]:
			corners.append(center + point * size * 0.5)
		var sample := Vector2(0.50,0.30)
		for quad in [[0,1,2,3],[5,4,7,6],[4,0,3,7],[1,5,6,2],[3,2,6,7],[4,5,1,0]]:
			var outward: Vector3 = (corners[quad[0]] + corners[quad[2]]) * 0.5 - center
			triangle(corners[quad[0]],corners[quad[1]],corners[quad[2]],sample,sample,sample,outward,tint)
			triangle(corners[quad[0]],corners[quad[2]],corners[quad[3]],sample,sample,sample,outward,tint)

	func finish(material: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, material)
		return mesh


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MATERIALS))
	for id: String in ["riveted", "dark"]:
		var texture := load(TEXTURES + "khevsur_shield_" + id + "_albedo.webp") as Texture2D
		assert(texture != null, "Import the committed WebP textures before rebuilding shield meshes.")
		assert(texture.get_width() == 1000 and texture.get_height() == 1000)
		var material := StandardMaterial3D.new()
		material.resource_name = "Khevsurian-inspired " + id + " iron"
		material.albedo_texture = texture
		material.vertex_color_use_as_albedo = true
		material.metallic = 0.55 if id == "riveted" else 0.35
		material.roughness = 0.82 if id == "riveted" else 0.91
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var material_path := MATERIALS + "khevsur_shield_" + id + ".tres"
		assert(ResourceSaver.save(material, material_path, ResourceSaver.FLAG_CHANGE_PATH) == OK)
		material = load(material_path) as StandardMaterial3D
		var scene := _build(id, material)
		var packed := PackedScene.new()
		assert(packed.pack(scene) == OK)
		assert(ResourceSaver.save(packed, OUTPUT + "khevsur_shield_" + id + ".tscn") == OK)
		print("Saved khevsur_shield_%s: %d triangles, one surface, 1000 x 1000 texture" % [id, scene.get_meta("triangles")])
		scene.free()
	quit()


func _build(id: String, material: Material) -> Node3D:
	var riveted := id == "riveted"
	# The author requested larger shields for gameplay readability. Scale the face
	# independently of the existing hand grip and socket offset.
	var diameter := RIVETED_DIAMETER if riveted else DARK_DIAMETER
	var radius := diameter * 0.5
	# Radius / X-depth. The shallow dome and boss provide a true side silhouette;
	# the generated albedo carries plate seams and rivets without more geometry.
	var profile: Array[Vector2] = []
	profile.assign([
		Vector2(0.0,-0.113), Vector2(0.013,-0.108), Vector2(0.023,-0.084),
		Vector2(0.07,-0.076), Vector2(0.19,-0.066), Vector2(0.265,-0.059), Vector2(0.28,-0.064),
	] if riveted else [
		Vector2(0.0,-0.078), Vector2(0.08,-0.076), Vector2(0.175,-0.064),
		Vector2(0.205,-0.060), Vector2(0.22,-0.064),
	])
	var source_radius := 0.28 if riveted else 0.22
	for ring in profile.size():
		profile[ring].x *= radius / source_radius
		profile[ring].y = -0.064 + (profile[ring].y + 0.064) * 0.6
	var uv_radius := 0.468 if riveted else 0.448
	var mesh := ShieldMesh.new()
	for ring in profile.size() - 1:
		var inner := profile[ring]
		var outer := profile[ring + 1]
		for side in SIDES:
			var t0 := TAU * float(side) / SIDES
			var t1 := TAU * float(side + 1) / SIDES
			var a := _point(inner, t0)
			var b := _point(outer, t0)
			var c := _point(outer, t1)
			var d := _point(inner, t1)
			mesh.triangle(a,b,c,_face_uv(a,radius,uv_radius),_face_uv(b,radius,uv_radius),_face_uv(c,radius,uv_radius),Vector3.LEFT)
			if ring > 0:
				mesh.triangle(a,c,d,_face_uv(a,radius,uv_radius),_face_uv(c,radius,uv_radius),_face_uv(d,radius,uv_radius),Vector3.LEFT)
	# Closed rear shell; its plain iron shares the same material and texture.
	var back_x := -0.042
	var rear_center := Vector3(back_x,CENTER_Y,0)
	var rear_uv := Vector2(0.50,0.285)
	for side in SIDES:
		var t0 := TAU * float(side) / SIDES
		var t1 := TAU * float(side + 1) / SIDES
		var front_a := _point(profile[-1],t0)
		var front_b := _point(profile[-1],t1)
		var back_a := _point(Vector2(radius,back_x),t0)
		var back_b := _point(Vector2(radius,back_x),t1)
		var outward := Vector3(0,cos((t0+t1)*0.5),sin((t0+t1)*0.5))
		mesh.triangle(front_a,back_a,back_b,rear_uv,rear_uv,rear_uv,outward,Color(0.6,0.6,0.6))
		mesh.triangle(front_a,back_b,front_b,rear_uv,rear_uv,rear_uv,outward,Color(0.6,0.6,0.6))
		mesh.triangle(rear_center,back_b,back_a,rear_uv,rear_uv,rear_uv,Vector3.RIGHT,Color(0.52,0.48,0.43))
	# The grip straddles the socket origin. These are joined geometry, not nodes.
	for y in [-0.032,0.072]:
		mesh.box(Vector3(-0.022,y,0),Vector3(0.060,0.014,0.025),Color(0.45,0.40,0.34))
	mesh.box(Vector3(0.008,CENTER_Y,0),Vector3(0.028,GRIP_LENGTH,0.028),Color(0.65,0.38,0.19))
	var root := Node3D.new()
	root.name = "KhevsurShieldRiveted" if riveted else "KhevsurShieldDark"
	root.set_meta("triangles",mesh.indices.size()/3)
	root.set_meta("source_recipe","res://tools/build_khevsur_shields.gd")
	root.set_meta("diameter_m",diameter)
	root.set_meta("grip_length_m",GRIP_LENGTH)
	var instance := MeshInstance3D.new()
	instance.name = "Shield"
	instance.mesh = mesh.finish(material)
	instance.mesh.resource_name = root.name
	instance.skeleton = NodePath("")
	root.add_child(instance)
	instance.owner = root
	return root


func _point(profile_point: Vector2, angle: float) -> Vector3:
	return Vector3(profile_point.y,CENTER_Y + cos(angle)*profile_point.x,sin(angle)*profile_point.x)


func _face_uv(point: Vector3, radius: float, uv_radius: float) -> Vector2:
	return Vector2(0.5 + point.z/radius*uv_radius,0.5 - (point.y-CENTER_Y)/radius*uv_radius)
