extends SceneTree
## Use a disposable XDG_DATA_HOME: exercises real scene transitions and save writes.
var failures := 0
var checks := 0
func _init() -> void:
	call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	print("CHECK ",message,": ",ok)
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
func frames(n: int) -> void:
	for i in n:
		await process_frame
func key(code: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
func wait_scene(suffix: String) -> bool:
	for i in 2500:
		if is_instance_valid(current_scene) and current_scene.scene_file_path.ends_with(suffix):
			return true
		OS.delay_msec(2)
		await process_frame
	printerr("Scene not reached: ",suffix)
	quit(1)
	return false
func _run() -> void:
	var save := root.get_node("SaveManager")
	var settings := root.get_node("AccessibilityManager")
	var director := root.get_node("CinematicDirector")
	change_scene_to_file("res://scenes/main/title_screen.tscn")
	await scene_changed
	await frames(3)
	var title: Node = current_scene
	check(title.section == "main", "home is interactive immediately")
	check(title.live.visible, "workshop enabled by default")
	settings.update_setting("reduced_motion",true)
	await frames(2)
	check(not title.live.visible,"reduced motion keeps still artwork")
	settings.update_setting("reduced_motion",false)
	var has_standalone_island := false
	for child in title.body.get_children():
		if child is Button and str(child.text).to_lower().contains("isla libre"):
			has_standalone_island = true
	check(not has_standalone_island, "main menu has no standalone Isla Libre mode")
	check(title.continue_button.disabled, "continue disabled without save")
	title.show_page("settings")
	check(title.body.get_child_count() == 2,"settings and back controls")
	settings.update_setting("master_volume",0.4)
	check(absf(settings.master_volume-0.4)<0.01,"audio setting stored")
	settings.update_setting("title_live_background",true)
	await frames(3)
	check(title.live.visible and title.live.get_child_count()==1,"live scene loads")
	settings.update_setting("title_live_background",false)
	await key(KEY_ESCAPE)
	check(title.section == "main","settings back to main")
	title.new_game_confirmation()
	check(title.section == "confirm","new game has warning/confirmation")
	title.launch_new_game()
	await scene_changed
	if current_scene.scene_file_path.ends_with("opening_gate.tscn"):
		current_scene._process(2.0)
	if not await wait_scene("chapter_one.tscn"):
		return
	await frames(3)
	var opening: Node = current_scene
	opening.skip_to_title_or_exit()
	await create_timer(0.6).timeout
	await key(KEY_ENTER)
	if not await wait_scene("chapter_play.tscn"):
		return
	await frames(8)
	var chapter: Node = current_scene
	var hud: CanvasLayer = chapter.hud
	check(director.is_playing,"arrival cinematic started")
	await key(KEY_ESCAPE)
	check(paused and hud.pause_menu.visible,"arrival cinematic paused")
	await key(KEY_ESCAPE)
	check(not paused,"arrival cinematic resumed")
	director.skip_sequence()
	await frames(10)
	check(save.valid_checkpoint(save.CHAPTER_AUTOSAVE),"arrival checkpoint available")
	await key(KEY_ESCAPE)
	check(paused and hud.pause_menu.visible,"gameplay paused")
	var pos: Vector3 = chapter.player.global_position
	Input.action_press("move_forward")
	await frames(10)
	Input.action_release("move_forward")
	check(chapter.player.global_position == pos,"player frozen")
	hud._pause_to_map()
	check(hud.navigation.expanded and paused and not hud.pause_menu.visible,"map is nested in pause")
	await key(KEY_ESCAPE)
	check(not hud.navigation.expanded and hud.pause_menu.visible and paused,"map back keeps simulation paused")
	hud.pause_menu.show_section("save")
	hud.pause_menu.confirm_copy(save.MANUAL_SLOTS[0])
	check(hud.pause_menu.section=="confirm","manual save requires confirmation")
	check(save.copy_checkpoint(save.MANUAL_SLOTS[0]),"manual record written")
	check(save.valid_checkpoint(save.MANUAL_SLOTS[0]),"manual record validates")
	hud.pause_menu.show_section()
	hud.pause_menu.confirm_leave("title")
	await key(KEY_ESCAPE)
	check(hud.pause_menu.section == "main" and paused,"cancel exit safely")
	hud._leave_pause("title")
	await scene_changed
	await frames(3)
	check(not paused and current_scene.scene_file_path.ends_with("title_screen.tscn"),"return to title unpauses")
	title = current_scene
	check(title.section=="main" and title.status.text.contains("LAST CHECKPOINT"),"direct return to saved game hub")
	check(not title.continue_button.disabled,"continue enabled with real checkpoint")
	title.load_record(save.MANUAL_SLOTS[0])
	await scene_changed
	await frames(8)
	check(current_scene.walking,"loaded manual walk checkpoint")
	check(save.requested_resume_slot.is_empty(),"resume request consumed once")
	root.get_node("AudioManager").stop_all()
	print("Menu flow: ", checks-failures, "/",checks," checks passed")
	root.get_node("AudioManager").stop_tree_audio()
	current_scene.queue_free()
	for _step in 30:
		OS.delay_msec(10)
		await process_frame
	quit(1 if failures else 0)
