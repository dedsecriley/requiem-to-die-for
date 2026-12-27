extends Node
## Handles atomic JSON save/load persistence for WARSAW campaign and checkpoints.

const SAVE_DIR := "user://saves"
const DEFAULT_SLOT := "slot_01"


func get_slot_path(slot: String = DEFAULT_SLOT) -> String:
	return "%s/%s.json" % [SAVE_DIR, slot]


func save_game(slot: String = DEFAULT_SLOT, extra_world_state: Dictionary = {}) -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var payload := {
		"schema_version": "1.1.0",
		"timestamp": Time.get_datetime_string_from_system(true),
		"game_state": GameState.serialize(),
		"mission_state": MissionManager.serialize(),
		"health_state": HealthSystem.serialize(),
		"world_state": extra_world_state,
	}
	var path := get_slot_path(slot)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true


func load_game(slot: String = DEFAULT_SLOT) -> Dictionary:
	var path := get_slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed
	if data.has("game_state"):
		GameState.deserialize(data["game_state"])
	if data.has("mission_state"):
		MissionManager.deserialize(data["mission_state"])
	if data.has("health_state"):
		HealthSystem.deserialize(data["health_state"])
	return data.get("world_state", {})


func has_save(slot: String = DEFAULT_SLOT) -> bool:
	return FileAccess.file_exists(get_slot_path(slot))
