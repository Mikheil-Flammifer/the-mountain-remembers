@tool
extends Node3D
## Both glTF meshes are in the same metre frame. Keep their culling centres identical.

const MASONRY := preload("res://assets/environments/bebristsikhe/schist.webp")
const SWITCH := 145.0
const BOUNDS := AABB(Vector3(-29, -2, -28), Vector3(58, 22, 62))


func _ready() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = MASONRY
	stone.vertex_color_use_as_albedo = true
	stone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	stone.roughness = 1.0
	stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	var close: MeshInstance3D = $Masonry/Citadel
	var distant: MeshInstance3D = $Masonry/Skyline
	for mesh in [close, distant]:
		mesh.material_override = stone
		mesh.custom_aabb = BOUNDS
	close.visibility_range_end = SWITCH
	distant.visibility_range_begin = SWITCH
	distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
