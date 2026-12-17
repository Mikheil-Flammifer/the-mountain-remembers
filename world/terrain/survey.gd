extends Camera3D

const Data = preload("res://world/terrain/region_data.gd")
@export var valley: Environment
var route := Curve2D.new()
var distance := 0.0
var overview := true
var yaw := 0.0
var pitch := -0.16
var radius := 2000.0
var viewpoint_height := 4.0


func _ready() -> void:
	# End at viewpoints outside the walls instead of crossing the buildings.
	var start: Vector3 = $"../Svetitskhoveli".position
	var finish: Vector3 = $"../Jvari".position
	route.add_point(Vector2(start.x, start.z + 98.0))
	for i in range(1, Data.ROUTE.size() - 1):
		route.add_point(Data.ROUTE[i])
	route.add_point(Vector2(finish.x - 36.0, finish.z + 28.0))
	_draw_route.call_deferred()
	_position_camera()


func _draw_route() -> void:
	var ribbon := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffd178")
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in range(ceili(route.get_baked_length() / 4.0) + 1):
		var p := route.sample_baked(minf(i * 4.0, route.get_baked_length()))
		for side in [-1, 1]:
			ribbon.surface_add_vertex(get_parent().surface(p + Vector2(0, 5 * side)) + Vector3.UP * 1.0)
	ribbon.surface_end()
	$"../Ribbon".mesh = ribbon


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				viewpoint_height = 4.0
				overview = not overview
				yaw = 0.0
			KEY_1, KEY_2:
				overview = false
				distance = 0.0 if event.keycode == KEY_1 else route.get_baked_length()
				yaw = 0.0
				pitch = -0.08
				_position_camera()
				var cathedral: bool = event.keycode == KEY_1
				var site: Node3D = $"../Svetitskhoveli" if cathedral else $"../Jvari"
				viewpoint_height = 32.0 if cathedral else 12.0
				position.y = site.position.y + viewpoint_height
				look_at(site.position + Vector3.UP * (17.0 if cathedral else 7.0))
				yaw = rotation.y - _heading()
				pitch = rotation.x
				return
			KEY_R:
				overview = true
				radius = 2000.0
				yaw = 0.0
				distance = 0.0
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		yaw -= event.relative.x * 0.006
		if not overview:
			pitch = clampf(pitch - event.relative.y * 0.005, -1.3, 1.3)
	elif event is InputEventMouseButton and event.pressed and overview:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			radius = maxf(450.0, radius * 0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			radius = minf(3000.0, radius * 1.1)
	else:
		return
	_position_camera()


func _process(delta: float) -> void:
	var direction := int(Input.is_key_pressed(KEY_W)) - int(Input.is_key_pressed(KEY_S))
	if not overview and direction != 0:
		yaw = 0.0 if viewpoint_height > 4.0 else yaw
		viewpoint_height = 4.0
		distance = clampf(distance + direction * delta * 55.0, 0.0, route.get_baked_length())
		_position_camera()


func _position_camera() -> void:
	environment = null if overview else valley
	$"../Ribbon".visible = overview
	if overview:
		var focus := Vector3(380, 105, 90)
		position = focus + Vector3(0, 0.74, 0.673).rotated(Vector3.UP, yaw) * radius
		look_at(focus)
	else:
		position = get_parent().surface(route.sample_baked(distance)) + Vector3.UP * viewpoint_height
		rotation = Vector3(pitch, _heading() + yaw, 0.0)


func _heading() -> float:
	var ahead := route.sample_baked(minf(distance + 35.0, route.get_baked_length()))
	var behind := route.sample_baked(maxf(distance - 35.0, 0.0))
	var direction := ahead - behind
	return atan2(-direction.x, -direction.y)
