extends SceneTree
## Grid refinement preserves both UInt16 channels and never modifies the survey.

const Grid = preload("res://world/terrain/terrain_grid.gd")


func _initialize() -> void:
	var survey := Grid.new()
	var working := Grid.new()
	var factor := 3
	working.refine(factor)
	if working.cols != (survey.cols - 1) * factor + 1 or working.rows != (survey.rows - 1) * factor + 1:
		push_error("Refinement must preserve the survey extent")
		quit(1)
		return
	for row in survey.rows:
		for col in survey.cols:
			var sample := row * survey.cols + col
			var refined := row * factor * working.cols + col * factor
			var point := Grid.Data.OFFSET + Vector2(col, row) * survey.spacing
			if working.heights[refined] != survey.heights[sample] or working.weights[refined] != survey.weights[sample] \
					or working.is_playable(point) != (survey.weights[sample] == 1.0):
				push_error("Elevation or mask changed at sample %s" % sample)
				quit(1)
				return
	var original := survey.heights[0]
	working.level_site(Vector3(Grid.Data.OFFSET.x, original + 10.0, Grid.Data.OFFSET.y), Vector2.ONE, 10.0)
	if survey.heights[0] != original or not is_equal_approx(working.heights[0], original + 10.0):
		push_error("Leveling must affect only the working grid")
		quit(1)
		return
	print("PASS: independent survey, elevation and mask at ", survey.heights.size(), " grid samples.")
	quit(0)
