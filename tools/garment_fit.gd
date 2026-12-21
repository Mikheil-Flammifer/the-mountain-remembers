extends RefCounted
## Shared offline fit for the v1 woven garments and mail. Coordinates in metres.

# The top edge of the skirt and the bottom of the bodice must follow
# exactly the same bones. Use the same continuous field for applied straps.
static func torso(y: float) -> Dictionary:
	if y < 1.12:
		var spine := lerpf(.22,1.0,smoothstep(.985,1.12,y))
		return {1:1.0-spine,2:spine}
	if y < 1.39:
		var chest := smoothstep(1.12,1.36,y)
		return {2:1.0-chest,3:chest}
	var neck := smoothstep(1.405,1.495,y)*.58
	return {3:1.0-neck,4:neck}


# Rounded deltoid and tapered forearm. The inner shoulder stays anchored
# to the chest as the outside follows the raised arm. Keep cuff trim rigid
# with the forearm so the wrist can turn inside it while guarding.
static func sleeves(builder, field: Rect2, cuff: Rect2, mail: bool) -> void:
	const FACETS := 12
	var ease := 1.055 if mail else 1.0
	# Height, lateral offset, radius, depth, upper-arm share, chest share.
	var sections := [
		[1.023,.336,.047,.047,0,0],[1.071,.325,.053,.056,0,0],
		[1.103,.317,.065,.067,.02,0],[1.139,.308,.064,.066,.14,0],
		[1.161,.302,.060,.062,.39,0],[1.180,.296,.063,.064,.63,0],
		[1.209,.284,.067,.069,.89,0],[1.252,.266,.074,.078,1,0],
		[1.313,.242,.083,.088,.98,.02],[1.355,.225,.086,.093,.89,.11],
		[1.384,.207,.078,.087,.69,.31],[1.404,.192,.060,.067,.48,.52],
		[1.419,.173,.038,.042,.25,.75]]
	for s: int in [-1,1]:
		var arm := 6 if s < 0 else 9
		var previous: Array[Vector3] = []
		var old_weights: Array[Dictionary] = []
		for r in sections.size():
			var row: Array = sections[r]
			var points: Array[Vector3] = []
			var weights: Array[Dictionary] = []
			for k in FACETS+1:
				var theta := TAU*k/FACETS
				var outer := s*cos(theta)
				var p := Vector3(s*row[1]+cos(theta)*row[2]*ease,row[0],sin(theta)*row[3]*ease)
				p.y -= .018*outer*smoothstep(1.305,1.40,p.y)
				points.append(p)
				if row[5] > 0:
					var chest := clampf(row[5]*(1.0-.74*outer),0.0,1.0)
					weights.append({3:chest,arm:1.0-chest})
				else:
					weights.append({arm:row[4],arm+1:1.0-row[4]})
				if r == 0 or k == 0:
					continue
				var trim := r == 1 and not mail
				var rect := cuff if trim else field
				var u := rect.size.x/FACETS*(.45 if mail else 1.0)
				var a := rect.position.x+u*(k-1)
				var b := a+u
				var v0 := 1.0 if trim else inverse_lerp(1.419,1.023,sections[r-1][0])
				var v1 := 0.0 if trim else inverse_lerp(1.419,1.023,row[0])
				var bottom := rect.position.y+rect.size.y*v0
				var top := rect.position.y+rect.size.y*v1
				var quad: Array[Vector3] = [previous[k-1],previous[k],p,points[k-1]]
				var uv: Array[Vector2] = [Vector2(a,bottom),Vector2(b,bottom),Vector2(b,top),Vector2(a,top)]
				var maps: Array[Dictionary] = [old_weights[k-1],old_weights[k],weights[k],weights[k-1]]
				builder.quad(quad,uv,maps)
			previous = points
			old_weights = weights
		for k in FACETS:
			var uv := field.get_center()
			builder.triangle(Vector3(s*.16,1.432,0),previous[k],previous[k+1],
				uv,uv+field.size*.18,uv+field.size*Vector2(.18,0),
				{arm:.1,3:.9},old_weights[k],old_weights[k+1])


# Blend the facet normals at coincident vertices, including UV boundaries.
# This is called before the separate belts, cuffs and trim are added.
static func soften(builder) -> void:
	var sum := {}
	for i in builder.vertices.size():
		var key: Vector3 = builder.vertices[i].snapped(Vector3.ONE*.00001)
		sum[key] = sum.get(key,Vector3.ZERO)+builder.normals[i]
	for i in builder.vertices.size():
		var key: Vector3 = builder.vertices[i].snapped(Vector3.ONE*.00001)
		builder.normals[i] = builder.normals[i].lerp(sum[key].normalized(),.78).normalized()
