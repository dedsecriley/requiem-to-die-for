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

	root.get_node("AudioManager").stop_all()
	# Fixed-FPS frames advance faster than the audio mixer. Let it release stopped streams.
	for _step in 20:
		OS.delay_msec(10)
		await process_frame
	print("Chapter navigation failures: ", failures, " captures: ", captures.size())
	quit(1 if failures else 0)
