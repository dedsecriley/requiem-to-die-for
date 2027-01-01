extends SceneTree
const Roads := preload("res://scripts/ui/road_network.gd")
const Notes := preload("res://scripts/ui/atlas_notes.gd")
const Geo := preload("res://scripts/world/island_geography.gd")
const Terrain := preload("res://scripts/world/island_terrain.gd")
var failures := 0
var checks := 0
func _init() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",label)
func frames(n: int) -> void:
	for i in n: await process_frame

func _run() -> void:
	var road := Roads.new([[0,0],[0,100],[100,100],[350,350],[400,350]],[[0,1],[1,2],[3,4]],22)
	var r: Dictionary = road.route(Vector2(4,20),Vector2(60,104))
	check(is_equal_approx(r.distance,140.0),"road route turns through junction, not diagonal")
	check(is_equal_approx(r.access_distance,8.0),"off-road approach separate")
	check(is_equal_approx(road.route(Vector2(0,20),Vector2(0,40)).distance,20.0),"same segment shortcut")
	check(road.route(Vector2(90,0),Vector2(60,100)).points.is_empty(),"remote access rejected")
	check(road.route(Vector2(0,20),Vector2(360,350)).points.is_empty(),"disconnected roads rejected")
	var notes := Notes.new("test_notebook")
	notes.reveal(Vector2(-1,-1),128)
	check(notes.tiles.size() == 5 and notes.tiles.has("-1:-1"),"negative world tile indexing")
	var ids: Array[String] = ["pin:5:6","island_station"]
	notes.set_route(ids)
	var reloaded := Notes.new("test_notebook")
	check(reloaded.route == ids and reloaded.tiles == notes.tiles,"atomic notebook roundtrip")
	var gs := root.get_node("GameState")
	var old: Dictionary = gs.serialize()
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	await frames(30)
	var island: Node = current_scene
	var nav: Control = island.hud.navigation
	check(nav.visible and nav.map_profile == "island","island gameplay HUD bound")
	check(island.catalog.pois.size() == 16,"16 landmarks catalogued")
	check(nav.notes.discovered.has("island_station"),"starting stop discovered")
	check(nav.notes.tiles.size() >= 5,"live fog reveal")
	check(island.terrain.chunks.size() <= 34 and island.terrain.chunks.size() > 0,"bounded active terrain chunks")
	check(island.player.is_on_floor(),"player grounded on streamed collision")
	check(island.mateo_car.get_grounded_wheel_count() >= 2,"sedan grounded")
	check(nav.add_custom_pin(Vector2(200,100)),"valid custom pin")
	check(not nav.add_custom_pin(Vector2(1450,980)),"water pin rejected")
	check(nav.planned_legs.size() == 1 and nav.planned_distance > 0,"island route planned")
	check(not nav._plan_driving and nav._route_label.text.contains("cross-country"),"foot estimate distinguished")
	island.player.position = island.mateo_car.to_global(Vector3(-1.7,0.2,0))
	island.mateo_car.board(island.player)
	check(island.player.boarding,"entry locks movement")
	for _i in 240:
		if not island.player.boarding and not island.mateo_car.transitioning: break
		await physics_frame
	await frames(3)
	check(nav._plan_driving and nav._route_label.text.contains("road +"),"vehicle mode selects road graph")
	island.mateo_car.disembark()
	check(island.player.boarding or island.mateo_car.transitioning,"exit animation")
	for _i in 240:
		if not island.player.boarding and not island.mateo_car.transitioning: break
		await physics_frame
	check(not island.player.boarding,"exit releases controls")
	await frames(8)
	check(not nav._plan_driving,"exit vehicle restores foot estimate")
	# Return to designated stop after verifying actual vehicle entry and exit.
	island.player.global_position = island._ground(Vector2(9,89),0.1)
	island.player.velocity = Vector3.ZERO
	await frames(6)
	nav.clear_waypoints()
	check(nav.add_waypoint("island_east_stop"),"add travel stop")
	check(not island.can_travel_to("island_east_stop",nav.notes.discovered),"undiscovered travel blocked")
	nav.notes.discovered["island_east_stop"] = true
	check(island.can_travel_to("island_east_stop",nav.notes.discovered),"discovered stops allow coach")
	var car_before: Vector3 = island.mateo_car.global_position
	var time_before: float = root.get_node("TimeWeatherManager").time_of_day_hours
	island.hud._open_map()
	await frames(5)
	check(not nav._travel_button.disabled, "coach action enabled at visited stop")
	nav._travel_button.pressed.emit()
	await frames(5)
	check(not nav.expanded and not paused, "coach action closes map and restores pause")
	await frames(20)
	check(island.player.global_position.distance_to(island._ground(Vector2(629,189))) < 3,"arrival at mapped stop")
	check(island.mateo_car.global_position.distance_to(car_before) < 3,"parked vehicle stays behind")
	check(root.get_node("TimeWeatherManager").time_of_day_hours > time_before,"coach advances game clock")
	check(nav.waypoint_ids.is_empty(),"arrival consumes first route stop")
	check(island.terrain.chunks.size() <= 34,"streaming bounded after travel")
	check(island.player.is_on_floor(),"arrival collision loaded")
	await frames(30)
	check(island.get_node("island_east_stop").visible,"local resident active")
	check(not island.get_node("island_market").visible,"far resident sleeps")
	gs.set_mode(gs.PlayerMode.IN_VEHICLE)
	check(not island.can_travel_to("island_station",nav.notes.discovered),"coach unavailable in car")
	gs.set_mode(gs.PlayerMode.ON_FOOT)
	island.hud._open_map()
	await frames(5)
	check(nav.expanded and paused,"expanded island map pauses game")
	check(nav._atlas_panel.get_global_rect().end.x <= root.get_visible_rect().end.x+1,"atlas panel stays inside viewport")
	island.hud._close_map()
	check(not paused,"close map restores pause")
	check(gs.get_flag("CH01_COMPLETE") == old.story_flags.get("CH01_COMPLETE",false),"exploration leaves campaign story flags alone")
	check(nav.add_waypoint("island_south_stop"),"route before leaving")
	var persisted := Notes.new("island")
	check(persisted.route == nav.waypoint_ids and persisted.tiles == nav.notes.tiles,"live map journal saved")
	island.player.position = Vector3(1440,-0.8,0)
	island.player.velocity = Vector3.ZERO
	await frames(70)
	check(island.player.position.x>1400 and absf(island.player.position.y+0.95)<0.3,"buoyancy at coast")
	check(island.player.rig.field_pose.swimming,"stroke pose")
	island.return_to_title()
	await scene_changed
	await frames(5)
	check(gs.serialize() == old, "campaign state restored on return to title")
	current_scene.open_main_menu()
	current_scene.launch_island()
	await scene_changed
	await frames(6)
	check(current_scene.scene_file_path.ends_with("island_exploration.tscn"),"title shortcut enters island")
	check(current_scene.hud.navigation.waypoint_ids.has("island_south_stop"),"notebook reloaded")
	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	await frames(15)
	print("Island atlas checks: ", checks-failures,"/",checks," passed")
	quit(1 if failures else 0)
