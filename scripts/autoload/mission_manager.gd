extends Node
## Drives the 3-phase mission state machine (PROLOGUE -> GAMEPLAY -> EPILOGUE -> COMPLETE)
## and loads the 16-mission campaign manifest.

enum Phase { IDLE, PROLOGUE, GAMEPLAY, EPILOGUE, COMPLETE }

signal mission_started(mission_id: String)
signal phase_changed(mission_id: String, new_phase: int)
signal objective_changed(objective_text: String)
signal mission_completed(mission_id: String, next_mission_id: String)

var campaign_manifest: Dictionary = {}
var active_mission_id: String = ""
var current_phase: int = Phase.IDLE
var current_objective: String = ""
var current_checkpoint: String = "start"
var completed_missions: Array[String] = []


func _ready() -> void:
	_load_campaign_manifest()


func _load_campaign_manifest() -> void:
	var path := "res://data/campaign/campaign_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		campaign_manifest = parsed


func definition(id: String) -> Dictionary:
	for item in campaign_manifest.get("missions", []):
		if item.id == id:
			return item
	return {}


func runtime() -> Dictionary:
	return definition(active_mission_id).get("runtime", {})


func sequence_path(part: String) -> String:
	return "res://data/cinematics/%s/%s.json" % [active_mission_id, part]


func start_mission(mission_id: String = "mission_01") -> void:
	if not definition(mission_id).has("runtime"):
		return
	active_mission_id = mission_id
	current_checkpoint = "prologue"
	mission_started.emit(mission_id)
	set_phase(Phase.PROLOGUE)


func set_phase(new_phase: int) -> void:
	var spec := runtime()
	if spec.is_empty():
		return
	current_phase = new_phase
	match new_phase:
		Phase.PROLOGUE:
			current_checkpoint = spec.get("opening", "prologue")
			set_objective("Watch Prologue: " + str(definition(active_mission_id).title))
		Phase.GAMEPLAY:
			current_checkpoint = spec.checkpoint
			set_objective(spec.objective)
		Phase.EPILOGUE:
			current_checkpoint = "epilogue"
			set_objective(spec.ending)
		Phase.COMPLETE:
			current_checkpoint = "complete"
			if not completed_missions.has(active_mission_id):
				completed_missions.append(active_mission_id)
				GameState.set_flag(active_mission_id + "_completed", true)
				for flag in spec.get("flags", []):
					GameState.set_flag(flag, true)
				for key in spec.relationships:
					GameState.adjust_relationship(key, int(spec.relationships[key]))
				if spec.get("contract", false):
					GameState.business_state["founded"] = true
					GameState.business_state["contracts_completed"] = int(GameState.business_state.get("contracts_completed", 0)) + 1
			var next := get_next_mission_id(active_mission_id)
			set_objective("Mission complete — Next: " + str(definition(next).get("title", "Credits")))
			mission_completed.emit(active_mission_id, next)
	phase_changed.emit(active_mission_id, new_phase)


func set_objective(text: String) -> void:
	current_objective = text
	objective_changed.emit(text)


func set_checkpoint(checkpoint_name: String) -> void:
	current_checkpoint = checkpoint_name


func get_next_mission_id(mission_id: String) -> String:
	var missions: Array = campaign_manifest.get("missions", [])
	for i in range(missions.size()):
		if str(missions[i].get("id", "")) == mission_id and i + 1 < missions.size():
			return str(missions[i + 1].get("id", ""))
	return ""


func get_mission_count() -> int:
	return campaign_manifest.get("missions", []).size()


func serialize() -> Dictionary:
	return {
		"active_mission_id": active_mission_id,
		"current_phase": current_phase,
		"current_objective": current_objective,
		"current_checkpoint": current_checkpoint,
		"completed_missions": completed_missions.duplicate(),
	}


func deserialize(data: Dictionary) -> void:
	active_mission_id = str(data.get("active_mission_id", "mission_01"))
	current_phase = int(data.get("current_phase", Phase.IDLE))
	current_objective = str(data.get("current_objective", ""))
	current_checkpoint = str(data.get("current_checkpoint", "start"))
	completed_missions.clear()
	for m in data.get("completed_missions", []):
		completed_missions.append(str(m))
	objective_changed.emit(current_objective)
