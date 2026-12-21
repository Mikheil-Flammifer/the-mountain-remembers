extends "res://tools/build_humanoid.gd"
## Bake Xizane's region overrides against the shared humanoid bind pose.
const DEST := "res://actors/player/appearance/"
const HEAD := {5:1.0}
const SKIN := Color("b88263")
const BROWN := Color("332621")
const WOOL := Color("62272b")

func _initialize() -> void:
	_material = load(OUTPUT + "palette.tres")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	var face := MeshBuilder.new()
	_portrait(face)
	_collar(face)
	_write(face,"head")
	_hands()
	_body()
	var boots := MeshBuilder.new()
	for side in [-1,1]:
		_boot(boots,side)
	_write(boots,"feet")
	quit()


func _write(builder: MeshBuilder, part: String) -> void:
	_save_part(builder.finish(_material),part)


func _save_part(mesh: ArrayMesh, part: String) -> void:
	mesh.resource_name = "Xizane " + part
	var error := ResourceSaver.save(mesh, DEST + part + ".tres")
	assert(error == OK)
	print(part, " triangles ",mesh.surface_get_array_index_len(0)/3)


# Loft faces are emitted as independent triangles. Average normals only
# within the current anatomical feature, retaining the edge of each layer.
func _smooth(m: MeshBuilder, start: int) -> void:
	var sums := {}
	for i in range(start,m.vertices.size()):
		var key := m.vertices[i].snapped(Vector3.ONE*.00001)
		sums[key] = sums.get(key,Vector3.ZERO)+m.normals[i]
	for i in range(start,m.vertices.size()):
		var key := m.vertices[i].snapped(Vector3.ONE*.00001)
		m.normals[i] = m.normals[i].lerp(sums[key].normalized(),.83).normalized()


func _body() -> void:
	var shirt := MeshBuilder.new()
	var sleeves := MeshBuilder.new()
	var arms := MeshBuilder.new()
	var thighs := MeshBuilder.new()
	var calves := MeshBuilder.new()
	var flax := Color("afa082")
	var pants := Color("504438")
	var waist := {1:.78,2:.22}
	var chest := {3:1.0}
	shirt.loft([_r(0,.984,.164,.11,waist),
		_r(0,1.024,.159,.108,waist),_r(0,1.047,.161,.109,waist),
		_r(0,1.071,.173,.119,{2:.75,1:.25}),_r(0,1.10,.170,.116,{2:1.0}),
		_r(0,1.18,.184,.121,{2:.73,3:.27}),_ring(0,1.264,-.008,.203,.129,{2:.28,3:.72}),
		_r(0,1.345,.216,.115,chest),_r(0,1.383,.204,.103,chest),
		_r(0,1.424,.115,.084,chest),_r(0,1.448,.073,.072,{3:.7,4:.3})],flax,20)
	_smooth(shirt,0)
	shirt.loft([_r(0,.988,.184,.121,waist),_r(0,1.018,.174,.119,waist),
		_r(0,1.043,.172,.118,waist)],LEATHER,20,false)
	shirt.box(Vector3(0,1.015,-.121),Vector3(.059,.033,.008),BRASS,waist)
	shirt.box(Vector3(0,1.015,-.126),Vector3(.046,.021,.006),LEATHER,waist)
	for s: int in [-1,1]:
		var a := 6 if s < 0 else 9
		var t := 12 if s < 0 else 15
		var elbow := {a:.48,a+1:.52}
		var cuff := {a:.94,a+1:.06}
		var start := sleeves.vertices.size()
		sleeves.loft([_r(s*.281,1.207,.068,.069,cuff),_r(s*.28,1.219,.076,.077,cuff),
			_r(s*.276,1.24,.067,.069,{a:1.0}),_r(s*.263,1.276,.075,.077,{a:1.0}),
			_r(s*.241,1.331,.08,.086,{a:.93,3:.07}),_r(s*.214,1.373,.082,.09,{a:.72,3:.28}),
			_r(s*.198,1.398,.063,.075,{a:.48,3:.52}),_r(s*.183,1.416,.038,.048,{a:.23,3:.77})],flax,14)
		_smooth(sleeves,start)
		sleeves.loft([_r(s*.282,1.203,.07,.072,cuff),_r(s*.28,1.222,.077,.079,cuff)],
			Color("887454"),14,false)
		start = arms.vertices.size()
		arms.loft([_r(s*.344,.995,.028,.028,{a+1:.55,a+2:.45}),
			_r(s*.338,1.025,.035,.037,{a+1:.85,a+2:.15}),_r(s*.326,1.071,.043,.046,{a+1:1.0}),
			_r(s*.314,1.119,.054,.054,{a:.08,a+1:.92}),_ring(s*.302,1.159,.004,.051,.052,elbow),
			_r(s*.29,1.188,.049,.051,{a:.8,a+1:.2}),_r(s*.275,1.237,.056,.058,cuff)],SKIN,14)
		_smooth(arms,start)
		arms.loft([_r(s*.341,1.007,.036,.036,{a+1:.54,a+2:.46}),
			_r(s*.338,1.023,.039,.04,{a+1:.82,a+2:.18}),
			_r(s*.334,1.043,.042,.043,{a+1:1.0})],LEATHER,14,false)
		var knee := {t:.48,t+1:.52}
		var shin := {t+1:1.0}
		_trouser_leg(thighs,s,t,pants)
		start = calves.vertices.size()
		calves.loft([_r(s*.11,.367,.062,.063,shin),_r(s*.11,.425,.069,.071,shin),
			_r(s*.11,.444,.079,.082,shin),_r(s*.11,.46,.071,.072,{t:.08,t+1:.92}),
			_ring(s*.11,.486,-.005,.072,.074,{t:.2,t+1:.8}),
			_ring(s*.11,.511,-.011,.074,.078,knee),_r(s*.11,.54,.074,.078,{t:.84,t+1:.16}),
			_r(s*.11,.574,.075,.082,{t:1.0}),_r(s*.11,.605,.077,.084,{t:1.0})],pants,16)
		_smooth(calves,start)
	_write(shirt,"torso")
	_write(sleeves,"upper_arms")
	_write(arms,"forearms")
	_smooth(thighs,0)
	_write(thighs,"upper_legs")
	_write(calves,"lower_legs")


