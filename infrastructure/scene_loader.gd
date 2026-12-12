extends Node
## Shares in-flight scene loads and briefly keeps recently released scenes warm.

const ResourceCache = preload("res://infrastructure/resource_cache.gd")


class SceneRequest extends RefCounted:
	signal completed(scene: PackedScene)

	var _finished := false
	var _scene: PackedScene

	## A failed request returns null. Waiting after completion returns the same result.
	func wait_for_scene() -> PackedScene:
		if _finished:
			return _scene
		return await completed

	func has_failed() -> bool:
		return _finished and _scene == null

	func _complete(scene: PackedScene) -> void:
		_scene = scene
		_finished = true
		completed.emit(scene)


@onready var _resource_cache := ResourceCache.new()

var _pending: Dictionary[String, SceneRequest] = {}


func _ready() -> void:
	# Finish requests even if a loading screen pauses the current scene.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_resource_cache.name = "ResourceCache"
	add_child(_resource_cache)
	set_process(not _pending.is_empty())


## Starts or joins a request for a Godot resource path on the main thread.
func request_scene(path: String) -> SceneRequest:
	if _pending.has(path):
		return _pending[path]
	var request := SceneRequest.new()
	if path.is_empty():
		request._complete(null)
		return request
	var cached := ResourceLoader.get_cached_ref(path) as PackedScene
	if cached != null:
		request._complete(cached)
	elif ResourceLoader.exists(path, "PackedScene") and ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
		_pending[path] = request
		set_process(true)
	else:
		request._complete(null)
	return request


## Keeps a completed scene available for a nearby return after its owner releases it.
func keep_scene_warm(request: SceneRequest) -> void:
	if request._scene != null:
		_resource_cache.retain(request._scene)


func _process(_delta: float) -> void:
	for path: String in _pending.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var scene: PackedScene
		if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			# Consume completed requests, including failures, so the path can be retried.
			scene = ResourceLoader.load_threaded_get(path) as PackedScene
		var request: SceneRequest = _pending[path]
		_pending.erase(path)
		request._complete(scene)
	set_process(not _pending.is_empty())
