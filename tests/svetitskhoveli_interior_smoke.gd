extends SceneTree
## Actual main scene, physical keys, modal gates, original actor and lighting.
const MAIN = preload("res://scenes/main/main.tscn")
const INTERIOR_PATH := "res://assets/environments/svetitskhoveli_interior/interior.tscn"

var _failures: Array[String] = []
var _scene: Node3D
var _actor: CharacterBody3D
var _rig: Node3D
var _interaction: Node3D
var _portal: Node3D
var _dir: String


func _check_dome_mapping(mesh: Mesh) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var rings := {}
	for i in vertices.size():
		var point := vertices[i]
		if point.y < 25.99:
			continue
		var offset := Vector2(point.x, -2.0 - point.z)
		var pixel := uvs[i] * Vector2(2258, 1254) - Vector2(470.25, 156.75)
		# Keep the roundel upright looking east and reserve space for the
		# outer wheels even where the dome curves almost vertically.
		var ring := roundi(acos(clampf(offset.length() / 5.8, 0, 1)) * 20 / PI)
		var radius := 152.36 * (offset.length() / 5.8 + 1 - ring / 10.0) / 2
		_check(pixel.distance_to(offset.normalized() * radius) < 1.0, "Dome mapping at %s" % point)
		rings[ring] = true
	_check(rings.size() == 11, "Painting spans ten dome bands and the crown")


func _check_chapel_portraits(mesh: Mesh) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for side in [-1.0, 1.0]:
		var x: float = side * 9.06
		var left := 4.0 if side < 0 else 631.0
		var anchors := {}
		for i in vertices.size():
			var point := vertices[i]
			var offset := Vector2(point.x - x, point.z + 21.75)
			if point.z > -21.74 or absf(offset.length() - 2.64) > 0.01:
				continue
			var pixel := uvs[i] * Vector2(2258, 1254)
			var expected_y := 318.0 if point.y > 6.8 else 1250.0
			var expected_x := left + 309.5 * (1.0 + offset.x / 2.64)
			_check(pixel.distance_to(Vector2(expected_x, expected_y)) < 1.0,
				"Chapel portrait faces forward on the curved wall at %s" % point)
			anchors[Vector2i(roundi(expected_x), roundi(expected_y))] = true
		_check(anchors.size() == 34, "Both edges of all sixteen chapel sections at x=%s" % x)


func _check_chapel_paint(murals: TriangleMesh, frescoes: TriangleMesh, history: TriangleMesh, stone: TriangleMesh) -> void:
	for side in [-1.0, 1.0]:
		var x: float = side * 9.06
		for y in [0.86, 3.5, 6.54]:
			# Probe both shoulders as well as the center of the curved wall.
			for dx in [-2.22, 0.0, 2.22]:
				var origin := Vector3(x + dx, y, -21.75)
				var hit := murals.intersect_segment(origin, origin + Vector3.FORWARD * 3.0)
				_check(not hit.is_empty() and absf(hit.position.distance_to(Vector3(x, y, -21.75)) - 2.64) < .03,
					"Fresco follows the chapel apse at x=%s, y=%s" % [x + dx, y])
			for z in [-21.32, -17.1, -14.45]:
				var start := Vector3(x, y, z)
				for direction in [-1.0, 1.0]:
					var end: Vector3 = start + Vector3.RIGHT * direction * 3
					_check(not stone.intersect_segment(start, end).is_empty(),
						"Chapel has a stone wall at %s" % end)
					for layer in [murals, frescoes, history]:
						_check(layer.intersect_segment(start, end).is_empty(),
							"Chapel has no side painting at %s" % end)


func _check_north_arch(mesh: Mesh) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var tiles := {}
	var figures := {}
	for i in vertices.size():
		var point := vertices[i]
		var pixel := uvs[i] * Vector2(2258, 1254)
		if pixel.x < 1254:
			continue
		if pixel.x > 1858 and pixel.y > 654:
			var tile := Vector2i((pixel - Vector2(1858, 654)) / Vector2(100, 150))
			tiles[tile] = true
			var radius := Vector2(point.z - 9.0, point.y - 6.9).length()
			_check(absf(point.x + 5.523) < .01 and radius > 4.98 and radius < 5.55,
				"Martyr roundel stays on the arch at %s" % point)
		elif pixel.x > 1858:
			var west := pixel.x < 2058
			figures["Solomon" if west else "David"] = true
			_check(absf(point.z - (14.0 if west else 4.0)) < .68 and point.x > -5.26,
				"Prophet king faces the nave at %s" % point)
		elif pixel.y > 936:
			figures["Unsleeping Eye"] = true
			_check(point.y > 14.6 and point.y < 16.3 and point.z > 9.1,
				"Unsleeping Eye between Constantine and the Healing")
		else:
			var west := pixel.x < 1556
			figures["Christopher" if west else "female martyr"] = true
			_check(absf(point.z - (13.2 if west else 4.8)) < .06 and point.y < 5.3,
				"Painted saint faces across the bay at %s" % point)
	_check(tiles.size() == 16 and figures.size() == 5, "North arch paintings and sixteen distinct roundels")


