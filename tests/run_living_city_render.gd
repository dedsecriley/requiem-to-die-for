extends SceneTree
## Rendered smoke/soak probe. Run in a disposable profile with a real display.
## REQUIEM_RENDER_OUT must point to an existing output directory.
var game
var traffic
var transit
var capture_dir := OS.get_environment("REQUIEM_RENDER_OUT")
var duration := float(OS.get_environment("REQUIEM_RENDER_SECONDS")) if OS.has_environment("REQUIEM_RENDER_SECONDS") else 60.0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func _run() -> void:
	if DisplayServer.get_name() == "headless" or capture_dir.is_empty():
		printerr("A rendered display and REQUIEM_RENDER_OUT are required")
		quit(1)
		return
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	game = current_scene
	root.get_node("CinematicDirector").skip_sequence()
	game._enter("complete")
	traffic = game.palmas
	transit = game.inter_island_transit
	game.player.global_position = Vector3(42, 0.16, 32)
	game.player.face_destination(Vector3(45, 0.1, 26))
	await process_frame
	await sample("road")
	for bike in [false,true]:
		var stop := 0
		game.player.global_position = traffic.BIKE_STANDS[stop] if bike else traffic.STANDS[stop]
		traffic.request_cab(stop,bike)
		# Bring the actual service to the pickup instead of waiting off camera.
		traffic.cars[traffic.service].s = (traffic.BIKE_STANDS[stop].x if bike else traffic.STANDS[stop].x)-traffic.WEST
		traffic._pose(traffic.cars[traffic.service])
		traffic._cab_stop()
		check(traffic.aboard and traffic.fare_cam.current,"ride boarded")
		await sample("motorcycle" if bike else "taxi")
		if traffic.aboard:
			traffic._leave_cab()
	for kind in ["train","bus"]:
		var origin := 0 if kind == "train" else 2
		game.player.global_position = transit._platform(kind,origin)
		transit.board_transit(kind,origin)
		check(transit._buy(2-origin),"paid "+kind)
		await sample(kind)
		if transit.riding:
			transit._finish(2-origin)
	var saves := root.get_node("SaveManager")
	check(saves.valid_checkpoint(saves.CHAPTER_AUTOSAVE),"valid checkpoint")
	check(saves.request_resume(saves.CHAPTER_AUTOSAVE),"request resume")
	reload_current_scene()
	await scene_changed
	game = current_scene
	check(game.stage=="complete" and game.player.visible and game.player.player_camera.current,"reload correct")
	await sample("reload")
	print("RENDER_PROBE_COMPLETE failures=", failures)
	root.get_node("AudioManager").stop_tree_audio()
	unload_current_scene()
	for i in 30:
		OS.delay_msec(10)
		await process_frame
	quit(1 if failures else 0)

func sample(label: String) -> void:
	if OS.has_environment("REQUIEM_RENDER_PHASES") and label not in OS.get_environment("REQUIEM_RENDER_PHASES").split(","):
		return
	var timing_only := OS.get_environment("REQUIEM_TIMING_ONLY") == "1"
	if timing_only:
		for i in 60:
			await process_frame
	print("RENDER_BEGIN ",label)
	var start := Time.get_ticks_usec()
	var prev := start
	var times: Array[float] = []
	var draws := 0
	var objects := 0
	var shots := 0
	var active_ride_frames := 0
	var stalls := []
	while (Time.get_ticks_usec()-start)/1000000.0 < duration:
		await process_frame
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-prev)/1000.0)
		if times[-1] >= 65.0:
			stalls.append({"ms":times[-1], "at_s":(now-start)/1e6,
				"z":game.player.global_position.z, "objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),
				"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))})
		prev = now
		draws = maxi(draws,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		objects = maxi(objects,int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		if label in ["taxi","motorcycle"] and traffic.aboard or label in ["train","bus"] and transit.riding:
			active_ride_frames += 1
		if not timing_only and shots < 3 and (now-start)/1000000.0 >= (0.0 if shots==0 else duration*shots/3.0):
			var im := root.get_texture().get_image()
			check(not im.is_empty() and im.save_png(capture_dir+"/"+label+"-"+str(shots)+".png")==OK,"capture "+label)
			shots += 1
	if times.is_empty():
		check(false,"no rendered samples "+label)
		return
	times.sort()
	var sum := 0.0
	for t in times:
		sum += t
	var tail := 0.0
	var count := maxi(1,ceili(times.size()*0.01))
	for i in range(times.size()-count,times.size()):
		tail += times[i]
	print("RENDER_METRICS ",JSON.stringify({"stalls":stalls,"phase":label,"timing_only":timing_only,"frames":times.size(),"wall_seconds":(Time.get_ticks_usec()-start)/1000000.0,"fps":1000.0*times.size()/sum,"one_percent_low_fps":1000.0*count/tail,"p50_ms":times[floori((times.size()-1)*0.5)],"p95_ms":times[floori((times.size()-1)*0.95)],"p99_ms":times[floori((times.size()-1)*0.99)],"max_ms":times[-1],"peak_draws":draws,"peak_objects":objects,"active_ride_frames":active_ride_frames,"static_memory_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),"renderer":RenderingServer.get_current_rendering_method()}))
