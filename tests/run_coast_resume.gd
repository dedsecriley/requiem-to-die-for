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
	var active: Camera3D = chapter.get_viewport().get_camera_3d()
	if not active or active == chapter.cinematic_camera or active.global_position.distance_to(saved)>10 or chapter.player.global_position.distance_to(saved)>1:
		push_error("Free roam must restore player and active camera without an extra key")
		quit(1)
		return
	if root.get_node("MissionManager").current_objective.begins_with("Explore ") or chapter.hud._title_card_timer > 0:
		push_error("Exploration prompt or completion card replayed on resume")
		quit(1)
		return
	var sea: Node3D = coast.terrain.get_node("IslandOceanVolume")
	var river: Node3D = coast.terrain.get_node("RioEsperanza")
	var channel := preload("res://scripts/world/esperanza.gd")
	var bank := river.to_global(Vector3(-320,0,channel.center(320)))
	if absf(river.surface_at(bank)-(channel.section(320).y+river.global_position.y)) > 0.02:
		push_error("River height mismatch in campaign coordinates")
		quit(1)
		return
	var offshore := sea.to_global(Vector3(0,-1.12,970))
	if absf(sea.surface_at(offshore)-sea.global_position.y)>0.30:
		push_error("Campaign sea height mismatch")
		quit(1)
		return
	coast.terrain.stream_at(Vector2(0,970),Vector2(2,-578))
	chapter.player.global_position = offshore
	chapter.player.velocity = Vector3.ZERO
	Input.action_press("swim_descend")
	for i in 60: await physics_frame
	Input.action_release("swim_descend")
	if not chapter.player.swimming or chapter.player.global_position.y > offshore.y-0.5 or absf(chapter.player.global_position.z-offshore.z)>2:
		push_error("Campaign dive snapped back to shore")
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
