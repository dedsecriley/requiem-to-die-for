extends SceneTree

var failures := 0
var checks := 0
var game

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func use_at(point: Vector3) -> void:
	game.player.global_position = point
	game.player.velocity = Vector3.ZERO
	await physics_frame
	for down in [true,false]:
		var action := InputEventAction.new()
		action.action = "interact"
		action.pressed = down
		root.push_input(action,true)
		await process_frame

func _run() -> void:
	var saves := root.get_node("SaveManager")
	if saves.has_save("chapter_one_preview"):
		printerr("Use a disposable profile")
		quit(1)
		return
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	game = current_scene
	var state := root.get_node("GameState")
	var director := root.get_node("CinematicDirector")
	await process_frame
	director.skip_sequence()
	await process_frame
	var initial: Dictionary = state.story_flags.duplicate(true)
	var locations := []
	for choice in 4:
		state.story_flags = initial.duplicate(true)
		game._enter("choice")
		game._choose(choice)
		check(game.stage=="exit" and state.wallet_cents()==1400,"consultation charge")
		game.player.global_position = game.target
		await process_frame
		await process_frame
		check(game.stage=="shop" and game.shop_step=="followup","follow-up on leaving clinic")
		check(not locations.has(game.target),"distinct appointment outcome")
		locations.append(game.target)
		check(not game._mission_scene.mateo_companion.visible,"no early reveal")
		game.hud._refresh_journal()
		check(game.hud._journal_summary_label.text.contains(state.get_flag("ruiz_note")),"journal reflects reply")
		await use_at(game.COUNTER)
		check(game.shop_step=="followup" and game.shop_time==0,"cannot skip follow-up")
		await use_at(game.target)
		game._shop_tick(4)
		check(state.get_flag("ruiz_followup","")==game.AFTERCARE[choice][0],"correct branch saved")
		check(game.shop_step=="produce","produce first")
		await use_at(game.target)
		game.player.global_position = game.COUNTER
		game._shop_tick(2)
		check(game.shop_step=="produce" and game.shop_time==0,"walk away cancels")
		await use_at(game.target)
		game._shop_tick(2)
		game.saved_chapter = saves.load_game(game.save_slot)
		game._enter("shop",true)
		check(game.shop_step=="avocados" and state.wallet_cents()==1400,"restore between items")
		await use_at(game.target)
		game._shop_tick(2)
		check(game.shop_step=="checkout" and not game._mission_scene.mateo_companion.visible,"checkout before reunion")
		if choice==3:
			state.pay_once("test_expense",1400)
		await use_at(game.target)
		game._shop_tick(2)
		check(game.stage=="reunion" and director.is_playing and game._mission_scene.mateo_companion.visible,"recognition at checkout")
		check(state.get_flag("navarro_bag",[]).size()==2,"groceries retained")
		if choice==3:
			check(state.wallet_cents()==0 and state.get_flag("navarro_due_cents")==75,"store credit")
		else:
			check(state.wallet_cents()==1325 and state.pay_once("m1_groceries",75) and state.wallet_cents()==1325,"single charge")
		director.skip_sequence()
		await process_frame
		check(game.stage=="beach","reunion leads to beach")
		game.walk_line = 6
		game.speech_time = 0
		game.player.global_position = game.target
		game._walk_talk(1)
		check(state.get_flag("beach_reflection","")==game.BEACH_NOTES[game.AFTERCARE[choice][0]],"beach callback")
		director.skip_sequence()
		await process_frame
		if game.stage=="offer" and director.is_playing:
			director.skip_sequence()
			await process_frame
		check(not director.is_playing,"scene released before next case")
		game.walk_line = 0
		print("Route ",choice," complete")
	print("Aftercare checks ",checks," failures ",failures)
	quit(1 if failures else 0)