# Turn the top of each trouser leg into half of the waistband. The two
# edges meet at x = 0 with identical weights, including during a stride.
func _trouser_leg(m: MeshBuilder, side: int, thigh: int, color: Color) -> void:
	var rings := [
		[.574,.11,.075,.082,1.0],[.637,.11,.082,.09,1.0],[.721,.107,.092,.104,1.0],
		[.79,.10,.098,.11,.91],[.835,.098,.098,.114,.76],[.884,0,.20,.12,.49],
		[.94,0,.193,.122,.18],[.999,0,.176,.113,0.0]]
	var last := PackedVector3Array()
	var previous: Array[Dictionary] = []
	for r in rings.size():
		var row: Array = rings[r]
		var points := PackedVector3Array()
		var maps: Array[Dictionary] = []
		for k in 16:
			var angle := (k+.5)*TAU/16
			var x: float = row[1]+row[2]*cos(angle)
			var z: float = row[3]*sin(angle)
			if r >= 5:
				# The inner five facets close the crotch below the waist.
				var step := k if k < 8 else k-16
				var a := clampf((step+.5)/5.5,-1,1)*PI*.5
				x = maxf(0,cos(a))*row[2]
				z = sin(a)*row[3]
				if absf(step+.5) > 5.5:
					z *= (8.0-absf(step+.5))/2.5
			points.append(Vector3(x*side,row[0],z))
			var weight: float = row[4]
			var right := smoothstep(-.068,.068,x*side) if r >= 4 else float(side > 0)
			maps.append({1:1.0-weight,12:weight*(1.0-right),15:weight*right})
		if r > 0:
			for k in 16:
				if r > 5 and k >= 5 and k < 10:
					continue
				var a := k if side > 0 else (k+1)%16
				var b := (k+1)%16 if side > 0 else k
				m.triangle(last[a],last[b],points[b],color,previous[a],previous[b],maps[b])
				m.triangle(last[a],points[b],points[a],color,previous[a],maps[b],maps[a])
		last = points
		previous = maps


