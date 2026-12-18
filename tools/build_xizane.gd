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
	var hands := MeshBuilder.new()
	var boots := MeshBuilder.new()
	for side in [-1,1]:
		_hand(hands,side)
		_boot(boots,side)
	_write(hands,"hands")
	_write(boots,"feet")
	quit()

func _write(builder: MeshBuilder, part: String) -> void:
	var mesh := builder.finish(_material)
	mesh.resource_name = "Xizane " + part
	var error := ResourceSaver.save(mesh, DEST + part + ".tres")
	assert(error == OK)
	print(part, " triangles ",builder.indices.size()/3)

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

func _portrait(m: MeshBuilder) -> void:
	m.loft([_r(0,1.42,.061,.065,{4:1.0}),_r(0,1.58,.060,.059,HEAD)],SKIN.darkened(.15),12)
	# Curved jaw, cheek planes, recessed eyes and temples.
	var rings := [
		[1.509,.034,.041,-.049],[1.527,.061,.069,-.028],
		[1.555,.077,.085,-.013],[1.582,.083,.096,-.003],
		[1.608,.088,.100,.001],[1.625,.087,.099,.002],
		[1.642,.085,.104,.002],[1.681,.084,.101,.003],
		[1.713,.074,.087,.004],[1.733,.049,.059,.006]]
	var rows := []
	for ring in rings:
		rows.append(_ring(0,ring[0],ring[3],ring[1],ring[2]))
	var start := m.vertices.size()
	m.loft(rows,SKIN,20)
	for i in range(start,m.vertices.size()):
		var p := m.vertices[i]
		var outward := Vector3(p.x,(p.y-1.62)*.55,p.z)
		m.normals[i] = m.normals[i].lerp(outward.normalized(),.62).normalized()
		var shade := smoothstep(.043,.082,absf(p.x))*(1.0-smoothstep(1.53,1.609,p.y))
		m.colors[i] = SKIN.lerp(Color("543e34"),shade*.74)
	# Short beard, with a soft transition into the cheek.
	start = m.vertices.size()
	m.loft([_ring(0,1.500,-.054,.030,.043),_ring(0,1.51,-.046,.050,.056),
		_ring(0,1.531,-.028,.065,.075),_ring(0,1.547,-.022,.072,.078)],Color("49352c"),16)
	for i in range(start,m.vertices.size()):
		var p := m.vertices[i]
		if p.y > 1.544:
			var t := absf(p.x)/.072
			p.y += t*t*.034-.005
			p.z -= .004*t
			p.x *= 1.16
			m.vertices[i] = p
			m.colors[i] = Color("78533e")
	for side in [-1.0,1.0]:
		var s: float = side
		m.loft([_ring(.083*s,1.57,.004,.007,.011),_ring(.089*s,1.598,.005,.014,.019),
			_ring(.089*s,1.627,.005,.012,.019),_ring(.086*s,1.635,.006,.008,.012)],SKIN.darkened(.07),8)
		_strip(m,[Vector4(.010*s,1.625,-.100,.002),Vector4(.029*s,1.629,-.096,.005),
			Vector4(.044*s,1.630,-.088,.004),Vector4(.060*s,1.625,-.075,.001)],BROWN)
		_strip(m,[Vector4(.014*s,1.609,-.100,.0005),Vector4(.030*s,1.611,-.095,.0047),
			Vector4(.041*s,1.611,-.090,.0035),Vector4(.050*s,1.612,-.085,.0006)],Color("d2b599"))
		_strip(m,[Vector4(.024*s,1.611,-.099,.003),Vector4(.030*s,1.611,-.098,.005),
			Vector4(.036*s,1.611,-.096,.0035)],Color("30231f"))
		_strip(m,[Vector4(.012*s,1.609,-.102,.0005),Vector4(.028*s,1.615,-.099,.0018),
			Vector4(.041*s,1.615,-.092,.0016),Vector4(.052*s,1.611,-.085,.0005)],BROWN)
		_strip(m,[Vector4(.002*s,1.562,-.104,.002),Vector4(.012*s,1.562,-.103,.004),
			Vector4(.022*s,1.558,-.100,.003),Vector4(.031*s,1.550,-.095,.001)],Color("543b30"))
		_strip(m,[Vector4(0,1.552,-.103,.0016),Vector4(.013*s,1.553,-.102,.002),
			Vector4(.024*s,1.552,-.098,.0007)],Color("703f34"))
		m.loft([_ring(.076*s,1.573,-.036,.006,.010),_ring(.079*s,1.622,-.032,.009,.021),
			_ring(.072*s,1.680,-.030,.017,.039)],BROWN,8)
	m.loft([_ring(0,1.574,-.103,.011,.009),_ring(0,1.581,-.107,.016,.017),
		_ring(0,1.594,-.104,.011,.015),_ring(0,1.628,-.094,.009,.008)],SKIN.darkened(.03),10)
	# Low swept hair under the open coif, with an uneven hairline when uncovered.
	m.loft([_ring(0,1.644,.024,.092,.079),_ring(0,1.673,.003,.094,.107),
		_ring(0,1.706,.005,.086,.096),_ring(-.006,1.731,.004,.064,.071),
		_ring(-.010,1.744,.001,.031,.041)],BROWN,16)
	m.loft([_ring(0,1.53,.059,.063,.032),_ring(0,1.60,.048,.086,.062),
		_ring(0,1.68,.038,.085,.070)],BROWN,12)
	for i in 7:
		var x := (i-3)*.020
		var z := -.096 + x*x*6.8
		m.loft([_ring(x-.013,1.663+.008*sin(i*.92),z,.005,.006),
			_ring(x,1.676,z+.003,.017,.012),_ring(x+.010,1.712,z+.033,.009,.006)],
			BROWN.lightened(.024*(i%3)),7)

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

func _hand(m: MeshBuilder, side: int) -> void:
	var bind := {8 if side<0 else 11:1.0}
	var x := side*.347
	m.loft([_ring(x,.918,0,.034,.034,bind),_ring(x,.951,.003,.042,.047,bind),
		_ring(x,.987,0,.036,.038,bind),_ring(x,1.016,0,.04,.039,bind)],SKIN,10)
	for i in 4:
		var z := (i-1.5)*.021
		m.loft([_ring(x-.010*side,.903+absf(z)*.14,z,.016,.009,bind),
			_ring(x,.918,z,.032,.011,bind),_ring(x,.948,z,.035,.011,bind)],SKIN.darkened(.045*i),7)
	m.loft([_ring(x-.032*side,.929,-.026,.012,.013,bind),
		_ring(x-.033*side,.949,-.03,.018,.019,bind),_ring(x-.019*side,.974,-.02,.016,.018,bind)],SKIN,8)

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
