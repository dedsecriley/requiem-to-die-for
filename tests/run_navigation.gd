extends SceneTree
## Run under an isolated XDG_DATA_HOME. Optional -- --capture writes review stills.

var failures := 0

func _init() -> void:
	call_deferred("_run")


func check(ok: bool, info: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", info)


func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame


func capture(label: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		return
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/nav-" + label + ".png") == OK, label)


func _run() -> void:
	var saves := root.get_node("SaveManager")
	if saves.has_save("chapter_one_preview") or saves.has_save():
		printerr("Use a fresh XDG_DATA_HOME for this test")
		quit(1)
		return
	change_scene_to_file("res://scenes/main/airport_preview.tscn")
	await scene_changed
	var director := root.get_node("CinematicDirector")
	var world: Node = current_scene._mission_scene
	var nav: Control = current_scene.hud.navigation
	check(not nav.visible, "hidden during arrival")
	await capture("terminal")
	director.skip_sequence()
	await process_frame
	check(nav.visible and world.navigation_goal().point == current_scene.PICKUP, "taxi blip")
	await capture("taxi")
	await key(KEY_M)
	check(nav.expanded, "map key")
	await capture("map")
	await key(KEY_H)
	check(not nav.visible and not nav.expanded, "minimal HUD")
	await key(KEY_H)
	world.player.face_destination(Vector3(-10,0,0))
	await capture("behind")
	current_scene._start_taxi()
	check(not nav.visible and world.navigation_goal().is_empty(), "taxi dialogue clears pin")
	director.skip_sequence()
	check(world.navigation_goal().is_empty(), "no stale taxi")
	change_scene_to_file("res://scenes/main/main.tscn")
	await scene_changed
	current_scene.hud.dismiss_intro()
	current_scene.save_slot = "nav_test"
	world = current_scene._mission_scene
	current_scene._on_start_mission_01()
	director.skip_sequence()
	director.skip_sequence()
	check(world.navigation_goal().point == world.mateo_car.global_position, "sedan")
	await capture("sedan")
	world.mateo_car.interact(world.player)
	check(world.navigation_goal().point == world.VIEWPOINT, "viewpoint")
	await capture("drive")
	await key(KEY_M)
	await capture("route")
	await key(KEY_M)
	world.mateo_car.exit_vehicle()
	check(world.navigation_goal().point == world.mateo_car.global_position, "exit redirects")
	current_scene._begin_epilogue()
	director.skip_sequence()
	current_scene.hud._completion.next.pressed.emit()
	director.skip_sequence()
	for station in [world._truck_station, world._parts_station, world._truck_station]:
		current_scene._on_continue_saved()
		check(world.navigation_goal().point == station.global_position, "restore station")
		await capture(str(root.get_node("MissionManager").current_checkpoint))
		station.interact(world.player)
	check(not current_scene.hud.navigation.visible, "hidden during ending")
	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	# Fixed-FPS frames advance faster than the audio mixer. Let it release stopped streams.
	for _step in 20:
		OS.delay_msec(10)
		await process_frame
	print("Navigation failures: ", failures)
	quit(1 if failures else 0)
