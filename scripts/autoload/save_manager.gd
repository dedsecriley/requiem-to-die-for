extends Node
## Handles atomic JSON save/load persistence for WARSAW campaign and checkpoints.

const CURRENT_SCHEMA := "1.2.0"
const SAVE_DIR := "user://saves"
const DEFAULT_SLOT := "slot_01"
# The connected chapter declares this boundary with the causeway road/sign.
const CONNECTED_REGION_BOUNDARY_Z := 235.0

func connected_region(position: Vector3) -> String:
	return "isla_libre" if position.z >= CONNECTED_REGION_BOUNDARY_Z else "puerto_solis"

func checkpoint_region(world: Dictionary) -> String:
	if str(world.get("region", "")) == "isla_libre":
		return "isla_libre"
	# Older connected saves may have a stale region even though their coordinates
	# are intact. Do not use the location label to route the scene.
	if world.get("stage") == "complete" and bool(world.get("exploring", false)) and _valid_vector(world.get("position")):
		return connected_region(Vector3(world.position[0], world.position[1], world.position[2]))
	return "puerto_solis"


func get_slot_path(slot: String = DEFAULT_SLOT) -> String:
	return "%s/%s.json" % [SAVE_DIR, slot]


func save_game(slot: String = DEFAULT_SLOT, extra_world_state: Dictionary = {}) -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var payload := {
		"schema_version": CURRENT_SCHEMA,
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


func read_payload(slot: String = DEFAULT_SLOT) -> Dictionary:
	var path := get_slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed
	if data.get("schema_version") not in ["1.0.0", "1.1.0", CURRENT_SCHEMA]:
		return {}
	for key in ["game_state", "mission_state", "world_state"]:
		if not data.get(key) is Dictionary:
			return {}
	if not data.get("health_state", {}) is Dictionary:
		return {}
	for key in ["relationships", "business_state", "story_flags", "npc_familiarity"]:
		if not data.game_state.get(key, {}) is Dictionary:
			return {}
	var flags: Dictionary = data.game_state.get("story_flags", {})
	if flags.has("personal_wallet") and not _valid_wallet(flags.personal_wallet):
		return {}
	for dict_key in ["processed_morality_events", "npc_moral_memories", "reward_ledger"]:
		if data.game_state.has(dict_key) and not data.game_state[dict_key] is Dictionary:
			return {}
	for arr_key in ["pending_rewards", "claimed_rewards", "narrative_consequences"]:
		if data.game_state.has(arr_key) and not data.game_state[arr_key] is Array:
			return {}
	if not data.mission_state.get("completed_missions", []) is Array:
		return {}
	return data


func _valid_cents(value: Variant) -> bool:
	# JSON numbers must round-trip without loss of integer precision.
	return (value is int or value is float) and value >= 0 and value <= 9007199254740991 and floor(value) == value


func _valid_wallet(wallet: Variant) -> bool:
	if not wallet is Dictionary or not _valid_cents(wallet.get("balance")):
		return false
	# pay_once requires paid. Older wallets predate credit_once and earned.
	for key in ["paid", "earned"]:
		if key == "earned" and not wallet.has(key):
			continue
		if not wallet.get(key) is Dictionary:
			return false
		for receipt in wallet[key]:
			var amount: Variant = wallet[key][receipt]
			if receipt.is_empty() or not _valid_cents(amount) or amount == 0:
				return false
	return true


func load_game(slot: String = DEFAULT_SLOT) -> Dictionary:
	var data := read_payload(slot)
	if data.is_empty() or (slot in checkpoint_slots() and not _valid_world(data.world_state)):
		return {}
	GameState.deserialize(data.game_state)
	MissionManager.deserialize(data.mission_state)
	if data.has("health_state"):
		HealthSystem.deserialize(data["health_state"])
	return data.get("world_state", {})


func has_save(slot: String = DEFAULT_SLOT) -> bool:
	return FileAccess.file_exists(get_slot_path(slot))

const CHAPTER_AUTOSAVE := "chapter_one_preview"
const MANUAL_SLOTS := ["chapter_manual_01", "chapter_manual_02", "chapter_manual_03"]
const EXIT_SLOT := "chapter_exit_backup"
var requested_resume_slot := ""
var cli_resume_used := false
var cli_island_used := false
var pending_island_campaign := false
var pending_island_stop := "island_station"

func valid_checkpoint(slot: String) -> bool:
	var data := read_payload(slot)
	return not data.is_empty() and _valid_world(data.world_state)

func _valid_world(world: Dictionary) -> bool:
	if str(world.get("region", "")) == "isla_libre":
		return _valid_vector(world.get("position")) and _valid_vector(world.get("car"))
	if world.has("stage"):
		return str(world.stage) in ["ride","street","enter","bag","rooms","hall","photo","radio","bedroom","rest","nightmare","clinic","therapy","choice","exit","shop","reunion","beach","drive","offer","spare","overnight","commute","garage","clean","inspect","repair","oil","parts","test","road","return","payment","visitor","truth","day","work","memory","customer","incident","returning","hospital","ending","complete"] and _valid_vector(world.get("position")) and _valid_vector(world.get("car"))
	return str(world.get("scene", "")) in ["taxi", "walk"]

func checkpoint_slots() -> Array:
	return [CHAPTER_AUTOSAVE] + MANUAL_SLOTS + [EXIT_SLOT]

func slot_name(slot: String) -> String:
	if slot == CHAPTER_AUTOSAVE:
		return "Autosave"
	if slot == EXIT_SLOT:
		return "Exit backup"
	return "Record " + slot.right(2)

func slot_description(slot: String) -> String:
	if not valid_checkpoint(slot):
		return "Unreadable record" if has_save(slot) else "Empty"
	var data := read_payload(slot)
	var label := "Isla Libre" if checkpoint_region(data.world_state) == "isla_libre" else str(data.world_state.get("stage", data.world_state.get("scene", ""))).capitalize()
	if label == "Complete":
		label = "Puerto Solís"
	return "%s  ·  %s UTC" % [label, str(data.get("timestamp", "")).replace("T", " ")]


func resume_scene_for_slot(slot: String) -> String:
	var data := read_payload(slot)
	if not data.is_empty() and str(data.world_state.get("region", "")) == "isla_libre":
		return "res://scenes/main/island_exploration.tscn"
	return "res://scenes/main/chapter_play.tscn"

func latest_checkpoint() -> String:
	var best := ""
	var newest := ""
	for slot in checkpoint_slots():
		if valid_checkpoint(slot):
			var stamp := str(read_payload(slot).get("timestamp", ""))
			if best.is_empty() or stamp > newest:
				best = slot
				newest = stamp
	return best

func copy_checkpoint(destination: String) -> bool:
	if destination not in MANUAL_SLOTS and destination != EXIT_SLOT:
		return false
	if not valid_checkpoint(CHAPTER_AUTOSAVE):
		return false
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var path := get_slot_path(destination)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_string(FileAccess.get_file_as_string(get_slot_path(CHAPTER_AUTOSAVE)))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(path + ".tmp", path) == OK

func request_resume(slot: String) -> bool:
	if slot not in checkpoint_slots() or not valid_checkpoint(slot):
		return false
	requested_resume_slot = slot
	return true

func consume_resume_slot() -> String:
	var slot := requested_resume_slot
	requested_resume_slot = ""
	if slot.is_empty() and not cli_resume_used and "--resume" in OS.get_cmdline_user_args():
		cli_resume_used = true
		slot = CHAPTER_AUTOSAVE
	return slot

func reset_campaign() -> void:
	requested_resume_slot = ""
	cli_resume_used = true
	pending_island_campaign = false
	pending_island_stop = "island_station"
	GameState.deserialize({
		"active_region": "puerto_solis",
		"island_spawn_stop": "island_station",
		"puerto_solis_return_pos": [4.0, 0.05, 6.0],
		"relationships": {"mateo":70,"elena":50,"community":45,"syndicate_heat":0},
		"business_state": {"name":"Warsaw Motor Works","founded":false,"reputation":0,"vehicles_owned":0,"contracts_completed":0,"ethics_score":50},
		"story_flags": {"wilhelm_glasses_equipped":true,"talked_to_dona_rosa":false,"talked_to_tomas":false,"agreed_to_visit_workshop":false,"mission_01_completed":false},
		"npc_familiarity": {}
	})
	MissionManager.deserialize({})
	HealthSystem.deserialize({})
	TimeWeatherManager.time_of_day_hours = 14.5
	TimeWeatherManager.set_weather(TimeWeatherManager.Weather.CLEAR)

func _valid_vector(value: Variant) -> bool:
	if not value is Array or value.size() != 3:
		return false
	for number in value:
		if not (number is float or number is int) or not is_finite(float(number)):
			return false
	return true
