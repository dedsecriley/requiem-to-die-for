extends Node3D
## Interactive objective station for Mission 02: Rust and Daylight
## (Truck inspection -> Spare Parts collection -> Truck repair completion).

signal interacted(station_id: String)

@export var station_id: String = "truck_bay"
@export var prompt_text: String = "[E] Interact"
@export var active: bool = false


func _ready() -> void:
	set_meta("objective_station",true)


func can_interact() -> bool:
	return active and GameState.player_mode == GameState.PlayerMode.ON_FOOT


func get_interaction_prompt() -> String:
	return prompt_text


func interact(_player: Node3D) -> void:
	if not active:
		return
	interacted.emit(station_id)
