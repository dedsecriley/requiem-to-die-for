extends Node3D
## Root controller for WARSAW. Coordinates Puerto Solís world, characters, vehicle,
## cinematic camera, dynamic lighting presets, and Mission 01 progression.

@onready var hud: CanvasLayer = $HUD
@onready var cinematic_camera: Camera3D = $CinematicCamera
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $SunLight
@onready var world_root: Node3D = $WorldRoot

var _mission_scene: Node = null
var _opening_scene: Node = null
var _menu_cam_time: float = 0.0


func _ready() -> void:
	CinematicDirector.set_cinematic_camera(cinematic_camera)
	CinematicDirector.lighting_preset_requested.connect(_apply_lighting_preset)
	CinematicDirector.sequence_finished.connect(_on_cinematic_finished)

	hud.start_mission_requested.connect(_on_start_mission_01)
	hud.start_mission_02_requested.connect(_on_start_mission_02)
	hud.continue_requested.connect(_on_continue_saved)
	hud.replay_prologue_requested.connect(_on_replay_prologue)
	hud.replay_epilogue_requested.connect(_on_replay_epilogue)
	hud.replay_opening_cinematic_requested.connect(_on_play_opening_cinematic)

	_apply_lighting_preset("golden_hour_viewpoint")
	_load_mission_01_world()
	AudioManager.play_music("res://assets/audio/music/warsaw_main_theme.wav", -8.0)


func _process(delta: float) -> void:
	# Slow atmospheric 3D camera drift overlooking 1976 Puerto Solís while in the Main Menu
	if GameState.player_mode == GameState.PlayerMode.MENU and cinematic_camera and not CinematicDirector.is_playing:
		_menu_cam_time += delta * 0.14
		cinematic_camera.current = true
		cinematic_camera.fov = 48.0
		var px := 12.0 + sin(_menu_cam_time) * 5.0
		var pz := 21.0 + cos(_menu_cam_time * 0.7) * 2.0
		cinematic_camera.global_position = Vector3(px, 3.4, pz)
		cinematic_camera.look_at(Vector3(24.0, 1.8, 35.5), Vector3.UP)


func _load_mission_01_world() -> void:
	if _mission_scene and is_instance_valid(_mission_scene):
		return
	var scene_path := "res://scenes/missions/mission_01/mission_01_world.tscn"
	if ResourceLoader.exists(scene_path):
		var packed: PackedScene = load(scene_path)
		if packed:
			_mission_scene = packed.instantiate()
			world_root.add_child(_mission_scene)
			if _mission_scene.has_method("bind_hud"):
				_mission_scene.call("bind_hud", hud)


func _on_start_mission_01() -> void:
	_load_mission_01_world()
	MissionManager.start_mission("mission_01")
	# Begin with the 7-shot Opening Wartime Memory & Bedroom Awakening framing sequence
	CinematicDirector.play_sequence_from_file("res://data/cinematics/mission_01/opening_memory.json")


func _on_start_mission_02() -> void:
	_load_mission_01_world()
	MissionManager.start_mission("mission_02")
	CinematicDirector.play_sequence_from_file("res://data/cinematics/mission_02/prologue.json")


func _on_continue_saved() -> void:
	_load_mission_01_world()
	var world_data := SaveManager.load_game()
	if _mission_scene and _mission_scene.has_method("restore_world_state"):
		_mission_scene.call("restore_world_state", world_data)
	if MissionManager.current_phase == MissionManager.Phase.PROLOGUE:
		CinematicDirector.play_sequence_from_file("res://data/cinematics/mission_01/prologue.json")
	elif MissionManager.current_phase == MissionManager.Phase.EPILOGUE:
		CinematicDirector.play_sequence_from_file("res://data/cinematics/mission_01/epilogue.json")
	else:
		GameState.set_mode(GameState.PlayerMode.ON_FOOT)
		if _mission_scene and _mission_scene.has_method("activate_gameplay_camera"):
			_mission_scene.call("activate_gameplay_camera")


func _on_replay_prologue() -> void:
	MissionManager.set_phase(MissionManager.Phase.PROLOGUE)
	CinematicDirector.play_sequence_from_file("res://data/cinematics/mission_01/prologue.json")


func _on_replay_epilogue() -> void:
	MissionManager.set_phase(MissionManager.Phase.EPILOGUE)
	CinematicDirector.play_sequence_from_file("res://data/cinematics/mission_01/epilogue.json")


func _on_play_opening_cinematic() -> void:
	if _opening_scene and is_instance_valid(_opening_scene):
		_opening_scene.queue_free()
	var packed: PackedScene = load("res://cinematics/opening/opening_cinematic.tscn")
	if not packed:
		return
	GameState.set_mode(GameState.PlayerMode.CINEMATIC)
	AudioManager.play_music("none")
	_opening_scene = packed.instantiate()
	add_child(_opening_scene)
	_opening_scene.opening_finished.connect(func(_skipped: bool) -> void:
		if _opening_scene and is_instance_valid(_opening_scene):
			_opening_scene.queue_free()
			_opening_scene = null
		GameState.set_mode(GameState.PlayerMode.MENU)
		hud.get("_home_screen").visible = true
		AudioManager.play_music("res://assets/audio/music/warsaw_main_theme.wav", -8.0)
	)


