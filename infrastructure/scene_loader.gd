extends Node
## Shares in-flight scene loads. Callers retain the requests they want to reuse.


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


var _pending: Dictionary[String, SceneRequest] = {}


func _ready() -> void:
	# Finish requests even if a loading screen pauses the current scene.
	process_mode = Node.PROCESS_MODE_ALWAYS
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
