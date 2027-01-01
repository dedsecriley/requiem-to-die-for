extends SceneTree
## Verifies Mission 1 gating of Isla Libre and active 1976 Bus & Coastal Train inter-island transit.

var _errors: Array[String] = []

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)
		push_error("TRANSIT FAIL: " + msg)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var gs: Node = root.get_node("GameState")
	var cd: Node = root.get_node("CinematicDirector")

	# 1. Pre-Mission 1: Isla Libre must be locked
	_check(not gs.is_isla_libre_unlocked(), "Isla Libre must start locked before Mission 1 completion")

	var packed: PackedScene = load("res://scenes/main/chapter_play.tscn")
	var root_scene: Node = packed.instantiate()
	root.add_child(root_scene)
	current_scene = root_scene
	await process_frame
	await process_frame

	cd.is_playing = false
	root_scene.set("stage", "street")
	gs.set_mode(gs.PlayerMode.ON_FOOT)

	var world: Node3D = root_scene.get("_mission_scene")
	var hud: CanvasLayer = root_scene.get("hud")
	var nav: Control = hud.navigation
	var coast: Node3D = root_scene.get("coast")
	var transit: Node3D = root_scene.get("inter_island_transit")
	var bus_stop: Node3D = world.get_node_or_null("TerminalCoachStop")

	# 2. Pre-Mission 1: All Isla Libre UI, Map tabs, highway signs, and transit stops must be hidden
	nav._sync_scope_ui()
	_check(not nav._scope_island_btn.visible, "Atlas Isla Libre tab must be hidden before Mission 1")
	_check(not nav._region_travel_btn.visible, "Atlas travel button must be hidden before Mission 1")
	nav.set_atlas_scope("island")
	_check(nav.atlas_scope == "town", "Atlas scope must refuse switching to Isla Libre before Mission 1")
	_check(bus_stop != null and not bus_stop.visible and not bus_stop.can_interact(), "Regional Bus stop must be hidden before Mission 1")
	_check(transit != null and not transit.visible, "InterIslandTransit (Bus & Train) must be hidden before Mission 1")
	_check(coast._isla_sign != null and not coast._isla_sign.visible, "ISLA LIBRE highway sign must be hidden before Mission 1")
	_check(coast._causeway_gate != null and coast._causeway_gate.visible, "Causeway gate must be closed before Mission 1")
	var gate_body := coast._causeway_gate.find_children("*","StaticBody3D",false,false)[0] as StaticBody3D
	_check(gate_body.collision_layer==1,"locked gate collider")

	_check(nav.catalog.find_poi("coastal_train_0",true).is_empty(),"no station pins before unlock")

	# 3. Complete Mission 1 -> Isla Libre unlocks with active Bus & Train transit
	root_scene._enter("complete")
	await process_frame
	nav._sync_scope_ui()
	_check(gs.is_isla_libre_unlocked(), "Isla Libre must unlock after Mission 1 completion")
	_check(nav._scope_island_btn.visible, "Atlas Isla Libre tab must appear after Mission 1")
	_check(bus_stop.visible and bus_stop.can_interact(), "Regional Bus stop must activate after Mission 1")
	_check(transit.visible and transit.bus_node != null and transit.train_node != null, "Active Bus & Train shuttles must be visible after Mission 1")
	_check(coast._isla_sign.visible and not coast._causeway_gate.visible, "ISLA LIBRE sign visible and causeway gate open after Mission 1")
	_check(gate_body.collision_layer==0 and gate_body.collision_mask==0,"unlocked gate collider removed")

	for mode in ["bus","train"]:
		for station in 3:
			var poi: Dictionary = nav.catalog.find_poi("coastal_%s_%d"%[mode,station],true)
			var platform: Vector3 = transit._platform(mode,station)
			_check(not poi.is_empty() and nav.catalog.point(poi,true).is_equal_approx(Vector2(platform.x,platform.z)),"station map position")
	# 4. Verify Bus & Train shuttles actively animate along the route
	_check(transit.rail_segment_count>200 and transit.rail_batch_count<40,"rail batching preserves static pieces with fewer submissions")
	print("Rail pieces ",transit.rail_segment_count," batches ",transit.rail_batch_count)
	var wheel_before: float = transit.train_node.wheel_angle
	var bus_z0: float = transit.bus_node.position.z
	var train_z0: float = transit.train_node.position.z
	transit._physics_process(1.5)
	_check(not is_equal_approx(transit.bus_node.position.z, bus_z0), "1976 Bus shuttle must actively move")
	_check(not is_equal_approx(transit.train_node.position.z, train_z0), "1976 Coastal Train must actively move")
	_check(not is_equal_approx(transit.train_node.wheel_angle,wheel_before),"rail wheels rotate with distance")

	# Check both directions of contact. The moving shell must yield and
	# the player cannot walk through a stationary service either.
	transit.set_physics_process(false)
	var original: Vector3 = world.player.global_position
	for kind in ["bus","train"]:
		var cabin = transit.bus_node if kind=="bus" else transit.train_node
		_check(cabin.passengers.size()==6 and cabin.passengers.all(func(a): return a.is_visible_in_tree()),kind+" occupied before boarding")
		var z: float = cabin.position.z
		var offset: float = cabin.half+2.0
		var near_pose: Transform3D = transit._service_pose(kind,z+offset,1)
		world.player.global_position = near_pose.origin+Vector3.UP*0.1
		await physics_frame
		await physics_frame
		_check(world.player.test_move(world.player.global_transform,Vector3.FORWARD*3.0),kind+" player blocked by shell")
		var old_phase: float = transit.phase[kind]
		transit._scheduled(kind,0.6)
		_check(transit.phase[kind]==old_phase and is_equal_approx(cabin.position.z,z),kind+" stops before player")
		_check(not transit._place_service(kind,z+offset+12.0,1),kind+" sweep rejects tunnelling")
		world.player.global_position = original
		await physics_frame
		await physics_frame
		transit._scheduled(kind,0.1)
		_check(cabin.position.z>z,kind+" resumes without jumping")
	transit.set_physics_process(true)

	# 5. Board Train from Puerto Solís -> Isla Libre, then Bus from Isla Libre -> Puerto Solís
	var solis_train_stop: Node3D = transit.get_node("SolisTrainStop")
	world.player.global_position = solis_train_stop.global_position + Vector3(0.5, 0.0, 0.0)
	_check(solis_train_stop.can_interact(), "Player must be able to board 1976 Coastal Train at Puerto Solís")
	solis_train_stop.interact(world.player)
	root_scene.palmas._physics_process(0.016)
	_check(root_scene.palmas.visible,"Palmas stays visible during ticket selection")
	_check(transit.selected=="train" and not transit.riding,"ticket menu before payment")
	var cash: int = gs.wallet_cents()
	_check(not transit._buy(0),"reject same stop")
	_check(transit._buy(2),"purchase train ticket")
	_check(not transit._buy(1),"duplicate input blocked")
	_check(gs.wallet_cents()==cash-transit._fare("train",0,2),"distance charge once")
	_check(transit.vehicle.doors[0][0].position.z!=transit.vehicle.doors[0][1],"doors open at boarding")
	_check(transit.travel_cam.current and transit.vehicle.passengers.size()==6,"window camera and occupied train")
	root_scene.palmas._physics_process(0.016)
	_check(root_scene.palmas.visible,"Palmas stays visible during transit")
	transit._physics_process(10.0)
	_check(is_equal_approx(transit.vehicle.doors[0][0].position.z,transit.vehicle.doors[0][1]),"doors closed during ride")
	_check(world.player.global_position.z>18 and world.player.global_position.z<219,"intermediate train position")
	var pos: Vector3 = world.player.global_position
	var pause_key := InputEventKey.new()
	pause_key.keycode = KEY_ESCAPE
	pause_key.pressed = true
	root.push_input(pause_key,true)
	_check(transit.paused_trip,"pause key")
	transit._physics_process(1.0)
	_check(world.player.global_position==pos,"paused journey holds position")
	root.push_input(pause_key,true)
	_check(not transit.paused_trip,"resume key")
	for i in 200:
		transit._physics_process(0.1)
		if transit.segment==1:
			break
	_check(transit.segment==1 and transit.dwell>0,"train stops at Mirador")
	for i in 600:
		transit._physics_process(0.1)
		if not transit.riding:
			break
	_check(gs.active_region=="isla_libre" and world.player.global_position.z>700,"island arrival")
	_check(world.player.visible and gs.player_mode==gs.PlayerMode.ON_FOOT,"control restored")
	var sm = root.get_node("SaveManager")
	var slot: String = root_scene.save_slot
	var payload: Dictionary = sm.read_payload(slot)
	_check(payload.world_state.get("location_region")=="isla_libre" and payload.game_state.active_region=="isla_libre","island location persisted")
	_check(sm.resume_scene_for_slot(slot)=="res://scenes/main/chapter_play.tscn","connected world resume")
	_check(sm.slot_description(slot).begins_with("Isla Libre"),"island checkpoint label")
	var isla_bus_stop: Node3D = transit.get_node("IslaBusStop")
	world.player.global_position = isla_bus_stop.global_position
	isla_bus_stop.interact(world.player)
	_check(transit._buy(0),"return bus ticket")
	transit._physics_process(12.0)
	_check(world.player.global_position.z<788 and world.player.global_position.z>219,"bus moves continuously")
	for i in 1000:
		transit._physics_process(0.1)
		if not transit.riding:
			break
	_check(gs.active_region=="puerto_solis" and world.player.global_position.z<10,"return to terminal")
	transit.board_transit("bus",0)
	transit._finish(0)
	_check(gs.wallet_cents()==cash-transit._fare("train",0,2)-transit._fare("bus",2,0),"cancel free")
	bus_stop.interact(world.player)
	_check(transit.selected=="bus" and transit.panel.visible,"terminal opens ticket menu without scene change")
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = KEY_2
	root.push_input(event,true)
	_check(transit.riding and transit.destination==2,"keyboard destination selection")
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(200,-30)
	var before: float = transit.look
	root.push_input(motion,true)
	_check(before!=transit.look,"passenger window view")
	for i in 350:
		transit._physics_process(0.1)
		if transit.segment==1:
			break
	event.keycode = KEY_E
	root.push_input(event,true)
	_check(not transit.riding and absf(world.player.global_position.z-219)<2,"early exit at Mirador")
	world.get_node("ViewpointCoachStop").interact(world.player)
	_check(transit._buy(0),"board at intermediate stop")
	for i in 350:
		transit._physics_process(0.1)
		if not transit.riding:
			break
	_check(world.player.global_position.z<10,"return from intermediate stop")
	for cabin in [transit.bus_node,transit.train_node]:
		_check(cabin.passengers.size()==6 and cabin.passengers.all(func(a): return a.is_visible_in_tree()),"occupants remain after exit")
	gs.pay_once("empty_test",gs.wallet_cents())
	transit.board_transit("bus",0)
	_check(not transit._buy(2) and not transit.riding,"insufficient cash")
	transit._finish(0)

	root_scene._enter("commute")
	_check(sm.read_payload(slot).world_state.stage=="commute" and sm.valid_checkpoint(slot),"commute checkpoint accepted")
	if _errors.is_empty():
		print("ISLA LIBRE UNLOCK & BUS/TRAIN TRANSIT TEST PASSED (all checks green)")
		quit(0)
	else:
		printerr("ISLA LIBRE TRANSIT TEST FAILED: ", _errors)
		quit(1)
