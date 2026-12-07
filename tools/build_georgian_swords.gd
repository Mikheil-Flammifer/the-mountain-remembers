extends SceneTree
## Offline recipe for two original Georgian-inspired sword adaptations.
## Run after texture import: godot --headless --path . --script res://tools/build_georgian_swords.gd
## Components remain authoring concepts and labels; one mesh renders each weapon.

const OUTPUT := "res://actors/humanoid/equipment/"
const MATERIALS := "res://assets/equipment/materials/"
const TEXTURES := "res://assets/equipment/textures/"
const IRON_UV := Rect2(0.04,0.04,0.55,0.91)
const HORN_UV := Rect2(0.70,0.04,0.25,0.40)
const BRASS_UV := Rect2(0.70,0.56,0.25,0.38)


class SwordMesh extends RefCounted:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var parts: Dictionary[StringName,Vector2i] = {}
	var part_start: int = 0

	func triangle(a: Vector3,b: Vector3,c: Vector3,ua: Vector2,ub: Vector2,uc: Vector2,outward: Vector3,tint: Color=Color.WHITE) -> void:
		var normal := (c-a).cross(b-a).normalized()
		if normal.dot(outward)<0.0:
			var swap:=b
			b=c
			c=swap
			var uv_swap:=ub
			ub=uc
			uc=uv_swap
			normal=-normal
		for entry in [[a,ua],[b,ub],[c,uc]]:
			indices.append(vertices.size())
			vertices.append(entry[0])
			normals.append(normal)
			uvs.append(entry[1])
			colors.append(tint)

	func finish_part(id: StringName) -> void:
		var end:=indices.size()/3
		parts[id]=Vector2i(part_start,end-part_start)
		part_start=end

	func finish(material: Material) -> ArrayMesh:
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_TEX_UV]=uvs
		arrays[Mesh.ARRAY_COLOR]=colors
		arrays[Mesh.ARRAY_INDEX]=indices
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,material)
		return mesh


func _initialize() -> void:
	for id: String in ["curved","straight"]:
		var texture:=load(TEXTURES+"georgian_"+id+"_sword.webp") as Texture2D
		assert(texture!=null and texture.get_size()==Vector2(1000,1000))
		var material:=StandardMaterial3D.new()
		material.resource_name="Georgian-inspired "+id+" sword atlas"
		material.albedo_texture=texture
		material.vertex_color_use_as_albedo=true
		material.metallic=0.35
		material.roughness=0.76
		material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var material_path:=MATERIALS+"georgian_"+id+"_sword.tres"
		assert(ResourceSaver.save(material,material_path,ResourceSaver.FLAG_CHANGE_PATH)==OK)
		material=load(material_path) as StandardMaterial3D
		var scene:=_build(id=="curved",material)
		var packed:=PackedScene.new()
		assert(packed.pack(scene)==OK)
		assert(ResourceSaver.save(packed,OUTPUT+"georgian_"+id+"_sword.tscn")==OK)
		print("Saved %s sword: %d triangles, one surface, %s" % [id,scene.get_meta("triangles"),(scene.get_child(0) as MeshInstance3D).mesh.get_aabb()])
		scene.free()
	quit()


