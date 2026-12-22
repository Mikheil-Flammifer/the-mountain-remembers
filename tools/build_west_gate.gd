extends SceneTree
## Offline bake of the west-gate street. Metres in the valley X/Z plane.
## Each lot has a local +Z frontage. All props share one matte atlas.

const OUT := "res://assets/environments/harvest/west_gate.scn"
const STONE := Rect2(6, 6, 756, 500)
const WOOD := Rect2(774, 6, 244, 500)
const EARTH := Rect2(6, 518, 500, 500)
const RUG := Rect2(518, 518, 244, 500)
const WICKER := Rect2(774, 518, 244, 244)
const PLAIN := Rect2(774, 774, 244, 244)
const DARK := Color("49352b")
const CLAY := Color("c36241")
const HONEY := Color("efb551")
const GRAPE := Color("584061")
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

var village := StaticBody3D.new()
var mat := StandardMaterial3D.new()
var rng := RandomNumberGenerator.new()
var frame := Transform3D.IDENTITY
var shell := PackedVector3Array()
var footprints: Array[Transform3D] = []
var batch := SurfaceTool.new()


func _initialize() -> void:
	rng.seed = 1701
	village.name = "WestGate"
	mat.albedo_texture = preload("res://assets/environments/harvest/yard.webp")
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_begin()
	_houses()
	_finish("Houses", 540)
	_darbazi()
	_finish("OpenHall", 540)
	_yards()
	_finish("Gardens", 145)
	_harvest()
	_finish("Vintage", 78)
	_trading()
	_finish("Roadside", 85)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(shell)
	shape.backface_collision = true
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.name = "WallsAndObstacles"
	_attach(collision)
	village.set_meta("footprints", footprints)
	var scene := PackedScene.new()
	var error := scene.pack(village)
	if error == OK:
		error = ResourceSaver.save(scene, OUT, ResourceSaver.FLAG_COMPRESS)
	print("West gate bake: ", error_string(error), ", collision triangles ", shell.size() / 3)
	village.free()
	quit(error)


func _attach(node: Node) -> void:
	village.add_child(node)
	node.owner = village


func _begin() -> void:
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(mat)


func _finish(label: String, distance: float) -> void:
	batch.index()
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = batch.commit()
	part.visibility_range_end = distance
	part.visibility_range_end_margin = 8
	print(label, " triangles ", part.mesh.surface_get_array_index_len(0) / 3)
	_attach(part)
	_begin()


func _lot(x: float, z: float, degrees := 0.0) -> void:
	frame = Transform3D(Basis(UP, deg_to_rad(degrees)), Vector3(x, 0, z))


# Author faces counterclockwise and submit Godot's clockwise winding.
func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tile: Rect2, tint: Color) -> void:
	var normal := (b-a).cross(c-a).normalized()
	var uv := tile.position
	var end := tile.end
	# Keep stone courses and plank width consistent on short returns.
	if tile == STONE:
		end = uv + Vector2(minf(756, a.distance_to(b)*84), minf(500, b.distance_to(c)*140))
	elif tile == WOOD:
		end = uv + Vector2(minf(244, a.distance_to(b)*290), minf(500, b.distance_to(c)*175))
	var corners := [a, b, c, d]
	var coords := [Vector2(uv.x, end.y), end, Vector2(end.x, uv.y), uv]
	batch.set_normal(frame.basis * normal)
	batch.set_color(tint)
	var indices := [0, 2, 1] if c == d else [0, 2, 1, 0, 3, 2]
	for index in indices:
		batch.set_uv(coords[index] / 1024.0)
		batch.add_vertex(frame * corners[index])


func _block(center: Vector3, size: Vector3, tile := WOOD, tint := Color.WHITE,
		solid := false, basis := Basis.IDENTITY) -> void:
	var h := size * .5
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		# Vertical grain on posts, lengthwise grain on beams.
		if (tile == WOOD and size[u] > size[v]) or (tile == STONE and u == 1):
			var swap := u
			u = v
			v = swap
		for side: int in [-1, 1]:
			var p := center + basis[axis] * h[axis] * side
			var right := basis[u] * h[u] * side * (1 if u == (axis + 1) % 3 else -1)
			var top := basis[v] * h[v]
			var a := p-right-top
			var b := p+right-top
			var c := p+right+top
			var d := p-right+top
			_face(a, b, c, d, tile, tint)
			if solid and not (axis == 1 and side == -1 and p.y <= 0):
				shell.append_array(frame * PackedVector3Array([a,c,b,a,d,c]))


