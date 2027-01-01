extends Node3D
## Grounded 1976 Puerto Solís civilian favor & physical reward handover interactable.
## Supports:
## - "produce_favor": Helping Doña Rosa unload her heavy produce crate -> awards Humanity + spawns wicker fruit basket
## - "reward_pickup": Accepting a physical reward prop (e.g., Wicker Fruit Basket, Doorstep Gift) into the reward ledger

signal favor_completed(event_id: String)
signal reward_picked_up(reward_id: String)

@export var kind: String = "produce_favor" # "produce_favor" | "reward_pickup"
@export var event_id: String = "favor_dona_rosa_produce_01"
@export var action_type: String = "help_dona_rosa_produce"
@export var npc_id: String = "npc_dona_rosa"
@export var reward_id: String = "reward_wicker_fruit_basket"
@export var prompt_text: String = "[E] Help Doña Rosa Unload Produce Crate"
@export var unloaded_position: Vector3 = Vector3(17.7, 0.86, 30.5)
@export var witnesses: PackedStringArray = PackedStringArray(["npc_neighbor_01"])
@export var allow_rumour: bool = true

var active: bool = true
var _prop_node: Node3D = null
var _original_position: Vector3


func _ready() -> void:
	_original_position = global_position
	GameState.state_restored.connect(sync_visual_state)
	MoralityManager.reward_available.connect(_on_reward_available)
	MoralityManager.reward_claimed.connect(_on_reward_claimed)
	sync_visual_state()


func attach_prop(glb_path: String) -> void:
	if _prop_node and is_instance_valid(_prop_node):
		_prop_node.queue_free()
	if ResourceLoader.exists(glb_path):
		var packed: PackedScene = load(glb_path)
		if packed:
			_prop_node = packed.instantiate()
			add_child(_prop_node)


func sync_visual_state() -> void:
	if kind == "produce_favor":
		var done := MoralityManager.has_processed_event(event_id)
		active = not done
		global_position = unloaded_position if done else _original_position
	elif kind == "reward_pickup":
		var is_pending := GameState.pending_rewards.has(reward_id)
		active = is_pending
		visible = is_pending


func can_interact() -> bool:
	if not active or GameState.player_mode != GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing or CinematicDirector.is_previewing() or get_tree().paused:
		return false
	if kind == "produce_favor":
		return not MoralityManager.has_processed_event(event_id) and not MoralityManager.can_npc_refuse_optional_service(npc_id)
	if kind == "reward_pickup":
		return GameState.pending_rewards.has(reward_id)
	return false


func get_interaction_prompt() -> String:
	return prompt_text if can_interact() else ""


func interact(player: Node3D) -> void:
	if not can_interact():
		return
	if kind == "produce_favor":
		_complete_produce_favor(player)
	elif kind == "reward_pickup":
		_pickup_reward(player)


func _complete_produce_favor(player: Node3D) -> void:
	if player and player.get("rig"):
		player.get("rig").call("play_animation", "DoorOpen", 0.15, 1.0)
	AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav", false, -8.0)

	var w_list: Array = []
	for w in witnesses:
		w_list.append(str(w))

	var witness_info := {"witnesses":w_list,"allow_rumour":allow_rumour}
	if get_parent().has_method("community_witnesses"):
		witness_info = get_parent().community_witnesses(global_position,npc_id)
	var res := MoralityManager.record_event(
		event_id,
		action_type,
		npc_id,
		{"mission_id": MissionManager.active_mission_id},
		witness_info,
		false,
		false
	)
	if not bool(res.get("accepted", false)):
		return

	GameState.set_flag("talked_to_dona_rosa", true)
	GameState.set_flag("helped_dona_rosa_produce", true)
	active = false
	global_position = unloaded_position

	var hud := get_tree().root.find_child("HUD", true, false)
	if hud and hud.has_method("show_ambient_exchange"):
		hud.call(
			"show_ambient_exchange",
			"Doña Rosa: Bless you, Wilhelm—you carried that like it weighed nothing. I put together a wicker fruit basket for you right here on the counter.",
			"Glad to help, Doña Rosa. Just call if any more crates come off the truck."
		)
	favor_completed.emit(event_id)


func _pickup_reward(player: Node3D) -> void:
	if not MoralityManager.claim_reward(reward_id):
		return
	if player and player.get("rig"):
		player.get("rig").call("play_animation", "DoorOpen", 0.15, 1.0)
	AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav", false, -8.0)
	sync_visual_state()

	var spec := MoralityManager.get_reward_spec(reward_id)
	var label := str(spec.get("label", reward_id))
	var hud := get_tree().root.find_child("HUD", true, false)
	if hud and hud.has_method("show_ambient_exchange"):
		hud.call(
			"show_ambient_exchange",
			"Received: %s (Press [J] to inspect or eat from your Journal)." % label,
			"Thank you kindly. I'll put this to good use."
		)
	reward_picked_up.emit(reward_id)


func _on_reward_available(rid: String, _source: String, _mode: String) -> void:
	if kind == "reward_pickup" and rid == reward_id:
		sync_visual_state()


func _on_reward_claimed(rid: String, _mode: String) -> void:
	if kind == "reward_pickup" and rid == reward_id:
		sync_visual_state()
