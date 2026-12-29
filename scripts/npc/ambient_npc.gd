extends Node3D
## Contextual ambient NPC controller (shopkeepers, neighbors, security) with weighted dialogue
## cooldowns and strict enforcement of the combat authorization rule.

@export var npc_id: String = "npc_civilian"
@export var display_name: String = "Neighbor"
@export var ambient_pool_id: String = "civilian_greetings"
@export var interaction_verb: String = "Greet"

var rig: Node3D = null


func _ready() -> void:
	# Keep greetings reachable while people occupy their own space.
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.26
	capsule.height = 1.65
	collider.shape = capsule
	collider.position.y = 0.84
	body.add_child(collider)
	add_child(body)


func can_interact() -> bool:
	if npc_id == "npc_dona_rosa" and AudioManager.is_voice_playing():
		return false
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT


func get_interaction_prompt() -> String:
	return "[E] %s %s" % [interaction_verb, display_name]


func interact(player: Node3D) -> void:
	# Face Wilhelm courteously
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	if to_p.length() > 0.1 and rig:
		rig.rotation.y = atan2(to_p.x, to_p.z) + PI
		rig.call("play_animation", "Converse")

	var ex := DialogueManager.pick_ambient_exchange(ambient_pool_id, npc_id)
	if npc_id == "npc_dona_rosa":
		if ex.is_empty():
			return
		GameState.set_flag("talked_to_dona_rosa", true)
		GameState.adjust_relationship("community", 2)
		var duration := DialogueManager.play_line(ex.dialogue_id, rig)
		var serial := AudioManager.voice_serial
		await get_tree().create_timer(duration, false).timeout
		if serial == AudioManager.voice_serial and is_instance_valid(player) and not CinematicDirector.is_playing:
			DialogueManager.play_line(ex.dialogue_id + "_reply", player.get("rig"))
		return
	var hud := get_tree().root.find_child("HUD", true, false)
	if not ex.is_empty() and hud and hud.has_method("show_ambient_exchange"):
		hud.call("show_ambient_exchange", "%s: %s" % [display_name, str(ex["npc_line"])], str(ex["wilhelm_reply"]))
		if npc_id == "npc_tomas":
			GameState.set_flag("talked_to_tomas", true)
			GameState.adjust_relationship("community", 2)
	elif hud and hud.has_method("show_ambient_exchange"):
		hud.call("show_ambient_exchange", "%s: Enjoy the breeze today, Wilhelm." % display_name, "Thank you—you too.")


func attempt_offensive_combat() -> bool:
	# Hard canonical rule: NPCs cannot initiate offensive combat before player authorization.
	return GameState.can_npc_initiate_combat()
