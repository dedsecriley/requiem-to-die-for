extends SceneTree
## Use a disposable XDG_DATA_HOME. --capture requires a graphical renderer.
var args := OS.get_cmdline_user_args()
var director: Node
var game: Node
var stage := ""
var shot := ""
var frames := 0
var elapsed := 0
var worst := 0
var stage_frames := 0
var lines := {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	director = root.get_node("CinematicDirector")
	change_scene_to_file("res://scenes/main/chapter_one.tscn")
	await scene_changed
	if "--resume" not in args:
		if "--opening" in args:
			while current_scene.current_sequence != 6:
				await process_frame
		else:
			current_scene.skip_to_title_or_exit()
		await create_timer(2.5).timeout
		var confirm := InputEventJoypadButton.new()
		confirm.button_index = JOY_BUTTON_A
		confirm.pressed = true
		Input.parse_input_event(confirm)
	await scene_changed
	game = current_scene
	await process_frame
	var last := Time.get_ticks_usec()
	while not game.chapter_finished and frames < 36000:
		await process_frame
		var now := Time.get_ticks_usec()
		elapsed += now - last
		worst = maxi(worst,now-last)
		last = now
		frames += 1
		stage_frames += 1
		var current: String = game.stage if not game.stage.is_empty() else "airport"
		if current != stage:
			stage = current
			stage_frames = 0
			Input.action_release("move_forward")
			print("Stage ", stage)
			if "--replay" in args and stage in ["enter","clinic","beach","spare","work"]:
				var position: Vector3 = game.player.global_position
				var checkpoint: String = root.get_node("MissionManager").current_checkpoint
				game._replay_cut()
				director.skip_sequence()
				if game.stage != stage or game.player.global_position != position or root.get_node("MissionManager").current_checkpoint != checkpoint:
					push_error("Replay altered checkpoint at " + stage)
					quit(1)
					return
				print("Replayed ", game.last_cut)
			if "--stop=" + stage in args:
				quit()
				return
		if stage_frames > 1600 and not director.is_playing:
			push_error("Blocked at %s, position %s target %s" % [stage,game.player.global_position,game.target])
			quit(1)
			return
		if director.is_playing:
			var id: String = director.current_sequence.beats[director.current_beat_index].id
			var beat: Dictionary = director.current_sequence.beats[director.current_beat_index]
			if beat.has("dialogue_id"):
				lines[beat.dialogue_id] = true
			if shot != id:
				shot = id
				print("  ", id)
				if "--capture" in args:
					await _capture(stage + "-" + id)
			if "--skip" in args:
				director.skip_sequence()
			elif "--realtime" not in args:
				director._process(120.0)
		elif game.walking:
			if "--walk" in args:
				Input.action_press("move_forward")
			else:
				game.player.global_position = game.PICKUP
		elif stage == "choice":
			var choice := 2
			for i in 4:
				if "--choice=%d" % i in args:
					choice = i
			game._choose(choice)
		elif stage in ["road","return"]:
			if not game.sedan.global_position.is_finite():
				quit(1)
				return
			if "--drive" in args:
				if frames % 60 == 0:
					print("Car ",game.sedan.global_position, " wheels ",game.sedan.get_grounded_wheel_count())
				Input.action_release("move_forward" if stage == "return" else "move_backward")
				Input.action_press("move_backward" if stage == "return" else "move_forward")
			else:
				game.sedan.global_position = game.target
		elif game.TASKS.has(stage):
			Input.action_release("move_backward")
			if "--capture" in args and shot != stage:
				shot = stage
				await _capture(stage)
			if "--walk" in args:
				if not game._near(1.05):
					if stage_frames % 30 == 0:
						game.player.face_destination(game.target)
					Input.action_press("move_forward")
					continue
				Input.action_release("move_forward")
			else:
				game.player.global_position = game.target
			if stage not in ["rooms","hall","bedroom","exit","beach"]:
				var action := InputEventAction.new()
				action.action = "interact"
				action.pressed = true
				Input.parse_input_event(action)
			elif stage == "beach" and "--realtime" not in args:
				game.speech_time = 0
		else:
			break
	var state := root.get_node("GameState")
	print("Dialogue beats ",lines.size(), " + ",game.walk_line," beach lines")
	print("Frames ",frames," mean ms ",elapsed/1000.0/frames," max ms ",worst/1000.0)
	print("Balance ",state.business_state," flags ",state.story_flags)
	var all_lines: bool = "--skip" in args or "--resume" in args or lines.size() + game.walk_line == 70
	var completed: bool = game.chapter_finished and root.get_node("MissionManager").completed_missions.size() == 5
	var paid: bool = state.business_state.cash == 45 and state.business_state.contracts_completed == 1
	var ending: bool = state.get_flag("garage_incident") and state.get_flag("graviera_investigating")
	root.get_node("AudioManager").stop_all()
	await create_timer(0.35).timeout
	quit(0 if all_lines and completed and paid and ending else 1)


func _capture(id: String) -> void:
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/chapter-" + id + ".png")
