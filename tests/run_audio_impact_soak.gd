extends SceneTree
## Repeat real impact playback and scene subtree teardown. Works in fixed-step
## and real-time headless; drain uses the audio mixer's wall clock.
var failures := 0
func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",note)

func _run() -> void:
	var audio := root.get_node("AudioManager")
	var core := root.get_node("EnginePhysicsCore")
	var first_objects := 0
	var first_resources := 0
	var hits := 0
	for cycle in 8:
		var arena := Node3D.new()
		root.add_child(arena)
		var floor_body := StaticBody3D.new()
		arena.add_child(floor_body)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(12,0.5,12)
		shape.shape = box
		shape.position.y = -0.25
		floor_body.add_child(shape)
		var crate = load("res://scripts/world/movable_prop.gd").new()
		crate.position = Vector3(0,1.5,0)
		arena.add_child(crate)
		await physics_frame
		crate.linear_velocity = Vector3(0,-9,0)
		var played := false
		for i in 45:
			await physics_frame
			if crate._sound_cooldown > 0:
				played = true
		if played: hits += 1
		# Repeat an audible cue from the real audio manager (no muting).
		audio.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-12)
		audio.stop_all()
		arena.queue_free()
		var end := Time.get_ticks_msec()+300
		while Time.get_ticks_msec()<end:
			await process_frame
			OS.delay_msec(5)
		check(not audio._sfx_player.playing and audio._sfx_player.stream==null,"audio stopped")
		check(core._dynamic_bodies.is_empty(),"unregistered freed prop")
		var objects := int(Performance.get_monitor(Performance.OBJECT_COUNT))
		var resources := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
		if cycle==1:
			first_objects=objects
			first_resources=resources
		elif cycle>1:
			check(objects<=first_objects+5 and resources<=first_resources+3,"bounded object/resource counts")
		print("AUDIO_SOAK cycle=",cycle," objects=",objects," resources=",resources," static_bytes=",Performance.get_monitor(Performance.MEMORY_STATIC))
	check(hits>0,"impact cue actually triggered")
	print("AUDIO_SOAK_COMPLETE hits=",hits," failures=",failures)
	quit(1 if failures else 0)