func _beam(a: Vector3, b: Vector3, width: float, tint := Color.WHITE) -> void:
	var along := a.direction_to(b)
	var side := along.cross(Z if absf(along.z) < .95 else X).normalized()
	_block((a+b)*.5, Vector3(width, a.distance_to(b), width), WOOD, tint, false,
		Basis(side, along, side.cross(along)))


# A spun profile can turn back inside the lip to leave a visible dark opening.
func _pot(at: Vector3, profile: Array, tint: Color, tile := PLAIN, sides := 10) -> void:
	for j in range(1, profile.size()):
		var low: Vector2 = profile[j-1]
		var high: Vector2 = profile[j]
		var band := tint.darkened(.52) if high.y < low.y else tint
		for i in sides:
			var a := X.rotated(UP, i*TAU/sides)
			var b := X.rotated(UP, (i+1)*TAU/sides)
			_face(at+a*low.x+UP*low.y, at+b*low.x+UP*low.y,
				at+b*high.x+UP*high.y, at+a*high.x+UP*high.y, tile, band)


func _jug(p: Vector3, s: float) -> void:
	_pot(p, [Vector2(.14,0)*s, Vector2(.27,.35)*s, Vector2(.24,.47)*s,
		Vector2(.10,.59)*s, Vector2(.10,.72)*s, Vector2(.14,.75)*s,
		Vector2(.08,.76)*s, Vector2(.07,.53)*s], CLAY)
	_beam(p+Vector3(.07,.67,0)*s, p+Vector3(.3,.60,0)*s, .04*s, CLAY)
	_beam(p+Vector3(.3,.60,0)*s, p+Vector3(.2,.43,0)*s, .04*s, CLAY)
	_pot(p,[Vector2(.26,.42)*s, Vector2(.257,.446)*s],Color("783a2c"))


func _door(x: float, z: float, open := false) -> void:
	var w := 2.25 if open else 1.28
	for side in [-1, 1]:
		_block(Vector3(x+side*(w+.16)*.5,1.1,z), Vector3(.18,2.2,.3), WOOD, Color("ab907e"))
	_block(Vector3(x,2.2,z), Vector3(w+.76,.22,.38))
	if open:
		return
	_block(Vector3(x,1.04,z), Vector3(w,2.08,.06), PLAIN, DARK)
	for i in 6:
		_block(Vector3(x+(i-2.5)*.21,1.03,z+.05), Vector3(.198,2.03,.07), WOOD,
			Color.WHITE.darkened(rng.randf_range(.06,.33)))
	for y in [.31, 1.72]:
		_block(Vector3(x,y,z+.12), Vector3(1.26,.11,.07))
		for dx in [-.48,.48]:
			_block(Vector3(x+dx,y,z+.16), Vector3.ONE*.055, PLAIN, DARK)
	_block(Vector3(x+.44,1,z+.13), Vector3(.07,.26,.08), PLAIN, DARK)


func _shutter(x: float, y: float, z: float, w := .56, h := .48) -> void:
	_block(Vector3(x,y,z), Vector3(w+.15,h+.16,.13), WOOD)
	_block(Vector3(x,y,z+.07), Vector3(w,h,.04), PLAIN, Color("231e21"))
	for side in [-1, 1]:
		_block(Vector3(x+side*w*.75,y,z+.1), Vector3(w*.48,h,.09), WOOD, Color("c4a68f"))
	_block(Vector3(x,y-h*.5,z+.08), Vector3(w+.34,.08,.26))
	if h > 1.0:
		for i in 5:
			_block(Vector3(x+(i-2)*.18,y,z+.11), Vector3(.044,h,.04))
			_block(Vector3(x,y+(i-2)*.28,z+.12), Vector3(w,.058,.04))


