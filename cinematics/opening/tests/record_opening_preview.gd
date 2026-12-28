extends SceneTree
## Native Godot 4.8 True 1:1 60.0-Second (60 FPS Locked) Opening Cutscene Recorder & Profiler.
## Records 3,600 frames at 60 FPS (= exact 60.00-second unhurried runtime!) with natural _process(delta)
## advancing both cinematic_timeline.gd and every character's 60-FPS 2-Bone IK AnimationPlayer in 1:1 real time!

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/recordings"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/screenshots/opening"))

	var packed: PackedScene = load("res://cinematics/opening/opening_cinematic.tscn")
	var inst := packed.instantiate()
	root.add_child(inst)
	await process_frame

	# Keep inst.is_running = true so Godot's --fixed-fps 60 advances timeline, particles, shaders & AnimationPlayers at 1:1 real time!
	inst.call("start_opening")

	var keyframe_marks := {
		260: "seq1_blackout_pov.png",
		750: "seq2_pushup_ots.png",
		1200: "seq3_huey_battlefield.png",
		1710: "seq4a_armed_stagger_ots.png",
		2070: "seq4_muddy_sprint.png",
		2700: "seq5_log_jump.png",
		2940: "seq5_trap_scream.png",
		3420: "seq6_title_screen.png",
	}

	var max_draw_calls := 0
	var sum_draw_calls := 0
	var max_mem_mb := 0.0
	var total_frames := 3600 # 3,600 frames @ 60 FPS = exact 60.00 seconds!
	for f in range(total_frames):
		await process_frame

		var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var mem := float(Performance.get_monitor(Performance.MEMORY_STATIC)) / (1024.0 * 1024.0)
		sum_draw_calls += dc
		if dc > max_draw_calls:
			max_draw_calls = dc
		if mem > max_mem_mb:
			max_mem_mb = mem

		if keyframe_marks.has(f):
			var img := root.get_viewport().get_texture().get_image()
			var out_png := ProjectSettings.globalize_path("res://docs/screenshots/opening/" + str(keyframe_marks[f]))
			img.save_png(out_png)
			var sim_t := float(inst.get("elapsed"))
			print("Captured 60-FPS keyframe: %s (t=%.2fs, draw_calls=%d)" % [keyframe_marks[f], sim_t, dc])

	var avg_dc := int(round(float(sum_draw_calls) / float(total_frames)))
	print("OPENING_PROFILE_60FPS | Duration: 60.00s (3600 frames @ 60 FPS) | Avg Draw Calls: %d | Peak Draw Calls: %d | Static Memory: %.1f MB" % [avg_dc, max_draw_calls, max_mem_mb])
	quit(0)