func _ring(x: float,y: float,z: float,w: float,d: float,b: Dictionary = HEAD) -> Array:
	return [Vector3(x,y,z),Vector2(w,d),b]

# Small tapered strips follow the brow, eyelid and lip contours.
func _strip(m: MeshBuilder, points: Array, color: Color) -> void:
	for i in points.size()-1:
		var a: Vector4 = points[i]
		var b: Vector4 = points[i+1]
		var p := Vector3(a.x,a.y,a.z)
		var q := Vector3(b.x,b.y,b.z)
		var u := Vector3.UP*a.w
		var v := Vector3.UP*b.w
		if p.x>q.x:
			m.triangle(q-v,p-u,p+u,color,HEAD,HEAD,HEAD)
			m.triangle(q-v,p+u,q+v,color,HEAD,HEAD,HEAD)
		else:
			m.triangle(p-u,q-v,q+v,color,HEAD,HEAD,HEAD)
			m.triangle(p-u,q+v,p+u,color,HEAD,HEAD,HEAD)

# Horizontal sections of the face in millimetres: height, half width,
# front depth and back depth. Smaller jaw planes lead into the cheekbones.
const PROFILE := [
	[1504,22,92,-42],[1510,38,102,-21],[1521,53,105,11],
	[1532,63,102,32],[1541,69,99,46],[1550,71,100,56],
	[1560,73,101,68],[1572,75,100,80],[1585,79,99,90],
	[1598,82,99,97],[1605,82,98,100],[1613,81,97,103],
	[1621,80,99,104],[1630,81,103,106],[1637,82,103,106],
	[1652,82,100,104],[1676,81,95,99],[1696,77,88,93],
	[1716,65,72,78],[1734,40,45,48]]


func _plane(x: float, y: float, row: Array) -> float:
	var t := minf(1.0, absf(x) / row[1])
	var half: float = (row[2] + row[3]) * .5
	var z: float = half - row[2] - half * sqrt(1.0 - t * t)
	var socket := exp(-pow((absf(x)-32)/18,2) - pow((y-1613)/9,2))
	var cheek := exp(-pow((absf(x)-48)/21,2) - pow((y-1594)/15,2))
	return z + socket * 4.0 - cheek * 4.5


# Seat details on the curved face, even when the cheek profile changes.
func _surface(x: float, y: float) -> float:
	for i in range(1, PROFILE.size()):
		var a: Array = PROFILE[i-1]
		var b: Array = PROFILE[i]
		if y <= b[0]:
			return lerpf(_plane(x,y,a),_plane(x,y,b),inverse_lerp(a[0],b[0],y))
	return 0.0


func _portrait(m: MeshBuilder) -> void:
	m.loft([_r(0,1.416,.082,.074,{3:.8,4:.2}),_r(0,1.485,.057,.059,{4:1.0}),
		_ring(0,1.563,.008,.059,.058,{4:.23,5:.77})],SKIN.darkened(.17),16)
	var rows := []
	for r in PROFILE:
		rows.append(_ring(0,r[0]*.001,(r[3]-r[2])*.0005,r[1]*.001,(r[3]+r[2])*.0005))
	var start := m.vertices.size()
	m.loft(rows,SKIN,44)
	for i in range(start,m.vertices.size()):
		var p := m.vertices[i]*1000
		var x := absf(p.x)
		var y := roundf(p.y)
		var front := p.z < 0
		if front:
			p.z = _surface(x,y)
			m.vertices[i] = p*.001
		var tint := SKIN
		if front:
			var eye := exp(-pow((x-32)/23,2) - pow((y-1617)/12,2))
			var blush := exp(-pow((x-49)/21,2) - pow((y-1594)/14,2))
			tint = tint.lerp(Color("a65641"),.41*blush).darkened(.36*eye)
		# Feather the beard into the cheeks. Preserve a lighter chin and lip.
		var edge := 1542 + 39*pow(x/73,2) + 17*smoothstep(64,78,x)
		edge += 1.3*cos(p.x*.22) + 1.2*sin(p.x*.7)
		var beard := 1.0-smoothstep(edge-11,edge+8,y)
		if p.z > 5:
			beard *= 1.0-smoothstep(5,34,p.z)
		m.colors[i] = tint.lerp(Color("422f2a").lightened(.024*sin(p.x*.72)),beard)
	_smooth(m,start)
	for side: float in [-1.0,1.0]:
		_eye(m,side)
		_ear(m,side)
		_ribbon(m,side,[[0,1552,1,1],[6,1554,2,2],[14,1552,1.6,2],[22,1550,.3,1]],Color("944e40"))
		_ribbon(m,side,[[0,1548,2.5,2],[10,1548,2.2,2],[21,1550,.3,1]],Color("bd7056"))
		_ribbon(m,side,[[0,1550,.7,2.6],[10,1551,.8,2.7],[23,1550,.45,1.4]],Color("572f2b"))
		_ribbon(m,side,[[0,1562,1.6,2],[8,1562,4,2],[16,1559,4.3,2],
			[22,1556,3.7,2],[29,1546,1.9,1],[31,1542,.4,1]],Color("5e3f33"))
	_nose(m)
	_hair(m)


