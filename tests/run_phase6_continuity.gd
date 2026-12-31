extends SceneTree
var checks:=0
var failures:=0
var game:Node
func _init()->void: call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL "+label)

func _run()->void:
	var saves:=root.get_node("SaveManager")
	var state:=root.get_node("GameState")
	var missions:=root.get_node("MissionManager")
	var clock:=root.get_node("TimeWeatherManager")
	var director:=root.get_node("CinematicDirector")
	var audio:=root.get_node("AudioManager")
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	game=current_scene
	await process_frame
	director.skip_sequence()
	await process_frame
	game._enter("clinic")
	game.morning_step=game.MORNING.size()
	game.interiors.state.morning_step=game.morning_step
	game.interiors.doors.ClinicDoor.restore(true)
	game.player.global_position=game.CHECK_IN
	game.player.velocity=Vector3.ZERO
	game._update_clinic_goal()
	game._clinic_action()
	check(game.booking and state.player_mode==state.PlayerMode.CINEMATIC,"appointment choices open")
	game._book(-1)
	check(game.booking and game.visit.is_empty(),"invalid slot rejected")
	var cancel_event:=InputEventAction.new()
	cancel_event.action="pause_menu"
	cancel_event.pressed=true
	root.push_input(cancel_event,true)
	await process_frame
	cancel_event.pressed=false
	root.push_input(cancel_event,true)
	check(not game.booking and game.visit.is_empty() and state.player_mode==state.PlayerMode.ON_FOOT,"cancel appointment returns control")
	game._clinic_action()
	game._book(1)
	check(is_equal_approx(float(game.visit.hours),1.0) and not game.visit.checked,"one-hour appointment")
	clock.advance_time(.5)
	game._update_clinic_goal()
	check(absf(float(game.visit.hours)-.5)<.01,"appointment clock advances")
	game._save_stage()
	game.saved_chapter=saves.load_game(game.save_slot)
	game._enter("clinic",true)
	check(absf(float(game.visit.hours)-.5)<.01,"appointment deadline survives checkpoint")
	clock.advance_time(.5)
	game._update_clinic_goal()
	check(float(game.visit.hours)<.001 and not game.visit.checked,"appointment becomes due")
	# Rebook tomorrow, starting after midnight; exercise the wrap without changing physics.
	game.visit={}
	game._update_clinic_goal()
	game._clinic_action()
	clock.time_of_day_hours=23.0
	game._book(2)
	check(absf(float(game.visit.hours)-10)<.01,"tomorrow at nine")
	clock.advance_time(2.0)
	game._update_clinic_goal()
	check(absf(float(game.visit.hours)-8)<.01,"midnight wrap")
	clock.advance_time(8.0)
	game._update_clinic_goal()
	game._clinic_action()
	check(bool(game.visit.checked),"check in when due")
	game.player.velocity=Vector3(1,0,0)
	game._update_clinic_goal(5)
	check(is_equal_approx(float(game.visit.seconds),60),"walking does not count as waiting")
	game.player.velocity=Vector3.ZERO
	game._update_clinic_goal(15)
	check(is_equal_approx(float(game.visit.seconds),45),"stationary reception wait")
	game._save_stage()
	game.saved_chapter=saves.load_game(game.save_slot)
	game._enter("clinic",true)
	check(absf(float(game.visit.seconds)-45)<.1,"waiting progress restored")
	# The actual therapy choice creates credit when cash is insufficient.
	state.pay_once("qa_spending",1700)
	game._enter("choice")
	game._choose(99)
	check(game.stage=="choice" and state.wallet_cents()==100,"invalid therapy response cannot charge")
	game._choose(1)
	check(game.stage=="exit" and int(state.get_flag("clinic_balance_due_cents"))==400,"unpaid consultation recorded")
	state.set_flag("navarro_due_cents",75)
	state.set_flag("navarro_bag",["Bananas","Avocados"])
	state.set_flag("ruiz_followup","company")
	var business:Dictionary=state.business_state.duplicate(true)
	game._enter("ending")
	check(director.is_playing,"ending cinematic started")
	director.skip_sequence()
	check(game.stage=="complete" and state.wallet_cents()==600,"completion pays personal $5 once")
	check(state.business_state.get("cash",0)==business.get("cash",0) and state.business_state.contracts_completed==business.contracts_completed,"no business cash mutation")
	check(not state.credit_once("ch01_personal_pay",500) and state.wallet_cents()==600,"completion receipt not farmable")
	check(game.hud._title_card_sub.text.contains("+$5.00"),"completion feedback includes paid sum")
	var host:Node=game.consequences
	check(is_instance_valid(host),"optional consequences installed")
	game.hud._refresh_journal()
	var route_button:Button
	for node in game.hud._scenic_box.get_children():
		if node is Button and node.text=="Route to clinic account": route_button=node
	check(is_instance_valid(route_button),"clinic account journal route")
	if is_instance_valid(route_button):
		route_button.pressed.emit()
		check(game.hud.navigation.waypoint_ids.has("clinic"),"journal routes to real atlas destination")
		game.hud._close_map()
	# Settlement at authored reception and shop. Use the real endpoint functions,
	# verifying distance, available state and exact receipt conservation.
	var clinic:Node3D=host.get_node("ChapterAccount_clinic")
	var shop:Node3D=host.get_node("ChapterAccount_shop")
	host.use(clinic,game.player)
	check(state.wallet_cents()==600 and int(state.get_flag("clinic_balance_due_cents"))==400,"remote settlement rejected")
	game.player.global_position=clinic.global_position+Vector3(0,0,.15)
	game.player.velocity=Vector3.ZERO
	await physics_frame
	check(host.available(clinic) and host.accessible(clinic),"clinic endpoint accessible")
	game.player.refresh_interaction_prompt()
	check(game.player._nearest_interactable==clinic,"clinic endpoint prioritized in real interaction")
	var press:=InputEventAction.new()
	press.action="interact"
	press.pressed=true
	root.push_input(press,true)
	await process_frame
	press.pressed=false
	root.push_input(press,true)
	check(state.wallet_cents()==200 and int(state.get_flag("clinic_balance_due_cents"))==0,"clinic account settled")
	host.use(clinic,game.player)
	check(state.wallet_cents()==200,"settlement not charged twice")
	game.player.global_position=shop.global_position+Vector3(0,0,.15)
	game.player.velocity=Vector3.ZERO
	await physics_frame
	check(host.available(shop) and host.accessible(shop),"grocery endpoint accessible")
	host.use(shop,game.player)
	check(state.wallet_cents()==125 and int(state.get_flag("navarro_due_cents"))==0,"grocery account settled")
	var route_points:=[]
	for route:String in ["dream","company","phone","quiet"]:
		state.set_flag("ruiz_followup",route)
		state.set_flag("ruiz_post_discharge","")
		state.set_flag("ruiz_post_discharge_note","")
		host.sync()
		var e:Node3D=host.reflection
		check(not route_points.has(e.position),"distinct reflection location "+route)
		route_points.append(e.position)
		game.player.global_position=e.global_position+Vector3(0,0,.08)
		game.player.velocity=Vector3.ZERO
		await physics_frame
		check(host.available(e) and host.accessible(e),"available at "+route)
		host.use(e,game.player)
		check(host.remaining>0,"reflection begins "+route)
		game.player.global_position+=Vector3(0,0,4)
		host._physics_process(.1)
		check(host.remaining==0 and str(state.get_flag("ruiz_post_discharge","")).is_empty(),"walking away cancels "+route)
		game.player.global_position=e.global_position+Vector3(0,0,.08)
		game.player.velocity=Vector3.ZERO
		await physics_frame
		host.use(e,game.player)
		# Actual fixed-step completion with no fast-clock dependence.
		for i in 125: await physics_frame
		check(state.get_flag("ruiz_post_discharge","")==route,"reflects prior choice "+route)
		check(not host.available(e),"reflection cannot repeat "+route)
		game.hud._refresh_journal()
		check(game.hud._journal_summary_label.text.contains(state.get_flag("ruiz_post_discharge_note","")),"journal reflects route "+route)
	# Real replay restores state, wallet, weather, camera orientation, actor props
	# and does not replace the last saved story checkpoint.
	clock.set_weather(clock.Weather.FOG)
	clock.climate=Vector4(.6,0,.05,.8)
	clock.wetness=.22
	clock.forecast=2.7
	clock.time_of_day_hours=22.25
	game.player.restore_view([.7,-.3,true])
	game.actors[game.E].field_pose.gesture="work"
	game.actors[game.E].field_pose.amount=.37
	game.actors[game.E].set_gaze_target(game.actors[game.M])
	audio.play_ambience("res://assets/audio/ambience/coastal_waves.wav",-19)
	game._save_stage()
	var before:Dictionary=state.serialize()
	var mission_before:Dictionary=missions.serialize()
	var weather_before:Dictionary=clock.snapshot()
	var view_before:Array=game.player.view_state()
	var transform_before:Transform3D=game.player.transform
	var prop_before:Transform3D=game.sets.photo.transform
	var save_before:Dictionary=saves.read_payload(game.save_slot)
	game._replay_cut()
	check(director.is_previewing() and director.is_playing,"replay starts from saved last cut")
	game._save_stage()
	check(saves.read_payload(game.save_slot)==save_before,"replay cannot write checkpoint")
	state.set_flag("qa_preview_only",true)
	missions.set_objective("preview only")
	clock.advance_time(2)
	director.skip_sequence()
	check(game.stage=="complete" and not director.is_previewing(),"replay restores active stage")
	check(state.serialize()==before,"all persisted story state restored")
	check(missions.serialize()==mission_before,"mission state restored")
	check(clock.snapshot()==weather_before,"weather/time restored")
	check(game.player.view_state()==view_before and game.player.transform==transform_before,"player view and transform restored")
	check(game.sets.photo.transform==prop_before,"prop transform restored")
	check(game.actors[game.E].field_pose.gesture=="work" and absf(game.actors[game.E].field_pose.amount-.37)<.001 and game.actors[game.E]._facial_ctrl.gaze_target==game.actors[game.M],"authored overlay and gaze restored")
	check(audio.current_ambience_cue=="res://assets/audio/ambience/coastal_waves.wav" and absf(audio._ambience_player.volume_db+19)<.001,"ambience cue and gain restored")
	check(state.wallet_cents()==125,"replay no reward or debt mutation")
	game.saved_chapter=saves.load_game(game.save_slot)
	game._enter("complete",true)
	check(game.last_cut=="ending" and state.wallet_cents()==125,"resume remembers last cut without paying again")
	check(game.player.view_state()==view_before,"resume view")
	check(absf(clock.time_of_day_hours-22.25)<.01 and clock.current_weather==clock.Weather.FOG,"resume weather")
	director.begin_preview()
	var seq:Dictionary={"sequence_id":"qa_camera_hold","beats":[{"id":"first","duration":1,"camera":{"position":[20,3,20],"look_at":[20,1,19],"end_position":[21,3,20]}},{"id":"hold","duration":1}],"end_state":{"player_mode":"ON_FOOT"}}
	check(director.play_sequence(seq),"camera test sequence starts")
	check(not director.play_sequence(seq),"overlapping sequence rejected")
	director._process(1.0)
	var hold:Transform3D=game.cinematic_camera.global_transform
	director._process(.5)
	check(game.cinematic_camera.global_transform==hold,"camera-less beat holds previous pose")
	director.skip_sequence()
	var cue:AudioStreamWAV=audio.build_receipt_cue()
	var peak:=0
	for i in range(0,cue.data.size(),2):
		peak=maxi(peak,absi(cue.data.decode_s16(i)))
	check(cue.mix_rate==44100 and cue.data.size()==44100 and peak>1000 and peak<=16384,"original cue 44.1 kHz bounded PCM")
	check(cue==audio.build_receipt_cue(),"cue cached")
	print("Phase 6 continuity: %d checks, %d failures"%[checks,failures])
	audio.stop_all()
	game.queue_free()
	for i in 5: await process_frame
	quit(1 if failures else 0)
