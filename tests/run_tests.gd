extends SceneTree
## Headless automated regression test suite for WARSAW.
## Run with: godot --headless --path . --script res://tests/run_tests.gd

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)
		printerr("[FAIL] %s" % msg)


func _run_all() -> void:
	var game_state := root.get_node_or_null("GameState")
	var accessibility := root.get_node_or_null("AccessibilityManager")
	var dialogue := root.get_node_or_null("DialogueManager")
	var cinematic := root.get_node_or_null("CinematicDirector")
	var mission := root.get_node_or_null("MissionManager")
	var save_mgr := root.get_node_or_null("SaveManager")

	_assert(game_state != null, "GameState autoload missing")
	_assert(accessibility != null, "AccessibilityManager autoload missing")
	_assert(dialogue != null, "DialogueManager autoload missing")
	_assert(cinematic != null, "CinematicDirector autoload missing")
	_assert(mission != null, "MissionManager autoload missing")
	_assert(save_mgr != null, "SaveManager autoload missing")

	if _failures.is_empty():
		_test_canonical_rules(game_state, dialogue)
		_test_mission_state_machine(mission)
		_test_mission_02_flow(mission, game_state, cinematic)
		_test_cinematic_skip_and_restore(cinematic, game_state)
		_test_mission_01_cinematic_files(cinematic)
		_test_accessibility_settings(accessibility)
		_test_ambient_dialogue_cooldowns(dialogue)
		_test_save_load_roundtrip(save_mgr, game_state, mission)
		_test_scene_instantiation()
		_test_home_and_loading_ui()

	print("Requiem to Die For Headless Tests: %d passed, %d failed." % [_passed, _failures.size()])
	root.get_node("AudioManager").stop_all()
	# Fixed-FPS frames advance faster than the audio mixer. Let it release stopped streams.
	for _step in 20:
		OS.delay_msec(10)
		await process_frame
	quit(0 if _failures.is_empty() else 1)


func _test_canonical_rules(game_state: Node, dialogue: Node) -> void:
	_assert(game_state.can_npc_initiate_combat() == false, "NPCs must not initiate combat before player authorization")
	_assert(dialogue.get_loaded_line_count() >= 44, "Expected at least 44 Mission 01 + Mission 02 dialogue lines loaded")
	_assert(dialogue.has_line("m01_open_001"), "Missing m01_open_001 (Just the room.)")
	_assert(dialogue.has_line("m01_open_002"), "Missing m01_open_002 (I'm home.)")
	_assert(dialogue.has_line("m01_pro_001"), "Missing m01_pro_001")
	_assert(dialogue.has_line("m01_epi_013"), "Missing m01_epi_013")
	_assert(dialogue.has_line("m02_pro_001"), "Missing m02_pro_001")
	_assert(dialogue.has_line("m02_epi_004"), "Missing m02_epi_004")


func _test_mission_02_flow(mission: Node, game_state: Node, cinematic: Node) -> void:
	mission.start_mission("mission_02")
	_assert(mission.active_mission_id == "mission_02", "Active mission must be mission_02")
	_assert(cinematic.play_sequence_from_file("res://data/cinematics/mission_02/prologue.json"), "Mission 02 Prologue JSON must load")
	cinematic.skip_sequence()
	mission.set_phase(mission.Phase.GAMEPLAY)
	_assert(mission.current_checkpoint == "m02_inspect_truck", "Mission 02 gameplay checkpoint must be m02_inspect_truck")
	_assert(cinematic.play_sequence_from_file("res://data/cinematics/mission_02/epilogue.json"), "Mission 02 Epilogue JSON must load")
	cinematic.skip_sequence()
	mission.set_phase(mission.Phase.COMPLETE)
	_assert(game_state.business_state["founded"] == true, "Completing Mission 02 must mark Warsaw Motor Works founded")
	_assert(mission.get_next_mission_id("mission_02") == "mission_03", "Next mission after 02 must be mission_03")