func _build(curved: bool,material: Material) -> Node3D:
	var mesh:=SwordMesh.new()
	_blade(mesh,curved)
	mesh.finish_part(&"blade")
	# A small shaped crossguard, with its quillons kept clear of the fist.
	var outline:=PackedVector2Array([
		Vector2(-.105,-.078),Vector2(-.097,-.063),Vector2(-.040,-.071),
		Vector2(-.018,-.060),Vector2(.018,-.060),Vector2(.040,-.071),
		Vector2(.097,-.063),Vector2(.105,-.078),Vector2(.096,-.094),
		Vector2(.027,-.087),Vector2(.014,-.106),Vector2(-.014,-.106),
		Vector2(-.027,-.087),Vector2(-.096,-.094),
	]) if curved else PackedVector2Array([
		Vector2(-.104,-.066),Vector2(.104,-.066),Vector2(.111,-.073),
		Vector2(.111,-.086),Vector2(.104,-.093),Vector2(.027,-.093),
		Vector2(.015,-.104),Vector2(-.015,-.104),Vector2(-.027,-.093),
		Vector2(-.104,-.093),Vector2(-.111,-.086),Vector2(-.111,-.073),
	])
	_extrude(mesh,outline,.012,IRON_UV,Color(.78,.78,.78))
	mesh.finish_part(&"guard")
	var grip: Array = [
		[Vector3(0,-.061,0),Vector2(.022,.016)],
		[Vector3(0,-.032,0),Vector2(.020,.016)],
		[Vector3(-.003 if curved else 0.0,.034,0),Vector2(.020,.015)],
		[Vector3(-.012 if curved else 0.0,.079,0),Vector2(.024,.016)],
	]
	_loft(mesh,grip,8,HORN_UV)
	mesh.finish_part(&"grip")
	# Thin brass ferrules are part of the joined grip, not extra scene nodes.
	for y: float in [-.057,.071]:
		var x:=(-.010 if y>0.0 else 0.0) if curved else 0.0
		_loft(mesh,[[Vector3(x,y,0),Vector2(.024,.018)],[Vector3(x,y+.009,0),Vector2(.024,.018)]],8,BRASS_UV)
	mesh.finish_part(&"grip_fittings")
	var pommel:=PackedVector2Array([
		Vector2(-.035,.075),Vector2(.011,.075),Vector2(.014,.091),
		Vector2(.007,.106),Vector2(-.012,.115),Vector2(-.038,.109),
		Vector2(-.047,.094),Vector2(-.040,.087),
	]) if curved else PackedVector2Array([
		Vector2(-.024,.078),Vector2(.024,.078),Vector2(.031,.091),
		Vector2(.022,.110),Vector2(0,.119),Vector2(-.022,.110),
		Vector2(-.031,.091),
	])
	_extrude(mesh,pommel,.018,BRASS_UV,Color(.85,.85,.85))
	mesh.finish_part(&"pommel")
	var root:=Node3D.new()
	root.name="GeorgianCurvedSword" if curved else "GeorgianStraightSword"
	root.set_meta("triangles",mesh.indices.size()/3)
	root.set_meta("source_recipe","res://tools/build_georgian_swords.gd")
	root.set_meta("component_triangle_ranges",mesh.parts)
	var instance:=MeshInstance3D.new()
	instance.name="Sword"
	instance.skeleton=NodePath("")
	instance.mesh=mesh.finish(material)
	instance.mesh.resource_name=root.name
	root.add_child(instance)
	instance.owner=root
	return root


func _blade(mesh: SwordMesh,curved: bool) -> void:
	# Two shallow fuller grooves are shaped into the section; the curved blade
	# retains a thick back, while the straight blade tapers to two cutting edges.
	var section:=PackedVector2Array([
		Vector2(-1,-.58),Vector2(-1,.58),Vector2(-.68,.85),Vector2(-.30,.85),
		Vector2(-.14,.40),Vector2(.14,.40),Vector2(.30,.80),Vector2(.62,.62),
		Vector2(1,0),Vector2(.62,-.62),Vector2(.30,-.80),Vector2(.14,-.40),
		Vector2(-.14,-.40),Vector2(-.30,-.85),Vector2(-.68,-.85),
	]) if curved else PackedVector2Array([
		Vector2(-1,0),Vector2(-.65,.66),Vector2(-.27,.86),Vector2(-.14,.40),
		Vector2(.14,.40),Vector2(.27,.86),Vector2(.65,.66),Vector2(1,0),
		Vector2(.65,-.66),Vector2(.27,-.86),Vector2(.14,-.40),
		Vector2(-.14,-.40),Vector2(-.27,-.86),Vector2(-.65,-.66),
	])
	var stations:=PackedFloat32Array([0,.12,.25,.39,.53,.67,.79,.88,.95,1])
	var rings: Array[PackedVector3Array] = []
	for t: float in stations:
		var points:=PackedVector3Array()
		var center:=Vector3(.112*pow(t,2.6) if curved else 0.0,-.097-.697*t,0)
		var half_width:=lerpf(.025,.020,t) if curved else lerpf(.028,.017,t)
		if t>.87:
			half_width*=maxf(.012,(1.0-t)/.13)
		var thickness:=lerpf(.006,.004,t) if t<.95 else lerpf(.004,.0004,(t-.95)/.05)
		for profile: Vector2 in section:
			# End at one true point; a microscopic fullered endcap adds no useful
			# silhouette detail and creates unnecessarily tiny triangles.
			points.append(center if t==1.0 else center+Vector3(profile.x*half_width,0,profile.y*thickness))
		rings.append(points)
	for ring in rings.size()-1:
		var t0:=stations[ring]
		var t1:=stations[ring+1]
		for side in section.size():
			var next: int=(side+1)%section.size()
			var a:=rings[ring][side]
			var b:=rings[ring+1][side]
			var c:=rings[ring+1][next]
			var d:=rings[ring][next]
			var ua:=_uv(IRON_UV,Vector2((section[side].x+1)*.5,t0))
			var ub:=_uv(IRON_UV,Vector2((section[side].x+1)*.5,t1))
			var uc:=_uv(IRON_UV,Vector2((section[next].x+1)*.5,t1))
			var ud:=_uv(IRON_UV,Vector2((section[next].x+1)*.5,t0))
			var outward:=Vector3(section[side].x+section[next].x,0,section[side].y+section[next].y)
			var fuller:=absf(section[side].x)<.2 and absf(section[next].x)<.2
			var edge:=absf(section[side].x)>.6 or absf(section[next].x)>.6
			var tint:=Color(.64,.66,.67) if fuller else (Color.WHITE if edge else Color(.86,.87,.88))
			if ring==rings.size()-2:
				mesh.triangle(a,b,d,ua,ub,ud,outward,tint)
			else:
				mesh.triangle(a,b,c,ua,ub,uc,outward,tint)
				mesh.triangle(a,c,d,ua,uc,ud,outward,tint)
	for cap: int in [0]:
		var polygon:=PackedVector2Array()
		for point: Vector3 in rings[cap]:
			polygon.append(Vector2(point.x,point.z))
		var triangles:=Geometry2D.triangulate_polygon(polygon)
		for index in range(0,triangles.size(),3):
			var uv:=_uv(IRON_UV,Vector2(.5,stations[cap]))
			mesh.triangle(rings[cap][triangles[index]],rings[cap][triangles[index+1]],rings[cap][triangles[index+2]],uv,uv,uv,Vector3.UP if cap==0 else Vector3.DOWN)