# Points are x, y, half height and relief from the face, in millimetres.
func _ribbon(m: MeshBuilder, side: float, points: Array, color: Color) -> void:
	var strip := []
	for p in points:
		strip.append(Vector4(p[0]*side*.001,p[1]*.001,(_surface(p[0],p[1])-p[3])*.001,p[2]*.001))
	_strip(m,strip,color)


func _eye(m: MeshBuilder, s: float) -> void:
	_ribbon(m,s,[[10,1627,1,2],[17,1629,3.7,2],[32,1632,4,2],
		[43,1633,3,2],[51,1631,2,2],[57,1628,.4,2]],BROWN)
	_ribbon(m,s,[[15,1616,.3,2],[25,1621,1,3],[37,1622,.9,3],[48,1619,.3,2]],Color("744334"))
	_ribbon(m,s,[[15,1611,.3,2],[23,1612,3.7,3.6],[30,1613,4.5,4.6],
		[37,1613,4,4.5],[43,1614,2.6,3],[49,1614,.25,2]],Color("dbc7b0"))
	_ribbon(m,s,[[24,1613,1,5],[26,1613,4,5.7],[30,1613,4.7,6],
		[34,1613,4.4,6],[36,1613,2,5.5]],Color("533626"))
	_ribbon(m,s,[[26,1614,1,6.2],[28,1614,3.5,6.4],[32,1614,3.5,6.5],
		[34,1614,1,6.4]],Color("201919"))
	_ribbon(m,s,[[15,1611,.45,3],[23,1616,1.1,5],[30,1617,1.4,7],
		[38,1617,1.5,6],[44,1616,1.3,4],[51,1613,.35,2]],Color("392521"))
	_ribbon(m,s,[[17,1610,.3,2],[28,1608,.85,4.7],[37,1609,.8,4.6],
		[47,1613,.4,3]],Color("945c46"))
	var glint := 30 + 2*s
	_ribbon(m,s,[[glint-1,1615,.45,7],[glint,1615,.95,7],[glint+1,1615,.45,7]],Color("fff0d5"))


func _nose(m: MeshBuilder) -> void:
	var start := m.vertices.size()
	m.loft([_ring(0,1.571,-.101,.004,.006),_ring(0,1.576,-.108,.009,.012),
		_ring(0,1.582,-.111,.011,.016),_ring(0,1.589,-.108,.009,.016),
		_ring(0,1.605,-.101,.008,.013),_ring(0,1.625,-.094,.008,.009),
		_ring(0,1.635,-.091,.014,.009)],SKIN,14)
	_smooth(m,start)
	for s: float in [-1.0,1.0]:
		start = m.vertices.size()
		m.loft([_ring(s*.011,1.574,-.103,.006,.006),_ring(s*.011,1.579,-.103,.007,.01),
			_ring(s*.010,1.585,-.101,.006,.007)],SKIN.darkened(.06),10)
		_smooth(m,start)
		_strip(m,[Vector4(s*.006,1.575,-.115,.0005),Vector4(s*.010,1.5755,-.114,.0017),
			Vector4(s*.015,1.576,-.112,.0004)],Color("623c31"))


