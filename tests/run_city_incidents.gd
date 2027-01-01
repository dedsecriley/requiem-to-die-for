extends SceneTree
var failed:=0
var checks:=0
var game
var director
var state
func _initialize()->void:
	call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",label)
func step(n:int)->void:
	for i in n:
		game.palmas._physics_process(1.0/30)
		director._physics_process(1.0/30)
func finish()->void:
	for i in 6000:
		step(1)
		if director.state==director.State.IDLE:
			break
	await process_frame
func _run()->void:
	state=root.get_node("GameState")
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	game=current_scene
	await process_frame
	check(game.city_incidents==null,"no incident or coastal traffic in Mission 1")
	root.get_node("CinematicDirector").skip_sequence()
	await process_frame
	game._enter("complete")
	director=game.city_incidents
	director.ambient_enabled=false
	game.player.global_position=Vector3(46,0.15,155.5)
	check(director.coast.size()==3,"three coastal drivers")
	var before:float=director.coast[0].s
	step(60)
	check(director.coast[0].s!=before,"coastal traffic moving")
	root.get_node("TimeWeatherManager").time_of_day_hours=0
	step(1)
	check(director.coast.all(func(c):return c.lamp.visible),"coastal lights")
	var cash:int=state.wallet_cents()
	for pair in [["dispute",0,"warning"],["assault",1,"arrest"],["medical",1,"medical_transport"]]:
		check(director.start_event(pair[0],pair[1]),"create "+pair[0])
		check(not director.start_event("medical",0),"duplicate suppressed")
		var count:int=state.get_flag("city_case_serial")
		step(1)
		var old:float=director.timer
		state.set_mode(state.PlayerMode.MENU)
		step(20)
		check(director.timer==old and director.visible,"menu pauses but remains visible")
		state.set_mode(state.PlayerMode.ON_FOOT)
		await finish()
		var ledger:Array=state.get_flag("city_incidents",[])
		check(director.state==director.State.IDLE and not is_instance_valid(director.current),"cleanup")
		check(ledger.size()>0 and ledger[-1].id=="district_"+str(count) and ledger[-1].result==pair[2],"resolved "+pair[2]+": "+str(ledger[-1] if ledger.size()>0 else {}))
		check(state.wallet_cents()==cash,"no penalty for NPC events")
		check(not state.combat_authorized,"no forced combat")
	check(director.start_event("collision",0),"collision call")
	check(is_instance_valid(game._mission_scene.response),"shared response reservation")
	await finish()
	check(not is_instance_valid(game._mission_scene.response),"response cleared")
	# A witnessed contact can levy a single citation. A mere damage report cannot.
	check(director.start_event("medical",1),"contact case")
	var sedan=game.sedan
	sedan.global_position=director.casualty.global_position+Vector3(0,0,-2)
	sedan.is_occupied=true
	director.observe_contact(1.0)
	check(not director.player_contact,"low speed contact ignored")
	director.observe_contact(5.0)
	check(director.player_contact,"witnessed contact accepted")
	sedan.is_occupied=false
	sedan.global_position=Vector3(14,0.1,146)
	director.observe_contact(5.0)
	await finish()
	var cited:Array=state.get_flag("city_incidents",[])
	check(cited[-1].citation_cents==100 and cited[-1].citation_paid and state.wallet_cents()==cash-100,"citation paid once")
	check(director.start_event("medical",0),"interrupted case")
	var records:int=cited.size()
	director.resolve("interrupted",false)
	await process_frame
	check(state.get_flag("city_incidents",[]).size()==records,"interruption cannot create a case or debit")
	var payload:Dictionary=root.get_node("SaveManager").read_payload(game.save_slot)
	check(payload.game_state.story_flags.city_incidents.size()==5,"save incident ledger")
	# Do not overwrite the valid exploration checkpoint with a seated-player save.
	check(director.start_event("dispute",0),"deferred save case")
	state.set_mode(state.PlayerMode.IN_VEHICLE)
	director.persist("warning")
	check(director.checkpoint_pending,"vehicle save deferred")
	var old_payload:Dictionary=root.get_node("SaveManager").read_payload(game.save_slot)
	check(old_payload.game_state.story_flags.city_incidents.size()==5,"stable save untouched")
	state.set_mode(state.PlayerMode.ON_FOOT)
	director.flush_checkpoint()
	var updated:Dictionary=root.get_node("SaveManager").read_payload(game.save_slot)
	check(not director.checkpoint_pending and updated.game_state.story_flags.city_incidents.size()==6,"deferred ledger saved on foot")
	director.resolve("interrupted",false)
	# The director is post-campaign only even when a replay switches modes.
	state.set_mode(state.PlayerMode.CINEMATIC)
	check(not director.start_event("medical",0),"cinematic gated")
	print("City incidents checks ",checks," failures ",failed)
	quit(1 if failed else 0)
