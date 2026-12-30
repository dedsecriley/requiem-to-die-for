extends Node
## Owns threaded load tickets across scene changes. Godot cannot cancel a running
## threaded import, so abandoned tickets are drained only once they finish.
var _pending: Dictionary = {}
var _abandoned: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func request(path: String) -> bool:
	_abandoned.erase(path)
	if _pending.has(path): return true
	if ResourceLoader.load_threaded_request(path,"",false) != OK: return false
	_pending[path] = true
	return true

func status(path: String, progress: Array = []) -> int:
	if not _pending.has(path): return ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	return ResourceLoader.load_threaded_get_status(path,progress)

func take(path: String) -> Resource:
	if status(path) != ResourceLoader.THREAD_LOAD_LOADED: return null
	var result := ResourceLoader.load_threaded_get(path)
	_pending.erase(path)
	_abandoned.erase(path)
	return result

func abandon(paths: Array) -> void:
	for path in paths:
		if _pending.has(path): _abandoned[path] = true

func _process(_delta: float) -> void:
	for path in _abandoned.keys():
		var state := status(path)
		if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		if state == ResourceLoader.THREAD_LOAD_LOADED:
			take(path)
		else:
			# Failed tickets must also be consumed before a retry.
			ResourceLoader.load_threaded_get(path)
			_pending.erase(path)
			_abandoned.erase(path)
