extends Node3D
## Café Solís: a finite optional favor with persuasion/coercion, physical carrying and
## reward handover. State lives in the existing campaign flags, never in the scene.
const Crate := preload("res://assets/props/wooden_crate_01.glb")
const Choice := preload("res://scripts/ui/community_choice.gd")
const FLAG := "community_cafe_delivery"
const HELP_EVENT := "favor_tomas_delivery_01"
const PRESSURE_EVENT := "cafe_delivery_pressure_01"
const PICKUP := Vector3(25.0,0.08,23.2)
const DROP := Vector3(31.8,0.08,30.1)
signal progressed
var world: Node
var player: CharacterBody3D
var pickup: Node3D
var drop: Node3D
var carried: Node3D
var marker: Label3D
var delivery_marker: Label3D
var choice: Control

class Endpoint extends Node3D:
	var controller: Node
	var role := ""
	func can_interact() -> bool:
		return controller.endpoint_available(role)
	func get_interaction_prompt() -> String:
		return controller.endpoint_prompt(role)
	func interact(actor: Node3D) -> void:
		controller.use_endpoint(role,actor)

func configure(parent_world: Node, actor: CharacterBody3D) -> void:
	world = parent_world
	player = actor

func _ready() -> void:
	pickup = make_endpoint("CafeSupplyPickup","pickup",PICKUP)
	drop = make_endpoint("CafeSupplyDrop","drop",DROP)
	pickup.add_child(Crate.instantiate())
	drop.add_child(Crate.instantiate())
	marker = make_marker(pickup,"Café supplies")
	delivery_marker = make_marker(drop,"Deliver to Tomás")
	carried = Crate.instantiate() as Node3D
	carried.name = "CarriedCafeSupplies"
	player.add_child(carried)
	carried.scale = Vector3.ONE * 0.65
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	choice = Choice.new()
	layer.add_child(choice)
	choice.chosen.connect(resolve_choice)
	GameState.state_restored.connect(sync_visual_state)
	GameState.mode_changed.connect(func(_mode: int): sync_visual_state())
	sync_visual_state()

func make_endpoint(node_name: String, role: String, pos: Vector3) -> Node3D:
	var endpoint := Endpoint.new()
	endpoint.name = node_name
	endpoint.controller = self
	endpoint.role = role
	endpoint.position = pos
	add_child(endpoint)
	return endpoint

func make_marker(parent: Node3D, caption: String) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = caption
	lbl.position.y = 0.8
	lbl.font_size = 36
	lbl.pixel_size = 0.005
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color("#dfcba4")
	lbl.outline_modulate = Color("#26322e")
	lbl.outline_size = 8
	lbl.visibility_range_end = 18.0
	parent.add_child(lbl)
	return lbl

func state() -> String:
	return str(GameState.get_flag(FLAG,""))

func carrying() -> bool:
	return state() in ["carrying_kind","carrying_coerced"]

func playable() -> bool:
	var scene:=get_tree().current_scene
	var free_roam:bool=is_instance_valid(scene) and scene.has_method("is_free_roam_active") and scene.is_free_roam_active()
	return is_instance_valid(player) and GameState.player_mode == GameState.PlayerMode.ON_FOOT and (MissionManager.current_phase == MissionManager.Phase.GAMEPLAY or free_roam) and not CinematicDirector.is_playing and not CinematicDirector.is_previewing() and not get_tree().paused

func near(actor: Node3D, point: Node3D) -> bool:
	return actor == player and is_instance_valid(point) and actor.global_position.distance_to(point.global_position) <= 3.2

func request(actor: Node3D) -> bool:
	if not playable() or not near(actor,world.get_node("npc_tomas")):
		return false
	if state().is_empty():
		if MoralityManager.can_npc_refuse_optional_service("npc_tomas"):
			return false
		set_state("requested")
		GameState.set_flag("talked_to_tomas",true)
		say("Tomás: A resident is watching my supply crate by the lane. Could you bring it to the café?","Certainly. I'll ask him first.")
		progressed.emit()
		return true
	if state() in ["requested","ready_kind","ready_coerced"]:
		say("Tomás: The supply crate is still down the lane.","I'll see to it when I can.")
		return true
	if carrying():
		say("Tomás: Set the crate down beside the café counter.","Of course.")
		return true
	return false

func endpoint_available(role: String) -> bool:
	if not playable():
		return false
	if role == "pickup":
		return state() in ["requested","ready_kind","ready_coerced"]
	return carrying()

func endpoint_prompt(role: String) -> String:
	if role == "drop":
		return "[E] Deliver café supplies"
	if state() == "requested":
		return "[E] Speak to the resident about the crate"
	return "[E] Pick up café supplies"

