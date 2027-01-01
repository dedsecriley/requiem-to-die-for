extends SceneTree
## Run in a disposable XDG_DATA_HOME with -- --resume.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var saves := root.get_node("SaveManager")
	var director := root.get_node("CinematicDirector")
	var missions := root.get_node("MissionManager")
	var slot := "chapter_one_preview"
	if "--resume" not in OS.get_cmdline_user_args() or saves.has_save(slot) or saves.has_save():
		push_error("Resume tests require a clean test profile and -- --resume")
		quit(1)
		return
	for stage in ["walk", "taxi"]:
		if not saves.save_game(slot, {"scene": stage}):
			quit(1)
			return
		if stage == "walk":
			change_scene_to_file("res://scenes/main/title_screen.tscn")
			await scene_changed
		else:
			if not saves.request_resume(slot):
				quit(1)
				return
			change_scene_to_file("res://scenes/main/chapter_play.tscn")
		await scene_changed
		await process_frame
		if current_scene.walking != (stage == "walk") or missions.current_checkpoint != "CH01_M01/" + stage:
			push_error("Incorrect checkpoint " + stage)
			quit(1)
			return
		if stage == "taxi":
			if director.current_sequence_id != "ch01_taxi":
				quit(1)
				return
			director.skip_sequence()
			if not current_scene.finished:
				quit(1)
				return
		if saves.has_save() or not missions.completed_missions.is_empty():
			quit(1)
			return
		print("Validated checkpoint ", stage)
	if director.is_playing:
		director.skip_sequence()
		await process_frame
	# Load a pre-interiors save, then repeat with a closed door and prepared meal.
	var old := {"stage":"oil","position":[10,0.1,143],"car":[0,0.45,141],"hour":12,"yaw":0}
	for upgraded in [false,true]:
		if upgraded:
			old.interiors = {"eat_home":true,"MateoDoor":false,"glasses":false}
		if not saves.save_game(slot,old):
			quit(1)
			return
		change_scene_to_file("res://scenes/main/chapter_play.tscn")
		await scene_changed
		await physics_frame
		var rooms = current_scene.interiors
		if rooms.food.eat_home.visible != upgraded or rooms.doors.MateoDoor.is_open == upgraded or current_scene.stage!="oil":
			push_error("Interior resume mismatch")
			quit(1)
			return
		print("Restored room checkpoint, upgraded ",upgraded)
	# Release the scene before giving the real-time audio mixer a chance to drain.
	root.get_node("AudioManager").stop_all()
	if current_scene:
		current_scene.queue_free()
	for _step in 25:
		OS.delay_msec(10)
		await process_frame
	quit(0)
