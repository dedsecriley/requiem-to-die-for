extends SceneTree
## Writer/reader probes: use a fresh XDG profile per reader, copying only the
## selected writer fixture into saves/chapter_one_preview.json.
var failures := 0
var checks := 0
var gs: Node
var sm: Node
var cd: Node
var game
var traffic
var transit

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _run() -> void:
	gs = root.get_node("GameState")
	sm = root.get_node("SaveManager")
	cd = root.get_node("CinematicDirector")
	if "--read" in OS.get_cmdline_user_args():
		await read_fixture()
	else:
		await write_fixtures()
	print("LIVING_CITY_RELOAD checks=",checks," failures=",failures)
	cd.abort_for_scene_change()
	root.get_node("AudioManager").stop_tree_audio()
	unload_current_scene()
	var until := Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<until:
		await process_frame
		OS.delay_msec(5)
	quit(1 if failures else 0)

func snapshot(id: String) -> void:
	check(sm.valid_checkpoint(sm.CHAPTER_AUTOSAVE), "valid checkpoint "+id)
	check(DirAccess.copy_absolute(sm.get_slot_path(sm.CHAPTER_AUTOSAVE),sm.get_slot_path(id))==OK,"fixture "+id)
	print("FIXTURE ",id," ",sm.slot_description(sm.CHAPTER_AUTOSAVE))

func vec(a: Array) -> Vector3:
	return Vector3(a[0],a[1],a[2])

func write_fixtures() -> void:
	check(not sm.has_save(sm.CHAPTER_AUTOSAVE),"disposable profile")
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	game = current_scene
	cd.skip_sequence()
	game._enter("complete")
	traffic = game.palmas
	transit = game.inter_island_transit
	var parent: Node = game.player.get_parent()
	var original_layer: int = game.player.collision_layer
	var original_mask: int = game.player.collision_mask
	root.get_node("HealthSystem").health = 74.0
	game.player.restore_view([0.8,-0.2,false])
	# Pause/map: normal tree pause freezes simulation without hiding street.
	traffic._physics_process(0.01)
	game.hud._open_pause()
	check(paused and traffic.visible,"pause preserves street")
	game.hud._pause_to_map()
	check(paused and traffic.visible and game.hud.navigation.expanded,"map preserves street")
	game.hud._close_map()
	game.hud._resume_pause()
	check(not paused and traffic.visible,"pause/map returns")
	for n in 2:
		game.player.global_position = Vector3(0,0.3,240 if n==0 else 230)
		game._sync_connected_region()
		check(gs.active_region==("isla_libre" if n==0 else "puerto_solis"),"walk across boundary")
	# Actual route motion is tested by run_coast_link in both directions.
	for kind in ["train","bus"]:
		for target in [2,1,0]:
			var origin: int = 0 if target==2 else target+1
			game.player.global_position = transit._platform(kind,origin)
			var balance: int = gs.wallet_cents()
			transit.board_transit(kind,origin)
			check(transit.selected==kind,"board "+kind)
			check(transit._buy(target),"ticket "+kind)
			if kind=="train" and target==2:
				transit._physics_process(9.0)
				snapshot("interrupted_train")
				var payload: Dictionary = sm.read_payload(sm.CHAPTER_AUTOSAVE)
				check(vec(payload.world_state.position).distance_to(transit._platform(kind,origin))<0.01,"mid-trip origin")
				check(int(payload.game_state.story_flags.personal_wallet.balance)==gs.wallet_cents(),"paid receipt durable")
			for i in 2000:
				transit._physics_process(0.1)
				if not transit.riding:
					break
			check(not transit.riding and game.player.visible and game.player.get_parent()==parent,"ride ends")
			check(game.player.collision_layer==original_layer and game.player.collision_mask==original_mask and game.player.player_camera.current,"camera and collision")
			check(gs.wallet_cents()==balance-transit._fare(kind,origin,target),"fare charged once")
			check(gs.active_region==("isla_libre" if target==2 else "puerto_solis"),"region "+kind)
			snapshot(kind+"_"+str(target))
			await process_frame
	# Manual and exit backup must serialize current coordinates instead of last transit stop.
	game.player.global_position = Vector3(46,0.15,155.5)
	game.hud._open_pause()
	check(game.hud.pause_menu._refresh_checkpoint(),"manual save refresh")
	check(sm.copy_checkpoint(sm.MANUAL_SLOTS[0]),"manual copy")
	check(sm.copy_checkpoint(sm.EXIT_SLOT),"exit backup")
	game.hud._resume_pause()
	snapshot("manual")
	check(vec(sm.read_payload(sm.EXIT_SLOT).world_state.position).distance_to(game.player.global_position)<0.01,"exit backup current")
	# Confirmed commute stage must validate, even when it starts a cinematic.
	game._enter("commute")
	snapshot("commute")
	# Legacy connected-region recovery: omit location_region and retain stale saved GameState.
	var legacy: Dictionary = sm.read_payload("train_2")
	legacy.world_state.erase("location_region")
	legacy.world_state.erase("view")
	legacy.game_state.active_region = "puerto_solis"
	legacy.schema_version = "1.1.0"
	var file := FileAccess.open(sm.get_slot_path("legacy"),FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	check(sm.valid_checkpoint("legacy") and sm.slot_description("legacy").begins_with("Isla Libre"),"legacy label from coordinates")

func read_fixture() -> void:
	var payload: Dictionary = sm.read_payload(sm.CHAPTER_AUTOSAVE)
	check(sm.valid_checkpoint(sm.CHAPTER_AUTOSAVE),"record valid")
	var w: Dictionary = payload.world_state
	check(sm.resume_scene_for_slot(sm.CHAPTER_AUTOSAVE).ends_with("chapter_play.tscn"),"connected scene")
	change_scene_to_file("res://scenes/main/title_screen.tscn")
	await scene_changed
	check(not current_scene.continue_button.disabled,"continue enabled")
	check(current_scene.status.text.contains(sm.slot_description(sm.CHAPTER_AUTOSAVE)),"home checkpoint label")
	current_scene.load_record(sm.CHAPTER_AUTOSAVE)
	await scene_changed
	game = current_scene
	check(game.stage==w.stage,"stage restored")
	check(gs.wallet_cents()==int(payload.game_state.story_flags.get("personal_wallet",{}).get("balance",1800)),"wallet restored")
	check(gs.get_flag("personal_wallet",{}).get("paid",{})==payload.game_state.story_flags.get("personal_wallet",{}).get("paid",{}),"receipts restored")
	check(absf(root.get_node("HealthSystem").health-float(payload.health_state.health))<0.1,"health restored")
	var mm := root.get_node("MissionManager")
	check(Array(mm.completed_missions)==Array(payload.mission_state.completed_missions),"mission completion restored")
	if w.stage=="complete":
		check(game.player.global_position.distance_to(vec(w.position))<0.2,"player position restored")
		check(game.sedan.global_position.distance_to(vec(w.car))<0.2,"sedan restored")
		check(game.player.visible and game.player.player_camera.current and gs.player_mode==gs.PlayerMode.ON_FOOT,"on foot camera restored")
		check(gs.active_region==sm.checkpoint_region(w),"active region restored")
		check(not game.inter_island_transit.riding and not game.palmas.aboard,"no phantom ride")
		if w.has("view"):
			check(is_equal_approx(float(game.player.view_state()[0]),float(w.view[0])),"camera yaw restored")
	else:
		check(w.stage=="commute" and cd.is_playing,"commute cinematic resumes")
