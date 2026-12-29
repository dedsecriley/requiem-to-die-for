extends Node
## Global canonical game state for WARSAW (1976 Puerto Solís).

enum PlayerMode { MENU, CINEMATIC, ON_FOOT, IN_VEHICLE }

signal mode_changed(new_mode: int)
signal relationship_changed(character_key: String, new_value: int)
signal flag_changed(flag_name: String, value: Variant)

var player_mode: int = PlayerMode.MENU
var current_year: int = 1976
var current_location: String = "loc_terminal"

## Hard canonical rule: NPCs cannot initiate offensive combat before player authorization.
var combat_authorized: bool = false

var relationships: Dictionary = {
	"mateo": 70,
	"elena": 50,
	"community": 45,
	"syndicate_heat": 0,
}

var business_state: Dictionary = {
	"name": "Warsaw Motor Works",
	"founded": false,
	"reputation": 0,
	"vehicles_owned": 0,
	"contracts_completed": 0,
	"ethics_score": 50,
}

var story_flags: Dictionary = {
	"wilhelm_glasses_equipped": false,
	"talked_to_dona_rosa": false,
	"talked_to_tomas": false,
	"agreed_to_visit_workshop": false,
	"mission_01_completed": false,
}

var npc_familiarity: Dictionary = {}


func set_mode(new_mode: int) -> void:
	if player_mode == new_mode:
		return
	player_mode = new_mode
	mode_changed.emit(new_mode)


func set_flag(flag_name: String, value: Variant) -> void:
	story_flags[flag_name] = value
	flag_changed.emit(flag_name, value)


func get_flag(flag_name: String, default_value: Variant = false) -> Variant:
	return story_flags.get(flag_name, default_value)


func adjust_relationship(key: String, delta: int) -> void:
	var current: int = int(relationships.get(key, 50))
	var updated: int = clampi(current + delta, 0, 100)
	relationships[key] = updated
	relationship_changed.emit(key, updated)


func increment_familiarity(npc_id: String) -> int:
	var count: int = int(npc_familiarity.get(npc_id, 0)) + 1
	npc_familiarity[npc_id] = count
	return count


func get_familiarity(npc_id: String) -> int:
	return int(npc_familiarity.get(npc_id, 0))


func can_npc_initiate_combat() -> bool:
	return combat_authorized


func serialize() -> Dictionary:
	return {
		"current_year": current_year,
		"current_location": current_location,
		"combat_authorized": combat_authorized,
		"relationships": relationships.duplicate(true),
		"business_state": business_state.duplicate(true),
		"story_flags": story_flags.duplicate(true),
		"npc_familiarity": npc_familiarity.duplicate(true),
	}


func deserialize(data: Dictionary) -> void:
	current_year = int(data.get("current_year", 1976))
	current_location = str(data.get("current_location", "loc_terminal"))
	combat_authorized = bool(data.get("combat_authorized", false))
	if data.has("relationships"):
		relationships = data["relationships"].duplicate(true)
	if data.has("business_state"):
		business_state = data["business_state"].duplicate(true)
	if data.has("story_flags"):
		story_flags = data["story_flags"].duplicate(true)
	if data.has("npc_familiarity"):
		npc_familiarity = data["npc_familiarity"].duplicate(true)
