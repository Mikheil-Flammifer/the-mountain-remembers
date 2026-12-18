extends SceneTree
## Offline mail coat / open-face coif recipe for mountain_humanoid_v1.
## Run without arguments to regenerate the two saved native scenes.
## Optional -- <source-atlas.png> converts the image to the committed 1000px WebP;
## then import with the editor before ordinary regeneration. No runtime builder.

const OUTPUT := "res://actors/humanoid/equipment/"
const ATLAS := "res://assets/equipment/textures/khevsur_warrior_mail.webp"
const MATERIAL := "res://assets/equipment/materials/khevsur_warrior_mail.tres"
const MAIL_UV := Rect2(.018, .016, .964, .713)
const CLOTH_UV := Rect2(.025, .785, .350, .185)
const LEATHER_UV := Rect2(.425, .785, .290, .185)
const METAL_UV := Rect2(.770, .785, .205, .185)
const SIDES := 16

var _skin: Skin
var _material: StandardMaterial3D


class MailMesh extends RefCounted:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	var skinned: bool = true
	var tint := Color.WHITE
	var colors := PackedColorArray()

	func triangle(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, wa: Dictionary, wb: Dictionary, wc: Dictionary) -> void:
		var normal := (c-a).cross(b-a).normalized()
		assert(normal.is_finite() and normal.length_squared() > .9)
		for data in [[a,ua,wa], [b,ub,wb], [c,uc,wc]]:
			indices.append(vertices.size())
			vertices.append(data[0])
			normals.append(normal)
			uvs.append(data[1])
			if skinned:
				colors.append(tint)
			if not skinned:
				continue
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
		arrays[Mesh.ARRAY_INDEX] = indices
		if skinned:
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_BONES] = bones
			arrays[Mesh.ARRAY_WEIGHTS] = weights
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,material)
		return mesh


func _initialize() -> void:
	var sources := OS.get_cmdline_user_args()
	if sources.size() == 1:
		var source := Image.load_from_file(sources[0])
		assert(source != null and not source.is_empty())
		source.resize(1000,1000,Image.INTERPOLATE_LANCZOS)
		source.convert(Image.FORMAT_RGB8)
		assert(source.save_webp(ProjectSettings.globalize_path(ATLAS),true,.90) == OK)
		print("Saved 1000 x 1000 opaque mail atlas. Import, then regenerate without source arguments.")
		quit()
		return
	_skin = load("res://actors/humanoid/humanoid_skin.tres") as Skin
	assert(_skin != null)
	var texture := load(ATLAS) as Texture2D
	assert(texture != null and texture.get_width() == 1000 and texture.get_height() == 1000)
	_material = StandardMaterial3D.new()
	_material.resource_name = "Shared worn mail, leather and cloth atlas"
	_material.albedo_texture = texture
	_material.roughness = .86
	_material.vertex_color_use_as_albedo = true
	_material.metallic = .10
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	assert(ResourceSaver.save(_material,MATERIAL,ResourceSaver.FLAG_CHANGE_PATH) == OK)
	_material = load(MATERIAL) as StandardMaterial3D
	var coat := MailMesh.new()
	_build_torso(coat)
	_build_skirt(coat)
	_build_sleeves(coat)
	_build_belt_and_strap(coat)
	_build_finishing(coat)
	_save(coat,"khevsur_warrior_mail","KhevsurWarriorMail","MailCoatMesh",true)
	var coif := MailMesh.new()
	coif.skinned = false
	_build_coif(coif)
	_save(coif,"khevsur_mail_coif","KhevsurMailCoif","MailCoifMesh",false)
	quit()


func _save(builder: MailMesh, stem: String, root_name: String, mesh_name: String, skinned: bool) -> void:
	var root := Node3D.new()
	root.name = root_name
	root.set_meta("asset_style","Khevsurian-inspired game adaptation from author references; not a dated reconstruction")
	if skinned:
		root.set_meta("compatible_rig",&"mountain_humanoid_v1")
	else:
		root.set_meta("open_face",true)
	var instance := MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = builder.finish(_material)
	instance.mesh.resource_name = stem
	if skinned:
		instance.skin = _skin
		instance.skeleton = NodePath("")
	root.add_child(instance)
	instance.owner = root
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	assert(ResourceSaver.save(packed,OUTPUT + stem + ".tscn") == OK)
	print("%s: %d triangles, 1 mesh/surface, shared 1000px atlas; bounds %s" % [stem,builder.indices.size()/3,instance.mesh.get_aabb()])
	root.free()


func _uv(rect: Rect2, u: float, v: float) -> Vector2:
	return rect.position + rect.size*Vector2(clampf(u,0.0,1.0),clampf(v,0.0,1.0))


func _point(ring: Array, angle: float) -> Vector3:
	return Vector3(cos(angle)*ring[1],ring[0],sin(angle)*ring[2])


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


