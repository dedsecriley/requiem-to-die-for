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
	if is_instance_valid(scene) and scene.has_method("travel_to_region"):
		scene.call("travel_to_region", destination_region, destination_stop)
		return
	var transit: Node = scene.get_node_or_null("InterIslandTransit") if is_instance_valid(scene) else null
	if is_instance_valid(transit) and transit.has_method("board_transit"):
		var dest := Vector3(4.5, 0.08, 788.0) if destination_region == "isla_libre" else Vector3(-4.5, 0.08, 6.0)
		transit.call("board_transit", "bus", destination_region, dest)
