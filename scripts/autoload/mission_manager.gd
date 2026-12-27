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


func start_mission(mission_id: String = "mission_01") -> void:
	active_mission_id = mission_id
	current_checkpoint = "prologue"
	mission_started.emit(mission_id)
	set_phase(Phase.PROLOGUE)


func set_phase(new_phase: int) -> void:
	current_phase = new_phase
	var is_m2 := active_mission_id == "mission_02"
	match new_phase:
		Phase.PROLOGUE:
			current_checkpoint = "prologue"
			set_objective("Watch Prologue: Rust and Daylight" if is_m2 else "Watch Prologue: Prelude Before Storm")
		Phase.GAMEPLAY:
			if is_m2:
				current_checkpoint = "m02_inspect_truck"
				set_objective("Inspect the stalled 1972 delivery truck inside Warsaw Motor Works [E]")
			else:
				current_checkpoint = "gameplay_neighborhood"
				set_objective("Walk with Mateo to his sedan by the corner market")
		Phase.EPILOGUE:
			current_checkpoint = "m02_epilogue" if is_m2 else "epilogue_viewpoint"
			set_objective("Celebrate first repair with Mateo at Warsaw Motor Works" if is_m2 else "Speak with Mateo at the Scenic Viewpoint")
		Phase.COMPLETE:
			current_checkpoint = "complete"
			if not active_mission_id.is_empty() and not completed_missions.has(active_mission_id):
				completed_missions.append(active_mission_id)
			if is_m2:
				GameState.set_flag("mission_02_completed", true)
				GameState.business_state["founded"] = true
				GameState.business_state["contracts_completed"] = int(GameState.business_state.get("contracts_completed", 0)) + 1
				GameState.adjust_relationship("mateo", 8)
				GameState.adjust_relationship("community", 6)
				set_objective("Mission 02 Complete — Next: Mission 03: Harbor Timetable")
			else:
				GameState.set_flag("mission_01_completed", true)
				GameState.set_flag("agreed_to_visit_workshop", true)
				GameState.adjust_relationship("mateo", 10)
				set_objective("Mission 01 Complete — Next: Mission 02: Rust and Daylight")
			mission_completed.emit(active_mission_id, get_next_mission_id(active_mission_id))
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