func _build_torso(builder: MailMesh) -> void:
	var rings := [[.985,.202,.143],[1.06,.205,.149],[1.16,.224,.153],[1.30,.244,.149],[1.38,.243,.138],[1.435,.105,.099],[1.495,.093,.089]]
	for r in rings.size()-1:
		for side in SIDES:
			var a0 := TAU*float(side)/SIDES
			var a1 := TAU*float(side+1)/SIDES
			var points: Array[Vector3] = [_point(rings[r],a0),_point(rings[r],a1),_point(rings[r+1],a1),_point(rings[r+1],a0)]
			var uvs: Array[Vector2] = []
			var maps: Array[Dictionary] = []
			for corner in 4:
				var p := points[corner]
				var u := float(side+(1 if corner in [1,2] else 0))/SIDES
				uvs.append(_uv(CLOTH_UV if r == rings.size()-2 else MAIL_UV,u,inverse_lerp(1.495,.985,p.y)))
				maps.append(_torso_weights(p.y))
			builder.quad(points,uvs,maps)


func _skirt_weights(point: Vector3, panel_side: int) -> Dictionary:
	var leg_weight := clampf(inverse_lerp(.985,.80,point.y),0.0,1.0)
	if leg_weight <= .001:
		return {1:1.0}
	var thigh := 12 if panel_side < 0 else 15
	if leg_weight >= .999:
		return {thigh:1.0}
	return {1:1.0-leg_weight,thigh:leg_weight}


func _build_skirt(builder: MailMesh) -> void:
	var rings := [[.52,.270,.180],[.62,.263,.178],[.78,.244,.167],[.89,.223,.154],[.985,.202,.143]]
	for r in rings.size()-1:
		for side in SIDES:
			var a0 := TAU*float(side)/SIDES
			var a1 := TAU*float(side+1)/SIDES
			var panel_side := -1 if cos((a0+a1)*.5) < 0 else 1
			var points: Array[Vector3] = [_point(rings[r],a0),_point(rings[r],a1),_point(rings[r+1],a1),_point(rings[r+1],a0)]
			var uvs: Array[Vector2] = []
			var maps: Array[Dictionary] = []
			for corner in 4:
				var p := points[corner]
				# Duplicated front/back seams form narrow physical splits. Each
				# half follows its own thigh instead of cancelling opposite strides.
				if absf(p.x) < .001 and p.y < .89:
					p.x = panel_side*.016*clampf(inverse_lerp(.89,.52,p.y),0.0,1.0)
					points[corner] = p
				var u := float(side+(1 if corner in [1,2] else 0))/SIDES
				uvs.append(_uv(MAIL_UV,u,inverse_lerp(.985,.52,p.y)))
				maps.append(_skirt_weights(p,panel_side))
			builder.tint = Color("acc5da") if side%2==0 else Color("9cb4c9")
			builder.quad(points,uvs,maps)
	builder.tint = Color.WHITE


func _build_sleeves(builder: MailMesh) -> void:
	for side in [-1,1]:
		var arm := 6 if side == -1 else 9
		var rings := [
			[Vector3(side*.344,.995,0),Vector2(.059,.060),{arm+1:.55,arm+2:.45}],
			[Vector3(side*.337,1.050,0),Vector2(.068,.070),{arm+1:.92,arm+2:.08}],
			[Vector3(side*.315,1.130,0),Vector2(.081,.081),{arm:.12,arm+1:.88}],
			[Vector3(side*.290,1.220,0),Vector2(.090,.087),{arm:.65,arm+1:.35}],
			[Vector3(side*.250,1.320,0),Vector2(.098,.096),{arm:.92,3:.08}],
			[Vector3(side*.215,1.398,0),Vector2(.103,.102),{arm:.74,3:.26}],
		]
		for r in rings.size()-1:
			for facet in 10:
				var points: Array[Vector3] = []
				var uvs: Array[Vector2] = []
				var maps: Array[Dictionary] = []
				for corner in 4:
					var ring: Array = rings[r if corner < 2 else r+1]
					var f := facet+(1 if corner in [1,2] else 0)
					var angle := TAU*float(f)/10.0
					var p: Vector3 = ring[0]+Vector3(cos(angle)*ring[1].x,0,sin(angle)*ring[1].y)
					points.append(p)
					uvs.append(_uv(MAIL_UV,float(f)/10.0*.45,inverse_lerp(1.398,.995,p.y)))
					maps.append(ring[2])
				builder.quad(points,uvs,maps)
		# Close each shoulder so raised arms do not expose a hollow sleeve top.
		var shoulder: Array = rings[-1]
		var center := Vector3(side*.198,1.429,0)
		for facet in 10:
			var a0 := TAU*float(facet)/10.0
			var a1 := TAU*float(facet+1)/10.0
			var p0: Vector3 = shoulder[0]+Vector3(cos(a0)*shoulder[1].x,0,sin(a0)*shoulder[1].y)
			var p1: Vector3 = shoulder[0]+Vector3(cos(a1)*shoulder[1].x,0,sin(a1)*shoulder[1].y)
			builder.triangle(center,p0,p1,_uv(MAIL_UV,.25,.25),_uv(MAIL_UV,cos(a0)*.20+.25,sin(a0)*.20+.25),_uv(MAIL_UV,cos(a1)*.20+.25,sin(a1)*.20+.25),{arm:.48,3:.52},shoulder[2],shoulder[2])