func use_endpoint(role: String, actor: Node3D) -> void:
	var endpoint := pickup if role == "pickup" else drop
	if not endpoint_available(role) or not near(actor,endpoint):
		return
	if role == "drop":
		deliver()
	elif state() == "requested":
		choice.open()
	else:
		set_state("carrying_kind" if state() == "ready_kind" else "carrying_coerced")
		progressed.emit()

func resolve_choice(decision: String) -> void:
	if decision == "cancel" or not playable() or state() != "requested" or not near(player,pickup):
		return
	var before := GameState.regression
	if decision == "pressure":
		var witness_info: Dictionary = world.community_witnesses(pickup.global_position,"npc_neighbor_02")
		var outcome := MoralityManager.record_event(PRESSURE_EVENT,"intimidation","npc_neighbor_02",{"mission_id":MissionManager.active_mission_id},witness_info)
		if not bool(outcome.get("accepted",false)):
			return
		set_state("carrying_coerced")
		say("Resident: Fine. Take it. I was only trying to help.","I will take it to Tomás.")
	elif decision == "peaceful":
		set_state("carrying_kind")
		say("Resident: Oh, Tomás sent you? Of course. Thank you for clearing that up.","I'll get it to him safely.")
	else:
		return
	if decision == "pressure":
		notice("Regression +%d · The resident remembers. Carry supplies to Café Solís. [G] Return crate." % (GameState.regression-before))
	else:
		notice("Carry supplies to Café Solís. [G] Return the crate if you need to leave.")
	progressed.emit()

func deliver() -> void:
	if not playable() or not carrying() or not near(player,drop):
		return
	if state() == "carrying_kind":
		var before := GameState.humanity
		var outcome := MoralityManager.record_event(HELP_EVENT,"help_tomas_delivery","npc_tomas",{"mission_id":MissionManager.active_mission_id},world.community_witnesses(drop.global_position,"npc_tomas"))
		if not bool(outcome.get("accepted",false)):
			return
		set_state("completed_kind")
		say("Tomás: You've saved me a journey. There's chilled hibiscus and fruit juice for you by the counter.","Thank you, Tomás.")
		notice("Humanity +%d · Tomás has left refreshments by the counter." % (GameState.humanity-before))
	else:
		MoralityManager.report_event_to_npc(PRESSURE_EVENT,"npc_neighbor_02","npc_tomas")
		set_state("completed_coerced")
		say("Tomás: The resident was upset by how you took the crate. Please don't do that on my account.","I understand.")
		notice("Delivery completed. Tomás remembers how the supplies were obtained.")
	progressed.emit()

func return_crate() -> void:
	if not playable() or not carrying():
		return
	set_state("ready_kind" if state() == "carrying_kind" else "ready_coerced")
	notice("The crate was returned to the collection point. You can finish the delivery later.")
	progressed.emit()

func set_state(value: String) -> void:
	GameState.set_flag(FLAG,value)
	sync_visual_state()

func sync_visual_state() -> void:
	if not is_instance_valid(pickup) or not is_instance_valid(carried):
		return
	var active := GameState.player_mode == GameState.PlayerMode.ON_FOOT and not CinematicDirector.is_playing
	pickup.visible = state() in ["requested","ready_kind","ready_coerced"]
	drop.visible = state() in ["completed_kind","completed_coerced"]
	delivery_marker.visible = active and carrying()
	# The delivery sign remains visible while the delivered crate model is hidden.
	drop.visible = drop.visible or delivery_marker.visible
	drop.get_child(0).visible = state() in ["completed_kind","completed_coerced"]
	marker.visible = active and pickup.visible
	carried.visible = active and carrying()
	player.community_carrying = active and carrying()
	if is_instance_valid(player.rig) and is_instance_valid(player.rig.field_pose):
		player.rig.field_pose.community_carry = player.community_carrying

func _process(_delta: float) -> void:
	if not is_instance_valid(carried) or not is_instance_valid(player):
		return
	if carried.visible:
		var yaw: float = player.rig.rotation.y if is_instance_valid(player.rig) else 0.0
		carried.position = Vector3(0,0.95,-0.46).rotated(Vector3.UP,yaw)
		carried.rotation.y = yaw
		if is_instance_valid(player.rig) and is_instance_valid(player.rig.field_pose):
			var skeleton: Skeleton3D = player.rig.field_pose.get_skeleton()
			if is_instance_valid(skeleton) and skeleton.find_bone("Chest") >= 0:
				var chest := skeleton.get_bone_global_pose(skeleton.find_bone("Chest")).origin
				carried.global_position = skeleton.to_global(chest + Vector3(0,-0.31,0.42))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_G or event.keycode == KEY_G) and carrying() and playable():
		return_crate()
		get_viewport().set_input_as_handled()

func say(line: String, reply: String) -> void:
	if is_instance_valid(world.hud_ref):
		world.hud_ref.show_ambient_exchange(line,reply)

func notice(message: String) -> void:
	MoralityManager.notification_requested.emit(message)
