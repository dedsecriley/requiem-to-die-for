extends Node3D
## Canonical full-recovery rest station (Wilhelm's bed / clinic rest — zero alcohol or stimulants).

@export var recovery_label: String = "Rest & Recover"
@export var recovery_method: String = "home_rest"


func can_interact() -> bool:
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT


func get_interaction_prompt() -> String:
	return "[E] %s" % recovery_label


func interact(_player: Node3D) -> void:
	HealthSystem.rest_and_recover(recovery_method)
	TimeWeatherManager.advance_time(2.0)
	var hud := get_tree().root.find_child("HUD", true, false)
	if hud and hud.has_method("show_ambient_exchange"):
		hud.call("show_ambient_exchange", "Rested peacefully (Health & Stamina fully restored).", "Much better. Ready to get back out there.")