# Bands are part of the coat surface. Match the underlying skirt split and
# sleeve weights so the stitching travels with the cloth during a stride.
func _woven_band(builder: MailMesh, center: Vector3, radii: Vector2, height: float, facets: int, bind: Dictionary) -> void:
	var levels: Array[float] = [0.0,.11,.19,.81,.89,1.0]
	var dyes := [Color("502c32"),Color("f4d798"),Color("ad4148"),Color("f4d798"),Color("502c32")]
	for i in facets:
		var angle := TAU*i/facets
		var next := TAU*(i+1)/facets
		var side := -1 if cos((angle+next)*.5)<0 else 1
		var a := center+Vector3(cos(angle)*radii.x,0,sin(angle)*radii.y)
		var b := center+Vector3(cos(next)*radii.x,0,sin(next)*radii.y)
		var weights := bind
		if bind.is_empty():
			weights = _skirt_weights(a,side)
			if absf(a.x)<.001:
				a.x = side*.016
			if absf(b.x)<.001:
				b.x = side*.016
		for row in dyes.size():
			var bottom := Vector3.UP*height*levels[row]
			var top := Vector3.UP*height*levels[row+1]
			builder.tint = dyes[row]
			builder.quad([a+bottom,b+bottom,b+top,a+top],
				[_uv(METAL_UV,.2,.6),_uv(METAL_UV,.7,.6),_uv(METAL_UV,.7,.2),_uv(METAL_UV,.2,.2)],
				[weights,weights,weights,weights])
		var outward := Vector3(cos((angle+next)*.5),0,sin((angle+next)*.5))
		var mid := (a+b)*.5+Vector3.UP*height*.5+outward*.0015
		var u := (b-a).normalized()*height*.25
		var v := Vector3.UP*height*.21
		builder.tint = Color("ffe5ac")
		builder.quad([mid-u,mid-v,mid+u,mid+v],
			[_uv(METAL_UV,.15,.5),_uv(METAL_UV,.5,.7),_uv(METAL_UV,.85,.5),_uv(METAL_UV,.5,.3)],
			[weights,weights,weights,weights])
	builder.tint = Color.WHITE


func _build_finishing(builder: MailMesh) -> void:
	_woven_band(builder,Vector3(0,.518,0),Vector2(.279,.19),.066,SIDES,{})
	for side in [-1,1]:
		var arm := 6 if side<0 else 9
		_woven_band(builder,Vector3(side*.341,.992,0),Vector2(.071,.074),.05,10,{arm+1:.74,arm+2:.26})
	# Wrap the diagonal carrying strap around the back of the coat.
	var path := [Vector3(.145,1.035,.122),Vector3(.065,1.135,.159),
		Vector3(-.045,1.26,.159),Vector3(-.145,1.375,.125),Vector3(-.168,1.412,.085)]
	for i in path.size()-1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i+1]
		var width := Vector3(.016,.012,0)
		builder.quad([a-width,a+width,b+width,b-width],
			[_uv(LEATHER_UV,0,1),_uv(LEATHER_UV,1,1),_uv(LEATHER_UV,1,0),_uv(LEATHER_UV,0,0)],
			[_torso_weights(a.y),_torso_weights(a.y),_torso_weights(b.y),_torso_weights(b.y)])
	# Small brass belt keepers at the front and back.
	for sign_z in [-1,1]:
		for sign_x in [-1,1]:
			_box(builder,Vector3(sign_x*.088,1.029,sign_z*.141),Vector3(.014,.052,.016),METAL_UV,_torso_weights(1.029))


