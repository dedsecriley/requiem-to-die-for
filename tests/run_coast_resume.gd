extends SceneTree
## Isolated checkpoint check without a full drive. Use disposable XDG data.

func _init():
	call_deferred("run")

func run():
	var saves = root.get_node("SaveManager")
	var slot = saves.CHAPTER_AUTOSAVE
	var checkpoint = {"stage":"complete","exploring":true,"position":[2,10.8,830],"car":[0,11,830],"hour":12,"yaw":PI}
	if saves.has_save(slot) or not saves.save_game(slot,checkpoint) or not saves.request_resume(slot):
		quit(1)
		return
	var start = Time.get_ticks_msec()
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	var chapter = current_scene
	print("Scene setup ms ",Time.get_ticks_msec()-start)
	var peak := 0
	for i in 65:
		await process_frame
		peak = maxi(peak, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var coast = chapter.coast
	if chapter.flight or not coast.village or coast.village.doors.size() < 60 or coast._waiting.is_empty():
		push_error("Unexpected checkpoint population")
		quit(1)
		return
	var saved = Vector3(2,10.8,830)
	if chapter.cinematic_camera.global_position.distance_to(saved)>10 or chapter.player.global_position.distance_to(saved)>1:
		push_error("Restore moved away from saved location")
		quit(1)
		return
	var action = InputEventAction.new()
	action.action = "interact"
	action.pressed = true
	chapter._input(action)
	await physics_frame
	if chapter.player.global_position.distance_to(saved)>1 or chapter.cinematic_camera.current:
		push_error("Exploration handoff failed")
		quit(1)
		return
	for i in 45:
		await process_frame
		peak = maxi(peak, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	print("Checkpoint peak draws ", peak)
	print("COAST_RESUME_OK dormant ",coast._waiting.size()," nearby ",coast.residents.size())
	root.get_node("AudioManager").stop_tree_audio()
	chapter.queue_free()
	await process_frame
	quit()