func _extrude(mesh: SwordMesh,outline: PackedVector2Array,half_depth: float,region: Rect2,tint: Color) -> void:
	var triangles:=Geometry2D.triangulate_polygon(outline)
	var bounds:=Rect2(outline[0],Vector2.ZERO)
	for point: Vector2 in outline:
		bounds=bounds.expand(point)
	for sign_z: int in [-1,1]:
		for index in range(0,triangles.size(),3):
			var a:=outline[triangles[index]]
			var b:=outline[triangles[index+1]]
			var c:=outline[triangles[index+2]]
			mesh.triangle(Vector3(a.x,a.y,half_depth*sign_z),Vector3(b.x,b.y,half_depth*sign_z),Vector3(c.x,c.y,half_depth*sign_z),_uv(region,(a-bounds.position)/bounds.size),_uv(region,(b-bounds.position)/bounds.size),_uv(region,(c-bounds.position)/bounds.size),Vector3(0,0,sign_z),tint)
	var clockwise:=Geometry2D.is_polygon_clockwise(outline)
	for index in outline.size():
		var a:=outline[index]
		var b:=outline[(index+1)%outline.size()]
		var edge:=b-a
		var outward:=Vector3(-edge.y,edge.x,0) if clockwise else Vector3(edge.y,-edge.x,0)
		var uv:=region.get_center()
		mesh.triangle(Vector3(a.x,a.y,-half_depth),Vector3(b.x,b.y,-half_depth),Vector3(b.x,b.y,half_depth),uv,uv,uv,outward,tint)
		mesh.triangle(Vector3(a.x,a.y,-half_depth),Vector3(b.x,b.y,half_depth),Vector3(a.x,a.y,half_depth),uv,uv,uv,outward,tint)


func _loft(mesh: SwordMesh,rings: Array,sides: int,region: Rect2) -> void:
	for ring in rings.size()-1:
		for side in sides:
			var t0:=TAU*side/sides
			var t1:=TAU*(side+1)/sides
			var a:=_ring_point(rings[ring],t0)
			var b:=_ring_point(rings[ring+1],t0)
			var c:=_ring_point(rings[ring+1],t1)
			var d:=_ring_point(rings[ring],t1)
			var ua:=_uv(region,Vector2(float(side)/sides,float(ring)/(rings.size()-1)))
			var ub:=_uv(region,Vector2(float(side)/sides,float(ring+1)/(rings.size()-1)))
			var uc:=_uv(region,Vector2(float(side+1)/sides,float(ring+1)/(rings.size()-1)))
			var ud:=_uv(region,Vector2(float(side+1)/sides,float(ring)/(rings.size()-1)))
			var outward:=Vector3(cos((t0+t1)*.5),0,sin((t0+t1)*.5))
			mesh.triangle(a,b,c,ua,ub,uc,outward)
			mesh.triangle(a,c,d,ua,uc,ud,outward)
	for cap: int in [0,rings.size()-1]:
		for side in sides:
			var a:=_ring_point(rings[cap],TAU*side/sides)
			var b:=_ring_point(rings[cap],TAU*(side+1)/sides)
			var uv:=region.get_center()
			mesh.triangle(rings[cap][0],a,b,uv,uv,uv,Vector3.DOWN if cap==0 else Vector3.UP)


func _ring_point(ring: Array,angle: float) -> Vector3:
	return ring[0]+Vector3(cos(angle)*ring[1].x,0,sin(angle)*ring[1].y)


func _uv(region: Rect2,point: Vector2) -> Vector2:
	return region.position+region.size*point
