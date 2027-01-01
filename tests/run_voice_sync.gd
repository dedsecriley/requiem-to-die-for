extends SceneTree
## Use a disposable XDG_DATA_HOME. Pass --capture for a rendered taxi frame.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	create_timer(45.0).timeout.connect(quit.bind(1))
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	await process_frame
	var director := root.get_node("CinematicDirector")
	var dialogue := root.get_node("DialogueManager")
	var audio := root.get_node("AudioManager")
	var game := current_scene
	director.skip_sequence()
	var rosa: Node = game._mission_scene.get_node("npc_dona_rosa")
	assert(rosa in game.player._interactables)
	assert(dialogue.mouth_cues.size() == 271)
	game._start_taxi()
	var face: Node = director._actor_registry.char_taxi_driver._facial_ctrl
	assert(face._recording == audio.voice_serial)
	assert(face.recorded_shape(0.0) == face.MOUTH_SHAPES.X)
	assert(face.recorded_shape(0.04) == face.MOUTH_SHAPES.C)
	var jaw: int = face.head_mesh.find_blend_shape_by_name("JawOpen")
	var peak := 0.0
	var captured := false
	var frames := 0
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 1100:
		await process_frame
		frames += 1
		peak = maxf(peak, face.head_mesh.get_blend_shape_value(jaw))
		if not captured and peak > 0.1 and "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.tools_cache/lip-taxi.png")
			captured = true
	assert(peak > 0.1)
	assert(face.head_mesh.get_blend_shape_value(jaw) < 0.03)
	var curb_serial: int = audio.voice_serial
	director.skip_sequence()
	assert(director.current_sequence_id == "chapter_ride")
	assert(audio.voice_serial > curb_serial)
	assert(audio._voice_player.stream.resource_path == dialogue.get_line("m1_ride_01").audio_resource)
	director.skip_sequence()
	assert(not audio._voice_player.playing)
	# The first visit offers the produce favor before regular market dialogue.
	root.get_node("GameState").processed_morality_events["favor_dona_rosa_produce_01"] = true
	game.player.global_position = rosa.global_position + Vector3.FORWARD
	assert(rosa.can_interact())
	rosa.interact(game.player)
	assert(rosa.rig._facial_ctrl._recording == audio.voice_serial)
	var serial: int = audio.voice_serial
	var duration: float = audio.voice_length()
	await create_timer(duration + 0.4).timeout
	assert(audio.voice_serial > serial and game.player.rig._facial_ctrl._recording == audio.voice_serial)
	dialogue.clear_subtitle()
	await process_frame
	await process_frame
	assert(not game.player.rig._facial_ctrl._speaking)
	game._enter("complete")
	var count := 0
	for id in dialogue.mouth_cues:
		var line: Dictionary = dialogue.get_line(id)
		var actor: Node = rosa.rig if id.begins_with("amb_rosa") and not id.ends_with("_reply") else director._actor_registry[line.character_id]
		assert(actor._facial_ctrl.head_mesh.find_blend_shape_by_name("JawOpen") >= 0)
		var stream: AudioStream = load(line.audio_resource)
		var previous := -1
		for cue in dialogue.mouth_cues[id]:
			assert(cue[0] > previous and cue[0] < stream.get_length() * 1000)
			previous = int(cue[0])
			count += 1
	var exchanges := 0
	for pool in dialogue._ambient_pools.values():
		if not pool.pool_id.begins_with("city_"):
			continue
		var npc = game._mission_scene.get_node("city_receptionist" if pool.pool_id == "city_receptionist" else pool.character_id)
		var id: String = pool.lines[0].dialogue_id
		game.player.global_position = npc.global_position + (Vector3.ZERO if pool.pool_id == "city_receptionist" else Vector3.FORWARD)
		game.player._update_nearest_interactable()
		assert(game.player._nearest_interactable == npc, id)
		npc.interact(game.player)
		assert(audio._voice_player.stream.resource_path == dialogue.get_line(id).audio_resource, id)
		assert(npc.rig._facial_ctrl._recording == audio.voice_serial, id)
		audio._voice_player.stop()
		game.hud._reply()
		assert(audio._voice_player.stream.resource_path == dialogue.get_line(id + "_reply").audio_resource, id)
		assert(game.player.rig._facial_ctrl._recording == audio.voice_serial, id)
		game.hud._end_exchange()
		assert(not audio.is_voice_playing())
		exchanges += 1
	assert(exchanges == 14)
	print("Voice sync passed, cues ", count, " jaw peak ", peak, " frames in 1.1s ", frames)
	quit()
