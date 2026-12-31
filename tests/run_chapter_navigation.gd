extends SceneTree
## Focused Chapter I navigation verification: airport, bungalow, clinic, garage,
## off-screen direction markers, quiet cinematics, skip/reload prompt clearing,
## and readability at 1280x720 and 1920x1080.
## Run under a disposable XDG_DATA_HOME. Pass -- --capture for graphical PNGs.

const NavData := preload("res://scripts/ui/navigation_data.gd")
var args := OS.get_cmdline_user_args()
var failures := 0
var captures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func check(ok: bool, info: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", info)


func check_route_clear(points: Array, obstacle: Rect2, label: String) -> void:
	var corners := [obstacle.position, Vector2(obstacle.end.x, obstacle.position.y),
		obstacle.end, Vector2(obstacle.position.x, obstacle.end.y)]
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var crosses := obstacle.has_point(a) or obstacle.has_point(b)
		for side in range(corners.size()):
			if Geometry2D.segment_intersects_segment(a, b, corners[side], corners[(side + 1) % corners.size()]) != null:
				crosses = true
		check(not crosses, "%s segment %d crosses %s: %s to %s" % [label, i, obstacle, a, b])


func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame


func wait_frames(n: int = 4) -> void:
	for i in n:
		await process_frame


func capture(label: String) -> void:
	if "--capture" not in args:
		return
	await wait_frames(6)
	await RenderingServer.frame_post_draw
	var path := "res://build/chnav-" + label + ".png"
	check(root.get_texture().get_image().save_png(path) == OK, "capture " + label)
	captures.append(path)


func _run() -> void:
	var saves := root.get_node("SaveManager")
	if saves.has_save("chapter_one_preview"):
		printerr("Use a fresh XDG_DATA_HOME for this test")
		quit(1)
		return

	# 1. Pure route & doorway solver checks
	var bungalow_approach := NavData.compute_route(Vector2(40.0, 20.6), Vector2(35.0, 4.6))
	check(bungalow_approach.doorway_label == "Front door", "bungalow approach highlights Front door: " + str(bungalow_approach))
	check(bungalow_approach.points.size() >= 3, "bungalow approach routes along walkway")

	var bungalow_kitchen := NavData.compute_route(Vector2(33.4, 2.6), Vector2(30.0, -2.0))
	check(bungalow_kitchen.doorway_label == "Kitchen opening", "living->kitchen routes through Kitchen opening: " + str(bungalow_kitchen))

	var bungalow_bedroom := NavData.compute_route(Vector2(33.5, 0.8), Vector2(39.4, -1.6))
	check(bungalow_bedroom.doorway_label == "Bedroom opening", "living->bedroom routes through Bedroom opening: " + str(bungalow_bedroom))

	var clinic_entry := NavData.compute_route(Vector2(66.0, 11.0), Vector2(70.0, 0.0))
	check(clinic_entry.doorway_label == "Clinic doorway", "clinic approach highlights Clinic doorway: " + str(clinic_entry))

	var clinic_exit := NavData.compute_route(Vector2(69.0, 1.7), Vector2(70.0, 5.0))
	check(clinic_exit.doorway_label == "Clinic doorway", "clinic exit highlights Clinic doorway: " + str(clinic_exit))

	var garage_north := NavData.compute_route(Vector2(10.0, 143.0), Vector2(15.6, 141.0))
	check(garage_north.doorway_label == "North bay", "garage oil routes through North bay: " + str(garage_north))

	var garage_south := NavData.compute_route(Vector2(10.0, 148.5), Vector2(16.8, 146.8))
	check(garage_south.doorway_label == "South bay", "garage truck from south routes through South bay: " + str(garage_south))

	# Verify A* obstacle avoidance around bungalow kitchen divider wall and garage center pier
	var kitchen_avoid := NavData.compute_route(Vector2(34.0, -2.5), Vector2(30.0, -2.5))
	check(kitchen_avoid.points.size() >= 3, "A* routes around bungalow kitchen divider wall: " + str(kitchen_avoid))
	var crossed_wall := false
	for i in range(kitchen_avoid.points.size() - 1):
		var a: Vector2 = kitchen_avoid.points[i]
		var b: Vector2 = kitchen_avoid.points[i + 1]
		if (a.x > 32.0 and b.x < 32.0) or (a.x < 32.0 and b.x > 32.0):
			var t := (32.0 - a.x) / (b.x - a.x)
			var z_at_wall := lerpf(a.y, b.y, t)
			if z_at_wall < -0.2:
				crossed_wall = true
	check(not crossed_wall, "A* kitchen path must NOT cross solid divider wall (z < -0.2): " + str(kitchen_avoid.points))

	var pier := Rect2(13.43, 144.75, 0.44, 0.5).grow(0.35)
	var pier_start := Vector2(13.0, 145.0)
	var pier_goal := Vector2(14.3, 145.0)
	var pier_route := NavData.compute_route(pier_start, pier_goal, true)
	check(pier_route.points.size() >= 3 and pier_route.points.front() == pier_start
		and pier_route.points.back() == pier_goal, "garage pier has a detour between the exact endpoints")
	check_route_clear(pier_route.points, pier, "garage pier detour")

	var truck := Rect2(14.3, 145.85, 5.0, 1.9).grow(0.35)
	check(garage_south.points.size() >= 2 and garage_south.points.back().distance_to(Vector2(16.8, 146.8)) < 1.5,
		"truck destination resolves to a nearby standing position")
	check_route_clear(garage_south.points, truck, "truck approach")

	var hospital := Rect2(41.0, 158.5, 10.0, 9.0).grow(0.35)
	var cross_town := NavData.compute_route(Vector2(0.0, 100.0), Vector2(55.0, 163.0), true)
	check(cross_town.points.size() >= 3, "cross-town route detours around the hospital")
	check_route_clear(cross_town.points, hospital, "cross-town hospital detour")

	var ward_approach := Vector2(46.0, 155.5)
	var ward_interior := Vector2(46.0, 163.0)
	var chapter_ward := NavData.compute_route(ward_approach, ward_interior, true)
	var legacy_ward := NavData.compute_route(ward_approach, ward_interior, false)
	check(chapter_ward.points.is_empty() and chapter_ward.turn_hint.is_empty()
		and chapter_ward.doorway_label.is_empty() and not chapter_ward.next_waypoint.is_finite(),
		"closed hospital suppresses route and guidance")
	check(legacy_ward.points.size() == 2 and legacy_ward.points.back() == ward_interior,
		"legacy routes through the absent hospital without reusing the Chapter I cache entry")
	check(NavData.compute_route(ward_approach, ward_interior, true).points.is_empty(),
		"Chapter I does not reuse the legacy route")

	# 2. Launch Chapter I via real launcher
	var director := root.get_node("CinematicDirector")
	change_scene_to_file("res://scenes/main/chapter_one.tscn")
	await scene_changed
	current_scene.skip_to_title_or_exit()
	await create_timer(2.2).timeout
	var confirm := InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	confirm.pressed = true
	Input.parse_input_event(confirm)
	await scene_changed
	var game: Node = current_scene
	var nav: Control = game.hud.navigation
	await wait_frames(4)

	# Quiet HUD during arrival cinematic
	game.hud.show_interaction_prompt("STALE PROMPT TEST")
	check(not game.hud._prompt_label.visible, "prompt suppressed during cinematic")
	check(not nav.visible, "nav hidden during arrival cinematic")

	# Skip arrival -> airport taxi walk
	director.skip_sequence()
	await wait_frames(5)
	check(nav.visible, "nav visible after skipping arrival")
	check(not game.hud._prompt_label.visible, "no stale prompt after skip")
	var airport_route := NavData.compute_route(Vector2(game.player.global_position.x, game.player.global_position.z), Vector2(game.PICKUP.x, game.PICKUP.z))
	check(airport_route.has("turn_hint"), "airport route computed")
	await capture("airport-720")

	# Both the campaign and player listen for R. Confirm the campaign does
	# not steal reloads, including a full magazine and a repeated key press.
	var previous_cut: String = game.last_cut
	game.last_cut = "airport_preview"
	var arsenal: RefCounted = game.player.weapons
	arsenal.select_slot(5)
	var held: Dictionary = arsenal.equipped()
	var inventory: Dictionary = arsenal.inventories[held.id]
	await key(KEY_R)
	check(not director.is_playing and arsenal.reload_remaining == 0,"full magazine cannot launch replay")
	inventory.ammo -= 1
	await key(KEY_R)
	check(not director.is_playing and arsenal.reload_remaining > 0,"R reaches reload during chapter")
	await key(KEY_R)
	check(not director.is_playing and arsenal.reload_remaining > 0,"R during reload cannot replay")
	await key(KEY_X)
	check(arsenal.index == 0,"holster restores on-foot replay context")
	game.last_cut = previous_cut

	# Off-screen marker check at airport (requires graphical _draw)
	game.player.face_destination(Vector3(-12.0, 0.0, 0.0))
	await wait_frames(5)
	if "--capture" in args:
		check(nav.last_pin_state.get("offscreen", false), "offscreen marker flagged offscreen")
		check("E" in str(nav.last_pin_state.get("caption", "")) or "N" in str(nav.last_pin_state.get("caption", "")) or "S" in str(nav.last_pin_state.get("caption", "")), "offscreen marker includes cardinal direction")
	await capture("airport-behind-720")

	# Expanded map at 1280x720
	await key(KEY_M)
	check(nav.expanded, "M opens expanded map")
	await capture("map-720")
	await key(KEY_M)

	# Bungalow: street approach -> front door -> interior
	game._enter("street")
	await wait_frames(6)
	check(nav.visible, "nav visible at bungalow street")
	check(nav.last_route.get("doorway_label", "") == "", "street target is outside doorway")
	await capture("bungalow-street-720")

	game._enter("enter")
	await wait_frames(6)
	var enter_route := NavData.compute_route(Vector2(game.player.global_position.x, game.player.global_position.z), Vector2(game.target.x, game.target.z))
	check(enter_route.get("doorway_label", "") == "Front door", "bungalow enter highlights Front door")
	await capture("bungalow-door-720")

	game._enter("rooms")
	await wait_frames(6)
	check(nav.visible, "nav visible inside bungalow")
	await capture("bungalow-interior-720")

	# Clinic: approach & exit
	game._enter("clinic")
	await wait_frames(3)
	check(game.player.global_position.x < 45, "wake inside bungalow")
	check(game.target == game.MORNING[0][0],"bed first")
	game.morning_step = game.MORNING.size()
	game.player.global_position = Vector3(66,0.1,11)
	await wait_frames(6)
	var clinic_route := NavData.compute_route(Vector2(game.player.global_position.x, game.player.global_position.z), Vector2(game.target.x, game.target.z))
	check(clinic_route.get("doorway_label", "") == "Clinic doorway", "clinic stage highlights Clinic doorway")
	await capture("clinic-720")

	game._enter("exit")
	await wait_frames(6)
	var exit_route := NavData.compute_route(Vector2(game.player.global_position.x, game.player.global_position.z), Vector2(game.target.x, game.target.z))
	check(exit_route.get("doorway_label", "") == "Clinic doorway", "clinic exit highlights Clinic doorway")
	await capture("clinic-exit-720")

	# Garage: north bay oil change & south bay inspection & expanded map
	game.player.global_position = Vector3(10.0, 0.05, 143.0)
	game._enter("oil")
	await wait_frames(6)
	var oil_route := NavData.compute_route(Vector2(game.player.global_position.x, game.player.global_position.z), Vector2(game.target.x, game.target.z))
	check(oil_route.get("doorway_label", "") == "North bay", "garage oil highlights North bay")
	await capture("garage-oil-720")

	game._enter("inspect")
	await wait_frames(6)
	check(nav.visible, "nav visible at garage inspect")
	await capture("garage-inspect-720")

	await key(KEY_M)
	await capture("garage-map-720")
	await key(KEY_M)

	# Test quiet HUD during cinematic + skip back to gameplay + no stale prompt
	game.hud.show_interaction_prompt("[E] Stale prompt")
	game._enter("therapy")
	await wait_frames(4)
	check(not nav.visible, "nav hidden during therapy cinematic")
	check(not game.hud._prompt_label.visible, "prompt hidden during therapy cinematic")
	director.skip_sequence()
	await wait_frames(4)
	check(not game.hud._prompt_label.visible, "no stale prompt after skipping therapy")

	# Verify readability at current window size (test at 1920x1080 with --resolution 1920x1080)
	game.player.global_position = Vector3(38.5, 0.05, 19.0)
	game._enter("enter")
	await wait_frames(6)
	if "--capture" in args and nav.size.y >= 1000.0:
		check(nav.ui_scale > 1.3, "ui_scale increases for 1080p: " + str(nav.ui_scale))
	await capture("bungalow-door-1080")
	await key(KEY_M)
	await capture("map-1080")
	await key(KEY_M)

	# Reload check: save at garage oil and reload with --resume semantics
	game.player.global_position = Vector3(10.0, 0.05, 143.0)
	game._enter("oil")
	await wait_frames(3)
	var saved: Dictionary = saves.load_game("chapter_one_preview")
	check(saved.get("stage", "") == "oil", "checkpoint saved at oil")
	game.saved_chapter = saved
	game.hud.show_interaction_prompt("[E] Stale before reload")
	game._enter(saved.stage, true)
	await wait_frames(5)
	var reload_route := NavData.compute_route(Vector2(game.player.global_position.x, game.player.global_position.z), Vector2(game.target.x, game.target.z))
	check(nav.visible and reload_route.get("doorway_label", "") == "North bay", "reloaded oil restores North bay route")
	check(not game.hud._prompt_label.visible, "no stale prompt after reload")

	if "--capture" in args:
		game.player.global_position = Vector3(ward_approach.x, 0.05, ward_approach.y)
		game._mission_scene.chapter_goal = {
			"point": Vector3(ward_interior.x, 0.05, ward_interior.y), "label": "Hospital"
		}
		await capture("hospital-no-route")
		check(nav.last_route.has("points") and nav.last_route.points.is_empty(),
			"Chapter I map suppresses the hospital route")
		check("Hospital" in str(nav.last_pin_state.get("caption", "")),
			"map keeps the destination pin when no route exists")

	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	# Fixed-FPS frames advance faster than the audio mixer. Let it release stopped streams.
	for _step in 20:
		OS.delay_msec(10)
		await process_frame
	print("Chapter navigation failures: ", failures, " captures: ", captures.size())
	quit(1 if failures else 0)
