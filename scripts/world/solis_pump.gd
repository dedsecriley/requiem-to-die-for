extends Node3D
## The workshop dispenser serves the story sedan from the apron only.

var sedan: VehicleBody3D
var driver: CharacterBody3D


func can_interact() -> bool:
	if not is_instance_valid(driver) or not is_instance_valid(sedan):
		return false
	var offset := sedan.global_position - global_position
	return (GameState.player_mode == GameState.PlayerMode.ON_FOOT
		and not sedan.is_occupied and sedan.fuel_level < 0.999
		and sedan.linear_velocity.length() < 0.25 and absf(offset.x) < 3.4
		and absf(offset.z) < 2.8 and absf(offset.y) < 1.0
		and driver.global_position.distance_to(global_position) < 2.1)


func get_interaction_prompt() -> String:
	return "[E] Fill sedan · Regular"


func interact(actor: Node3D) -> void:
	if actor == driver and can_interact():
		sedan.fuel_level = 1.0