func _check_pillar_canopy(paintings: TriangleMesh) -> void:
	var center := Vector3(4.65, 3.65, 8.4)
	var ceiling := paintings.intersect_segment(center, center + Vector3.UP * 2.0)
	_check(not ceiling.is_empty() and absf(ceiling.position.y - 5.443) < 0.01,
		"Pantocrator faces down into the canopy")
	for outward in [Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT]:
		var opening: Vector3 = center + outward * 1.19
		# Stop beyond the canopy face and before the adjacent throne cornice.
		_check(paintings.intersect_segment(center, center + outward * 1.5).is_empty(),
			"Canopy arch stays open toward %s" % outward)
		for side in [-1.0, 1.0]:
			var across: Vector3 = Vector3.UP.cross(outward) * side
			var post := opening + across * 1.19
			_check(not paintings.intersect_segment(post + outward * 0.4, post).is_empty(),
				"Saint on outer upright at %s" % post)
			_check(not paintings.intersect_segment(opening, post).is_empty(),
				"Prophet on inner upright at %s" % post)
			var arch := opening + across * 0.65
			_check(not paintings.intersect_segment(arch, arch + Vector3.UP * 1.7).is_empty(),
				"Prophet follows the arch above %s" % arch)
			var scene := post + Vector3.UP * 1.35
			_check(not paintings.intersect_segment(scene + outward * 0.4, scene).is_empty(),
				"Painted scene above post at %s" % post)


func _check_throne_and_donors(fresco: Mesh, murals: TriangleMesh) -> void:
	var seat := Vector3(3.87, 2.2, 5.56)
	for dx in [-0.6, 0.0, 0.6]:
		for dz in [-0.6, 0.0, 0.6]:
			var start := seat + Vector3(dx, 0, dz)
			var hit := murals.intersect_segment(start, start + Vector3.UP * 1.5)
			_check(not hit.is_empty() and absf(hit.position.y - 3.51) < 0.01,
				"Throne ceiling covers the opening at %s" % start)
	var arrays := fresco.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	# Top left of the donor portrait, Jacob's Ladder, Gabriel and Mary.
	for sample in [
		[Vector3(6.7, 3.7, 3.157), Vector2(2, 2)],
		[Vector3(2.893, 2.62, 4.595), Vector2(257, 258)],
		[Vector3(4.703, 3.486, 4.579), Vector2(257, 130)],
		[Vector3(3.343, 3.486, 4.579), Vector2(321, 130)],
	]:
		var found := false
		for i in vertices.size():
			if vertices[i].distance_to(sample[0]) < 0.003 and (uvs[i] * 2048).distance_to(sample[1]) < 1.0:
				found = true
				break
		_check(found, "Throne or donor painting aligned at %s" % sample[0])


func _painting_texture(part: MeshInstance3D) -> Texture2D:
	var material := part.material_override as ShaderMaterial
	_check(material != null and material.get_shader_parameter("painted") == true,
		"%s receives the room's painted surface lighting" % part.name)
	return material.get_shader_parameter("stone_albedo") as Texture2D if material else null


func _check_pier_strips(part: MeshInstance3D, file: String, size: Vector2, samples: Array) -> void:
	var atlas := _painting_texture(part)
	_check(atlas != null and atlas.resource_path.ends_with(file) and atlas.get_size() == size,
		"Pier paintings share %s" % file)
	var arrays := part.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	# Each strip begins three pixels inside the bottom edge of its atlas.
	for sample in samples:
		var found := false
		for i in points.size():
			var pixel := uvs[i] * size
			if points[i].distance_to(sample[0]) < .004 and pixel.distance_to(Vector2(sample[1], size.y - 3)) < 1.5:
				found = true
				break
		_check(found, "%s fresco strip at %s" % [file, sample[0]])


func _check_pier_paintings(room: Node3D) -> void:
	var part := room.get_node("Architecture/Piers") as MeshInstance3D
	_check_pier_strips(part, "crossing_piers.webp", Vector2(1536, 1024), [
		[Vector3(5.3, 2.89, 4.76744), 3],
		[Vector3(5.23256, 4.60, 3.3), 383],
		[Vector3(6.7, 3.78, 3.23256), 773],
		[Vector3(5.3, 1.28, -7.23256), 1162],
	])
	var saints := room.get_node("Architecture/Saints") as MeshInstance3D
	_check_pier_strips(saints, "nave_saints.webp", Vector2(1774, 887), [
		[Vector3(-6.7, 1.23, 14.76744), 3],
		[Vector3(5.3, 1.23, 14.76744), 588],
		[Vector3(-5.23256, 1.23, 14.7), 594],
		[Vector3(5.23256, 1.23, 13.3), 889],
		[Vector3(-5.23256, 3.18, -7.3), 1185],
		[Vector3(5.23256, 3.18, -8.7), 1771],
	])
	var mesh := part.mesh.generate_triangle_mesh()
	_check(not mesh.intersect_segment(Vector3(5.8,11.7,9.1), Vector3(5.8,12,9.1)).is_empty(),
		"Foliage follows the underside of the southwest arch")
	for start in [Vector3(4,3,4), Vector3(6,3,2)]:
		_check(mesh.intersect_segment(start, Vector3(6,3,4)).is_empty(), "Donor portrait remains clear")


