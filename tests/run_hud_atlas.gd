extends SceneTree
## Integration tests for the live Chapter I atlas. Use disposable XDG_DATA_HOME.
var failures := 0
var checks := 0
var captures := 0

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", description)

func frames(count: int) -> void:
	for i in count:
		await process_frame

func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame

func _run() -> void:
	var started := Time.get_ticks_msec()
	change_scene_to_file("res://scenes/main/chapter_one.tscn")
	await scene_changed
	current_scene.skip_to_title_or_exit()
	await create_timer(2.2).timeout
	var confirm := InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	confirm.pressed = true
	Input.parse_input_event(confirm)
	await scene_changed
	await frames(5)
	var game: Node = current_scene
	var hud: CanvasLayer = game.hud
	var nav: Control = hud.navigation
	var director := root.get_node("CinematicDirector")
	var gs := root.get_node("GameState")
	check(not nav.visible, "cinematic hides map")
	await key(KEY_M)
	check(not nav.expanded and not paused, "M cannot interrupt cinematic")
	director.skip_sequence()
	await frames(10)
	check(nav.visible, "minimap after cinematic skip")
	check(gs.get_flag("atlas_discovered_terminal"), "terminal discovered through player proximity")
	var mission: Dictionary = game._mission_scene.navigation_goal().duplicate()
	check(nav.catalog.find_poi("hospital", false).is_empty(), "chapter-only POI excluded from legacy")
	check(nav.catalog.find_poi("hospital", true).position == [46.0,155.5], "hospital exterior coordinate")
	check(nav.catalog.point(nav.catalog.find_poi("clinic", true), true) == Vector2(70,5), "chapter coordinates")
	await key(KEY_M)
	await frames(5)
	check(nav.expanded and paused and nav._atlas_panel.visible, "M opens interactive atlas and pauses simulation")
	check(not hud._obj_panel.visible and not hud._status_panel.visible, "full atlas replaces gameplay HUD")
	var position: Vector3 = game.player.global_position
	Input.action_press("move_forward")
	await frames(15)
	Input.action_release("move_forward")
	check(game.player.global_position == position, "movement suspended while world map is open")
	nav.select_region("town")
	check(nav.filtered_pois(true).size() == 5, "town regional filter")
	nav.select_region("flores")
	check(nav.filtered_pois(true).size() == 2, "calle flores regional filter")
	nav.select_region("town")
	nav.selected_category = "service"
	check(nav.filtered_pois(true).size() == 3, "category filter")
	nav.selected_category = "all"
	nav.select_region("all")
	nav.set_atlas_scope("island")
	check(not nav._viewing_island(),"island inaccessible before unlock")
	gs.unlock_isla_libre()
	nav.set_atlas_scope("island")
	check(nav._viewing_island() and nav._active_catalog().pois.size() == 16, "unified atlas switches to Isla Libre overview")
	nav.set_atlas_scope("town")
	check(not nav._viewing_island(), "unified atlas switches back to Puerto Solis")
	check(game.can_travel_to_region("isla_libre"), "in-world regional coach travel available on foot")
	var old_height: float = nav.atlas_height
	await key(KEY_EQUAL)
	check(nav.atlas_height < old_height, "keyboard zoom")
	var old_center: Vector2 = nav.atlas_center
	await key(KEY_D)
	check(nav.atlas_center.x > old_center.x, "keyboard pan")
	nav.recenter()
	check(nav.atlas_center.is_equal_approx(nav.live_position()), "recenter uses live position")
	nav.select_region("all")
	await frames(5)
	if nav.zoom > 0:
		var location := Vector2(35,5.4)
		check(nav.screen_to_world(nav._map(location)).is_equal_approx(location), "map projection roundtrip")
	check(nav.add_waypoint("home"), "valid stop added")
	check(not nav.add_waypoint("home"), "duplicate stop rejected")
	check(not nav.add_waypoint("unknown"), "unknown stop rejected")
	check(nav.add_waypoint("garage"), "second stop added")
	check(nav.waypoint_ids.size() == 2 and nav.planned_legs.size() == 2 and nav.planned_distance > 0.0, "two connected route legs and distance")
	check(game._mission_scene.navigation_goal() == mission, "planned route leaves mission objective unchanged")
	nav.remove_last_waypoint()
	check(nav.waypoint_ids.size() == 1, "remove last")
	nav.clear_waypoints()
	check(nav.waypoint_ids.is_empty() and nav.planned_legs.is_empty(), "clear route")
	check(nav.add_waypoint("home"), "optional route can be re-added")
	await key(KEY_ESCAPE)
	check(not paused and not nav.expanded and nav.visible, "Escape restores gameplay, not settings")
	check(nav.waypoint_ids.size() == 1, "optional route remains on minimap")
	await key(KEY_M)
	await key(KEY_H)
	check(not paused and not nav.visible and not nav.expanded, "H hides atlas and releases pause")
	await key(KEY_H)
	check(nav.visible, "H restores minimap")
	hud._on_health_changed(42, 80, 1)
	hud._on_stamina_changed(18, 60)
	check(hud._health_bar.max_value == 80 and hud._health_value.text.contains("42 / 80"), "live health max and value")
	check(hud._stamina_bar.max_value == 60 and hud._stamina_value.text.contains("18 / 60"), "live stamina max and value")
	# Journal routes must survive the pause overlay and keep the story goal intact.
	nav.clear_waypoints()
	hud._open_pause()
	hud.pause_menu.show_section("journal")
	await frames(3)
	var link: Button
	for button in hud.pause_menu.find_children("*","Button",true,false):
		if button.text.contains("Coastal zipline"):
			link = button
	check(is_instance_valid(link),"pause journal contains tower")
	if link:
		link.pressed.emit()
	await frames(3)
	check(paused and nav.expanded and nav.waypoint_ids==["coastal_zipline"],"pause link selects tower and stays paused")
	var tower = game._mission_scene.climb_tower
	var ladder = tower.get_node("LadderRoute")
	var foot: Vector3 = ladder.to_global(Vector3(0,0,ladder.stand_off))
	var tower_point: Vector2 = nav.catalog.point(nav.catalog.find_poi("coastal_zipline",true),true)
	check(tower_point.is_equal_approx(Vector2(foot.x,foot.z)),"zipline goal matches physical ladder approach")
	check(nav.first_distance>0 and nav.guidance().contains("zipline"),"distance and active destination")
	gs.set_mode(gs.PlayerMode.IN_VEHICLE)
	nav._update_plan(Vector2(0,118),true)
	check(nav.first_walk>30 and nav._route_label.text.contains("Walk"),"driving separates final walk to ladder")
	gs.set_mode(gs.PlayerMode.ON_FOOT)
	nav._update_plan(nav.live_position(),true)
	check(nav.add_waypoint("beach") and nav.navigate_to("beach") and nav.waypoint_ids==["beach","coastal_zipline"],"promote a queued stop without duplicates")
	check(game._mission_scene.navigation_goal()==mission,"scenic routing preserves mission")
	var straight: Dictionary = nav._town_walk(Vector2(0,55),Vector2(0,145),true)
	check(is_equal_approx(straight.distance,90.0),"clear path takes direct segment")
	var leg: Dictionary = nav._town_walk(Vector2(0,118),tower_point,true)
	check(leg.points.size()>1,"guardrail approach available")
	for i in range(1,leg.points.size()):
		check(nav.NavData._line_clear(leg.points[i-1],leg.points[i],nav._walk_boxes),"route clears mapped walls")
	nav.navigate_to("coastal_zipline")
	hud._close_map()
	check(paused and hud.pause_menu.visible,"close route returns to pause menu")
	hud._resume_pause()
	var tail_leg: Dictionary = nav._queued_legs["beach"]
	game.player.global_position = Vector3(-15,0.1,115)
	nav._process(0.1)
	check(nav._plan_origin.is_equal_approx(nav.live_position()) and nav.first_distance < 30,"reroute after detour")
	check(is_same(nav._queued_legs["beach"],tail_leg),"unchanged onward leg reused")
	game.player.global_position = foot
	nav._last_discovery = tower_point
	nav._process(0.1)
	check(nav.waypoint_ids==["beach"] and nav.guidance().contains("Arrived"),"stationary arrival advances only first stop")
	nav._process(3.0)
	check(nav.guidance().contains("Beach"),"next stop guidance resumes")
	nav.clear_waypoints()
	game.player.global_position = position
	hud.toggle_journal()
	await frames(2)
	check(hud._scenic_box.get_child_count()>=3,"gameplay journal lists scenery")
	hud._scenic_box.get_child(0).pressed.emit()
	check(nav.expanded and paused and not hud._journal_panel.visible,"journal opens route preview")
	nav.clear_waypoints()
	hud._close_map()
	var saved: Dictionary = gs.serialize()
	gs.set_flag("atlas_discovered_terminal", false)
	gs.deserialize(saved)
	check(gs.get_flag("atlas_discovered_terminal"), "discovery survives canonical save roundtrip")
	game._enter("therapy")
	await frames(5)
	check(not nav.visible and not nav.expanded and not paused, "cinematic transition leaves world unpaused and map hidden")
	director.skip_sequence()
	await frames(4)
	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	for i in 20:
		OS.delay_msec(10)
		await process_frame
	print("HUD atlas checks: ", checks - failures, "/", checks, " passed; elapsed ", Time.get_ticks_msec() - started, " ms")
	quit(1 if failures else 0)
