@tool
extends RefCounted

const Layout = preload("res://world/terrain/valley_layout.gd")

# R: broad mottling, G: broken rock, B: aggregate, A: fine grit. These are
# material controls only, never the elevation or playable terrain mask.
func _grain() -> ImageTexture:
	var image := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7304
	noise.frequency = 0.019
	noise.fractal_octaves = 5
	var a := noise.get_seamless_image(512, 512)
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.frequency = 0.073
	var b := noise.get_seamless_image(512, 512)
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 0.18
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	var c := noise.get_seamless_image(512, 512)
	var random := RandomNumberGenerator.new()
	random.seed = 731
	for y in 512:
		for x in 512:
			image.set_pixel(x, y, Color(a.get_pixel(x,y).r, b.get_pixel(x,y).r, c.get_pixel(x,y).r, random.randf()))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


# One metre per texel. Stamp the route into a distance field instead of
# laying a second strip of geometry across uneven ground.
func _route(points: Array) -> ImageTexture:
	var image := Image.create(1536, 640, false, Image.FORMAT_R8)
	_stamp_route(image, points, 5.0)
	for lane in Layout.LANES:
		_stamp_route(image, lane, 3.6)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _stamp_route(image: Image, points: Array, width: float) -> void:
	for i in range(1, points.size()):
		var a: Vector2 = points[i - 1] + Vector2(256, 128)
		var b: Vector2 = points[i] + Vector2(256, 128)
		var extent := Rect2(a, Vector2.ZERO).expand(b).grow(6.0)
		for y in range(int(extent.position.y), ceili(extent.end.y)):
			for x in range(int(extent.position.x), ceili(extent.end.x)):
				var p := Vector2(x + 0.5, y + 0.5)
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				var strength := maxf(image.get_pixel(x,y).r, 1.0 - d / width)
				image.set_pixel(x,y,Color(strength, 0, 0))


func apply(region: Node3D, route: Array) -> Texture2D:
	var ground := ShaderMaterial.new()
	ground.shader = preload("res://world/terrain/kartli_ground.gdshader")
	var grain := _grain()
	ground.set_shader_parameter("grain", grain)
	ground.set_shader_parameter("trail", _route(route))
	var sky: ShaderMaterial = region.get_node("WorldEnvironment").environment.sky.sky_material
	sky.set_shader_parameter("grain", grain)
	var court := region.get_node("CathedralExterior/Ground/Mesh") as MeshInstance3D
	ground.set_shader_parameter("courtyard", court.material_override.albedo_texture)
	court.hide()
	region.get_node("Relief").material_override = ground
	region.get_node("MtkvariAndAragvi").material_override.set_shader_parameter("grain", grain)
	return grain
