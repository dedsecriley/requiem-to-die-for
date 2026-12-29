extends RefCounted
## Player map notebook, independent of mission checkpoints. Each geography has its own file.
const DIR := "user://atlas"
var profile: String
var route: Array[String] = []
var tiles: Dictionary = {}
var discovered: Dictionary = {}
var dirty := false

func _init(key: String) -> void:
	profile = key
	var path := DIR + "/" + profile + ".json"
	if not FileAccess.file_exists(path): return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		if data.get("route") is Array:
			for id in data.route:
				if id is String and route.size() < 5 and not route.has(id):
					route.append(id)
		if data.get("tiles") is Dictionary: tiles = data.tiles
		if data.get("discovered") is Dictionary: discovered = data.discovered

func tile_id(p: Vector2, metres: float) -> String:
	return "%d:%d" % [floori(p.x/metres), floori(p.y/metres)]

func reveal(p: Vector2, metres: float) -> void:
	for offset in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var key := tile_id(p + offset * metres, metres)
		if not tiles.has(key):
			tiles[key] = true
			dirty = true

func set_route(ids: Array[String]) -> void:
	route = ids.duplicate()
	dirty = true
	if not flush():
		push_warning("Atlas notebook could not be written: " + profile)

func flush() -> bool:
	if not dirty: return true
	DirAccess.make_dir_recursive_absolute(DIR)
	var path := DIR + "/" + profile + ".json"
	var f := FileAccess.open(path + ".tmp",FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify({"route":route,"tiles":tiles,"discovered":discovered}))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if ok and DirAccess.rename_absolute(path + ".tmp",path) == OK:
		dirty = false
		return true
	return false