func _check_furnishings(room: Node3D) -> void:
	var icons := room.get_node("Architecture/Kankeli") as MeshInstance3D
	var cloth := room.get_node("Architecture/Embroidery") as MeshInstance3D
	for part in [icons, cloth]:
		var art := _painting_texture(part)
		_check(art != null and art.resource_path.ends_with(String(part.name).to_lower() + ".webp")
			and art.get_size() == Vector2(1254, 1254), "%s atlas loaded" % part.name)
	var surfaces := icons.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = surfaces[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = surfaces[Mesh.ARRAY_TEX_UV]
	for sample in [
		[Vector3(-2.452, .854, -13.935), Vector2(4, 598)],
		[Vector3(1.808, .854, -13.935), Vector2(422, 598)],
		[Vector3(-8.4495, .868, -8.008), Vector2(840, 598)],
		[Vector3(4.565, 1.028, 10.328), Vector2(4, 1248)],
	]:
		var found := false
		for i in points.size():
			if points[i].distance_to(sample[0]) < .004 and (uvs[i]*1254).distance_to(sample[1]) < 1.5:
				found = true
				break
		_check(found, "Icon subject and placement at %s" % sample[0])
	var silk := cloth.mesh.generate_triangle_mesh()
	for x in [-.5, .5]:
		_check(not silk.intersect_segment(Vector3(x,1.54,-14), Vector3(x,1.54,-14.4)).is_empty(),
			"Curtain hangs behind the doors on side %s" % x)
	_check(silk.intersect_segment(Vector3(0,1.54,-14), Vector3(0,1.54,-14.4)).is_empty(),
		"The curtain retains a central opening")


func _check_psalms_atlas(part: MeshInstance3D) -> void:
	var artwork := _painting_texture(part)
	_check(artwork != null and artwork.resource_path.ends_with("psalms_and_pillar.webp")
		and artwork.get_size() == Vector2(1536, 2048), "Psalms and Pillar paintings loaded")
	var arrays := part.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var panels := {}
	# The whole 8 x 5 m composition faces the crossing. The procession
	# runs straight across below the wheel, which gets its own UV scale.
	var columns := {-6.0: 4, -3.407: 430, -0.593: 1092, 2.0: 1532}
	var rows := {1.68: 1020, 3.13: 766, 6.68: 4}
	var anchors := {}
	for i in vertices.size():
		var point := vertices[i]
		if point.x > 11.8:
			var pixel := uvs[i] * Vector2(1536, 2048)
			for z in columns:
				for y in rows:
					if point.distance_to(Vector3(11.813, y, z)) < .005:
						_check(pixel.distance_to(Vector2(columns[z], rows[y])) < 1.0,
							"Sea, zodiac and musicians face the crossing at %s" % point)
						anchors[Vector2(z, y)] = true
			continue
		# Each atlas row wraps onto a different face, reading across the upper pair first.
		var row := 0 if point.z > 9.76 else (1 if point.x > 6.01 else 2)
		var across: float = [point.x - 4.65, 8.4 - point.z, 4.65 - point.x][row]
		var col := clampi(floori(uvs[i].x * 4.0), 0, 3)
		var u := across / 1.345 + 1.0 - (col % 2)
		var v := (2.84 - point.y) / 1.295 - floorf(col / 2.0)
		var expected := Vector2((col + u) / 4.0, (1028.0 + (row + v) * 340.0) / 2048.0)
		_check(uvs[i].distance_to(expected) < 0.004 and u >= -0.01 and u <= 1.01 and v >= -0.01 and v <= 1.01,
			"Pillar painting faces the viewer at %s" % point)
		panels[Vector2i(col, row)] = true
	_check(panels.size() == 12, "Four distinct scenes on each of the west, south and east faces")
	_check(anchors.size() == 10, "Psalms panorama spans the south arm below the paired windows")


func _check_sanctuary_registers(part: MeshInstance3D) -> void:
	var texture := _painting_texture(part)
	_check(texture != null and texture.resource_path.ends_with("sanctuary_registers.webp")
		and texture.get_size() == Vector2(1536, 2048), "Apse and bema share the painted registers")
	var paintings := part.mesh.generate_triangle_mesh()
	var arrays := part.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var center := Vector3(0, 5.5, -18)
	_check(paintings.intersect_segment(center, center + Vector3.FORWARD * 7).is_empty(),
		"The central window stays open")
	for side in [-1.0, 1.0]:
		# In the atlas John ends the first row and Mary starts the second.
		var edge := Vector3(side * 0.85, 7.33, -23.91)
		var expected_uv := Vector2(1, 0) if side < 0 else Vector2(0, 0.25)
		var aligned := false
		for i in vertices.size():
			if vertices[i].distance_to(edge) < 0.03 and uvs[i].distance_to(expected_uv) < 0.01:
				aligned = true
				break
		_check(aligned, "John flanks the window on the left and Mary on the right, side %s" % side)
		for angle in [0.24, 0.61, 1.05]:
			var direction := Vector3(side * sin(angle), 0, -cos(angle))
			_check(not paintings.intersect_segment(center, center + direction * 6.1).is_empty(),
				"Lower painting follows the apse at %s" % direction)
		for height in [5.5, 9.5]:
			var start := Vector3(0, height, -16)
			_check(not paintings.intersect_segment(start, start + Vector3.RIGHT * side * 6).is_empty(),
				"Apostles and archangels cover the bema wall at %s, %s" % [side, height])
		var vault := Vector3(side * 2.5, 12, -16)
		_check(not paintings.intersect_segment(vault, vault + Vector3.UP * 6).is_empty(),
			"Angel pairs follow the vault on side %s" % side)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_dir = "user://cathedral_interior_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	_check(DirAccess.make_dir_recursive_absolute(_dir) == OK, "Isolated test path")
	_scene = MAIN.instantiate() as Node3D
	_scene.get_node("StoryProgress").set("save_path", _dir.path_join("journal.json"))
	root.add_child(_scene)
	current_scene = _scene
	_actor = _scene.get_node("Xizane") as CharacterBody3D
	_rig = _actor.get_node("CameraRig") as Node3D
	_interaction = _actor.get_node("InteractionComponent") as Node3D
	_portal = _scene.get_node("CathedralExterior/InteriorPortal") as Node3D
	var camera := _rig.get_node("Pitch/SpringArm3D/Camera3D") as Camera3D
	var sun := _scene.get_node("Sun") as DirectionalLight3D
	_check(sun.directional_shadow_blend_splits and is_equal_approx(sun.shadow_bias, 0.05)
		and is_equal_approx(sun.shadow_blur, 2.0), "Outdoor sun uses blended splits and the requested shadow bias and blur")
	var old_env := camera.environment
	var old_sun := sun.visible
	var spawn := _actor.global_position
	var equipment := _actor.get_node("EquipmentComponent")
	var sword: Resource = equipment.call("get_equipped_item", &"right_hand")
	_rig.call("capture_mouse")
	await _ticks(16)
	await _tap(KEY_E)
	_check(not _portal.call("is_inside_cathedral"), "E away from the door does not enter")
	_check(not FileAccess.file_exists(_dir.path_join("journal.json")), "An unsuccessful interaction does not save a checkpoint")
	var exterior := _portal.get_parent() as Node3D
	var hidden_prop := Node3D.new()
	hidden_prop.hide()
	_scene.add_child(hidden_prop)
	var outdoor_range := camera.far
	var old_approach := exterior.to_global(Vector3(7.1, 0.08, 14.45))
	var old_inward := -exterior.global_basis.z
	_actor.call("place_at", old_approach, atan2(-old_inward.x, -old_inward.z))
	await _ticks(18)
	await _tap(KEY_E)
	_check(not _portal.call("is_inside_cathedral"), "The south side door no longer opens the interior")
	var entrance := _portal.get_node("Entrance") as Node3D
	var textures: PackedStringArray = _portal.call("_interior_textures")
	_check(textures.has(INTERIOR_PATH.get_base_dir().path_join("sanctuary_cycle.webp"))
		and textures.has(INTERIOR_PATH.get_base_dir().path_join("crossing_piers.webp"))
		and textures.has(INTERIOR_PATH.get_base_dir().path_join("nave_saints.webp"))
		and textures.has(INTERIOR_PATH.get_base_dir().path_join("indirect_lightmap.webp")),
		"Approach stages both the mural and the baked lighting before loading the room")
	var approach := (_portal.get_node("OutsideReturn") as Marker3D).global_position
	var direction := entrance.global_position - approach
	_actor.call("place_at", _portal.to_global(Vector3(0, 0.08, 8.75)), atan2(-direction.x, -direction.z))
	await _ticks(12)
	Input.action_press("move_forward")
	await _ticks(114)
	Input.action_release("move_forward")
	await _ticks(18)
	_check(_actor.is_on_floor() and _actor.global_position.distance_to(approach) < 0.65, "Xizane can walk through the western porch to the door")
	_interaction.call("refresh_target")
	_check(_interaction.call("get_current_target") == entrance, "Western door is selected at actual reach and sightline")
	var credits_panel := _scene.get_node("AssetCredits/Panel") as PanelContainer
	await _tap(KEY_F9)
	_check(credits_panel.visible, "Credits are visible before entering the doorway")
	_interaction.connect(&"interacted", _check_entry_control_lock.bind(credits_panel), CONNECT_ONE_SHOT)
	await _tap(KEY_E)
	await _wait_for_entry()
	_check(_portal.call("is_inside_cathedral"), "Physical E loads the cathedral interior")
	_check(not exterior.is_visible_in_tree() and _actor.is_visible_in_tree(), "Only the outdoor scene is hidden")
	_check(camera.far == outdoor_range, "Entry preserves camera depth precision")
	_check(credits_panel.visible, "Credits resume after the cathedral transition")
	await _tap(KEY_F9)
	var room := _scene.get_node_or_null("SvetitskhoveliInterior") as Node3D
	if room == null:
		_check(false, "Interior was instanced")
	else:
		_check(room.scene_file_path == INTERIOR_PATH, "Intended interior scene is loaded")
		_check(room.is_visible_in_tree(), "The room stays visible independently of the exterior")
		_check(room.get_node("Architecture").get_child_count() == 22, "Twenty-two interior material meshes")
		_check_pier_paintings(room)
		_check_furnishings(room)
		_check_sanctuary_registers(room.get_node("Architecture/Registers") as MeshInstance3D)
		var fresco := room.get_node("Architecture/Fresco") as MeshInstance3D
		var atlas := _painting_texture(fresco)
		_check(atlas != null and atlas.resource_path.ends_with("period_frescoes.webp"),
			"Period paintings use the shared fresco atlas")
		if atlas != null:
			_check(atlas.get_size() == Vector2(2048, 2048), "The atlas has room for sixteen 512-pixel artwork tiles")
		for part in room.get_node("Architecture").get_children():
			var mesh_instance := part as MeshInstance3D
			_check(mesh_instance != null and mesh_instance.mesh != null, "Imported static mesh: %s" % part.name)
		for part in ["BaptismalFont", "LifeGivingPillar", "JerusalemChapel", "NorthGalleryDeck", "SouthGalleryDeck", "NorthUpperGallery", "SouthUpperGallery"]:
			_check(room.get_node_or_null("Collision/" + part) is CollisionShape3D, part + " has static collision")
		var cycle := room.get_node("Architecture/Mural") as MeshInstance3D
		var paintings := _painting_texture(cycle)
		_check(paintings != null and paintings.resource_path.ends_with("sanctuary_cycle.webp"), "Dome and sanctuary share the new cycle")
		_check(paintings != null and paintings.get_size() == Vector2(2258,1254), "North arch fits the existing sanctuary atlas")
		_check_north_arch(cycle.mesh)
		_check_chapel_portraits(cycle.mesh)
		_check_dome_mapping(cycle.mesh)
		var murals := cycle.mesh.generate_triangle_mesh()
		var frescoes := fresco.mesh.generate_triangle_mesh()
		_check_pillar_canopy(frescoes)
		_check_throne_and_donors(fresco.mesh, murals)
		var history := room.get_node("Architecture/History") as MeshInstance3D
		_check_psalms_atlas(history)
		var history_mesh := history.mesh.generate_triangle_mesh()
		var stone := room.get_node("Architecture/Stone") as MeshInstance3D
		_check_chapel_paint(murals, frescoes, history_mesh, stone.mesh.generate_triangle_mesh())
		var apse := room.get_node("Architecture/Conch") as MeshInstance3D
		var christ := _painting_texture(apse)
		_check(christ != null and christ.resource_path.ends_with("sanctuary_christ.webp")
			and christ.get_size() == Vector2(1536, 1024), "The enthroned Christ uses the dedicated fresco")
		var painted_apse := apse.mesh.generate_triangle_mesh()
		for height in [7.5, 11.0, 15.0, 17.2]:
			for x in [-2.7, 0.1, 2.7]:
				var start := Vector3(x, height, -17.9)
				var conch := painted_apse.intersect_segment(start, start + Vector3.FORWARD * 6.3)
				_check(not conch.is_empty(), "Apse mural covers %s at %s" % [x, height])
				_check(history_mesh.intersect_segment(start, start + Vector3.FORWARD * 6.3).is_empty(),
					"The old painting does not overlap the conch")
		for z in [7.6, 10.72]:
			var north := frescoes.intersect_segment(Vector3(0, 14, z), Vector3(-7, 14, z))
			_check(not north.is_empty(), "Paintings above the north arch at %s" % z)
		var dome := murals.intersect_segment(Vector3(0.1, 24, -2), Vector3(0.1, 33, -2))
		_check(not dome.is_empty() and absf(dome.position.y - 30.8) < .1, "Painted dome meets the lowered crown")
		var lighting := room.get_node("Lighting")
		_check(lighting.find_children("*", "OmniLight3D").size() == 8, "Eight localized fill or candle lights")
		var fill := lighting.get_node("DrumFill") as DirectionalLight3D
		_check(fill.shadow_enabled and fill.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL
			and fill.directional_shadow_max_distance <= 10.0, "Character shadow uses one short-range pass")
		for name in ["DrumSunEast", "DrumSunWest"]:
			var spot := lighting.get_node_or_null(name) as SpotLight3D
			var shaft := lighting.get_node_or_null(name + "Shaft") as MeshInstance3D
			_check(spot != null and shaft != null, name + " has a spot and a visible shaft")
			if spot != null and shaft != null:
				_check(fill.basis.z.dot(spot.basis.z) > 0.99, "Character shadow follows " + name)
				_check(spot.position.y > 21.0 and shaft.basis.z.dot(-spot.basis.z) > 0.99,
					name + " follows the same path from the drum to the floor")
		var probe := room.get_node("RoomReflections") as ReflectionProbe
		_check(probe.interior and probe.update_mode == ReflectionProbe.UPDATE_ONCE, "The room uses one static interior reflection capture")
		var preferences := root.get_node("GameSettings")
		preferences.call("apply_graphics_profile", "performance")
		_check(not probe.visible, "Performance uses the saved lightmap without a reflection capture")
		preferences.call("apply_graphics_profile", "quality")
		_check(probe.visible, "Full quality restores room reflections in place")
		preferences.call("apply_graphics_profile", "performance")
		var flags := room.get_node("Architecture/Floor") as MeshInstance3D
		var stone_light := flags.material_override as ShaderMaterial
		var lightmap := stone_light.get_shader_parameter("indirect_lightmap") as Texture2D
		_check(lightmap != null and lightmap.get_size() == Vector2(1024, 1024),
			"The room atlas holds 32 slices of 128 by 256 samples")
		for surface in [stone, room.get_node("Architecture/Trim"), fresco, cycle, history, apse,
				room.get_node("Architecture/Registers"), room.get_node("Architecture/Piers"),
				room.get_node("Architecture/Saints")]:
			var material := surface.material_override as ShaderMaterial
			_check(material != null and material.get_shader_parameter("indirect_lightmap") == lightmap,
				"%s shares the floor's lighting atlas" % surface.name)
		for stand in ["WestVotiveSandTray", "EastVotiveSandTray", "AisleVotiveSandTray"]:
			_check(room.get_node_or_null("Collision/" + stand) is CollisionShape3D, stand + " has a collision proxy")
			_check(room.get_node_or_null("Lighting/" + stand) is OmniLight3D, stand + " casts local candlelight")
		var sand := room.get_node("Architecture/Sand") as MeshInstance3D
		_check((sand.material_override as StandardMaterial3D).albedo_texture != null, "Votive trays have textured sand")
		var wax := room.get_node("Architecture/Wax") as MeshInstance3D
		_check(wax.material_override is ShaderMaterial, "Tapers share one beeswax shader")
		var wax_uvs: PackedVector2Array = wax.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var lit := false
		var spent := false
		for uv in wax_uvs:
			lit = lit or uv.x >= 0.0
			spent = spent or uv.x < 0.0
		_check(lit and spent, "Both lit and spent tapers are present")
		var flame := room.get_node("Architecture/Flame") as MeshInstance3D
		_check(flame.material_override is ShaderMaterial, "Beeswax flames use the shared flicker material")
		var fire_uvs: PackedVector2Array = flame.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var halo := false
		for uv in fire_uvs:
			halo = halo or uv.y < -0.5
		_check(halo, "Wick halos are batched with the flames")
		_check(_scene.get_node("Xizane") == _actor and equipment.call("get_equipped_item", &"right_hand") == sword, "Actor and equipment preserved")
		_check(camera.environment != old_env and not sun.visible, "Interior lighting is active")
		_check(camera.environment.ambient_light_energy < 0.14, "The nave retains low ambient fill")
		_check(_actor.is_on_floor() and _rig.call("is_control_active"), "Indoor arrival is grounded and playable")
		var first := room.to_local(_actor.global_position)
		_check(first.distance_to(Vector3(0, 0, 19.65)) < 0.3, "Arrival is inside the west door on the nave axis")
		Input.action_press("move_forward")
		await _ticks(80)
		Input.action_release("move_forward")
		_check(room.to_local(_actor.global_position).z < first.z - 2.5, "Arrival faces inward down the nave")
		_actor.call("place_at", room.to_global(Vector3(0, 0.08, 18.4)), 0.0)
		await _ticks(12)
		first = room.to_local(_actor.global_position)
		Input.action_press("move_forward")
		await _ticks(110)
		Input.action_release("move_forward")
		_check(room.to_local(_actor.global_position).z < first.z - 3, "Walk forward down the nave")
		_check(_actor.is_on_floor(), "Nave floor supports walking")
		_actor.call("place_at", room.to_global(Vector3(0, 0.08, -2)), 0.0)
		await _ticks(12)
		await _tilt_camera(-3000)
		_check(-camera.global_basis.z.y > 0.999 and camera.global_position.y > room.global_position.y,
			"Mouse can aim overhead without putting the camera below the floor")
		var crown := room.to_global(Vector3(0, 30.8, -2))
		_check(camera.is_position_in_frustum(crown), "Dome crown is visible from the crossing")
		await _tilt_camera(3000)
		_check(is_zero_approx(camera.rotation.x) and -camera.global_basis.z.y < 0,
			"Looking down returns to normal orbit")
		var q := PhysicsRayQueryParameters3D.create(room.to_global(Vector3(6, 1, 7)), room.to_global(Vector3(6, 1, 3)), 1, [_actor.get_rid()])
		_check(not _actor.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), "A crossing pier is solid")
		var space := _actor.get_world_3d().direct_space_state
		for z in [-5.95, -2.0, 1.95]:
			var transept := PhysicsRayQueryParameters3D.create(room.to_global(Vector3(0, 1, z)),
				room.to_global(Vector3(11.7, 1, z)), 1, [_actor.get_rid()])
			_check(space.intersect_ray(transept).is_empty(), "Clear approach to the Psalms at z=%s" % z)
		var passage := PhysicsRayQueryParameters3D.create(room.to_global(Vector3(7.5, 1, 8.0)),
			room.to_global(Vector3(7.5, 1, 15.5)), 1, [_actor.get_rid()])
		_check(space.intersect_ray(passage).is_empty(), "Aisle beside the relocated Jerusalem chapel")
		var leaves := PhysicsRayQueryParameters3D.create(room.to_global(Vector3(0, 0.65, -12.7)), room.to_global(Vector3(0, 0.65, -15.3)), 1, [_actor.get_rid()])
		var gate_hit := space.intersect_ray(leaves)
		var barrier := room.get_node("Collision") as StaticBody3D
		_check(not gate_hit.is_empty() and barrier.shape_owner_get_owner(barrier.shape_find_owner(gate_hit["shape"])) == room.get_node("Collision/RoyalDoors"), "Low royal doors block the sanctuary passage")
		for furnishing in ["CatholicosThrone", "StNicholasAltar", "StEliasAltar", "StEliasWell",
			"ReadingDesk", "PillarIconDesk", "PreAltarCross", "Prothesis", "RoyalSeat", "WallBench"]:
			var shape := barrier.get_node(furnishing) as CollisionShape3D
			var center := shape.global_position
			var ray := PhysicsRayQueryParameters3D.create(center + Vector3.UP * 3, center, 1, [_actor.get_rid()])
			var hit := space.intersect_ray(ray)
			_check(hit.get("collider") == barrier and barrier.shape_owner_get_owner(barrier.shape_find_owner(hit.shape)) == shape, furnishing + " has physical depth")
		for x in [-9.06, 7.8, 10.32]:
			var aisle := PhysicsRayQueryParameters3D.create(room.to_global(Vector3(x, .55, -9.4)), room.to_global(Vector3(x, .55, -20.2)), 1, [_actor.get_rid()])
			_check(space.intersect_ray(aisle).is_empty(), "Open chapel approach at x=%s" % x)
		var nave := PhysicsRayQueryParameters3D.create(room.to_global(Vector3(0, 1, 20)), room.to_global(Vector3(0, 1, -13.5)), 1, [_actor.get_rid()])
		_check(space.intersect_ray(nave).is_empty(), "Open central route to the kankeli")
		var gap := PhysicsRayQueryParameters3D.create(room.to_global(Vector3(1.63, 1.32, -12.7)), room.to_global(Vector3(1.63, 1.32, -15.3)), 1, [_actor.get_rid()])
		_check(space.intersect_ray(gap).is_empty(), "Templon leaves an open sightline between columns")
		await _tap(KEY_J)
		_check(_scene.get_node("StorySession").call("get_mode") == &"journal", "Journal works indoors")
		await _tilt_camera(-3000)
		_check(-camera.global_basis.z.y < 0, "Journal blocks overhead camera movement")
		await _tap(KEY_ESCAPE)
		_actor.call("place_at", room.to_global(Vector3(0, 0.08, 21.0)), PI)
		await _ticks(18)
		_interaction.call("refresh_target")
		_check(_interaction.call("get_current_target") == room.get_node("Exit"), "Exit selected at actual reach")
		await _tap(KEY_E)
		await _ticks(18)
		_check(not _portal.call("is_inside_cathedral"), "E returns outside")
		await _tilt_camera(-3000)
		_check(is_zero_approx(camera.rotation.x) and -camera.global_basis.z.y < 0.6, "Outdoor pitch limit restored")
		_check(camera.environment == old_env and sun.visible == old_sun, "Original lighting restored")
		_check(exterior.is_visible_in_tree() and not hidden_prop.visible, "Exit restores prior outdoor visibility")
		_check(_actor.is_on_floor() and _actor.global_position.distance_to(approach) < 0.3, "Return is grounded inside the west porch")
		_check((-_rig.global_basis.z).dot(-direction.normalized()) > 0.90, "Return faces out through the west arch")
		_actor.call("place_at", approach, atan2(-direction.x, -direction.z))
		await _ticks(18)
		await _tap(KEY_E)
		await _ticks(18)
		_check(_portal.call("is_inside_cathedral"), "Door can be reused")
		_check(not exterior.is_visible_in_tree(), "Re-entry hides the exterior again")
		await _tilt_camera(-3000)
		var cache := root.get_node("SceneLoader/ResourceCache") as Timer
		cache.wait_time = 0.15
		await _tap(KEY_R)
		await _ticks(18)
		_check(not _portal.call("is_inside_cathedral") and _actor.global_position.distance_to(spawn) < 0.3, "R restores original spawn and unloads room")
		_check(camera.environment == old_env and sun.visible == old_sun, "Reset restores outdoor lighting")
		_check(exterior.is_visible_in_tree() and not hidden_prop.visible, "Reset restores prior outdoor visibility")
		_check(is_zero_approx(camera.rotation.x) and not _rig.get("overhead_view_enabled"), "Reset clears overhead view")
		_check(not ResourceLoader.has_cached(INTERIOR_PATH), "The unused interior expires after the player returns to spawn")
		_actor.call("place_at", approach, atan2(-direction.x, -direction.z))
		await _ticks(18)
		await _tap(KEY_E)
		await _wait_for_entry()
		_check(_portal.call("is_inside_cathedral"), "The cathedral can load again after its cached scene expires")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join("journal.json")))
	_check(saved is Dictionary and saved.get("discoveries") == [], "Door traversal writes no story discoveries")
	_check(saved is Dictionary and saved.get("checkpoint_id") == "svetitskhoveli_west_porch", "Entering saves the outside checkpoint")
	await _check_checkpoint_resume(approach, spawn)
	# Resuming at the porch preloads the room again. Let that request finish before shutdown.
	var loader := root.get_node("SceneLoader")
	var deadline := Time.get_ticks_msec() + 5000
	while loader.is_processing() and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(not loader.is_processing(), "Porch preload finished")
	current_scene = null
	_scene.queue_free()
	await process_frame
	for file in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(file))
	DirAccess.remove_absolute(_dir)
	if _failures.is_empty():
		print("PASS: cathedral doorway, traversal, lighting, actor persistence, checkpoint resume, exit and reset")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: " + failure)
		quit(1)


