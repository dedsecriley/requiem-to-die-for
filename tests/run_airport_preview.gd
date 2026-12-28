extends SceneTree
## Run with -- --skip for the skip path or --write-movie for a real-time input trace.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var skip := "--skip" in OS.get_cmdline_user_args()
	change_scene_to_file("res://scenes/main/chapter_one.tscn")
	await scene_changed
	if skip:
		current_scene.skip_to_title_or_exit()
	else:
		while current_scene.current_sequence != 6:
			await process_frame
	await create_timer(2.5).timeout
	var confirm := InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	confirm.pressed = true
	Input.parse_input_event(confirm)
	for frame in range(120):
		await process_frame
		if current_scene and current_scene.name == "AirportPreview":
			break
	var preview := current_scene
	var director := root.get_node("CinematicDirector")
	var missions := root.get_node("MissionManager")
	if director.current_sequence_id != "airport_preview":
		quit(1)
		return
	if skip:
		director.skip_sequence()
	else:
		await director.sequence_finished
	await physics_frame
	if not preview.walking or not missions.active_mission_id.is_empty():
		push_error("Invalid airport handoff")
		quit(1)
		return
	Input.action_press("move_forward")
	for frame in range(240):
		await physics_frame
		if not preview.walking:
			break
	Input.action_release("move_forward")
	if preview.walking:
		push_error("Did not reach taxi")
		quit(1)
		return
	if skip:
		director.skip_sequence()
	else:
		await director.sequence_finished
	await create_timer(1.5).timeout
	print("Airport walk: ", missions.current_objective, " at ", preview._mission_scene.player.global_position)
	quit(0 if preview.finished else 1)
