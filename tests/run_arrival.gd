extends SceneTree
## Run with a disposable XDG_DATA_HOME because the walk handoff saves a checkpoint.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var director := root.get_node("CinematicDirector")
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	var game := current_scene
	var rig = game._mission_scene.wilhelm_rig
	assert(game.flight.jet.get_child(0).scene_file_path == "res://assets/kits/vehicles/solis_jet.glb")
	director.set_process(false)
	for skip_at in range(7):
		if skip_at > 0:
			game._replay_cut()
		assert(game.flight.visible and rig._seat.active and rig._facial_ctrl.closed_lids == 1.0)
		for i in skip_at:
			director._process(10.0)
			if i in [0,1]:
				assert(game.flight.city.visible and not rig.visible)
				game._animate_flight(2.0)
				assert(game.flight.credits.visible and game.flight.jet.visible)
			if i == 2:
				assert(game.flight.jet.position.y > 6 and not rig.visible)
				game.flight.land(5)
				assert(is_equal_approx(game.flight.jet.position.y,3.27))
			if i == 3:
				assert(rig.visible and not rig._seat.active)
		if director.is_playing:
			director.skip_sequence()
		assert(not game.flight.credits.visible and not game.flight.visible and game.walking)
		assert(rig.visible and rig.position.is_zero_approx() and not rig._seat.active)
		assert(rig.get_node("CanvasDuffel").visible and rig._facial_ctrl.closed_lids == 0)
		assert(game.flight_shot == "" and not game.aircraft.playing)
	print("Arrival skip, replay and handoff passed")
	# Allow the mixer to consume the rapid replay transitions before teardown.
	await create_timer(0.3).timeout
	root.get_node("AudioManager").stop_tree_audio()
	current_scene.queue_free()
	await create_timer(0.25).timeout
	quit()
