extends SceneTree
## Run with an isolated XDG_DATA_HOME to protect the review checkpoint.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var saves := root.get_node("SaveManager")
	if saves.has_save("chapter_one_preview"):
		printerr("Use a fresh test profile")
		quit(1)
		return
	change_scene_to_file("res://scenes/main/airport_preview.tscn")
	await scene_changed
	var preview := current_scene
	var director := root.get_node("CinematicDirector")
	var audio := root.get_node("AudioManager")
	var bed: AudioStreamPlayer = audio._ambience_player
	await process_frame
	if not bed.playing or bed.stream.loop_mode != AudioStreamWAV.LOOP_FORWARD or not preview.aircraft.playing:
		printerr("Airport ambience or aircraft missing")
		quit(1)
		return
	var rig = preview._mission_scene.wilhelm_rig
	# The flight now precedes the terminal walk.
	while director.is_playing and preview.flight_beat.get("id") != "terminal_exit":
		director._process(director._beat_duration + 0.01)
	director._process(1.8)
	preview._arrival_motion()
	if not (rig.global_position.z > -1.4 and rig.global_position.z < -0.9):
		printerr("Terminal walk did not advance")
		quit(1)
		return
	director._process(1.85)
	preview._arrival_motion()
	if not is_equal_approx(rig.global_position.z, 0.5) or rig._anim_player.speed_scale <= 0:
		printerr("Terminal walk did not settle into idle")
		quit(1)
		return
	director.skip_sequence()
	if preview.aircraft.playing or not bed.playing or not preview.walking:
		printerr("Arrival skip left a stale cue")
		quit(1)
		return
	var market = preview._mission_scene.get_node("Neighborhood/MarketAmbience")
	if not market.playing or market.stream.loop_mode != AudioStreamWAV.LOOP_FORWARD:
		printerr("Market ambience missing")
		quit(1)
		return
	var walk_level := bed.volume_db
	preview._start_taxi()
	if bed.volume_db >= walk_level or not audio._voice_player.playing:
		printerr("Taxi dialogue mix failed")
		quit(1)
		return
	director.skip_sequence()
	if audio._voice_player.playing or bed.volume_db != walk_level:
		printerr("Taxi skip failed to restore ambience")
		quit(1)
		return
	print("Airport audio checks passed")
	root.get_node("AudioManager").stop_tree_audio()
	current_scene.queue_free()
	for _step in 30:
		OS.delay_msec(10)
		await process_frame
	quit(0)