func _on_cinematic_finished(sequence_id: String, _skipped: bool) -> void:
	if sequence_id == "m01_opening_memory":
		CinematicDirector.play_sequence_from_file("res://data/cinematics/mission_01/prologue.json")
	elif sequence_id == "m01_prologue":
		MissionManager.set_phase(MissionManager.Phase.GAMEPLAY)
		if _mission_scene and _mission_scene.has_method("begin_interactive_gameplay"):
			_mission_scene.call("begin_interactive_gameplay")
		SaveManager.save_game("slot_01", {"checkpoint": "gameplay_neighborhood"})
	elif sequence_id == "m01_epilogue":
		MissionManager.set_phase(MissionManager.Phase.COMPLETE)
		SaveManager.save_game("slot_01", {"checkpoint": "complete"})
	elif sequence_id == "m02_prologue":
		MissionManager.set_phase(MissionManager.Phase.GAMEPLAY)
		if _mission_scene and _mission_scene.has_method("begin_mission_02_gameplay"):
			_mission_scene.call("begin_mission_02_gameplay")
		SaveManager.save_game("slot_01", {"checkpoint": "m02_inspect_truck"})
	elif sequence_id == "m02_epilogue":
		MissionManager.set_phase(MissionManager.Phase.COMPLETE)
		SaveManager.save_game("slot_01", {"checkpoint": "m02_complete"})


func _apply_lighting_preset(preset_name: String) -> void:
	if not sun_light or not world_env or not world_env.environment:
		return
	var env := world_env.environment
	hud.set_nightmare_overlay(preset_name == "nightmare_monsoon")
	match preset_name:
		"afternoon_coast":
			sun_light.light_color = Color(1.0, 0.92, 0.78)
			sun_light.light_energy = 0.96
			sun_light.rotation_degrees = Vector3(-35.0, 38.0, 0.0)
			env.ambient_light_color = Color(0.52, 0.64, 0.78)
			env.ambient_light_energy = 0.36
			env.tonemap_mode = Environment.TONE_MAPPER_ACES
			env.tonemap_exposure = 0.86
			env.fog_enabled = true
			env.fog_light_color = Color(0.75, 0.85, 0.92)
			env.fog_density = 0.0022
		"dusk_home":
			sun_light.light_color = Color(1.0, 0.68, 0.45)
			sun_light.light_energy = 0.85
			sun_light.rotation_degrees = Vector3(-14.0, 62.0, 0.0)
			env.ambient_light_color = Color(0.45, 0.38, 0.48)
			env.ambient_light_energy = 0.4
			env.fog_enabled = true
			env.fog_light_color = Color(0.65, 0.48, 0.44)
			env.fog_density = 0.0035
		"nightmare_monsoon":
			sun_light.light_color = Color(0.42, 0.52, 0.66)
			sun_light.light_energy = 0.25
			sun_light.rotation_degrees = Vector3(-55.0, -25.0, 0.0)
			env.ambient_light_color = Color(0.14, 0.19, 0.26)
			env.ambient_light_energy = 0.35
			env.fog_enabled = true
			env.fog_light_color = Color(0.16, 0.22, 0.28)
			env.fog_density = 0.02 + AccessibilityManager.nightmare_intensity * 0.025
		"predawn_bedroom":
			sun_light.light_color = Color(0.55, 0.66, 0.86)
			sun_light.light_energy = 0.45
			sun_light.rotation_degrees = Vector3(-18.0, -40.0, 0.0)
			env.ambient_light_color = Color(0.24, 0.3, 0.42)
			env.ambient_light_energy = 0.45
			env.fog_enabled = false
		"clinic_midday":
			sun_light.light_color = Color(1.0, 0.96, 0.88)
			sun_light.light_energy = 1.25
			sun_light.rotation_degrees = Vector3(-52.0, 20.0, 0.0)
			env.ambient_light_color = Color(0.68, 0.66, 0.6)
			env.ambient_light_energy = 0.65
			env.fog_enabled = false
		"golden_hour_viewpoint":
			sun_light.light_color = Color(1.0, 0.72, 0.42)
			sun_light.light_energy = 1.2
			sun_light.rotation_degrees = Vector3(-12.0, 74.0, 0.0)
			env.ambient_light_color = Color(0.64, 0.52, 0.48)
			env.ambient_light_energy = 0.5
			env.fog_enabled = true
			env.fog_light_color = Color(0.88, 0.68, 0.52)
			env.fog_density = 0.003
