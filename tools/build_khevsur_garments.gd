extends SceneTree
## Offline recipe for two lightweight Khevsurian-inspired garment adaptations.
## Run: godot --headless --path . --script res://tools/build_khevsur_garments.gd
## Optional -- <male-source.png> <female-source.png> converts authored atlases to
## exactly 1000 px WebP first. Normal regeneration uses the committed WebP art.
## No image generation, mesh construction or cloth solver runs in the game.

const OUTPUT := "res://actors/humanoid/equipment/"
const TEXTURES := "res://assets/equipment/textures/"
const MATERIALS := "res://assets/equipment/materials/"
const RIG_ID := &"mountain_humanoid_v1"
const SIDES := 16
const CLOTH_UV := Rect2(.03, .89, .92, .09)
const MALE_FRONT_UV := Rect2(.025, .060, .533, .450)
const MALE_BACK_UV := Rect2(.620, .060, .350, .180)
const FEMALE_FRONT_UV := Rect2(.030, .057, .520, .412)
const FEMALE_BACK_UV := Rect2(.610, .108, .357, .280)
const MALE_TRIM_UV := Rect2(.005, .594, .990, .103)
const FEMALE_TRIM_UV := Rect2(.005, .581, .990, .108)
const MALE_FINE_UV := Rect2(.005, .762, .990, .068)
const FEMALE_FINE_UV := Rect2(.005, .752, .990, .060)

var _skin: Skin

class GarmentMesh extends RefCounted:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()

	func triangle(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, wa: Dictionary, wb: Dictionary, wc: Dictionary) -> void:
		var normal := (c - a).cross(b - a).normalized()
		assert(normal.is_finite() and normal.length_squared() > .9)
		for data in [[a,ua,wa], [b,ub,wb], [c,uc,wc]]:
			indices.append(vertices.size())
			vertices.append(data[0])
			normals.append(normal)
			uvs.append(data[1])
			var influence_map: Dictionary = data[2]
			var keys: Array = influence_map.keys()
			assert(keys.size() <= 4)
			var total := 0.0
			for key in keys:
				total += float(influence_map[key])
			assert(is_equal_approx(total,1.0))
			for influence in 4:
				bones.append(int(keys[influence]) if influence < keys.size() else 0)
				weights.append(float(influence_map[keys[influence]]) if influence < keys.size() else 0.0)

	func quad(points: Array[Vector3], texcoords: Array[Vector2], maps: Array[Dictionary]) -> void:
		triangle(points[0],points[1],points[2],texcoords[0],texcoords[1],texcoords[2],maps[0],maps[1],maps[2])
		triangle(points[0],points[2],points[3],texcoords[0],texcoords[2],texcoords[3],maps[0],maps[2],maps[3])

	func finish(material: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,material)
		return mesh


func _initialize() -> void:
	for directory in [OUTPUT, TEXTURES, MATERIALS]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var sources := OS.get_cmdline_user_args()
	if sources.size() == 2:
		for index in 2:
			var source := Image.load_from_file(sources[index])
			assert(source != null and not source.is_empty(), "Missing generated source atlas: " + sources[index])
			source.resize(1000,1000,Image.INTERPOLATE_LANCZOS)
			var suffix := "male" if index == 0 else "female"
			assert(source.save_webp(ProjectSettings.globalize_path(TEXTURES + "khevsur_" + suffix + "_garment.webp"),true,.90) == OK)
		# An editor import must run before loading newly converted Texture2D art.
		print("Saved two 1000 x 1000 WebP atlases. Run --editor --import, then regenerate without source arguments.")
		quit()
		return
	_skin = load("res://actors/humanoid/humanoid_skin.tres") as Skin
	assert(_skin != null)
	_build(false)
	_build(true)
	quit()


func _build(female: bool) -> void:
	var prefix := "female" if female else "male"
	var asset_name := "khevsur_female_dress" if female else "khevsur_male_tunic"
	var atlas := load(TEXTURES + "khevsur_" + prefix + "_garment.webp") as Texture2D
	assert(atlas != null and atlas.get_width() == 1000 and atlas.get_height() == 1000)
	var material := StandardMaterial3D.new()
	material.resource_name = "Khevsurian inspired " + prefix + " woven cloth"
	material.albedo_texture = atlas
	material.roughness = .96
	material.metallic = 0.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Open hems and sleeve openings need their interior visible from below.
	# One opaque surface; there are no separate lining surfaces or alpha passes.
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var material_path := MATERIALS + "khevsur_" + prefix + "_garment.tres"
	assert(ResourceSaver.save(material,material_path,ResourceSaver.FLAG_CHANGE_PATH) == OK)
	material = load(material_path) as StandardMaterial3D
	var builder := GarmentMesh.new()
	_build_torso(builder,female)
	_build_skirt(builder,female)
	_build_sleeves(builder,female)
	_build_bands(builder,female)
	var root := Node3D.new()
	root.name = "KhevsurFemaleDress" if female else "KhevsurMaleTunic"
	root.set_meta("compatible_rig",RIG_ID)
	root.set_meta("asset_style","Khevsurian-inspired game adaptation; not a dated historical reconstruction")
	var mesh := MeshInstance3D.new()
	mesh.name = "TunicMesh"
	mesh.mesh = builder.finish(material)
	mesh.mesh.resource_name = asset_name
	mesh.skin = _skin
	mesh.skeleton = NodePath("")
	root.add_child(mesh)
	mesh.owner = root
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	assert(ResourceSaver.save(packed,OUTPUT + asset_name + ".tscn") == OK)
	print("%s: %d triangles; 1 mesh/surface/material; 1000 px atlas; 18-bone shared Skin" % [asset_name,builder.indices.size()/3])
	root.free()