func _ear(m: MeshBuilder, s: float) -> void:
	var start := m.vertices.size()
	m.loft([_ring(.079*s,1.578,.004,.006,.009),_ring(.083*s,1.587,.005,.009,.014),
		_ring(.088*s,1.616,.004,.011,.018),_ring(.088*s,1.627,.003,.010,.015),
		_ring(.085*s,1.632,.004,.006,.01)],SKIN.darkened(.04),12)
	for i in range(start,m.vertices.size()):
		var p := m.vertices[i]
		var inset := smoothstep(.084,.095,absf(p.x)) * (1.0-smoothstep(.002,.016,absf(p.z-.004)))
		p.x -= s*.004*inset
		m.vertices[i] = p
		m.colors[i] = m.colors[i].lerp(Color("8d4837"),inset)
	_smooth(m,start)


func _hair(m: MeshBuilder) -> void:
	var start := m.vertices.size()
	m.loft([_ring(0,1.644,.010,.082,.090),_ring(0,1.674,.002,.092,.106),
		_ring(0,1.701,.004,.088,.099),_ring(-.005,1.725,.004,.073,.078),
		_ring(-.009,1.743,.002,.047,.051),_ring(-.012,1.750,0,.014,.015)],BROWN,28)
	for i in range(start,m.vertices.size()):
		var p := m.vertices[i]
		var t := atan2(p.x,p.z)
		var fall := 1.0-smoothstep(1.644,1.704,p.y)
		p.y -= fall*(.082*smoothstep(-.4,.75,cos(t))+.012*sin(t*5))
		p.z += fall*.019*maxf(0,cos(t))
		m.vertices[i] = p
		m.colors[i] = BROWN.lightened(.038*cos(13*t))
	_smooth(m,start)
	for s: float in [-1.0,1.0]:
		m.loft([_ring(.077*s,1.572,-.023,.003,.005),_ring(.081*s,1.612,-.026,.007,.017),
			_ring(.077*s,1.654,-.029,.012,.028),_ring(.069*s,1.689,-.025,.016,.037)],BROWN,10)
	# Taper overlapping locks along a side part and down the nape.
	for i in 13:
		var x := (i-6)*.011
		var z := -.102+x*x*7.0
		var part := -.015 if i < 3 else .021
		var tip := 1.666+.003*cos(i*1.62)-.010*sin(i*.69)-.007*absf(x)/.066
		start = m.vertices.size()
		m.loft([_ring(x,tip,z+.005,.002,.002),_ring(x-part*.11,tip+.008,z,.009,.006),
			_ring(x-part*.32,1.687,z+.001,.013,.009),_ring(x-part*.72,1.703,z+.015,.014,.01),
			_ring(x-part,1.726-absf(x)*.20,z+.05,.011,.007)],BROWN.lightened(.019*(i%4)),8)
		_smooth(m,start)
	for i in 15:
		var t := (i-7)*.157+.031*sin(i*2.0)
		var x := sin(t)*.085
		var z := cos(t)*.106
		var low := 1.531+.038*absf(x)/.083+.005*cos(i*2.3)
		start = m.vertices.size()
		m.loft([_ring(x*.91,low,z*.86,.002,.003),_ring(x,low+.026,z*.99,.014,.012),
			_ring(x*.98+.004*sin(i),1.607,z*.98,.016,.012),_ring(x*.85,1.654,z*.83,.007,.007)],
			BROWN.lightened(.016*(i%3)),7)
		_smooth(m,start)


