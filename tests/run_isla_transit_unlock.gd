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

	# 3. Complete Mission 1 -> Isla Libre unlocks with active Bus & Train transit
	gs.unlock_isla_libre()
	await process_frame
	nav._sync_scope_ui()
	_check(gs.is_isla_libre_unlocked(), "Isla Libre must unlock after Mission 1 completion")
	_check(nav._scope_island_btn.visible, "Atlas Isla Libre tab must appear after Mission 1")
	_check(bus_stop.visible and bus_stop.can_interact(), "Regional Bus stop must activate after Mission 1")
	_check(transit.visible and transit.bus_node != null and transit.train_node != null, "Active Bus & Train shuttles must be visible after Mission 1")
	_check(coast._isla_sign.visible and not coast._causeway_gate.visible, "ISLA LIBRE sign visible and causeway gate open after Mission 1")

	# 4. Verify Bus & Train shuttles actively animate along the route
	var bus_z0: float = transit.bus_node.position.z
	var train_z0: float = transit.train_node.position.z
	transit._process(1.5)
	_check(not is_equal_approx(transit.bus_node.position.z, bus_z0), "1976 Bus shuttle must actively move")
	_check(not is_equal_approx(transit.train_node.position.z, train_z0), "1976 Coastal Train must actively move")

	# 5. Board Train from Puerto Solís -> Isla Libre, then Bus from Isla Libre -> Puerto Solís
	var solis_train_stop: Node3D = transit.get_node("SolisTrainStop")
	world.player.global_position = solis_train_stop.global_position + Vector3(0.5, 0.0, 0.0)
	_check(solis_train_stop.can_interact(), "Player must be able to board 1976 Coastal Train at Puerto Solís")
	solis_train_stop.interact(world.player)
	_check(gs.active_region == "isla_libre" and world.player.global_position.z > 700.0, "Coastal Train must transport player to Isla Libre")

	var isla_bus_stop: Node3D = transit.get_node("IslaBusStop")
	world.player.global_position = isla_bus_stop.global_position + Vector3(0.5, 0.0, 0.0)
	_check(isla_bus_stop.can_interact(), "Player must be able to board 1976 Bus at Isla Libre")
	isla_bus_stop.interact(world.player)
	_check(gs.active_region == "puerto_solis" and world.player.global_position.z < 50.0, "Regional Bus must transport player back to Puerto Solís")

	if _errors.is_empty():
		print("ISLA LIBRE UNLOCK & BUS/TRAIN TRANSIT TEST PASSED (all checks green)")
		quit(0)
	else:
		printerr("ISLA LIBRE TRANSIT TEST FAILED: ", _errors)
		quit(1)
