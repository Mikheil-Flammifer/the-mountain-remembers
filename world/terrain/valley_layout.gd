@tool
extends RefCounted
## Regional coordinates shared by the riverbed, planting and walking route.

# Hand-authored channel centres in metres, relative to the regional origin.
const CONFLUENCE := Vector2(400, 250)
const MTKVARI := [Vector2(-900, 425), Vector2(-516, 198), Vector2(-330, 151),
	Vector2(-220, 159), Vector2(35, 218), Vector2(240, 260), CONFLUENCE, Vector2(506, 321),
	Vector2(604, 493), Vector2(777, 672), Vector2(882, 930)]
const ARAGVI := [Vector2(448, -900), Vector2(505, -610), Vector2(470, -490),
	Vector2(385, -335), Vector2(357, -220), Vector2(400, -62), CONFLUENCE]
const WATER := 51.0
# Reserve the west gate terrace for the authored yards and footpaths.
const SETTLEMENT := Rect2(-133, -29, 68, 71)
const LANES := [
	[Vector2(-102,-5), Vector2(-112,-5), Vector2(-117,-5)],
	[Vector2(-76,-5), Vector2(-76,-12)],
	[Vector2(-91,-5), Vector2(-92,-11)],
	[Vector2(-92,-5), Vector2(-92,5)],
	[Vector2(-75,-5), Vector2(-74,3)],
	[Vector2(-113,17), Vector2(-121,17)],
	[Vector2(-111,28), Vector2(-102,29)],
	[Vector2(-110,32), Vector2(-120,34)],
]
const PATH := [Vector2(-57, -5), Vector2(-102, -5), Vector2(-113, 18),
	Vector2(-102, 73), Vector2(-77, 91), Vector2(-18, 97), Vector2(54, 108), Vector2(91, 109),
	Vector2(155, 91), Vector2(193, 89),
	Vector2(285, 70), Vector2(515, 70), Vector2(550, 78), Vector2(603, 114),
	Vector2(625, 128), Vector2(706, 148), Vector2(751, 174), Vector2(788, 224),
	Vector2(843, 260), Vector2(891, 312), Vector2(952, 345), Vector2(984, 380), Vector2(1022, 394), Vector2(1052, 394)]
const MTKVARI_RADIUS := 58.0
const ARAGVI_RADIUS := 39.0


static func mouth_width(point: Vector2, radius: float) -> float:
	# The channels flare into a common pool south of the crossing.
	var mouth := 1.0 - smoothstep(32.0, 143.0, point.distance_to(CONFLUENCE))
	return radius * (1.0 + 0.5 * mouth)


static func bank_distance(point: Vector2) -> float:
	return minf(distance_to_line(point, MTKVARI) - mouth_width(point, MTKVARI_RADIUS),
		distance_to_line(point, ARAGVI) - mouth_width(point, ARAGVI_RADIUS))


static func distance_to_line(point: Vector2, line: Array) -> float:
	return point.distance_to(closest_point(point, line))


static func closest_point(point: Vector2, line: Array) -> Vector2:
	var best := INF
	var closest: Vector2 = line[0]
	for i in range(1, line.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(point, line[i - 1], line[i])
		var distance := point.distance_squared_to(nearest)
		if distance < best:
			best = distance
			closest = nearest
	return closest