func _check_checkpoint_resume(approach: Vector3, original_spawn: Vector3) -> void:
	current_scene = null
	_scene.queue_free()
	await process_frame
	_scene = MAIN.instantiate() as Node3D
	_scene.get_node("StoryProgress").set("save_path", _dir.path_join("journal.json"))
	root.add_child(_scene)
	current_scene = _scene
	_actor = _scene.get_node("Xizane") as CharacterBody3D
	_portal = _scene.get_node("CathedralExterior/InteriorPortal") as Node3D
	_rig = _actor.get_node("CameraRig") as Node3D
	_rig.call("capture_mouse")
	await _ticks(20)
	_check(not _portal.call("is_inside_cathedral") and _actor.is_on_floor() and _actor.global_position.distance_to(approach) < 0.3,
		"Restart resumes on the grounded exterior porch even after closing the game indoors")
	await _tap(KEY_R)
	await _ticks(16)
	_check(_actor.global_position.distance_to(original_spawn) < 0.3, "R still returns to the original spawn after resuming a checkpoint")


func _check_entry_control_lock(_target: Node3D, credits_panel: PanelContainer) -> void:
	# The portal has accepted the request. Its deferred scene change is still pending.
	_check(_rig.call("is_modal_blocked"), "Doorway transit blocks gameplay before loading the interior")
	_check(not credits_panel.visible, "Credits hide as soon as the doorway owns the control lock")
	_check(not root.get_node("GameSettings").call("open_menu"), "Settings cannot open during doorway transit")
	_check(not _scene.get_node("StorySession").call("open_journal"), "Journal cannot open during doorway transit")


func _wait_for_entry() -> void:
	# Background loading takes real time even when fixed-fps advances the game faster.
	var deadline := Time.get_ticks_msec() + 5000
	while _rig.call("is_modal_blocked") and Time.get_ticks_msec() < deadline:
		await process_frame
	await _ticks(16)


func _tilt_camera(pixels: float) -> void:
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(0, pixels)
	Input.parse_input_event(motion)
	await _ticks(6)


func _tap(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _ticks(3)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures.append(description)