func _point(ring: Array, angle: float) -> Vector3:
	return Vector3(cos(angle)*ring[1],ring[0],sin(angle)*ring[2])


func _plain_uv(u: float, v: float) -> Vector2:
	return CLOTH_UV.position + CLOTH_UV.size * Vector2(clampf(u,0.0,1.0),clampf(v,0.0,1.0))


func _rect_uv(rect: Rect2, u: float, v: float) -> Vector2:
	return rect.position + rect.size * Vector2(clampf(u,0.0,1.0),clampf(v,0.0,1.0))


func _torso_weights(y: float) -> Dictionary:
	if y <= 1.04:
		return {1:.62,2:.38}
	if y <= 1.16:
		return {2:.78,3:.22}
	if y <= 1.35:
		return {2:.28,3:.72}
	if y < 1.44:
		return {3:.92,4:.08}
	return {3:.40,4:.60}


func _build_torso(builder: GarmentMesh, female: bool) -> void:
	var waist := .181 if female else .199
	var chest := .226 if female else .238
	var rings := [
		[.985,waist,.139], [1.06,waist,.143], [1.14,waist+.018,.149],
		[1.30,chest,.145], [1.38,chest,.133], [1.435,.100,.092], [1.49,.091,.084],
	]
	for r in rings.size()-1:
		for side in SIDES:
			var a0 := TAU*float(side)/SIDES
			var a1 := TAU*float(side+1)/SIDES
			var points: Array[Vector3] = [_point(rings[r],a0),_point(rings[r],a1),_point(rings[r+1],a1),_point(rings[r+1],a0)]
			var midsin := sin((a0+a1)*.5)
			var panel := r >= 1 and r <= 3 and absf(midsin) > .35
			var rect := (FEMALE_FRONT_UV if female else MALE_FRONT_UV) if midsin < 0 else (FEMALE_BACK_UV if female else MALE_BACK_UV)
			var uvs: Array[Vector2] = []
			var maps: Array[Dictionary] = []
			for p in points:
				var u := (p.x/chest+1.0)*.5
				uvs.append(_rect_uv(rect,u,inverse_lerp(1.38,1.06,p.y)) if panel else _plain_uv(u,inverse_lerp(1.49,.985,p.y)))
				maps.append(_torso_weights(p.y))
			builder.quad(points,uvs,maps)


func _skirt_weights(point: Vector3, female: bool) -> Dictionary:
	if point.y > .96:
		return {1:.82,2:.18}
	var leg_weight := clampf(inverse_lerp(.97,.64,point.y),0.0,1.0) if female else clampf(inverse_lerp(.985,.82,point.y),0.0,1.0)
	# Front/back center cloth blends smoothly across both thighs; side cloth
	# follows the nearer leg. The long lower hem also blends in the shin.
	var right := clampf(.5+point.x/.15,0.0,1.0)
	var shin := clampf(inverse_lerp(.64,.18,point.y),0.0,1.0)*.65 if female else 0.0
	var result: Dictionary = {}
	if leg_weight < .999:
		result[1] = 1.0-leg_weight
	if shin > .001:
		if right < .999:
			result[12] = leg_weight*(1.0-right)*(1.0-shin)
			result[13] = leg_weight*(1.0-right)*shin
		if right > .001:
			result[15] = leg_weight*right*(1.0-shin)
			result[16] = leg_weight*right*shin
	else:
		if right < .999:
			result[12] = leg_weight*(1.0-right)
		if right > .001:
			result[15] = leg_weight*right
	return result