func _test_mission_state_machine(mission: Node) -> void:
	_assert(mission.get_mission_count() == 16, "Campaign manifest must define 16 missions")
	mission.start_mission("mission_01")
	_assert(mission.current_phase == mission.Phase.PROLOGUE, "Mission 01 must start in PROLOGUE")
	mission.set_phase(mission.Phase.GAMEPLAY)
	_assert(mission.current_phase == mission.Phase.GAMEPLAY, "Mission 01 must transition to GAMEPLAY")
	mission.set_phase(mission.Phase.EPILOGUE)
	_assert(mission.current_phase == mission.Phase.EPILOGUE, "Mission 01 must transition to EPILOGUE")
	mission.set_phase(mission.Phase.COMPLETE)
	_assert(mission.current_phase == mission.Phase.COMPLETE, "Mission 01 must transition to COMPLETE")
	_assert(mission.get_next_mission_id("mission_01") == "mission_02", "Next mission after 01 must be mission_02")


func _test_cinematic_skip_and_restore(cinematic: Node, game_state: Node) -> void:
	var dummy_actor := Node3D.new()
	root.add_child(dummy_actor)
	cinematic.register_actor("char_wilhelm", dummy_actor)

	var test_seq := {
		"sequence_id": "test_skip_seq",
		"beats": [
			{
				"id": "b1",
				"duration": 5.0,
				"actors": [{"actor_id": "char_wilhelm", "position": [1.0, 0.0, 1.0]}],
			}
		],
		"end_state": {
			"player_mode": "ON_FOOT",
			"flags": {"test_skip_restored": true},
			"actors": [{"actor_id": "char_wilhelm", "position": [10.0, 0.0, 5.0]}],
		},
	}
	_assert(cinematic.play_sequence(test_seq), "CinematicDirector should start sequence")
	_assert(cinematic.is_playing == true, "CinematicDirector should be playing")
	cinematic.skip_sequence()
	_assert(cinematic.is_playing == false, "CinematicDirector should stop on skip")
	_assert(dummy_actor.global_position.is_equal_approx(Vector3(10.0, 0.0, 5.0)), "Skip must restore end_state actor transform")
	_assert(game_state.get_flag("test_skip_restored") == true, "Skip must restore end_state flags")
	_assert(game_state.player_mode == game_state.PlayerMode.ON_FOOT, "Skip must restore ON_FOOT player mode")

	cinematic.unregister_actor("char_wilhelm")
	dummy_actor.queue_free()


func _test_accessibility_settings(accessibility: Node) -> void:
	accessibility.update_setting("reduced_motion", true)
	_assert(accessibility.get_effective_camera_shake() == 0.0, "Reduced motion must zero camera shake")
	_assert(accessibility.get_effective_distortion() == 0.0, "Reduced motion must zero screen distortion")
	accessibility.update_setting("reduced_motion", false)
	accessibility.update_setting("nightmare_intensity", 0.5)
	_assert(is_equal_approx(accessibility.get_effective_distortion(), 0.5), "Nightmare intensity must scale distortion")


func _test_ambient_dialogue_cooldowns(dialogue: Node) -> void:
	var first: Dictionary = dialogue.pick_ambient_exchange("market_dona_rosa", "npc_rosa_test", 100.0)
	_assert(not first.is_empty(), "First ambient pick should succeed")
	var blocked: Dictionary = dialogue.pick_ambient_exchange("market_dona_rosa", "npc_rosa_test", 105.0)
	_assert(blocked.is_empty(), "Immediate repeat within cooldown must be blocked")
	var second: Dictionary = dialogue.pick_ambient_exchange("market_dona_rosa", "npc_rosa_test", 125.0)
	_assert(not second.is_empty(), "Pick after cooldown should succeed")
	_assert(second.get("dialogue_id") != first.get("dialogue_id"), "Ambient system should avoid repeating identical line")


