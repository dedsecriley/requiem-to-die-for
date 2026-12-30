extends SceneTree
## Unfixed wall-clock profiling across representative runtime routes.
## Headless timings are CPU-side only; rendering/GPU counters are meaningless there.
const ROUTES := [
	["menu","res://scenes/main/title_screen.tscn"],
	["nightmare","res://scenes/main/chapter_one.tscn"],
	["campaign","res://scenes/main/chapter_play.tscn"],
	["island","res://scenes/main/island_exploration.tscn"],
	["legacy","res://scenes/main/main.tscn"]]
const SAMPLES := 120
func _init() -> void:
	call_deferred("run")
func run() -> void:
	for route in ROUTES:
		root.get_node("CinematicDirector").abort_for_scene_change()
		var start := Time.get_ticks_usec()
		var err := change_scene_to_file(route[1])
		if err != OK:
			printerr("PROFILE_LOAD_FAILED ",route[0],": ",err)
			quit(1)
			return
		await scene_changed
		var load_ms := (Time.get_ticks_usec()-start)/1000.0
		await sample(route[0],load_ms)
		if route[0] == "nightmare":
			current_scene.advance_to_time(27.2)
			await sample("nightmare_active",0.0)
			current_scene.skip_to_title_or_exit()
			await sample("nightmare_title",0.0)
		elif route[0] == "campaign":
			root.get_node("CinematicDirector").skip_sequence()
			await sample("campaign_walk",0.0)
	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	quit()
func sample(route: String, load_ms: float) -> void:
	for i in 30: await process_frame
	var times: Array[float] = []
	var draws := 0.0
	var mem := 0.0
	var stamp := Time.get_ticks_usec()
	for i in SAMPLES:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now-stamp)/1000.0)
		stamp = now
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		mem = maxf(mem,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0)
	times.sort()
	var total := 0.0
	for ms in times: total += ms
	var slow_n := maxi(1,ceili(times.size()*0.01))
	var slow_avg := 0.0
	for i in range(times.size()-slow_n,times.size()): slow_avg += times[i]/slow_n
	print("PROFILE ",JSON.stringify({"route":route,"backend":DisplayServer.get_name(),"cap":Engine.max_fps,"samples":times.size(),"load_ms":load_ms,"fps":1000.0*times.size()/total,"one_percent_low_fps":1000.0/slow_avg,"p95_ms":times[ceili(times.size()*0.95)-1],"max_ms":times.back(),"mean_draws":draws/times.size(),"peak_static_mib":mem}))
