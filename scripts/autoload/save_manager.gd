extends Node
## Handles atomic JSON save/load persistence for WARSAW campaign and checkpoints.

const SAVE_DIR := "user://saves"
const DEFAULT_SLOT := "slot_01"


func get_slot_path(slot: String = DEFAULT_SLOT) -> String:
	return "%s/%s.json" % [SAVE_DIR, slot]


func save_game(slot: String = DEFAULT_SLOT, extra_world_state: Dictionary = {}) -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var payload := {
		"schema_version": "1.2.0",
		"timestamp": Time.get_datetime_string_from_system(true),
		"game_state": GameState.serialize(),
		"mission_state": MissionManager.serialize(),
		"health_state": HealthSystem.serialize(),
		"world_state": extra_world_state,
	}
	var path := get_slot_path(slot)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(path + ".tmp", path) == OK


func load_game(slot: String = DEFAULT_SLOT) -> Dictionary:
	var path := get_slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed
	for key in ["game_state", "mission_state", "world_state"]:
		if not data.get(key) is Dictionary:
			return {}
	if not data.get("health_state", {}) is Dictionary:
		return {}
	for key in ["relationships", "business_state", "story_flags", "npc_familiarity"]:
		if not data.game_state.get(key, {}) is Dictionary:
			return {}
	for dict_key in ["processed_morality_events", "npc_moral_memories", "reward_ledger"]:
		if data.game_state.has(dict_key) and not data.game_state[dict_key] is Dictionary:
			return {}
	for arr_key in ["pending_rewards", "claimed_rewards", "narrative_consequences"]:
		if data.game_state.has(arr_key) and not data.game_state[arr_key] is Array:
			return {}
	if not data.mission_state.get("completed_missions", []) is Array:
		return {}
	GameState.deserialize(data.game_state)
	MissionManager.deserialize(data.mission_state)
	if data.has("health_state"):
		HealthSystem.deserialize(data["health_state"])
	return data.get("world_state", {})


func has_save(slot: String = DEFAULT_SLOT) -> bool:
	return FileAccess.file_exists(get_slot_path(slot))
