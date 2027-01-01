extends SceneTree
var failed := 0
func _init() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		printerr("FAIL ",label)
		failed += 1
func run() -> void:
	var clock = root.get_node("TimeWeatherManager")
	clock.set_weather(3)
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	for i in 45: await physics_frame
	var w = current_scene
	clock.time_of_day_hours = 23.8
	clock.advance_time(0.5)
	w._sky()
	check(clock.phase_name()=="Night" and w.lamps[0].light_energy > 0,"midnight")
	clock.time_of_day_hours = 12
	w._sky()
	check(w.lamps[0].light_energy == 0,"noon")
	var luz = w.get_node("luz")
	luz._plan_day()
	check(luz.schedule=="lunch","lunch schedule")
	luz.position = w._ground(luz.destination)
	luz._follow_day(0.1)
	check(luz.eaten=="lunch","meal at stall")
	luz.position = luz.home
	clock.time_of_day_hours = 14
	clock.set_weather(4)
	clock.advance_time(0.4)
	check(clock.wetness > 0.5,"rain")
	await physics_frame
	await physics_frame
	for a in w.get_children():
		if "roost" in a and w.player.position.distance_to(a.position)<18:
			check(a.state=="shelter","animal rain")
			a.hear_danger(w.player.position,20)
			a._physics_process(0.1)
			check(a.state=="scatter","animal alarm")
	clock.set_weather(0)
	clock.advance_time(0.4)
	check(clock.wetness < 1,"drying")
	tap(KEY_Y)
	await physics_frame
	check(clock.current_weather==1,"weather key")
	var before = clock.time_of_day_hours
	press(KEY_N)
	for i in 12: await physics_frame
	press(KEY_N,false)
	check(clock.time_of_day_hours-before>0.025 and Engine.time_scale==1.0,"24x")
	tap(KEY_I)
	await physics_frame
	tap(KEY_1)
	var phases := {}
	for i in 925:
		await physics_frame
		phases[w.street.stage] = true
	print("Observed ", phases)
	check(phases.has("argument") and phases.has("push") and phases.has("brawl") and phases.has(""),"full dispute")
	tap(KEY_I)
	await physics_frame
	check(not w.street.enabled,"toggle off")
	var h = root.get_node("HealthSystem")
	h.reset_condition()
	h.live_hours(3,false,false)
	var hungry = h.hunger
	w.serve("bite")
	w.serving._process(3.2)
	check(h.hunger<hungry,"meal")
	w.bench.interact(w.player)
	w.serve("sip")
	w.serving._process(3.2)
	check(h.thirst==0 and h.warmth>0,"seated tea")
	h.warmth = 0
	clock.time_of_day_hours = 1
	h.live_hours(2,false,false)
	check(h.fever>0.7,"exposure")
	h.live_hours(2,true,true)
	check(h.fever==0,"recovery")
	w.player.exit_interaction_anchor()
	luz.position = w.player.position+Vector3.RIGHT
	luz.interact(w.player)
	check(w.hud._ambient_toast_label.text.begins_with("Luz") and not w.hud._answer.is_empty(),"first speaker")
	w.hud._process(9)
	check(w.hud._ambient_toast_label.text.begins_with("Wilhelm"),"delayed reply")
	w.hud._end_exchange()
	var s = w.street
	s.fight()
	check(s.stage=="","gate")
	s.enable(true)
	s.argument()
	check(s.rival.busy and s.other.busy,"argument")
	s.fight()
	s.rival.position = w.player.position+Vector3.FORWARD*1.2
	s.attack("heavy")
	s.step_fight(0.4)
	check(s.balance==58 and s.stagger>0,"heavy")
	s.step_fight(0.1)
	check(s.balance==58,"single hit")
	s.step_fight(0.6)
	for i in 6: await physics_frame
	var prior_health = h.health
	var prior_stamina = h.stamina
	press(KEY_Z)
	s.remaining = 0
	s.step_fight(0.02)
	check(s.guard and w.player.exerting and h.health==prior_health and h.stamina<prior_stamina,"guard")
	press(KEY_Z,false)
	s.attack("dodge")
	check(w.player.street_step.length()>0,"dodge")
	s.enable(false)
	check(not w.player.exerting and w.player.street_step==Vector3.ZERO and not s.rival.busy,"interrupt")
	s.enable(true)
	s.finish()
	s.incident("demand")
	s.comply()
	check(s.wallet==32,"pay")
	s.rival.position = w.player.position+Vector3.FORWARD*0.7
	s.incident("pocket")
	s.step_crime(0.01)
	check(s.wallet==26 and s.stage=="chase","bump")
	s.remaining = 11
	s.step_crime(0.01)
	check(s.wallet==32 and s.stage=="","recover")
	s.rival.position = s.vendor.position+Vector3.LEFT*0.65
	s.incident("stall")
	s.step_crime(0.01)
	check(s.vendor.busy and s.loot.visible and s.stage=="chase","theft")
	s.finish()
	check(not s.vendor.busy and not s.loot.visible,"return vendor")
	s.enable(false)
	check(not s.rival.busy and w.player.street_lock==0,"release")
	root.get_node("AudioManager").stop_tree_audio()
	w.queue_free()
	for i in 25:
		OS.delay_msec(10)
		await process_frame
	check(clock.current_weather == 3,"campaign restore")
	print("Daily failures: ",failed)
	quit(1 if failed else 0)

func press(code: Key, down := true) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = down
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	press(code)
	press(code,false)