func _collar(m: MeshBuilder) -> void:
	var start := m.vertices.size()
	var chest := {3:.92,4:.08}
	var neck := {3:.40,4:.60}
	m.loft([_r(0,1.397,.228,.151,chest),_r(0,1.418,.186,.148,chest),
		_r(0,1.44,.155,.137,chest),_r(0,1.465,.14,.133,neck),
		_r(0,1.474,.128,.126,neck)],WOOL,16)
	m.loft([_r(0,1.422,.188,.15,chest),_r(0,1.439,.168,.148,chest),
		_r(0,1.452,.15,.137,neck)],WOOL.lightened(.035),16,false)
	m.loft([_r(0,1.404,.22,.154,chest),_r(0,1.410,.208,.154,chest)],Color("926d4d"),16,false)

	# A draped front and shallow folds break up the circular neckline.
	for i in range(start,m.vertices.size()):
		var p := m.vertices[i]
		var t := atan2(p.x,p.z)
		var fold := .008*sin(t*2.0+.6)+.005*cos(t*3.0)
		p.y += fold-.032*pow(maxf(0.0,-cos(t)),4.0)-.009*absf(cos(t))
		p.z *= 1.055
		m.vertices[i] = p
		m.colors[i] = m.colors[i].darkened(.12*(1.0+sin(t*4.0)))
	# Paired lozenges on the nape, in dull wool thread.
	for side in [-1,1]:
		for j in 2:
			var x: float = side*(.014+.025*j)
			var z := .161-absf(x)*.16
			var center := Vector3(x,1.419+x*.15,z)
			var u := Vector3(.010,.0015,-side*.002)
			var v := Vector3(0,.007,-.0006)
			var thread := Color("af8459")
			m.triangle(center-u,center+v,center+u,thread,chest,chest,chest)
			m.triangle(center-u,center+u,center-v,thread,chest,chest,chest)

# The equipped pose wraps around the existing vertical grips. Keep the
# topology identical in the open pose so either hand can relax independently.
func _hands() -> void:
	var closed := MeshBuilder.new()
	var opened := MeshBuilder.new()
	for side: int in [-1,1]:
		_hand(closed,side,true)
		_hand(opened,side,false)
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	var shapes: Array[Array] = []
	for side: int in [-1,1]:
		mesh.add_blend_shape("RelaxLeft" if side < 0 else "RelaxRight")
		var positions := PackedVector3Array()
		var normals := PackedVector3Array()
		for i in closed.vertices.size():
			var active := closed.vertices[i].x * side > 0
			positions.append(opened.vertices[i]-closed.vertices[i] if active else Vector3.ZERO)
			normals.append(opened.normals[i]-closed.normals[i] if active else Vector3.ZERO)
		var shape := []
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX] = positions
		shape[Mesh.ARRAY_NORMAL] = normals
		shapes.append(shape)
	var arrays := closed.finish(_material).surface_get_arrays(0)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,shapes)
	mesh.surface_set_material(0,_material)
	_save_part(mesh,"hands")


func _hand(m: MeshBuilder, side: int, gripping: bool) -> void:
	var hand := 8 if side < 0 else 11
	var bind := {hand:1.0}
	var wrist := {hand-1:.62,hand:.38}
	var x := side*.345
	var start := m.vertices.size()
	var shift := .009 if side < 0 else 0.0
	if gripping:
		var y := .976+shift
		var palm := x+side*(.029-shift*.5)
		m.loft([_ring(palm,y-.043,0,.010,.019,bind),_ring(palm,y-.032,0,.017,.032,bind),
			_ring(palm,y+.006,.002,.018,.036,bind),_ring(palm,y+.022,.006,.018,.031,bind),
			_ring(side*.341,1.014,0,.033,.032,wrist),
			_ring(side*.333,1.049,0,.035,.036,{hand-1:1.0})],SKIN,14)
	else:
		m.loft([_ring(x+side*.006,.892,0,.013,.035,bind),_ring(x+side*.006,.908,0,.017,.042,bind),
			_ring(x+side*.003,.941,0,.024,.042,bind),_ring(x,.975,0,.029,.034,bind),
			_ring(side*.341,1.014,0,.033,.032,wrist),
			_ring(side*.333,1.049,0,.035,.036,{hand-1:1.0})],SKIN,14)
	_smooth(m,start)
	for i in 4:
		var y := .98+shift+.020*(1.5-i)
		var z := (i-1.5)*.020
		var height: float = [.078,.084,.078,.063][i]
		var path := [
			Vector3(.025,y-.009,.000),Vector3(.026,y,-.022),Vector3(.009,y,-.030),
			Vector3(-.014,y,-.026),Vector3(-.026,y,-.011),Vector3(-.026,y,.007)
		] if gripping else [
			Vector3(.007,.914,z),Vector3(.006,.894,z),Vector3(.003,.90-height*.35,z*1.06),
			Vector3(-.004,.90-height*.64,z*1.11),Vector3(-.014,.90-height*.83,z*1.1),
			Vector3(-.026,.90-height*.94,z*1.06)]
		if gripping:
			for j in path.size():
				path[j].x -= shift*.5
		_digit(m,x,side,path,bind,Vector3.UP if gripping else Vector3.BACK,1.0-.06*i)
	var thumb := [
		Vector3(.022,.995+shift,.011),Vector3(.006,1.011+shift,.028),
		Vector3(-.017,1.009+shift,.022),Vector3(-.035,.999+shift,.008),
		Vector3(-.038,.989+shift,-.009),Vector3(-.033,.982+shift,-.021)
	] if gripping else [
		Vector3(.003,.954,-.019),Vector3(-.008,.939,-.035),Vector3(-.018,.926,-.045),
		Vector3(-.028,.909,-.051),Vector3(-.035,.894,-.049),Vector3(-.039,.885,-.045)]
	_digit(m,x,side,thumb,bind,Vector3.UP if gripping else Vector3.BACK,1.24)


