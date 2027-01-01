extends Node3D
## Root controller for WARSAW. Coordinates Puerto Solís world, characters, vehicle,
## cinematic camera, dynamic lighting presets, and Mission 01 progression.

@onready var hud: CanvasLayer = $HUD
@onready var cinematic_camera: Camera3D = $CinematicCamera
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $SunLight
@onready var world_root: Node3D = $WorldRoot

var save_slot := SaveManager.DEFAULT_SLOT
var _replaying := false
var _part := ""
var use_modular_cast := false
var connected_highway := false
var _mission_scene: Node = null
var _opening_scene: Node = null
var _menu_cam_time: float = 0.0
var solis_atmosphere: Node3D = null
var solis_daily_life: Node = null
var solis_neighborhood_doors: Node3D = null
var inter_island_transit: Node3D = null


func _ready() -> void:
	CinematicDirector.set_cinematic_camera(cinematic_camera)
	CinematicDirector.lighting_preset_requested.connect(_apply_lighting_preset)
	CinematicDirector.sequence_finished.connect(_on_cinematic_finished)

	hud.chapter_requested.connect(_start)
	hud.start_mission_requested.connect(_on_start_mission_01)
	hud.continue_requested.connect(_on_continue_saved)
	hud.replay_prologue_requested.connect(_on_replay_prologue)
	hud.replay_epilogue_requested.connect(_on_replay_epilogue)
	hud.replay_opening_cinematic_requested.connect(_on_play_opening_cinematic)

	_apply_lighting_preset("golden_hour_viewpoint")
	_load_world()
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


func _load_world() -> void:
	if _mission_scene and is_instance_valid(_mission_scene):
		return
	var scene_path := "res://scenes/missions/mission_01/mission_01_world.tscn"
	if ResourceLoader.exists(scene_path):
		var packed: PackedScene = load(scene_path)
		if packed:
			_mission_scene = packed.instantiate()
			_mission_scene.use_modular_cast = use_modular_cast
			_mission_scene.connected_highway = connected_highway
			world_root.add_child(_mission_scene)
			if _mission_scene.has_method("bind_hud"):
				_mission_scene.call("bind_hud", hud)
			_mission_scene.checkpoint_reached.connect(_save_checkpoint)
			_mission_scene.community_progressed.connect(_save_community_checkpoint)
			MoralityManager.reward_consumed.connect(func(_id: String,_hp: float,_stamina: float): _save_community_checkpoint())
			_mission_scene.epilogue_requested.connect(_begin_epilogue)
			solis_atmosphere = preload("res://scripts/world/solis_atmosphere.gd").new()
			solis_atmosphere.setup(self, _mission_scene, world_env, sun_light)
			add_child(solis_atmosphere)
			solis_daily_life = preload("res://scripts/world/solis_daily_life.gd").new()
			solis_daily_life.setup(self, _mission_scene, hud)
			add_child(solis_daily_life)
			solis_neighborhood_doors = preload("res://scripts/world/solis_neighborhood_doors.gd").new()
			solis_neighborhood_doors.setup(_mission_scene, hud)
			add_child(solis_neighborhood_doors)
			inter_island_transit = preload("res://scripts/world/inter_island_transit.gd").new()
			inter_island_transit.setup(_mission_scene, hud)
			add_child(inter_island_transit)


func _on_start_mission_01() -> void:
	_start("mission_01")


func _start(id: String) -> void:
	if CinematicDirector.is_playing or not MissionManager.definition(id).has("runtime"):
		return
	MissionManager.start_mission(id)
	_play(MissionManager.current_checkpoint)


func _play(part: String) -> void:
	_part = part
	if not CinematicDirector.play_sequence_from_file(MissionManager.sequence_path(part)):
		_part = ""
		_replaying = false
		CinematicDirector.restore_preview()
		hud.show_home()


func _begin_epilogue() -> void:
	MissionManager.set_phase(MissionManager.Phase.EPILOGUE)
	_play("epilogue")


func _save_checkpoint() -> void:
	if not SaveManager.save_game(save_slot, _mission_scene.checkpoint_state()):
		push_error("Could not save campaign checkpoint")


