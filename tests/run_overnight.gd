extends SceneTree

var failures := 0
var checks := 0

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func _run() -> void:
	var state = root.get_node("GameState")
	var hp = root.get_node("HealthSystem")
	state.set_mode(state.PlayerMode.ON_FOOT)
	var player = load("res://scripts/character/player_controller.gd").new()
	var npc = load("res://scripts/npc/ambient_npc.gd").new()
	npc.npc_id = "npc_neighbor_01"
	root.add_child(player)
	root.add_child(npc)
	player.register_interactable(npc)
	player.refresh_interaction_prompt()
	for key in [KEY_B, KEY_B, KEY_T, KEY_B]:
		var event := InputEventKey.new()
		event.pressed = true
		event.keycode = key
		player._unhandled_input(event)
	check(state.get_flag("practice_best", 0) == 3, "practice best")
	check(hp.stamina == 88.0 and not state.combat_authorized, "stamina and authorization")
	player._practice_step(KEY_B)
	player._practice_step(KEY_T)
	check(player._window == 0 and hp.stamina == 88.0, "miss cancels")
	player._practice_step(KEY_B)
	state.deserialize(state.serialize())
	check(player._window == 0 and state.get_flag("practice_best") == 3, "restore")
	player._practice_step(KEY_B)
	state.set_mode(state.PlayerMode.MENU)
	check(player._window == 0, "mode exit")
	var settings = root.get_node("AccessibilityManager")
	player._impact_left = 0.18
	player._step_impact(0.09)
	check(player.player_camera.v_offset < 0, "impact dip")
	settings.reduced_motion = true
	player._step_impact(0.01)
	check(player.fp_camera.v_offset == 0, "reduced motion")
	settings.reduced_motion = false
	player._step_impact(0.2)
	check(player.player_camera.v_offset == 0, "camera reset")
	var dialogue = root.get_node("DialogueManager")
	for t in [0, 1, 20, 21]:
		check(dialogue.neighbor_aside(npc.npc_id, t).is_empty(), "streak window")
	check(dialogue.neighbor_aside(npc.npc_id, 22).get("emotion") == "weary", "third greeting")
	dialogue._reset_greetings()
	for t in [30, 31, 32]:
		check(dialogue.neighbor_aside(npc.npc_id, t).is_empty(), "one aside per neighbor")
	state.set_mode(state.PlayerMode.ON_FOOT)
	player._observe_idle(21.0)
	player._observe_idle(25.0)
	check(state.get_flag("long_wait_npc_neighbor_01") == 1, "one wait per stop")
	player.velocity = Vector3.RIGHT
	player._observe_idle(0.1)
	player.velocity = Vector3.ZERO
	player._observe_idle(20.0)
	state.deserialize(state.serialize())
	check(dialogue.neighbor_aside("npc_neighbor_02", 40).is_empty(), "local memory")
	check(dialogue.neighbor_aside(npc.npc_id, 41).get("emotion") == "dry", "remember two stops")
	check(dialogue.neighbor_aside(npc.npc_id, 42).is_empty(), "single callback")
	var audio = root.get_node("AudioManager")
	audio.play_ambience("res://assets/audio/ambience/coastal_waves.wav", -12)
	dialogue.quirks.missing_tide = false
	audio.try_quiet(0.0)
	check(audio._quiet_left == 0, "tide toggle")
	dialogue.quirks.missing_tide = true
	dialogue.quirks.quiet_chance = 1.0
	player._observe_idle(24.0)
	check(audio._ambience_player.volume_db < -60, "quiet onset")
	audio._process(4.1)
	check(audio._ambience_player.volume_db == -12, "restore volume")
	player._observe_idle(25.0)
	check(audio._quiet_left == 0, "one roll per pause")
	audio.try_quiet(0.0)
	audio.play_ambience("res://assets/audio/ambience/coastal_waves.wav", -5)
	audio._process(5.0)
	check(audio._ambience_player.volume_db == -5, "new cue wins")
	audio.stop_all()
	var deadline := Time.get_ticks_msec() + 250
	while Time.get_ticks_msec() < deadline:
		await process_frame
	player.free()
	npc.free()
	print("Overnight checks ", checks, ", failures ", failures)
	quit(1 if failures else 0)
