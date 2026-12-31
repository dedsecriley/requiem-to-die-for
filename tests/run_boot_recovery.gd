extends SceneTree
## Run with a clean, disposable XDG_DATA_HOME.
const GATE := "res://scenes/main/opening_gate.tscn"
var failures := 0

func _init() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	print("CHECK ", message, ": ", ok)
	if not ok:
		failures += 1

func write_record(path: String, payload: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(payload))
	file.close()

func boot(expect_continue: bool) -> void:
	change_scene_to_file(GATE)
	await scene_changed
	check(current_scene.stage == "splash", "studio splash before menu")
	current_scene._process(3.0)
	await scene_changed
	check(current_scene.scene_file_path.ends_with("title_screen.tscn") and current_scene.continue_button.disabled != expect_continue, "title Continue availability")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var state := root.get_node("GameState")
	var slot: String = saves.CHAPTER_AUTOSAVE
	var path: String = saves.get_slot_path(slot)
	if OS.get_environment("XDG_DATA_HOME").is_empty() or saves.checkpoint_slots().any(saves.has_save):
		push_error("Use a clean disposable XDG_DATA_HOME")
		quit(1)
		return
	change_scene_to_file(GATE)
	await scene_changed
	var gate := current_scene
	gate._process(3.0)
	gate.acknowledge_disclaimer()
	check(gate._status.visible and gate.find_children("*", "Button", true, false).is_empty(), "silent loading status without controls")
	gate._deadline_ms = 0
	gate._process(0.01)
	var back: Button = gate._loading_box.get_child(-1)
	check(back.text == "Return to menu" and back.has_focus(), "timeout focuses recovery action")
	back.pressed.emit()
	await scene_changed
	check(current_scene.scene_file_path.ends_with("title_screen.tscn"), "timeout returns to menu")

	state.set_flag("sentinel", "saved")
	check(saves.save_game(slot, {"scene":"walk"}), "seed checkpoint")
	var good: Dictionary = saves.read_payload(slot)
	state.set_flag("sentinel", "live")
	var flags: Dictionary = state.story_flags.duplicate(true)
	var bytes := FileAccess.get_file_as_bytes(path)
	await boot(true)
	check(state.story_flags == flags and FileAccess.get_file_as_bytes(path) == bytes, "returning boot preserves flags and bytes")

	var bad := good.duplicate(true)
	bad.schema_version = "999.0.0"
	write_record(path, bad)
	check(not saves.valid_checkpoint(slot), "future schema rejected")
	bad = good.duplicate(true)
	for wallet in ["bad", {"balance":1}, {"balance":-1,"paid":{}}, {"balance":1.5,"paid":{}}, {"balance":2,"paid":[]}, {"balance":1,"paid":{"fare":"1"}}, {"balance":1,"paid":{},"earned":{"pay":-1}}]:
		bad.game_state.story_flags.personal_wallet = wallet
		write_record(path, bad)
		check(not saves.request_resume(slot) and saves.load_game(slot).is_empty(), "reject malformed wallet " + str(wallet))
	bytes = FileAccess.get_file_as_bytes(path)
	await boot(false)
	check(state.story_flags == flags and FileAccess.get_file_as_bytes(path) == bytes, "invalid record left intact")

	good.schema_version = "1.1.0"
	good.game_state.story_flags.personal_wallet = {"balance":1775,"paid":{"fare":25}}
	write_record(path, good)
	check(saves.valid_checkpoint(slot) and saves.load_game(slot).get("scene") == "walk", "legacy wallet without earned loads")
	check(state.pay_once("fare",25) and state.wallet_cents() == 1775, "legacy receipt prevents double debit")
	root.get_node("AudioManager").stop_all()
	current_scene.queue_free()
	var loads := root.get_node("OpeningLoads")
	for i in 1000:
		OS.delay_msec(10)
		await process_frame
		if i >= 25 and loads._pending.is_empty():
			break
	check(loads._pending.is_empty(), "abandoned requests drained")
	print("Boot recovery failures: ", failures)
	quit(int(failures > 0))
