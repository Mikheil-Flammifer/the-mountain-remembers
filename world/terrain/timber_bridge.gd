@tool
extends RefCounted

const HALF := int(preload("res://world/terrain/valley_layout.gd").BRIDGE_HALF_SPAN)

static func build(crossing: StaticBody3D, grain: Texture2D) -> void:
	# One instanced timber batch for the deck, supports and rails.
	var pieces: Array[Transform3D] = []
	for i in HALF * 4:
		pieces.append(Transform3D(Basis.from_scale(Vector3(0.499, 0.26, 5)), Vector3(i * 0.5 - HALF + .25, -0.13, 0)))
	for side in [-1, 1]:
		for x in range(-HALF, HALF + 1, 5):
			pieces.append(Transform3D(Basis.from_scale(Vector3(0.27, 9.4, 0.27)), Vector3(x, -3.55, side * 2.31)))
		for y in [-0.45, 0.54, 1.02]:
			pieces.append(Transform3D(Basis.from_scale(Vector3(HALF * 2, 0.18, 0.22)), Vector3(0, y, side * 2.31)))
		_box(crossing, Vector3(0, 0.55, side * 2.31), Vector3(HALF * 2, 1.1, 0.26))
	_box(crossing, Vector3(0, -0.25, 0), Vector3(HALF * 2, 0.5, 5))
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://world/terrain/oak.gdshader")
	wood.set_shader_parameter("grain", grain)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = BoxMesh.new()
	batch.mesh.material = wood
	batch.instance_count = pieces.size()
	for i in pieces.size():
		batch.set_instance_transform(i, pieces[i])
	var beams := MultiMeshInstance3D.new()
	beams.multimesh = batch
	crossing.add_child(beams)


static func _box(crossing: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	hit.shape = box
	hit.position = center
	crossing.add_child(hit)
