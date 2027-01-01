extends SceneTree

var checks := 0
var failures := 0

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _run() -> void:
	var dialogue := root.get_node("DialogueManager")
	var state := root.get_node("GameState")
	var director := root.get_node("CinematicDirector")
	var lines := 0
	for group in dialogue.mission_groups.values():
		for line in group:
			var stream := load(line.audio_resource) as AudioStream
			check(stream != null and stream.get_length()>0 and dialogue.has_line(line.dialogue_id),line.dialogue_id)
			lines += 1
	check(lines == 130,"guide tracks")
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	await process_frame
	var game := current_scene
	var level: Node = game._mission_scene
	var event := InputEventKey.new()
	event.keycode = KEY_E
	event.physical_keycode = KEY_E
	event.pressed = true
	check(event.is_action_pressed("cinematic_skip"),"skip mapped to E")
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)
	await process_frame
	check(game.walking and not director.is_playing,"skip once without interacting")
	check(not level.has_node("MemoryRealm") and not game.corridor.visible,"dream unloaded")
	game._enter("nightmare")
	director._process(100)
	check(game.corridor.visible,"dream reveal")
	director.skip_sequence()
	check(not game.corridor.visible and not game.lamp.visible,"skip cleanup")
	game._enter("exit")
	var start: Vector3 = game.player.global_position
	game._enter("shop")
	check(game.player.global_position.is_equal_approx(start),"no warp to Mateo")
	for i in 4:
		game._enter("choice")
		game._choose(i)
		check(state.get_flag("clinic_response")==i and game.pending.size()==(0 if i==3 else 1),"response %d"%i)
	var car: Node = game.sedan
	state.business_state.cash = 2
	check(car._charge_damage(30)==0,"parked")
	car.is_occupied = true
	state.set_mode(state.PlayerMode.IN_VEHICLE)
	check(car._charge_damage(30)==2 and state.business_state.cash==0,"cash floor")
	car.is_occupied = false
	state.set_mode(state.PlayerMode.ON_FOOT)
	var person := level.get_node("npc_neighbor_01")
	state.combat_authorized = false
	person.body.receive_combat_hit(101,0,Vector3.ZERO,false)
	check(person.body.health==100,"unauthorized combat blocked")
	level.get_node("npc_dona_rosa").body.vehicle_impact(20)
	check(level.get_node("npc_dona_rosa").body.health==100,"essential NPC protection")
	person.body.vehicle_impact(15)
	await process_frame
	check(state.get_flag("lost_npc_neighbor_01") and not person.can_interact(),"fatal impact")
	check(is_instance_valid(level.response),"dispatch")
	await create_timer(0.4).timeout
	check(level.response.get_node("MedicalTransport").visible and not level.response.get_node("Patrol").visible,"medical first")
	await create_timer(3.6).timeout
	check(level.response.get_node("Patrol").visible,"patrol second")
	root.get_node("AudioManager").stop_all()
	unload_current_scene()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Mission revision ",checks-failures,"/",checks)
	quit(1 if failures else 0)