func _eaves(w: float, d: float, y: float) -> void:
	_block(UP*y, Vector3(w+.34,.19,d+.36), WOOD, Color("8e8577"))
	for i in int(w):
		_block(Vector3(i-w*.5+.6,y-.08,d*.5+.2), Vector3(.18,.22,.57))
	_block(UP*(y+.18), Vector3(w+.56,.24,d+.58), EARTH, Color("c9b697"))
	_block(UP*(y+.32), Vector3(w+.38,.1,d+.39), EARTH, Color("d2d2af"),true)


func _house(x: float, z: float, yaw: float, w: float, d: float, height: float, type: int) -> void:
	_lot(x,z,yaw)
	footprints.append(frame.scaled_local(Vector3(w/10,1,d/7)))
	var tint := [Color("ddc9ad"), Color("cbd3cc"), Color("fff2d8"), Color("f7d8bb")]
	_block(UP*(height*.5-.1), Vector3(w,height+.2,d), STONE, tint[type], true)
	_door(-w*.18, d*.5+.016)
	if type != 0:
		_shutter(w*.24,1.57,d*.5)
	_eaves(w,d,height)
	if type == 3:
		_balcony(d*.5)
	elif type == 1:
		# Turf bank against the back of the low dwelling.
		_bank(w*.49,d*.5,4.8,height+.36)
		_block(UP*(height+.39), Vector3(2.4,.19,2.4), EARTH)
		_eye(height+.5)


func _eye(y: float) -> void:
	for side in [-1,1]:
		_block(Vector3(side*.57,y,0), Vector3(.13,.17,1.26))
		_block(Vector3(0,y,side*.57), Vector3(1.02,.17,.13))
	_block(UP*(y-.08), Vector3(1,.02,1), PLAIN, Color("302521"))


func _balcony(z: float) -> void:
	_block(Vector3(0,2.61,z+.93), Vector3(10,.22,2.05), WOOD, Color.WHITE, true)
	for x in [-4.7, -2.35, 0, 2.35, 4.7]:
		_block(Vector3(x,2.64,z+1.77), Vector3(.19,5.28,.19), WOOD, Color.WHITE, true)
		for side in [-1,1]:
			_beam(Vector3(x,4.56,z+1.77), Vector3(x+side*.65,5.22,z+1.77),.11)
		if x != 0:
			_shutter(x*.78,3.83,z,1.03,1.61)
	_block(Vector3(0,5.29,z+1), Vector3(10.6,.19,2.45))
	_block(Vector3(0,3.55,z+1.78), Vector3(9.84,.12,.2))
	for i in 45:
		_block(Vector3((i-22)*.21,3.11,z+1.78), Vector3(.064,.83,.09))
	for x in [-3.4, 1.25]:
		_block(Vector3(x,2.58,z+1.91), Vector3(1.65,2.1,.048), RUG)


func _houses() -> void:
	_house(-76,-16, 4, 9,7,2.65,1)
	_house(-91,-15,-6, 8,6,2.5,0)
	_house(-105,-18, 6, 10,8,2.88,2)
	_house(-75, 6,176, 8,6,2.65,2)
	_house(-94, 9,185, 12,8,5.27,3)
	_house(-98,28,-83, 10,7,2.62,1)
	_house(-125,16,86, 9,7,2.76,0)
	_house(-123,33,99, 11,7,2.81,2)


func _bank(half: float, rear: float, length: float, height: float) -> void:
	# Only the sloping top is walkable. The ends follow the same grade so
	# no rotated corners can protrude through the wall or leave a void.
	var a := Vector3(-half,-.08,-rear-length)
	var b := Vector3(half,-.08,-rear-length)
	var c := Vector3(half,height,-rear)
	var d := Vector3(-half,height,-rear)
	var e := Vector3(half,-.24,-rear)
	var f := Vector3(-half,-.24,-rear)
	_face(b,a,d,c,EARTH,Color("c7ce8c"))
	_face(c,e,b,b,EARTH,Color("ae9f84"))
	_face(a,f,d,d,EARTH,Color("ae9f84"))
	shell.append_array(frame * PackedVector3Array([a,b,c, a,c,d, c,b,e, a,d,f]))


