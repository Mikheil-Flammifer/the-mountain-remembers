extends Node
## Shares in-flight scene loads and briefly keeps recently released scenes warm.

const ResourceCache = preload("res://infrastructure/resource_cache.gd")


class SceneRequest extends RefCounted:
	signal completed(scene: PackedScene)

	var _finished := false
	var _scene: PackedScene
	var _queue: PackedStringArray
	var _staged: Array[Resource] = []

	## A failed request returns null. Waiting after completion returns the same result.
	func wait_for_scene() -> PackedScene:
		if _finished:
			return _scene
		return await completed

	func has_failed() -> bool:
		return _finished and _scene == null

	func _complete(scene: PackedScene) -> void:
		_scene = scene
		_staged.clear()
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


## Optional dependencies load one at a time so the renderer can upload them
## on separate frames. The packed scene takes over their ownership at the end.
func request_scene(path: String, dependencies: PackedStringArray = []) -> SceneRequest:
	if _pending.has(path):
		return _pending[path]
	var request := SceneRequest.new()
	if path.is_empty():
		request._complete(null)
		return request
	var cached := ResourceLoader.get_cached_ref(path) as PackedScene
	if cached != null:
		request._complete(cached)
	elif ResourceLoader.exists(path, "PackedScene"):
		request._queue = dependencies.duplicate()
		request._queue.append(path)
		_pending[path] = request
		_start_next(path, request)
		set_process(not _pending.is_empty())
	else:
		request._complete(null)
	return request


func _start_next(path: String, request: SceneRequest) -> void:
	var hint := "PackedScene" if request._queue.size() == 1 else ""
	if ResourceLoader.load_threaded_request(request._queue[0], hint) != OK:
		_pending.erase(path)
		request._complete(null)


## Keeps a completed scene available for a nearby return after its owner releases it.
func keep_scene_warm(request: SceneRequest) -> void:
	if request._scene != null:
		_resource_cache.retain(request._scene)


func _process(_delta: float) -> void:
	for path: String in _pending.keys():
		var request: SceneRequest = _pending[path]
		var active := request._queue[0]
		var status := ResourceLoader.load_threaded_get_status(active)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var resource: Resource
		if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			# Consume completed requests, including failures, so the path can be retried.
			resource = ResourceLoader.load_threaded_get(active)
		request._queue.remove_at(0)
		if not request._queue.is_empty() and resource != null:
			request._staged.append(resource)
			_start_next(path, request)
			continue
		_pending.erase(path)
		request._complete(resource as PackedScene)
	set_process(not _pending.is_empty())


func _exit_tree() -> void:
	# Balance the outstanding engine requests if the game closes mid-load.
	for request: SceneRequest in _pending.values():
		ResourceLoader.load_threaded_get(request._queue[0])
		request._staged.clear()
	_pending.clear()
