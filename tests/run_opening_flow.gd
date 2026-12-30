extends SceneTree
## Verifies the complete 5-step launch flow:
## 1. Full-screen "Retrograde Studios Presents" splash (zero UI clutter, unloaded after)
## 2. Full-page Legal & Content Disclaimer (fictional work + precaution, zero Isla Libre)
## 3. Nightmare Loading Scene (no startup breathing SFX, no Ready/Menu/Settings UI)
## 4. Clean "Click Anywhere to Start" Title Screen (no studio branding, no Isla Libre)
## 5. Click anywhere -> Mission 1 Opening Cutscene (chapter_play.tscn)
var failures := 0
var checks := 0

func _init() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	print("CHECK ", message, ": ", ok)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await process_frame

func wait_scene(suffix: String) -> bool:
	for i in 2500:
		if is_instance_valid(current_scene) and current_scene.scene_file_path.ends_with(suffix):
			return true
		OS.delay_msec(2)
		await process_frame
	return false

func run() -> void:
	var settings := root.get_node("AccessibilityManager")
	check(int(ProjectSettings.get_setting("application/run/max_fps")) == 30 and Engine.max_fps == 30, "30 FPS global cap")
	check(Engine.physics_ticks_per_second == 60, "60 Hz physics unchanged")
	settings.update_setting("reduced_motion", true)

	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await scene_changed
	await frames(3)
	check(current_scene.scene_file_path.ends_with("opening_gate.tscn"), "fresh launch enters studio splash")
	var gate: Node = current_scene
	check(gate.stage == "splash" and is_instance_valid(gate._splash_layer), "stage 1 is full-screen studio splash")
	var splash_buttons: Array = gate.find_children("*", "Button", true, false)
	var splash_labels: Array = gate._splash_layer.find_children("*", "Label", true, false)
	var splash_txt := " ".join(splash_labels.map(func(l): return l.text))
	check(splash_buttons.is_empty(), "studio splash has zero UI buttons or clutter")
	check(splash_txt.contains("Retrograde Studios") and splash_txt.contains("Presents"), "exact Retrograde Studios Presents text")
	check(not root.get_node("AudioManager")._music_player.playing, "no random opening music/static")

	# Advance past splash into full-page disclaimer
	gate._process(2.0)
	await frames(2)
	check(gate.stage == "disclaimer" and gate._splash_layer == null, "studio splash completely unloaded before disclaimer")
	var disc_labels: Array = gate._disclaimer_layer.find_children("*", "Label", true, false)
	var disc_txt := " ".join(disc_labels.map(func(l): return l.text)).to_lower()
	check(disc_txt.contains("fictional") and disc_txt.contains("precaution"), "disclaimer has fictional work + precaution notice")
	check(not disc_txt.contains("isla libre"), "disclaimer has zero Isla Libre mention")

	# Acknowledge disclaimer -> clean loading -> Nightmare Loading Scene
	gate.acknowledge_disclaimer()
	check(settings.content_warnings_acknowledged, "disclaimer acknowledgment persisted")
	check(gate.stage == "loading" and gate._disclaimer_layer == null, "disclaimer unloaded when loading begins")
	if not await wait_scene("chapter_one.tscn"):
		check(false, "threaded gate reached nightmare loading scene")
		quit(1)
		return

	var opening: Node = current_scene
	check(opening.is_running and opening.current_sequence == 1, "nightmare loading scene active")
	check(opening._sfx_ambience.playing and not opening._breathing.playing, "rain ambience plays with ZERO startup breathing SFX")
	check(not opening._blast.playing, "no abrupt launch blast")
	var loading_buttons: Array = opening._title_ui.find_children("*", "Button", true, false)
	check(loading_buttons.is_empty(), "zero Ready/Main Menu/Settings buttons during loading scene")

	# Hold skip -> clean post-nightmare Title Screen
	await frames(15)
	Input.action_press("cinematic_skip")
	await frames(55)
	Input.action_release("cinematic_skip")
	check(opening.current_sequence == 6 and not opening.is_running, "hold skips to post-nightmare title screen")
	check(opening._title_ui.is_title_active, "title screen active")
	check(not opening._wilhelm.visible and opening._wilhelm.process_mode == Node.PROCESS_MODE_DISABLED, "3D valley suspended at title")

	var title_labels: Array = opening._title_ui._title_root.find_children("*", "Label", true, false)
	var title_txt := " ".join(title_labels.map(func(l): return l.text)).to_lower()
	check(title_txt.contains("click anywhere to start"), "clean Click Anywhere to Start prompt shown")
	check(not title_txt.contains("retrograde"), "zero Retrograde Studios branding on post-nightmare title")
	check(not title_txt.contains("isla libre"), "zero Isla Libre mention on post-nightmare title")

	# Wait past debounce and click anywhere -> Mission 1 Opening Cutscene
	await create_timer(0.55).timeout
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	await frames(3)
	if not await wait_scene("chapter_play.tscn"):
		check(false, "click anywhere transitioned to Mission 1 opening cutscene")
		quit(1)
		return
	var director := root.get_node("CinematicDirector")
	check(director.is_playing and director.current_sequence_id == "airport_preview", "Mission 1 opening cutscene started")

	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	current_scene.queue_free()
	await frames(8)
	print("Opening flow: ", checks - failures, "/", checks, " passed")
	quit(1 if failures else 0)