func _darbazi() -> void:
	_lot(-117,-5,90)
	footprints.append(frame.scaled_local(Vector3(1,1,1.36)))
	for side in [-1,1]:
		_block(Vector3(side*4.86,1.3,0), Vector3(.48,2.8,9.6), STONE, Color.WHITE, true)
		_block(Vector3(side*2.87,1.3,4.57), Vector3(3.5,2.8,.46), STONE, Color.WHITE, true)
		# Two dedabodzi with stepped capitals and contrasting incised bands.
		var p: Vector3 = X*side*2.22
		_block(p+UP*1.42, Vector3(.35,2.84,.37), WOOD, Color("d5ad8f"), true)
		for i in 3:
			_block(p+UP*(2.32+i*.14), Vector3(.55+i*.4,.15,.51))
		for y in [.39,1.72,1.81,2.15]:
			_block(p+UP*y, Vector3(.39,.055,.41), WOOD, Color("87665b"))
		for y in [.7,1.03,1.36]:
			_block(p+UP*y+Z*.19, Vector3(.19,.19,.02), WOOD, Color("eacb93"),false,Basis(Z,PI*.25))
			_block(p+UP*y+Z*.21, Vector3(.09,.09,.02), PLAIN, DARK,false,Basis(Z,PI*.25))
		_block(p+UP*2.71, Vector3(.27,.22,9.75), WOOD)
	_block(Vector3(0,1.3,-4.57), Vector3(9.26,2.8,.46), STONE, Color("ac9685"), true)
	_block(Vector3(0,2.48,4.57), Vector3(2.25,.46,.46), WOOD, Color.WHITE, true)
	_door(0,4.86,true)
	_block(Vector3(0,.012,0), Vector3(9.34,.02,8.78), EARTH, Color("b69781"))
	# Overlapping rings of beams narrow to a real sky opening.
	for i in 7:
		var span := 5.18-i*.67
		var inner := span-.72
		var y := 2.82+i*.209
		for side in [-1,1]:
			var p := Vector3(side*(span-.36),y,0)
			for turn in 2:
				var width := 2*span if turn == 0 else 2*inner
				var size := Vector3(.72,.23,width)
				var basis := Basis(UP,turn*PI*.5)
				var center := basis*p
				_block(center,size,WOOD,Color("c69370"),true,basis)
				_block(center+UP*.16,Vector3(.73,.13,width),EARTH,Color("c5c3a6"),false,basis)
	# A bank climbing up to the rear eaves.
	_bank(4.8,4.8,5.7,3.05)
	_block(Vector3(0,1.52,-4.21),Vector3(2.26,2.12,.04),RUG,Color("bba18d"))
	_block(Vector3(0,2.59,-4.21),Vector3(2.59,.07,.1))
	_block(Vector3(0,.32,-3.82),Vector3(3.74,.61,.82),WOOD,Color("a69387"),true)
	_jug(Vector3(-1.46,.63,-3.81),.92)
	_basket(Vector3(.94,.63,-3.81),HONEY)
	_pot(UP*.02,[Vector2(.86,0),Vector2(.82,.15),Vector2(.62,.15),Vector2(.58,0)],Color("817366"),STONE,12)
	_block(UP*.057,Vector3(1,.05,1),PLAIN,Color("423634"))
	for i in 5:
		var angle := i*2.4
		_beam(X.rotated(UP,angle)*.48+UP*.14, UP*.31,.11,Color("816e68"))
	_block(Vector3(-3.54,.29,-1.46), Vector3(1.44,.52,3.62), WOOD, Color.WHITE, true)
	_block(Vector3(-3.54,.57,-1.46), Vector3(1.47,.08,3.7), RUG)
	for i in 3:
		_jug(Vector3(3.7,.03,i-2.5),1.3-.2*i)


func _fence(a: Vector3, b: Vector3, stone := false) -> void:
	var length := a.distance_to(b)
	var axis := a.direction_to(b)
	var cross := axis.cross(UP)
	var center := (a+b)*.5
	var basis := Basis(axis, UP, cross)
	if stone:
		_block(center+UP*.38,Vector3(length,.83,.43),STONE,Color("ddceb7"),true,basis)
		for i in ceili(length/.62):
			_block(a+axis*(i+.5)*.62+UP*.84, Vector3(.6,rng.randf_range(.11,.2),.51),
				STONE,Color.WHITE,false,basis)
		return
	# One collision strip for the whole hurdle, independent of the weave.
	_block(center+UP*.41, Vector3(length,.84,.032), WOOD, Color("5f584b"),true,basis)
	var count := ceili(length/.79)
	for i in count+1:
		var p := a.lerp(b,float(i)/count)
		var height := rng.randf_range(.96,1.19)
		_block(p+UP*height*.5,Vector3(.094,height,.094))
		if i == count:
			continue
		for row in 8:
			var reach := cross*(.068 if (row+i)%2 else -.068)
			var level := p+UP*(.06+row*.109)
			var end := level+axis*(length/count)-reach+UP*rng.randf_range(-.034,.034)
			_beam(level+reach,end,rng.randf_range(.046,.075),Color("c8ac84"))


