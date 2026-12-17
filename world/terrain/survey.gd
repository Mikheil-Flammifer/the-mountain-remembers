extends Camera3D

const Data = preload("res://world/terrain/region_data.gd")
@export var valley: Environment
var route := Curve2D.new()
var distance := 0.0
var overview := true
var yaw := 0.0
var pitch := -0.16
var radius := 2000.0


func _ready() -> void:
	for p in Data.ROUTE:
		route.add_point(p)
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
				overview = not overview
				yaw = 0.0
			KEY_1, KEY_2:
				overview = false
				distance = 0.0 if event.keycode == KEY_1 else route.get_baked_length()
				yaw = 0.0 if event.keycode == KEY_1 else PI
				pitch = -0.16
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
		position = get_parent().surface(route.sample_baked(distance)) + Vector3.UP * 4.0
		var direction := route.sample_baked(minf(distance + 35.0, route.get_baked_length())) - route.sample_baked(maxf(distance - 35.0, 0.0))
		rotation = Vector3(pitch, atan2(-direction.x, -direction.y) + yaw, 0.0)
