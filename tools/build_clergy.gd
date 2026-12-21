extends "res://tools/build_xizane.gd"
## Bake the two courtyard NPCs against the shared humanoid bind pose.
## godot --headless --path . --script res://tools/build_clergy.gd

const CLOTH := Color("30313b")
const INK := Color("1c1d26")
const CORD := Color("806444")
const WINE := Color("602e36")
const GOLD := Color("d4a561")
const HIP := {1: 1.0}
const CHEST := {3: 1.0}
const WAIST := {1: 0.6, 2: 0.4}
const DIRECTORY := "res://actors/npc/clergy/"

var _elder: bool


func _initialize() -> void:
	_material = load(OUTPUT + "palette.tres")
	for role in ["monk", "priest"]:
		_elder = role == "priest"
		var m := MeshBuilder.new()
		_portrait(m)
		_beard(m)
		_robe(m)
		for side: int in [-1, 1]:
			_sleeve(m, side)
		if _elder:
			_pendant(m)
		else:
			_cowl(m)
		var mesh := m.finish(_material)
		mesh.resource_name = role.capitalize()
		var result := ResourceSaver.save(mesh, DIRECTORY + role + ".res", ResourceSaver.FLAG_COMPRESS)
		if result != OK:
			push_error("Cannot save " + role)
			quit(1)
			return
		print(role, " triangles ", m.indices.size() / 3)
	quit()


func _hair(m: MeshBuilder) -> void:
	# Broader temples, heavier brows and the crease under each eye on the elder.
	if _elder:
		for i in m.vertices.size():
			var p := m.vertices[i]
			p.x *= 1.06
			p.y -= .006 * smoothstep(1.57, 1.65, p.y)
			m.vertices[i] = p
			if m.colors[i] == BROWN:
				m.colors[i] = Color("675950")
		for s: int in [-1, 1]:
			_ribbon(m, s, [[18,1597,.3,3],[31,1594,1.1,4],[42,1596,.6,4],[52,1600,.3,6]], Color("814f3e"))
		var start := m.vertices.size()
		super(m)
		for i in range(start, m.vertices.size()):
			var p := m.vertices[i]
			m.vertices[i].x *= 1.07
			m.colors[i] = Color("655b53").lerp(Color("c7bab0"), .36 + .25 * sin(p.x * 351 + p.z * 85))
		for s: int in [-1, 1]:
			for j in 4:
				var z := j * .024
				var x := s * (.086 - z * .25)
				m.loft([_ring(x,1.426 + .012 * j,z + .046,.008,.009),
						_ring(x,1.52,z + .023,.027,.031), _ring(x,1.6,z,.021,.023),
						_ring(x,1.674,z,.013,.015)], Color("81746b").lightened(j * .033), 9)
		return

	# The lower edge of the cap falls behind the ears and into the neck cloth.
	var start := m.vertices.size()
	m.loft([_ring(0,1.65,0,.103,.115), _ring(0,1.67,0,.107,.12),
			_ring(0,1.755,0,.103,.111), _ring(0,1.768,0,.091,.099),
			_ring(0,1.775,0,.063,.068)], INK, 32)
	for i in range(start, m.vertices.size()):
		var p := m.vertices[i]
		var drop := (1.0 - smoothstep(1.65, 1.686, p.y)) * smoothstep(-.085, .036, p.z)
		p.y -= .22 * drop
		p.z += drop * .044
		p.x *= 1.0 + drop * .44
		m.vertices[i] = p
		m.colors[i] = CLOTH.darkened(.12 + .2 * sin(atan2(p.x,p.z) * 14.0))
	_smooth(m, start)
	m.loft([_ring(0,1.669,0,.108,.121), _ring(0,1.687,0,.108,.121)], INK, 32, false)


func _beard(m: MeshBuilder) -> void:
	var color := Color("b1a59a") if _elder else Color("392a24")
	var tip := 1.355 if _elder else 1.425
	var start := m.vertices.size()
	m.loft([_ring(0,tip,-.123,.012,.018), _ring(0,tip+.036,-.114,.045,.034),
			_ring(0,1.494,-.078,.074,.061), _ring(0,1.529,-.056,.078,.058),
			_ring(0,1.542,-.044,.074,.057)], color, 30)
	for i in range(start, m.vertices.size()):
		var p := m.vertices[i]
		var angle := atan2(p.x, p.z+.084)
		p.y += smoothstep(1.501,1.542,p.y) * pow(absf(p.x)/.077,2) * .046
		p.z += .004 * sin(angle * 12.0 + p.y * 19.0)
		m.vertices[i] = p
		m.colors[i] = color.darkened(.14 + .12 * cos(angle * 13 + p.y * 18))
	_smooth(m, start)
	for side: int in [-1, 1]:
		_ribbon(m, side, [[0,1562,1.5,4],[10,1562,5,5],[22,1557,6,6],[31,1547,6,8],[37,1533,2,14]], color.darkened(.24))
		for j in 3:
			var x := (.012 + j * .018) * side
			m.loft([_ring(x*.74,tip+j*.024,-.139,.003,.004),
					_ring(x,1.479,-.128+j*.01,.013,.013),
					_ring(x,1.522,-.092+j*.009,.011,.009)], color.darkened(.08 * j), 8)


