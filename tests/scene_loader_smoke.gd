extends SceneTree

const SceneLoading = preload("res://infrastructure/scene_loader.gd")
const SHARED_SCENE := "res://actors/npc/wayfarer.tscn"
const ABANDONED_SCENE := "res://scenes/story/story_corner.tscn"
const ROOM := "res://assets/environments/svetitskhoveli_interior/interior.tscn"
const MURAL := "res://assets/environments/svetitskhoveli_interior/sanctuary_cycle.webp"
const ICONS := "res://assets/environments/svetitskhoveli_interior/sanctuary_icons.webp"

var _loader: SceneLoading
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_loader = root.get_node_or_null("SceneLoader") as SceneLoading
	if _loader == null:
		push_error("SceneLoader autoload is missing.")
		quit(1)
		return
	await _test_shared_load()
	await _test_failed_load_and_retry()
	await _test_abandoned_request()
	await _test_recent_scene_expiry()
	await _test_staged_load()
	_test_shutdown_during_load()
	for failure in _failures:
		push_error("FAIL: " + failure)
	if _failures.is_empty():
		print("PASS: scene loader (sharing, retries, abandonment, expiry, staged textures and shutdown).")
	quit(0 if _failures.is_empty() else 1)


func _test_shared_load() -> void:
	paused = true
	var first := _loader.request_scene(SHARED_SCENE)
	var second := _loader.request_scene(SHARED_SCENE)
	_check(first == second, "Concurrent callers should share one pending request.")
	var first_scene := await first.wait_for_scene()
	var second_scene := await second.wait_for_scene()
	paused = false
	_check(first_scene != null and first_scene == second_scene, "Both callers should receive the same scene while the tree is paused.")
	var reused := await _loader.request_scene(SHARED_SCENE).wait_for_scene()
	_check(reused == first_scene, "A scene still retained by a caller should be reused.")


func _test_failed_load_and_retry() -> void:
	var path := "user://scene_loader_%s_%s.tscn" % [OS.get_process_id(), Time.get_ticks_usec()]
	var missing := _loader.request_scene(path)
	var missing_scene := await missing.wait_for_scene()
	_check(missing_scene == null and missing.has_failed(), "A missing path should complete with a failure.")
	var fixture := PackedScene.new()
	var node := Node.new()
	node.name = "RetryScene"
	var pack_result := fixture.pack(node)
	node.free()
	_check(pack_result == OK and ResourceSaver.save(fixture, path) == OK, "The isolated scene fixture should be writable.")
	var retried := await _loader.request_scene(path).wait_for_scene()
	_check(retried != null, "A new request should load a scene made available after a failure.")
	DirAccess.remove_absolute(path)
	var wrong_type := await _loader.request_scene("res://data/regions/mtskheta_courtyard.tres").wait_for_scene()
	_check(wrong_type == null, "The loader should reject resources whose type is not PackedScene.")


func _test_abandoned_request() -> void:
	_loader.request_scene(ABANDONED_SCENE)
	_check(_loader.is_processing(), "A cold request should enable completion processing.")
	for frame in range(180):
		if not _loader.is_processing():
			break
		await process_frame
	_check(not _loader.is_processing(), "A load with no remaining caller should finish and leave the service idle.")
	_check(ResourceLoader.load_threaded_get_status(ABANDONED_SCENE) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
		"Completing an abandoned request should drain the engine's pending load.")


func _test_recent_scene_expiry() -> void:
	var cache := _loader.get_node("ResourceCache") as Timer
	cache.wait_time = 0.35
	var request := _loader.request_scene(SHARED_SCENE)
	var scene := await request.wait_for_scene()
	if scene == null:
		_check(false, "The scene to retain should load.")
		return
	var scene_ref: WeakRef = weakref(scene)
	_loader.keep_scene_warm(request)
	request = null
	scene = null
	await process_frame
	_check(scene_ref.get_ref() != null, "The cache should keep a released resource alive for a quick revisit.")
	var reused := await _loader.request_scene(SHARED_SCENE).wait_for_scene()
	_check(reused != null and reused == scene_ref.get_ref(), "Revisiting should reuse the same resource.")
	reused = null
	paused = true
	await cache.timeout
	paused = false
	await process_frame
	_check(scene_ref.get_ref() == null and not ResourceLoader.has_cached(SHARED_SCENE),
		"An unused resource should be released once the retention window expires.")


func _test_staged_load() -> void:
	var dependencies := PackedStringArray([MURAL, ICONS])
	var request := _loader.request_scene(ROOM, dependencies)
	_check(request == _loader.request_scene(ROOM), "Entry joins a staged approach load.")
	_check(ResourceLoader.load_threaded_get_status(ICONS) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
		"The second upload waits for the first one.")
	var scene := await request.wait_for_scene()
	_check(scene != null and ResourceLoader.has_cached(MURAL) and ResourceLoader.has_cached(ICONS),
		"The packed scene owns both staged textures.")
	_check(dependencies.size() == 2, "Staging preserves the caller's dependency list.")
	scene = null
	request = null
	await process_frame
	_check(not ResourceLoader.has_cached(ROOM) and not ResourceLoader.has_cached(MURAL)
		and not ResourceLoader.has_cached(ICONS), "Releasing the room releases its staged textures.")


func _test_shutdown_during_load() -> void:
	var temporary := SceneLoading.new()
	root.add_child(temporary)
	temporary.request_scene(ROOM, [MURAL, ICONS])
	temporary.free()
	for path in [MURAL, ICONS, ROOM]:
		_check(ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
			"Shutdown drains active loads and leaves no pending request for " + path)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
