extends SceneTree
## First launch, resource loading, real interaction, skip, title, arrival and persisted cap.
var failures := 0
var checks := 0
func _init() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	print("CHECK ",message,": ",ok)
	if not ok: failures += 1
func frames(count: int) -> void:
	for i in count: await process_frame
func wait_scene(suffix: String) -> bool:
	for i in 2500:
		if is_instance_valid(current_scene) and current_scene.scene_file_path.ends_with(suffix):
			return true
		OS.delay_msec(2)
		await process_frame
	return false
func run() -> void:
	var settings := root.get_node("AccessibilityManager")
	check(int(ProjectSettings.get_setting("application/run/max_fps"))==30 and Engine.max_fps==30,"30 FPS global cap")
	check(Engine.physics_ticks_per_second==60,"60 Hz physics unchanged")
	settings.update_setting("frame_cap",144)
	check(Engine.max_fps==30 and settings.frame_cap==30,"persisted cap cannot override")
	settings.update_setting("reduced_motion",true)
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await scene_changed
	await frames(3)
	check(current_scene.scene_file_path.ends_with("opening_gate.tscn"),"fresh launch enters studio")
	var gate: Node = current_scene
	check(gate._card.get_child(1).text=="Retrograde Studio" and gate._card.get_child(2).text=="presents","exact studio text")
	check(not root.get_node("AudioManager")._music_player.playing,"no random opening music/static")
	# Exit immediately and then retry through real title menu; abandoned loads are drained.
	gate._go_menu()
	check(await wait_scene("title_screen.tscn"),"main menu available during resource loading")
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	if not await wait_scene("opening_gate.tscn"):
		check(false,"confirmed new game opens studio")
		quit(1); return
	gate = current_scene
	check(not gate._confirmed,"first-time warning requires explicit consent")
	for attempt in 2500:
		if not gate._begin.disabled: break
		OS.delay_msec(2)
		await process_frame
	check(not gate._begin.disabled,"threaded asset progress reaches ready")
	gate._begin.pressed.emit()
	check(settings.content_warnings_acknowledged,"first launch records acknowledgment")
	if not await wait_scene("chapter_one.tscn"):
		check(false,"threaded gate reached nightmare")
		quit(1); return
	var opening: Node = current_scene
	check(opening.is_running and opening.current_sequence==1,"studio leads directly to nightmare")
	check(opening._sfx_ambience.playing and opening._breathing.playing,"environment and breath playing")
	check(not opening._blast.playing,"no abrupt launch blast")
	check(Engine.max_fps==30,"nightmare 30 FPS cap")
	settings.update_setting("reduced_motion",false)
	opening.advance_to_time(3.0)
	var initial: Basis = opening._cam.basis
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(55,15)
	opening._unhandled_input(mouse)
	opening.advance_to_time(3.0)
	check(not opening._cam.basis.is_equal_approx(initial),"bounded optional gaze interaction")
	check(opening._look.length() <= 0.18,"gaze limit")
	settings.update_setting("reduced_motion",true)
	opening.advance_to_time(3.0)
	check(opening._cam.basis.is_equal_approx(initial),"reduced motion removes look offset")
	Input.action_press("cinematic_skip")
	await frames(5)
	Input.action_release("cinematic_skip")
	await frames(3)
	check(opening.current_sequence<6,"short tap does not skip")
	Input.action_press("cinematic_skip")
	await frames(50)
	check(opening.current_sequence==6 and not opening.is_running,"hold skips to title and stops timeline")
	check(opening._title_ui.is_title_active,"title is interactive")
	check(not opening._sfx_heartbeat.playing and not opening._breathing.playing,"nightmare audio stops")
	check(not opening._wilhelm.visible and opening._wilhelm.process_mode==Node.PROCESS_MODE_DISABLED,"hidden battlefield suspended")
	await frames(35)
	check(current_scene==opening,"held skip does not bleed into title confirmation")
	Input.action_release("cinematic_skip")
	var labels: Array = opening._title_ui._title_root.find_children("*","Label",true,false)
	var studio_lbls: Array = labels.filter(func(x): return x.text == "Retrograde Studio")
	var removed_lbls: Array = labels.filter(func(x): return x.text.to_lower().contains("dedsec") or x.text.to_lower().contains("yahiko"))
	check(studio_lbls.size() == 1 and removed_lbls.is_empty(),"studio credit clean without removed handles")
	check(studio_lbls[0].get_rect().size.x>0 and studio_lbls[0].get_rect().size.y>0,"studio credit layout resolved")
	opening._title_ui._start_button.pressed.emit()
	if not await wait_scene("chapter_play.tscn"):
		check(false,"arrival scene loaded")
		quit(1); return
	check(Engine.max_fps==30,"campaign keeps cap")
	var director := root.get_node("CinematicDirector")
	check(director.is_playing and director.current_sequence_id=="airport_preview","correct campaign opening state")
	director.skip_sequence()
	await frames(3)
	check(current_scene.walking,"airport skip restores playable state")
	check(root.get_node("SaveManager").valid_checkpoint("chapter_one_preview"),"valid checkpoint after opening")
	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	current_scene.queue_free()
	await frames(12)
	print("Opening flow: ",checks-failures,"/",checks," passed")
	quit(1 if failures else 0)
