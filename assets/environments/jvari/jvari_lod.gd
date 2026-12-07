@tool
extends Node3D
## Configure the imported mesh instances once, both in the editor and at runtime.
## No runtime mesh generation or distance polling.
const STONE := preload("res://assets/environments/jvari/jvari_material.tres")
const SHARED_BOUNDS := AABB(Vector3(-10.45, -0.1, -8.8), Vector3(20.9, 20.2, 17.0))

func _ready() -> void:
	_configure_band($LODNear, 0.0, 50.0, true)
	_configure_band($LODMid, 50.0, 95.0, true)
	_configure_band($LODFar, 95.0, 0.0, false)

func _configure_band(root: Node3D, begin: float, end: float, shadows: bool) -> void:
	if root is MeshInstance3D:
		_configure_mesh(root as MeshInstance3D, begin, end, shadows)
	for child in root.find_children("*", "MeshInstance3D", true, false):
		_configure_mesh(child as MeshInstance3D, begin, end, shadows)

func _configure_mesh(instance: MeshInstance3D, begin: float, end: float, shadows: bool) -> void:
	instance.material_override = STONE
	instance.custom_aabb = SHARED_BOUNDS
	instance.visibility_range_begin = begin
	instance.visibility_range_end = end
	instance.visibility_range_begin_margin = 3.0 if begin > 0.0 else 0.0
	instance.visibility_range_end_margin = 3.0 if end > 0.0 else 0.0
	instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
