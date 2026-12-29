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
	for i in 10: await physics_frame
	var w = current_scene
	clock.time_of_day_hours = 23.8
	clock.advance_time(0.5)
	w._sky()
	check(clock.phase_name()=="Night" and w.lamps[0].light_energy > 0,"midnight")
	clock.time_of_day_hours = 12
	w._sky()
	check(w.lamps[0].light_energy == 0,"noon")
	clock.set_weather(4)
	clock.advance_time(0.4)
	check(clock.wetness > 0.5,"rain")
	await physics_frame
	await physics_frame
	for a in w.get_children():
		if "roost" in a:
			check(a.state=="shelter","animal rain")
			a.hear_danger(w.player.position,20)
			a._physics_process(0.1)
			check(a.state=="scatter","animal alarm")
	clock.set_weather(0)
	clock.advance_time(0.4)
	check(clock.wetness < 1,"drying")
	root.get_node("AudioManager").stop_tree_audio()
	w.queue_free()
	for i in 25:
		OS.delay_msec(10)
		await process_frame
	check(clock.current_weather == 3,"campaign restore")
	print("Daily failures: ",failed)
	quit(1 if failed else 0)