func _yards() -> void:
	_lot(0,0)
	for x in [-82,-70,-98]:
		_fence(Vector3(x,0,-16),Vector3(x,0,-8.3))
	_fence(Vector3(-82,0,-8.3),Vector3(-78,0,-8.3))
	_fence(Vector3(-74,0,-8.3),Vector3(-70,0,-8.3))
	_fence(Vector3(-99,0,.4),Vector3(-94,0,.4),true)
	_fence(Vector3(-90,0,.4),Vector3(-84,0,.4),true)
	_fence(Vector3(-84,0,.4),Vector3(-84,0,11),true)
	_fence(Vector3(-81,0,1),Vector3(-76,0,1))
	_fence(Vector3(-110,0,-10),Vector3(-100,0,-10),true)
	_fence(Vector3(-118,0,10),Vector3(-118,0,14))
	_fence(Vector3(-118,0,18),Vector3(-118,0,25))
	_fence(Vector3(-118,0,25),Vector3(-126,0,25))
	_fence(Vector3(-106,0,21),Vector3(-106,0,26),true)
	_fence(Vector3(-106,0,31),Vector3(-106,0,35),true)
	# A grape arbor over the entrance to the wine yard.
	_lot(-76,-10)
	for side in [-1,1]:
		for z in [-1.27,1.27]:
			_block(Vector3(1.69*side,1.37,z),Vector3(.13,2.74,.13),WOOD,Color.WHITE,true)
		_block(Vector3(1.69*side,2.62,0),Vector3(.14,.19,3.18))
	for i in 8:
		var x := (i-3.5)*.51
		_block(Vector3(x,2.72,0),Vector3(.1,.13,3.32))
		for j in 6:
			var p := Vector3(x,rng.randf_range(2.71,2.91),j*.56-1.4)
			var shade := [Color("657137"),Color("95802e"),Color("495f34"),Color("a57836")]
			for k in 3:
				var offset := X.rotated(UP,k*2.4+rng.randf())*rng.randf_range(.14,.37)
				_fruit(p+offset,rng.randf_range(.23,.41),shade[rng.randi()%4],.52)
			if (i+j)%3 == 0:
				var bunch := p-UP*rng.randf_range(.37,.58)
				_beam(p,bunch+UP*.12,.018)
				for k in 8:
					var offset := X.rotated(UP,k*2.4)*(.016+.011*k)
					_fruit(bunch+offset+UP*k*.033,.065,GRAPE.lerp(Color("975578"),rng.randf()*.45))


func _fruit(p: Vector3, r: float, color: Color, height := 1.0) -> void:
	_pot(p, [Vector2(.26*r,-.84*r*height),Vector2(r,0),Vector2(.18*r,.91*r*height)],color,PLAIN,6)


func _basket(p: Vector3, color: Color) -> void:
	_pot(p,[Vector2(.21,0),Vector2(.37,.43),Vector2(.39,.48),Vector2(.32,.48)],Color.WHITE,WICKER)
	for i in 12:
		var ring := X.rotated(UP, i*2.4)*(.24 if i<8 else .115)
		_fruit(p+ring+UP*(.46 if i<8 else .57),.106,color.darkened(rng.randf_range(0,.21)))