func _test_save_load_roundtrip(save_mgr: Node, game_state: Node, mission: Node) -> void:
	game_state.adjust_relationship("mateo", 5)
	var expected_mateo: int = int(game_state.relationships["mateo"])
	_assert(save_mgr.save_game("test_slot", {"player_pos": [1, 2, 3]}), "Save game should succeed")
	game_state.relationships["mateo"] = 10
	var world_data: Dictionary = save_mgr.load_game("test_slot")
	_assert(int(game_state.relationships["mateo"]) == expected_mateo, "Load game must restore relationship state")
	_assert(world_data.has("player_pos"), "Load game must return world state")


func _test_mission_01_cinematic_files(cinematic: Node) -> void:
	_assert(cinematic.play_sequence_from_file("res://data/cinematics/mission_01/opening_memory.json"), "Mission 01 Opening Memory JSON must load and play")
	cinematic.skip_sequence()
	_assert(cinematic.is_playing == false, "Mission 01 Opening Memory must stop cleanly on skip")
	_assert(cinematic.play_sequence_from_file("res://data/cinematics/mission_01/prologue.json"), "Mission 01 Prologue JSON must load and play")
	cinematic.skip_sequence()
	_assert(cinematic.is_playing == false, "Mission 01 Prologue must stop cleanly on skip")
	_assert(cinematic.play_sequence_from_file("res://data/cinematics/mission_01/epilogue.json"), "Mission 01 Epilogue JSON must load and play")
	cinematic.skip_sequence()
	_assert(cinematic.is_playing == false, "Mission 01 Epilogue must stop cleanly on skip")


func _test_scene_instantiation() -> void:
	var main_packed: PackedScene = load("res://scenes/main/main.tscn")
	_assert(main_packed != null, "main.tscn must load cleanly")
	if main_packed:
		var inst := main_packed.instantiate()
		_assert(inst != null, "main.tscn must instantiate cleanly")
		# The map stays detached because this instance never binds a world.
		inst.get_node("HUD").navigation.free()
		inst.get_node("HUD").pause_menu.free()
		inst.free()
	var m01_packed: PackedScene = load("res://scenes/missions/mission_01/mission_01_world.tscn")
	_assert(m01_packed != null, "mission_01_world.tscn must load cleanly")
	if m01_packed:
		var world := m01_packed.instantiate()
		_assert(world != null, "mission_01_world.tscn must instantiate cleanly")
		world.free()


func _test_home_and_loading_ui() -> void:
	_assert(ResourceLoader.exists("res://assets/ui/backgrounds/bg_home_screen.png"), "bg_home_screen.png key art must exist")
	_assert(ResourceLoader.exists("res://assets/ui/backgrounds/bg_loading_split_memory.png"), "bg_loading_split_memory.png key art must exist")
	_assert(ResourceLoader.exists("res://assets/ui/requiem_logo_mark.png"), "requiem_logo_mark.png emblem must exist")
	var main_packed: PackedScene = load("res://scenes/main/main.tscn")
	if not main_packed:
		return
	var main_inst := main_packed.instantiate()
	root.add_child(main_inst)
	var hud := main_inst.get_node_or_null("HUD")
	_assert(hud != null, "HUD node must exist in main.tscn")
	if hud:
		_assert(hud.get("_loading_overlay") != null, "HUD must build _loading_overlay")
		_assert(hud.get("_home_screen") != null, "HUD must build _home_screen")
		_assert(hud.get("_chapter_panel") != null, "HUD must build _chapter_panel")
		_assert(hud.get("_controls_panel") != null, "HUD must build _controls_panel")
		_assert(hud.get("_credits_panel") != null, "HUD must build _credits_panel")
		var cb_called := [false]
		hud.call("show_loading_screen", "TEST LOAD", "Testing status...", 0.3, func() -> void: cb_called[0] = true)
		_assert(hud.get("_loading_active") == true, "show_loading_screen must activate loading overlay")
		_assert(hud.get("_loading_overlay").visible == true, "Loading overlay must be visible when active")
	if hud and not hud.navigation.get_parent(): hud.navigation.free()
	main_inst.queue_free()