func _build_belt_and_strap(builder: MailMesh) -> void:
	for side in SIDES:
		var a0 := TAU*float(side)/SIDES
		var a1 := TAU*float(side+1)/SIDES
		var points: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		var maps: Array[Dictionary] = []
		for corner in 4:
			var angle := a1 if corner in [1,2] else a0
			var p := Vector3(cos(angle)*.210,1.005 if corner < 2 else 1.052,sin(angle)*.155)
			points.append(p)
			uvs.append(_uv(LEATHER_UV,float(side+(1 if corner in [1,2] else 0))/SIDES,1.0 if corner < 2 else 0.0))
			maps.append(_torso_weights(p.y))
		builder.quad(points,uvs,maps)
	# Raised leather shoulder strap, split into spine/chest-weighted segments.
	var strap: Array[Vector3] = [Vector3(.145,1.052,-.125),Vector3(.060,1.15,-.157),Vector3(-.060,1.28,-.156),Vector3(-.170,1.39,-.108)]
	for i in strap.size()-1:
		var a := strap[i]
		var b := strap[i+1]
		var across := Vector3(b.y-a.y,a.x-b.x,0).normalized()*.018
		var points: Array[Vector3] = [a-across,a+across,b+across,b-across]
		var uvs: Array[Vector2] = [_uv(LEATHER_UV,0,1),_uv(LEATHER_UV,1,1),_uv(LEATHER_UV,1,0),_uv(LEATHER_UV,0,0)]
		var maps: Array[Dictionary] = []
		for point in points:
			maps.append(_torso_weights(point.y))
		builder.quad(points,uvs,maps)
	# Small rectangular buckle frame, joined to the same skinned surface.
	for block in [[Vector3(-.026,1.029,-.162),Vector3(.009,.041,.012)], [Vector3(.026,1.029,-.162),Vector3(.009,.041,.012)], [Vector3(0,1.049,-.162),Vector3(.052,.009,.012)], [Vector3(0,1.009,-.162),Vector3(.052,.009,.012)]]:
		_box(builder,block[0],block[1],METAL_UV,_torso_weights(1.029))


func _box(builder: MailMesh, center: Vector3, size: Vector3, rect: Rect2, weights: Dictionary) -> void:
	var points: Array[Vector3] = []
	for p in [Vector3(-1,-1,-1),Vector3(1,-1,-1),Vector3(1,1,-1),Vector3(-1,1,-1),Vector3(-1,-1,1),Vector3(1,-1,1),Vector3(1,1,1),Vector3(-1,1,1)]:
		points.append(center+p*size*.5)
	for face in [[0,1,2,3],[5,4,7,6],[4,0,3,7],[1,5,6,2],[3,2,6,7],[4,5,1,0]]:
		builder.quad([points[face[0]],points[face[1]],points[face[2]],points[face[3]]],[_uv(rect,0,1),_uv(rect,1,1),_uv(rect,1,0),_uv(rect,0,0)],[weights,weights,weights,weights])


func _build_coif(builder: MailMesh) -> void:
	# Coordinates are local to the head bone (rest world Y=1.57). The lower
	# drape overlaps the separate collar; no garment/hat duplication is needed.
	var rings := [[-.17,.165,.135],[-.095,.122,.119],[-.055,.117,.116],[.035,.129,.119],[.125,.123,.115],[.17,.092,.090]]
	for r in rings.size()-1:
		for side in SIDES:
			# Leave the eyes/nose/face unobscured: front quadrant open above chin.
			if r in [2,3] and side in [10,11,12,13]:
				continue
			var a0 := TAU*float(side)/SIDES
			var a1 := TAU*float(side+1)/SIDES
			var points: Array[Vector3] = [_point(rings[r],a0),_point(rings[r],a1),_point(rings[r+1],a1),_point(rings[r+1],a0)]
			var uvs: Array[Vector2] = []
			for corner in 4:
				uvs.append(_uv(MAIL_UV,float(side+(1 if corner in [1,2] else 0))/SIDES*.70,inverse_lerp(.17,-.17,points[corner].y)*.70))
			builder.quad(points,uvs,[{},{},{},{}])
	# A modest low dome, not a tall conical helmet. The metal patch shares the
	# same atlas and material as the mail; no alpha holes or separate rivets.
	var cap := [[.115,.125,.120],[.145,.119,.114],[.180,.096,.092],[.202,.057,.054]]
	for r in cap.size()-1:
		for side in SIDES:
			var a0 := TAU*float(side)/SIDES
			var a1 := TAU*float(side+1)/SIDES
			var points: Array[Vector3] = [_point(cap[r],a0),_point(cap[r],a1),_point(cap[r+1],a1),_point(cap[r+1],a0)]
			var uvs: Array[Vector2] = []
			for p in points:
				uvs.append(_uv(METAL_UV,p.x/.26+.5,p.z/.25+.5))
			builder.quad(points,uvs,[{},{},{},{}])
	for side in SIDES:
		var a0 := TAU*float(side)/SIDES
		var a1 := TAU*float(side+1)/SIDES
		var p0 := _point(cap[-1],a0)
		var p1 := _point(cap[-1],a1)
		builder.triangle(Vector3(0,.218,0),p0,p1,_uv(METAL_UV,.5,.5),_uv(METAL_UV,p0.x/.26+.5,p0.z/.25+.5),_uv(METAL_UV,p1.x/.26+.5,p1.z/.25+.5),{},{},{})
