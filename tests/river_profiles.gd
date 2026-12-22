extends SceneTree
## Sample the real triangular bed in metres, away from merging channels.
const Relief = preload("res://world/terrain/valley_relief.gd")
const Layout = preload("res://world/terrain/valley_layout.gd")
const River = preload("res://world/terrain/river_surface.gd")
var grid := Relief.new()
var failed := false


func _initialize() -> void:
	grid.shape(Vector3(8.2662,61,11.1296), Vector3(1068.9911,257,379.7737))
	for center: Vector2 in [Vector2(400,-62), Vector2(405,-11), Vector2(400,70)]:
		_section(center, Vector2.DOWN, true)
	for center: Vector2 in [Vector2(-220,159), Vector2(35,218), Vector2(240,260)]:
		_section(center, Layout.closest_point(center + Vector2(15,0), Layout.MTKVARI) - center, false)
	for center: Vector2 in [Vector2(400,164), Vector2(357,-220)]:
		_between(_depth(center), 1.5, 2.0, "Aragvi pool at %s" % center)
	for center: Vector2 in [Vector2(146,241), Vector2(604,493)]:
		_between(_depth(center), 4.0, INF, "Mtkvari pool at %s" % center)
	for pair in [[Vector2(360,-60),Vector2(376,-60)], [Vector2(445,165),Vector2(423,165)]]:
		_between(_depth(pair[0]), .2, .5, "Side stream at %s" % pair[0])
		_between(_depth(pair[1]), -INF, -.05, "Dry bar at %s" % pair[1])
		if River.current(pair[0]).y <= 0:
			_fail("Side stream flows upstream")
	# Follow both rivers through the turns, including the reach below the join.
	for line: Array in [Layout.ARAGVI, Layout.MTKVARI]:
		for i in range(1, line.size()):
			var start: Vector2 = line[i-1]
			var end: Vector2 = line[i]
			var aragvi := line == Layout.ARAGVI
			for step in range(1, 10):
				var center := start.lerp(end, step * .1)
				if center.distance_to(Layout.CONFLUENCE) < 56:
					continue
				var sample := River.current(center)
				var flow := Vector2(sample.x, sample.y)
				if flow.dot(end - start) <= 0 or sample.z != float(aragvi):
					_fail("Wrong channel or direction at %s" % center)
				_between(flow.length(), .8 if aragvi else .6, 1.5 if aragvi else 1.2,
					"Current at %s" % center)
	if not failed:
		print("Verified early-autumn sections, pools, gravel bars and downstream current speeds.")
	quit(int(failed))


func _depth(p: Vector2) -> float:
	return Layout.WATER - grid.surface(p).y


func _section(center: Vector2, along: Vector2, aragvi: bool) -> void:
	var width := 0.0
	var depth := _depth(center)
	_between(depth, .5 if aragvi else 1.5, 1.0 if aragvi else 3.0, "Centre depth at %s" % center)
	for side: int in [-1, 1]:
		var step := along.normalized().orthogonal() * side
		var distance := 0.0
		while distance < 100 and _depth(center + step * distance) > 0:
			distance += .25
		width += distance
		var shelf := _depth(center + step * (distance - (4.0 if aragvi else 6.0)))
		_between(shelf, .2 if aragvi else .5, .5 if aragvi else 1.0, "Shallows near %s" % center)
	_between(width, 20 if aragvi else 50, 40 if aragvi else 100, "Width at %s" % center)
	print(center, " water width ", width, " m, centre depth ", snappedf(depth, .01), " m")


func _between(value: float, low: float, high: float, label: String) -> void:
	if not is_finite(value) or value < low or value > high:
		_fail("%s measured %.3f outside [%s, %s]" % [label, value, low, high])


func _fail(message: String) -> void:
	failed = true
	push_error(message)
