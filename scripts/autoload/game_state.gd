extends Node
## Global canonical game state for WARSAW (1976 Puerto Solís).

enum PlayerMode { MENU, CINEMATIC, ON_FOOT, IN_VEHICLE }

signal state_restored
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
	"isla_libre_unlocked": false,
}

var npc_familiarity: Dictionary = {}
var atlas_state: Dictionary = {}
var active_region: String = "puerto_solis"
var island_spawn_stop: String = "island_station"
var puerto_solis_return_pos: Array = [4.0, 0.05, 6.0]

## The War Within — Persistent Humanity & Regression state (single source of truth).
var humanity: int = 25
var regression: int = 0
var processed_morality_events: Dictionary = {}
var npc_moral_memories: Dictionary = {}
var pending_rewards: Array[String] = []
var claimed_rewards: Array[String] = []
var reward_ledger: Dictionary = {}
var narrative_consequences: Array[String] = []


func set_mode(new_mode: int) -> void:
	if player_mode == new_mode:
		return
	player_mode = new_mode
	mode_changed.emit(new_mode)


func is_isla_libre_unlocked() -> bool:
	if bool(story_flags.get("isla_libre_unlocked", false)) or bool(story_flags.get("mission_01_completed", false)):
		return true
	if MissionManager and MissionManager.completed_missions.has("mission_01"):
		return true
	return false


func unlock_isla_libre() -> void:
	set_flag("mission_01_completed", true)
	set_flag("isla_libre_unlocked", true)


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
		"atlas_state": atlas_state.duplicate(true),
		"active_region": active_region,
		"island_spawn_stop": island_spawn_stop,
		"puerto_solis_return_pos": puerto_solis_return_pos.duplicate(),
		"humanity": humanity,
		"regression": regression,
		"processed_morality_events": processed_morality_events.duplicate(true),
		"npc_moral_memories": npc_moral_memories.duplicate(true),
		"pending_rewards": pending_rewards.duplicate(),
		"claimed_rewards": claimed_rewards.duplicate(),
		"reward_ledger": reward_ledger.duplicate(true),
		"narrative_consequences": narrative_consequences.duplicate(),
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

	var maps: Variant = data.get("atlas_state", {})
	atlas_state = maps.duplicate(true) if maps is Dictionary else {}
	active_region = str(data.get("active_region", "puerto_solis"))
	island_spawn_stop = str(data.get("island_spawn_stop", "island_station"))
	var ret_pos: Variant = data.get("puerto_solis_return_pos", [4.0, 0.05, 6.0])
	if ret_pos is Array and ret_pos.size() == 3:
		puerto_solis_return_pos = ret_pos.duplicate()
	else:
		puerto_solis_return_pos = [4.0, 0.05, 6.0]

	# Backward-compatible morality deserialization (older 1.0/1.1 saves load safely with defaults)
	humanity = clampi(int(data.get("humanity", 25)), 0, 100)
	regression = clampi(int(data.get("regression", 0)), 0, 100)
	var proc: Variant = data.get("processed_morality_events", {})
	processed_morality_events = proc.duplicate(true) if proc is Dictionary else {}
	var mems: Variant = data.get("npc_moral_memories", {})
	npc_moral_memories = mems.duplicate(true) if mems is Dictionary else {}
	pending_rewards.clear()
	var pend: Variant = data.get("pending_rewards", [])
	if pend is Array:
		for r in pend:
			pending_rewards.append(str(r))
	claimed_rewards.clear()
	var clm: Variant = data.get("claimed_rewards", [])
	if clm is Array:
		for r in clm:
			claimed_rewards.append(str(r))
	var ledg: Variant = data.get("reward_ledger", {})
	reward_ledger = ledg.duplicate(true) if ledg is Dictionary else {}
	narrative_consequences.clear()
	var cons: Variant = data.get("narrative_consequences", [])
	if cons is Array:
		for c in cons:
			narrative_consequences.append(str(c))
	state_restored.emit()


# Personal money is separate from Warsaw Motor Works' operating cash.
func wallet_cents() -> int:
	return int(get_flag("personal_wallet", {}).get("balance", 1800))


func pay_once(receipt: String, cost: int) -> bool:
	var wallet: Dictionary = get_flag("personal_wallet", {"balance":1800, "paid":{}}).duplicate(true)
	if receipt.is_empty() or cost <= 0:
		return false
	if wallet.paid.has(receipt):
		return int(wallet.paid[receipt]) == cost
	if wallet_cents() < cost:
		return false
	wallet.balance = wallet_cents() - cost
	wallet.paid[receipt] = cost
	set_flag("personal_wallet", wallet)
	return true


## Personal completion credits are separate from business revenue and one-shot
## even across reload. Old wallets have no earned map; lazily upgrade them.
func credit_once(receipt:String,amount:int)->bool:
	if receipt.is_empty() or amount<=0: return false
	var wallet:Dictionary=get_flag("personal_wallet",{"balance":1800,"paid":{}}).duplicate(true)
	var earned:Dictionary=wallet.get("earned",{}).duplicate(true)
	if earned.has(receipt): return false
	earned[receipt]=amount
	wallet.earned=earned
	wallet.balance=wallet_cents()+amount
	set_flag("personal_wallet",wallet)
	return true
