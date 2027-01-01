extends Node3D
## 1976 Regional Coach Stop — connects Puerto Solís and Isla Libre seamlessly in-world.

@export var destination_region: String = "isla_libre"
@export var destination_stop: String = "island_station"
@export var prompt_label: String = "Board 1976 Regional Bus to Isla Libre"


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	_sync_visibility()


func _on_flag_changed(flag_name: String, _val: Variant) -> void:
	if flag_name in ["isla_libre_unlocked", "mission_01_completed"]:
		_sync_visibility()


func _sync_visibility() -> void:
	visible = (destination_region != "isla_libre") or GameState.is_isla_libre_unlocked()


func can_interact() -> bool:
	if destination_region == "isla_libre" and not GameState.is_isla_libre_unlocked():
		return false
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT \
		and not CinematicDirector.is_playing \
		and not CinematicDirector.is_previewing() \
		and not GameState.combat_authorized


func get_interaction_prompt() -> String:
	return "[E] %s" % prompt_label


func interact(player_node: Node3D) -> void:
	if not can_interact():
		return
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.scene_file_path.ends_with("chapter_play.tscn"):
		scene.inter_island_transit.board_transit("bus",1 if name=="ViewpointCoachStop" else 0)
	elif is_instance_valid(scene) and scene.has_method("travel_to_region"):
		scene.call("travel_to_region", destination_region, destination_stop)