# Sweep through each knuckle using a frame perpendicular to the finger.
func _digit(m: MeshBuilder, x: float, side: int, path: Array, bind: Dictionary, axis: Vector3, scale: float) -> void:
	var start := m.vertices.size()
	var last := PackedVector3Array()
	var radii := [.013,.011,.010,.0102,.009,.005]
	for j in path.size():
		var center: Vector3 = path[j]
		center.x = x+side*center.x
		var along: Vector3 = path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]
		along.x *= side
		var across := axis.cross(along).normalized()
		var up := along.cross(across).normalized()
		var ring := PackedVector3Array()
		for k in 8:
			var a := TAU*k/8
			ring.append(center+(across*cos(a)+up*sin(a))*radii[j]*scale)
		for k in 8:
			var n := (k+1)%8
			if j > 0:
				var tint := SKIN.lerp(Color("a85a47"),.25 if j%2==1 else .06)
				m.triangle(last[k],ring[k],ring[n],tint,bind,bind,bind)
				m.triangle(last[k],ring[n],last[n],tint,bind,bind,bind)
			if j == path.size()-1:
				m.triangle(center+along.normalized()*.002,ring[n],ring[k],SKIN,bind,bind,bind)
		last = ring
	_smooth(m,start)


func _boot(m: MeshBuilder, side: int) -> void:
	var foot := 14 if side<0 else 17
	var f := {foot:1.0}
	var shin := {foot-1:1.0}
	var ankle := {foot-1:.65,foot:.35}
	var x := side*.11
	m.loft([_ring(x,.0,-.056,.066,.148,f),_ring(x,.023,-.056,.070,.153,f),
		_ring(x,.032,-.056,.068,.152,f)],Color("291e1b"),12)
	m.loft([_ring(x,.028,-.056,.068,.15,f),_ring(x,.064,-.055,.067,.148,f),
		_ring(x,.092,-.038,.064,.121,f),_ring(x,.140,0,.06,.072,f),
		_ring(x,.175,0,.058,.063,ankle),_ring(x,.245,0,.067,.071,shin),
		_ring(x,.359,0,.074,.077,shin),_ring(x,.414,0,.076,.078,shin)],Color("50372c"),12)
	for h in [.174,.207,.383]:
		var radius := .079 if h>.3 else .067
		m.loft([_r(x,h,radius,radius+.004,shin),_r(x,h+.016,radius+.001,radius+.005,shin)],
			Color("35251f"),12,false)
	m.loft([_r(x,.400,.080,.083,shin),_r(x,.427,.081,.084,shin),
		_r(x,.433,.075,.078,shin)],Color("684935"),12)
	m.loft([_r(x,.409,.082,.085,shin),_r(x,.414,.082,.085,shin)],Color("a0754e"),12,false)