func _on_continue_saved() -> void:
	var world_data := SaveManager.load_game(save_slot)
	if world_data.is_empty() or MissionManager.runtime().is_empty():
		hud.show_home()
		return
	match MissionManager.current_phase:
		MissionManager.Phase.PROLOGUE:
			var opening: String = MissionManager.runtime().get("opening", "prologue")
			_play(opening if MissionManager.current_checkpoint == opening else "prologue")
		MissionManager.Phase.EPILOGUE:
			_play("epilogue")
		MissionManager.Phase.COMPLETE:
			_show_completion()
		MissionManager.Phase.GAMEPLAY:
			GameState.set_mode(GameState.PlayerMode.ON_FOOT)
			_mission_scene.restore_world_state(world_data)
			_apply_lighting_preset("afternoon_coast")
		_:
			hud.show_home()


func _show_completion() -> void:
	GameState.set_mode(GameState.PlayerMode.MENU)
	var id := MissionManager.active_mission_id
	hud.show_completion(id, MissionManager.get_next_mission_id(id))


func _on_replay_prologue() -> void:
	_replay("prologue")


func _on_replay_epilogue() -> void:
	_replay("epilogue")


func _on_play_opening_cinematic() -> void:
	if _opening_scene and is_instance_valid(_opening_scene):
		_opening_scene.queue_free()
	var packed: PackedScene = load("res://cinematics/opening/opening_cinematic.tscn")
	if not packed:
		return
	GameState.set_mode(GameState.PlayerMode.CINEMATIC)
	AudioManager.stop_all()
	world_root.hide()
	world_root.process_mode = Node.PROCESS_MODE_DISABLED
	var previous_environment := world_env.environment
	var previous_hud_layer: int = hud.layer
	hud.layer = 40
	world_env.environment = null
	sun_light.hide()
	_opening_scene = packed.instantiate()
	add_child(_opening_scene)
	_opening_scene._title_ui.pause_requested.connect(hud._open_pause)
	_opening_scene.opening_finished.connect(func(_skipped: bool) -> void:
		if _opening_scene and is_instance_valid(_opening_scene):
			_opening_scene.queue_free()
			_opening_scene = null
		world_root.show()
		world_root.process_mode = Node.PROCESS_MODE_INHERIT
		world_env.environment = previous_environment
		hud.layer = previous_hud_layer
		sun_light.show()
		GameState.set_mode(GameState.PlayerMode.MENU)
		hud.show_home()
		AudioManager.play_music("res://assets/audio/music/warsaw_main_theme.wav", -8.0)
	)


func _replay(part: String) -> void:
	if CinematicDirector.is_playing or MissionManager.current_phase != MissionManager.Phase.COMPLETE:
		return
	_replaying = true
	CinematicDirector.begin_preview()
	_play(part)


func _on_cinematic_finished(_sequence_id: String, _skipped: bool) -> void:
	var finished := _part
	_part = ""
	if _replaying:
		_replaying = false
		_show_completion()
	elif finished == "prologue":
		MissionManager.set_phase(MissionManager.Phase.GAMEPLAY)
		_mission_scene.call(MissionManager.runtime().entry)
		_save_checkpoint()
	elif finished == "epilogue":
		MissionManager.set_phase(MissionManager.Phase.COMPLETE)
		if MissionManager.active_mission_id == "mission_01":
			GameState.unlock_isla_libre()
			if hud and hud.has_method("show_morality_notification"):
				hud.show_morality_notification("Isla Libre unlocked — 1976 Regional Bus & Coastal Train now active.")
		_save_checkpoint()
	elif not finished.is_empty():
		MissionManager.set_checkpoint("prologue")
		_play("prologue")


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

## Optional deeds may create a stable on-foot checkpoint without advancing the main objective.
func _save_community_checkpoint() -> void:
	if GameState.player_mode == GameState.PlayerMode.ON_FOOT and MissionManager.current_phase == MissionManager.Phase.GAMEPLAY and not CinematicDirector.is_playing and not CinematicDirector.is_previewing():
		_save_checkpoint()
