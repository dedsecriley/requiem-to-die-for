extends RefCounted
## Read-only catalog for the existing fictional town, not a real-world GIS map.
const PATH := "res://data/map/puerto_solis_atlas.json"

var regions: Array = []
var categories: Dictionary = {}
var pois: Array = []

func _init(path: String = PATH) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		regions = parsed.get("regions", [])
		categories = parsed.get("categories", {})
		pois = parsed.get("pois", [])

func available(chapter: bool) -> Array:
	return pois.filter(func(p: Dictionary) -> bool:
		if p.get("taxi_rank",false) and not GameState.get_flag("CH01_COMPLETE"):
			return false
		return (chapter or not p.get("chapter_only", false)) and (not p.get("coastal_service",false) or GameState.is_isla_libre_unlocked()))

func point(p: Dictionary, chapter: bool) -> Vector2:
	var v: Array = p.position if chapter else p.get("legacy_position", p.position)
	return Vector2(float(v[0]), float(v[1]))

func find_poi(id: String, chapter: bool) -> Dictionary:
	for p in available(chapter):
		if p.id == id:
			return p
	return {}

func nearest(here: Vector2, chapter: bool, radius := 30.0) -> Dictionary:
	var best := {}
	for p in available(chapter):
		var distance := here.distance_to(point(p, chapter))
		if distance <= radius:
			radius = distance
			best = p
	return best

func category_color(category: String) -> Color:
	return Color(categories.get(category, {}).get("color", "#f4c95d"))