func _robe(m: MeshBuilder) -> void:
	var start := m.vertices.size()
	var cloth := Color("393037") if _elder else CLOTH
	# The hem stays on the pelvis during idle. Pleats taper into a gathered waist.
	m.loft([_r(0,.098,.286,.211,HIP), _r(0,.122,.287,.213,HIP),
			_r(0,.169,.282,.207,HIP), _r(0,.41,.249,.19,HIP),
			_r(0,.73,.219,.159,HIP), _r(0,.92,.207,.143,HIP),
			_r(0,1.014,.179,.126,WAIST), _r(0,1.07,.176,.126,WAIST),
			_r(0,1.105,.195,.139,{2:1.0}), _r(0,1.25,.216,.149,{2:.36,3:.64}),
			_r(0,1.35,.235,.132,CHEST), _r(0,1.395,.2,.116,CHEST),
			_r(0,1.44,.096,.086,CHEST), _r(0,1.478,.071,.07,{4:1.0})], cloth, 56)
	for i in range(start, m.vertices.size()):
		var p := m.vertices[i]
		var a := atan2(p.x, p.z)
		var folds := sin(a * 12 + .5 * sin(5*a + 3*p.y)) + .31 * sin(19*a + p.y)
		var drape := (.016 - .013 * smoothstep(.22,1.03,p.y)) * folds
		p += Vector3(sin(a),0,cos(a)) * drape
		p.y += .007 * sin(5*a) * (1.0 - smoothstep(.12,.34,p.y))
		m.vertices[i] = p
		var base := INK if p.y < .14 or (absf(a)>3.04 and p.y<1.0) else cloth
		m.colors[i] = base.lightened(.038 * folds)
	_smooth(m, start)
	var sash := WINE if _elder else Color("483832")
	m.loft([_r(0,1.001,.194,.14,WAIST),_r(0,1.023,.191,.141,WAIST),
			_r(0,1.063,.188,.139,WAIST),_r(0,1.073,.19,.141,WAIST)], sash, 32)
	for y in [1.017,1.058]:
		m.loft([_r(0,y,.193,.143,WAIST),_r(0,y+.004,.193,.143,WAIST)], CORD, 32, false)
	if _elder:
		for i in 5:
			m.box(Vector3(0, .96 - i*.053,-.152-i*.002), Vector3(.014,.014,.01), CORD, HIP)
	else:
		for s in [-1,1]:
			m.loft([_ring(.082+s*.017,.76+s*.038,-.16,.007,.007,HIP),
					_ring(.075+s*.01,.93,-.145,.008,.008,HIP),
					_ring(.073,1.044,-.131,.009,.008,WAIST)], CORD, 8)


func _sleeve(m: MeshBuilder, side: int) -> void:
	var arm := 6 if side < 0 else 9
	var lower := {arm+1:1.0}
	var start := m.vertices.size()
	m.loft([_r(.343*side,.988,.052,.057,lower), _r(.334*side,1.04,.069,.068,lower),
			_r(.329*side,1.058,.074,.076,lower), _r(.315*side,1.115,.07,.071,{arm:.12,arm+1:.88}),
			_r(.302*side,1.167,.07,.073,{arm:.46,arm+1:.54}),
			_r(.28*side,1.225,.073,.077,{arm:.89,arm+1:.11}),
			_r(.238*side,1.35,.079,.089,{arm:.9,3:.1}),
			_r(.203*side,1.394,.067,.072,{arm:.5,3:.5}),
			_r(.181*side,1.419,.046,.043,{arm:.21,3:.79})], Color("393037") if _elder else CLOTH, 18)
	_smooth(m,start)
	m.loft([_r(.343*side,.984,.054,.059,lower),_r(.334*side,1.036,.072,.071,lower)],
			WINE if _elder else INK, 18)
	if _elder:
		m.loft([_r(.34*side,.998,.062,.064,lower), _r(.339*side,1.004,.064,.066,lower)], GOLD, 18, false)


func _cowl(m: MeshBuilder) -> void:
	m.loft([_r(0,1.313,.256,.164,CHEST),_r(0,1.344,.254,.161,CHEST),
			_r(0,1.408,.218,.139,CHEST),_r(0,1.452,.146,.113,{3:.6,4:.4}),
			_r(0,1.504,.102,.098,{4:1.0})], INK, 30)
	m.loft([_r(0,1.31,.257,.165,CHEST),_r(0,1.326,.257,.165,CHEST)], CLOTH, 30, false)


func _pendant(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		m.loft([_ring(0,1.239,-.168,.004,.004,CHEST), _ring(.069*s,1.346,-.146,.004,.004,CHEST),
				_ring(.083*s,1.431,-.096,.004,.004,CHEST)], GOLD, 8)
	m.box(Vector3(0,1.181,-.169), Vector3(.022,.127,.012), GOLD, CHEST)
	m.box(Vector3(0,1.2,-.169), Vector3(.083,.022,.013), GOLD, CHEST)
	m.box(Vector3(0,1.2,-.177), Vector3(.016,.016,.006), WINE, CHEST)