func _build_skirt(builder: GarmentMesh, female: bool) -> void:
	var rings := [
		[.18,.348,.233], [.26,.343,.231], [.46,.323,.218],
		[.65,.293,.191], [.82,.242,.167], [.985,.181,.139],
	] if female else [
		[.54,.270,.174], [.63,.263,.172], [.76,.249,.166],
		[.88,.228,.155], [.985,.199,.139],
	]
	for r in rings.size()-1:
		for side in SIDES:
			var a0 := TAU*float(side)/SIDES
			var a1 := TAU*float(side+1)/SIDES
			# Men’s tunic: small side openings at the lowest band leave room for
			# stride. Underlying trousers remain visible by its coverage metadata.
			var opening := not female and r == 0 and side in [0,7,8,15]
			if opening:
				continue
			var points: Array[Vector3] = [_point(rings[r],a0),_point(rings[r],a1),_point(rings[r+1],a1),_point(rings[r+1],a0)]
			var uvs: Array[Vector2] = []
			var maps: Array[Dictionary] = []
			for index in 4:
				var p := points[index]
				var u := float(side+(1 if index in [1,2] else 0))/SIDES
				if r == 0:
					uvs.append(_rect_uv(FEMALE_TRIM_UV if female else MALE_TRIM_UV,u,1.0 if index < 2 else 0.0))
				else:
					uvs.append(_plain_uv(u,inverse_lerp(.985,.26 if female else .63,p.y)))
				maps.append(_skirt_weights(p,female))
			builder.quad(points,uvs,maps)


func _build_sleeves(builder: GarmentMesh, female: bool) -> void:
	for side in [-1,1]:
		var arm := 6 if side == -1 else 9
		var rings := [
			[Vector3(side*.344,.995,0),Vector2(.057,.057),{arm+1:.55,arm+2:.45}],
			[Vector3(side*.337,1.050,0),Vector2(.065,.066),{arm+1:.92,arm+2:.08}],
			[Vector3(side*.315,1.130,0),Vector2(.077,.077),{arm:.12,arm+1:.88}],
			[Vector3(side*.290,1.220,0),Vector2(.085,.083),{arm:.65,arm+1:.35}],
			[Vector3(side*.250,1.320,0),Vector2(.092,.091),{arm:.92,3:.08}],
			[Vector3(side*.215,1.398,0),Vector2(.097,.097),{arm:.74,3:.26}],
		]
		for r in rings.size()-1:
			for facet in 10:
				var a0 := TAU*float(facet)/10.0
				var a1 := TAU*float(facet+1)/10.0
				var points: Array[Vector3] = []
				var uvs: Array[Vector2] = []
				var maps: Array[Dictionary] = []
				for corner in 4:
					var ring: Array = rings[r if corner < 2 else r+1]
					var angle := a1 if corner in [1,2] else a0
					points.append(ring[0]+Vector3(cos(angle)*ring[1].x,0,sin(angle)*ring[1].y))
					var u := float(facet+(1 if corner in [1,2] else 0))/10.0
					uvs.append(_rect_uv(FEMALE_TRIM_UV if female else MALE_TRIM_UV,u,1.0 if corner < 2 else 0.0) if r == 0 else _plain_uv(u,float(r)/5.0))
					maps.append(ring[2])
				builder.quad(points,uvs,maps)
		# Close the upper sleeve ring: leaving it open exposes a shoulder hole
		# when the arm separates from the torso during gait or an airborne pose.
		var shoulder: Array = rings[-1]
		var center := Vector3(side*.198,1.426,0)
		for facet in 10:
			var a0 := TAU*float(facet)/10.0
			var a1 := TAU*float(facet+1)/10.0
			var p0: Vector3 = shoulder[0]+Vector3(cos(a0)*shoulder[1].x,0,sin(a0)*shoulder[1].y)
			var p1: Vector3 = shoulder[0]+Vector3(cos(a1)*shoulder[1].x,0,sin(a1)*shoulder[1].y)
			builder.triangle(center,p0,p1,_plain_uv(.5,.5),_plain_uv(cos(a0)*.45+.5,sin(a0)*.45+.5),_plain_uv(cos(a1)*.45+.5,sin(a1)*.45+.5),{arm:.48,3:.52},shoulder[2],shoulder[2])


func _build_bands(builder: GarmentMesh, female: bool) -> void:
	var waist := .184 if female else .202
	# A narrow embroidered woven belt and stand collar use the same atlas/material.
	for band in [[1.000,1.043,waist,.147], [1.454,1.486,.094,.087]]:
		for side in SIDES:
			var a0 := TAU*float(side)/SIDES
			var a1 := TAU*float(side+1)/SIDES
			var points: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			var maps: Array[Dictionary] = []
			for corner in 4:
				var angle := a1 if corner in [1,2] else a0
				var p := Vector3(cos(angle)*band[2],band[0] if corner < 2 else band[1],sin(angle)*band[3])
				points.append(p)
				uvs.append(_rect_uv(FEMALE_FINE_UV if female else MALE_FINE_UV,float(side+(1 if corner in [1,2] else 0))/SIDES,1.0 if corner < 2 else 0.0))
				maps.append(_torso_weights(p.y))
			builder.quad(points,uvs,maps)