func _harvest() -> void:
	_lot(-76,-10)
	for i in 3:
		var p := Vector3(-3.95+i*.93,0,-.22)
		_pot(p,[Vector2(.45,-.15),Vector2(.34,.08),Vector2(.39,.15),
			Vector2(.27,.17),Vector2(.28,.01)],CLAY)
		_block(p+UP*.14,Vector3(.57,.1,.57),WOOD)
	# Satsnakheli with an open trough, end pieces and two cradles.
	var trough := Vector3(3.68,.58,.04)
	_block(trough-UP*.21,Vector3(.74,.36,3.47),WOOD,Color.WHITE,true)
	for side in [-1,1]:
		_block(trough+X*.36*side,Vector3(.11,.52,3.46),WOOD,Color.WHITE,false,Basis(Z,-side*.19))
		_block(trough+Z*1.69*side,Vector3(.72,.5,.09))
		_block(trough+Z*1.24*side-UP*.45,Vector3(1,.32,.24))
	_basket(Vector3(2.51,0,.35),GRAPE)
	_lot(-91,-10)
	# Tone, pottery, split firewood.
	_pot(X*2.74,[Vector2(.7,0),Vector2(.66,.53),Vector2(.46,.85),
		Vector2(.35,.85),Vector2(.36,.09)],CLAY,PLAIN,14)
	_block(X*2.74+UP*.22,Vector3(.73,.47,.73),PLAIN,DARK,true)
	for row in 5:
		for j in 8-row:
			var p := Vector3(-2.8+(j+.5*row)*.175,.095+row*.18,-.48)
			_block(p,Vector3(.17,.175,rng.randf_range(.76,1.09)),WOOD)
	_jug(Vector3(.54,0,-.83),1.35)
	_jug(Vector3(.99,0,-.44),.86)
	# Fruit drying on wicker beside the flat roof edge.
	_lot(-91,-15,-6)
	for tray in 2:
		var p := Vector3(tray*1.35,2.91,2)
		_block(p,Vector3(1.13,.09,1.92),WICKER)
		for j in 20:
			_fruit(p+Vector3((j%4)*.26-.4,.08,floorf(j/4.0)*.33-.66),.106,HONEY,.47)
	_lot(-120,21)
	for i in 3:
		_block(Vector3(-i*1.1,.1,0),Vector3(.86,.2,4),EARTH)
		for j in 7:
			_fruit(Vector3(-i*1.1,.31,j*.53-1.6),.29,Color("81914b"))


func _cart() -> void:
	_block(UP*.71,Vector3(1.36,.19,2.42),WOOD,Color.WHITE,true)
	_block(UP*.57,Vector3(2.21,.16,.18))
	for side in [-1,1]:
		for y in [.91,1.13]:
			_block(Vector3(side*.66,y,0),Vector3(.09,.13,2.39))
		for z in [-1.03,0,1.03]:
			_block(Vector3(side*.69,.97,z),Vector3(.1,.69,.1))
		_beam(Vector3(side*.42,.68,1),Vector3(side*.47,.055,3.2),.114)
		var hub := Vector3(side*.93,.58,0)
		for i in 16:
			var r := UP.rotated(X,i*TAU/16.0)
			var next := UP.rotated(X,(i+1)*TAU/16.0)
			_beam(hub+r*.55,hub+next*.55,.098,Color("ab8d74"))
			if i%2 == 0:
				_beam(hub,hub+r*.54,.058)
	_jug(Vector3(.22,.81,-.64),1.24)
	_basket(Vector3(-.2,.81,.48),HONEY)
	_basket(Vector3(.22,.81,-.11),GRAPE)


func _trading() -> void:
	_lot(-103,2.1,103)
	_cart()
	_lot(-104,-8,-83)
	_block(UP*.031,Vector3(1.97,.048,4.13),RUG)
	_basket(Vector3(-.43,.06,-1.41),Color("c54438"))
	_basket(Vector3(.39,.06,-1.26),HONEY)
	_jug(Vector3(.21,.06,1.26),1.38)
	_jug(Vector3(-.39,.06,1.55),1.04)
	for i in 7:
		_fruit(Vector3((i%2)*.72-.4,.17,floorf(i*.5)*.38-.61),.206,Color("ffcd86"),.51)
	_lot(-109,.2,14)
	_block(UP*.035,Vector3(2,.049,2.87),WICKER)
	for i in 3:
		_jug(Vector3(.32,.06,i*.82-.87),1.35-i*.21)
	_basket(Vector3(-.45,.06,-.63),GRAPE)
	_basket(Vector3(-.47,.06,.24),Color("c2c76a"))
