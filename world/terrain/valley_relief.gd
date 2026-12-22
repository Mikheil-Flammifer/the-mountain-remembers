@tool
extends "res://world/terrain/terrain_grid.gd"
## Sculpt the walkable valley before building render and physics meshes.

const Layout = preload("res://world/terrain/valley_layout.gd")


func shape(cathedral: Vector3, jvari: Vector3) -> void:
	refine(3)
	aragvi_weight.resize(cols * rows)
	var rock := FastNoiseLite.new()
	rock.seed = 728
	rock.frequency = 0.009
	rock.fractal_octaves = 4
	var detail := FastNoiseLite.new()
	detail.seed = 1271
	detail.frequency = 0.033
	for row in rows:
		for col in cols:
			var p := Data.OFFSET + Vector2(col, row) * spacing
			var i := row * cols + col
			var a := rock.get_noise_2dv(p)
			var b := detail.get_noise_2dv(p)
			var trail := Layout.distance_to_line(p, Layout.PATH)
			var wild := smoothstep(12.0, 98.0, trail)
			var edges := Layout.banks(p)
			# Blend the sediment around the confluence, including both braids.
			aragvi_weight[i] = smoothstep(-12.0, 12.0, edges.x - minf(edges.y, edges.z))
			var bank := edges[edges.min_axis_index()]
			var channel := Layout.WATER - _depth(p, edges, bank)
			var base := maxf(heights[i], Layout.WATER + 3.0)
			var rugged := smoothstep(60.0, 140.0, base)
			base += wild * (a * (6.0 + 27.0 * rugged) + b * (1.2 + 4.8 * rugged))
			# A folded spur running NE beyond Jvari, with a steep west face.
			var spine := p.y - 380.0 + 0.68 * (p.x - 1069.0)
			var ridge := 1.0 - smoothstep(35.0, 345.0, absf(spine + 59.0 * a))
			var uplift := smoothstep(795.0, 1045.0, p.x) * ridge
			var crest := jvari.y - 4.0 + (p.x - 1069.0) * 0.13 + a * 32.0 + b * 4.0
			base = lerpf(base, maxf(base, crest), uplift)
			# Ease out of the river flat, retaining a slope up to the west
			# edge of the terrace so it does not obscure the town below.
			var t := clampf(inverse_lerp(578.0, jvari.x - 21.0, p.x), 0.0, 1.0)
			var approach := smoothstep(0.0, 1.0, t) - 0.8 * t * t * t * t * (1.0 - t)
			var grade := lerpf(55.0, jvari.y, approach)
			if p.x > 490.0:
				base = lerpf(grade, base, smoothstep(13.0, 104.0, trail))
			heights[i] = lerpf(channel, maxf(base, Layout.WATER + 1.5), smoothstep(13.0, 72.0, bank))
			# Blend into the distant backdrop beyond the playable corridor.
			var rim := minf(minf(p.x + 835.0, 1576.0 - p.x), minf(p.y + 825.0, 887.0 - p.y))
			var backdrop := smoothstep(25.0, 220.0, 235.0 - rim) * smoothstep(60.0, 190.0, trail)
			var crest_noise := 45.0 * a + 9.0 * b
			if backdrop > 0.0 and weights[i] < 1.0:
				# Broad folds at the map edge blend into the painted ranges.
				var folds := rock.get_noise_2dv(p * 0.25)
				var shoulder := 1.0 - smoothstep(110.0, 775.0, p.distance_to(Vector2(-640, -555)))
				var rise := 66.0 * shoulder * (1.0 - smoothstep(40.0, 205.0, rim))
				crest_noise = lerpf(crest_noise, rise + 54.0 * folds - 23.0 * a, backdrop * _outer_weight(col, row))
			# Let the upstream reaches turn behind a spur before the rim rises.
			var gorge := smoothstep(8.0, 115.0, bank)
			heights[i] += backdrop * (72.0 + crest_noise) * maxf(gorge, 1.0 - smoothstep(25.0, 106.0, rim))
			# Match the deck for one grid cell on either side of each abutment.
			var abutment := absf(p.x - 400.0) - Layout.BRIDGE_HALF_SPAN
			if abutment >= -spacing and abutment < 70:
				var shoulder := smoothstep(spacing, 31.0, absf(p.y - 70.0))
				heights[i] = lerpf(54.96, heights[i], shoulder)
	_soften_ridges()
	level_site(Vector3(289, 55, 70), Vector2(5, 5), 22.0)
	level_site(Vector3(511, 55, 70), Vector2(5, 5), 22.0)
	level_site(cathedral, Vector2(94, 102), 65.0)
	var center := Layout.SETTLEMENT.get_center()
	level_site(Vector3(center.x, cathedral.y, center.y), Layout.SETTLEMENT.size * .5, 35.0)
	level_site(jvari, Vector2(12, 10), 9.0)


# Early-autumn gameplay profiles. Cut the deeper bed wherever channels overlap.
func _depth(p: Vector2, edges: Vector3, bank: float) -> float:
	if bank >= 0:
		return -minf(2.1, bank * .091)
	var depth := 0.0
	if edges.x < 0:
		var pool := minf(p.distance_to(Vector2(146,241)), p.distance_to(Vector2(602,490)))
		var middle := lerpf(2.34 + .29 * sin(p.x * .034), 4.65, 1.0 - smoothstep(6,43,pool))
		depth = .97 * clampf(-edges.x / 8.0, 0, 1) + (middle - .97) * smoothstep(7,26,-edges.x)
	if edges.y < 0:
		var pool := minf(p.distance_to(Vector2(400,164)), p.distance_to(Vector2(359,-216)))
		var middle := lerpf(.87 + .09 * sin(p.y * .055), 1.89, 1.0 - smoothstep(6,33,pool))
		depth = maxf(depth, middle * clampf(-edges.y / 11.0, 0, 1))
	if edges.z < 0:
		depth = maxf(depth, .49 * clampf(-edges.z / 6.0, 0, 1))
	return depth


# Leave a one-cell margin so the tent filter cannot move playable vertices.
func _outer_weight(col: int, row: int) -> float:
	var coverage := 0.0
	for z in range(maxi(0, row - 1), mini(rows, row + 2)):
		for x in range(maxi(0, col - 1), mini(cols, col + 2)):
			coverage = maxf(coverage, weights[z * cols + x])
	return 1.0 - coverage


# A single, light tent filter removes sharp changes across adjacent faces.
# Leave the route, banks and lowlands at the original gameplay height.
func _soften_ridges() -> void:
	var source := heights.duplicate()
	for row in range(1, rows - 1):
		for col in range(1, cols - 1):
			var i := row * cols + col
			if source[i] <= 83.0:
				continue
			var p := Data.OFFSET + Vector2(col, row) * spacing
			var weight := smoothstep(83.0, 132.0, source[i]) * smoothstep(17.0, 50.0, Layout.distance_to_line(p, Layout.PATH))
			var cross_sum := source[i-1] + source[i+1] + source[i-cols] + source[i+cols]
			var corners := source[i-cols-1] + source[i-cols+1] + source[i+cols-1] + source[i+cols+1]
			var smoothed := (4.0 * source[i] + 2.0 * cross_sum + corners) / 16.0
			heights[i] = lerpf(source[i], smoothed, 0.62 * weight)
