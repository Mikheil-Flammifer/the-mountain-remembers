extends SceneTree
## Offline angular terrain projection. Run with --script and the original
## AW3D30 tile after --. Requires GDAL's gdal_translate on PATH.
const Data = preload("res://world/terrain/region_data.gd")
const SOURCE := "ae4ddbf32e0eca91600ec39950594a0971c8165bb230506386e5f49d96fb119c"
const OUTPUT := "res://world/terrain/jvari_ridges.webp"
const WIDTH := 4096
const HEIGHT := 384
const STEP := Data.SPACING * 8.0
const SITE := Vector2(1068.9911, 379.7737)
const EYE := 659.0
# Same pixel centres and projected axes as region.py, in source sample units.
const CENTRE := Vector2(395.5, 3293.5) / 8.0 + (SITE - Data.OFFSET) / STEP - Vector2(0.5, 0.5)
var dem := PackedByteArray()
var folds := FastNoiseLite.new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or FileAccess.get_sha256(args[0]) != SOURCE:
		push_error("Expected the original V4_1_45.18_42.26.tif")
		quit(1)
		return
	var raw := ProjectSettings.globalize_path("user://ridges_%d.bin" % OS.get_process_id())
	if OS.execute("gdal_translate", ["-q", "-of", "ENVI", args[0], raw]) != 0:
		push_error("Could not unpack the elevation tile with GDAL")
		quit(1)
		return
	dem = FileAccess.get_file_as_bytes(raw)
	for file in [raw, raw.get_basename() + ".hdr", raw + ".aux.xml"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	if dem.size() != 404 * 460 * 2:
		push_error("Expected 404 x 460 signed 16-bit elevation samples")
		quit(1)
		return
	folds.seed = 2071
	folds.frequency = 0.0038
	folds.fractal_octaves = 5
	folds.fractal_gain = 0.46
	var band := _project()
	band.fix_alpha_edges()
	quit(band.save_webp(OUTPUT, true, 0.94))


func _row(index: int, t: float) -> float:
	return cubic_interpolate(dem.decode_s16(index), dem.decode_s16(index+2),
			dem.decode_s16(index-2), dem.decode_s16(index+4), t)


func _height(offset: Vector2) -> float:
	var grid := CENTRE + offset / STEP
	# Stop at the tile boundary, leaving room for the cubic kernel.
	if not Rect2(1, 1, 401, 457).has_point(grid):
		return -32768.0
	var f := grid - grid.floor()
	var index := (floori(grid.y) * 404 + floori(grid.x)) * 2
	var h := cubic_interpolate(_row(index, f.x), _row(index+808, f.x),
			_row(index-808, f.x), _row(index+1616, f.x), f.y)
	# Break up the coarse source with minor painted spurs above the floodplain.
	return h + folds.get_noise_2dv(offset) * 24.0 * smoothstep(445.0, 695.0, h)


func _ring(radius: float) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	samples.resize(WIDTH)
	for x in WIDTH:
		var bearing := TAU * (x + 0.5) / WIDTH
		samples[x] = _height(Vector2(sin(bearing), -cos(bearing)) * radius)
	return samples


func _project() -> Image:
	var band := Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	var top := PackedInt32Array()
	top.resize(WIDTH)
	top.fill(HEIGHT)
	var radius := 1350.0
	var prev := _ring(radius - 10.0)
	while radius <= 52000.0:
		var ring := _ring(radius)
		var stride := maxf(10.0, radius * 0.003) * (1.0 + 1.8 * smoothstep(9000, 15000, radius))
		for x in WIDTH:
			if ring[x] < 0.0:
				continue
			# A gentle vertical exaggeration of the painted relief, with a
			# higher second range behind the river saddle. No gameplay Y changes.
			var height := lerpf(440.0, ring[x], smoothstep(1350, 2100, radius))
			var slope := (height - EYE) / radius
			var angle := atan(slope) * 1.58 + deg_to_rad(4.20) * smoothstep(2100, 9500, radius)
			var y := clampi(roundi(HEIGHT * 0.5 - angle * WIDTH / TAU), 0, HEIGHT)
			if y >= top[x]:
				continue
			var left := ring[x-1] if ring[x-1] > 0.0 else ring[x]
			var right := ring[(x+1) % WIDTH] if ring[(x+1) % WIDTH] > 0.0 else ring[x]
			var across := (right - left) / (2.0 * radius * TAU / WIDTH)
			var rise := (ring[x] - prev[x]) / stride
			var bearing := TAU * (x + 0.5) / WIDTH
			var gradient := Vector2(across, -rise).rotated(bearing)
			var light := clampf(0.42 + gradient.dot(Vector2(0.53, -0.94)) + 0.68 * across, 0.0, 1.0)
			var stone := smoothstep(0.28, 0.70, gradient.length())
			var tone := Color("334d4b").lerp(Color("929464"), light)
			tone = tone.lerp(Color("786e5e").lerp(Color("bcb18a"), light), stone * 0.37)
			var haze := 0.20 + 0.29 * smoothstep(2600, 4500, radius) + 0.35 * smoothstep(5000, 9400, radius)
			var mist := 1.0 - smoothstep(deg_to_rad(-6.0), deg_to_rad(3.0), angle)
			tone = tone.lerp(Color("a4b4b7"), haze)
			tone = tone.lerp(Color("778c80"), mist * 0.73)
			tone = tone.lerp(Color("c4c6b8"), 0.8 * smoothstep(10500.0, 40000.0, radius))
			for row in range(y, top[x]):
				band.set_pixel(x, row, tone)
			top[x] = y
		prev = ring
		radius += stride
	print("Horizon rows ", Array(top).min(), " to ", Array(top).max(), " of ", HEIGHT)
	return band
