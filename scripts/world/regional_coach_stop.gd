extends Node3D
## 1976 Regional Coach Stop — connects Puerto Solís and Isla Libre seamlessly in-world.

@export var destination_region: String = "isla_libre"
@export var destination_stop: String = "island_station"
@export var prompt_label: String = "Board 1976 Regional Coach to Isla Libre"


func can_interact() -> bool:
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT \
		and not CinematicDirector.is_playing \
		and not CinematicDirector.is_previewing() \
		and not GameState.combat_authorized


func get_interaction_prompt() -> String:
	return "[E] %s" % prompt_label


func interact(_player: Node3D) -> void:
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.has_method("travel_to_region"):
		scene.call("travel_to_region", destination_region, destination_stop)
