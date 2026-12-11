extends RefCounted
## Samples engine and viewport diagnostics on demand. An unavailable counter is null.


static func set_render_timing(viewport: Viewport, enabled: bool) -> void:
	if DisplayServer.get_name() != "headless":
		RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), enabled)


static func sample(viewport: Viewport) -> Dictionary:
	var readings := {
		"frame_ms": _measured(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0),
		"physics_ms": _measured(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0),
		"engine_memory_bytes": _measured(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"video_memory_bytes": null,
		"render_cpu_ms": null,
		"render_gpu_ms": null,
		"visible_draw_calls": null,
	}
	if DisplayServer.get_name() == "headless":
		return readings
	var viewport_rid := viewport.get_viewport_rid()
	readings.video_memory_bytes = _measured(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	readings.render_cpu_ms = _measured(RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid))
	readings.render_gpu_ms = _measured(RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid))
	readings.visible_draw_calls = _measured(viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	return readings


static func _measured(value: float) -> Variant:
	return value if is_finite(value) and value > 0.0 else null
