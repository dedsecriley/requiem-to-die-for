extends Node3D
## Deterministic opening timeline; 30 FPS render budget, 60 Hz simulation and source animation.
## 0-7s:   Blackout POV + LowPass consciousness recovery + Eyelid Vignette opening amidst crossfire
## 7-15s:  LayToIdle + Wilhelm grabs his 1968 M16A1 service rifle + FP-to-TPS smooth transition
## 15-25s: Full Vietnam valley battlefield chaos — 7 US infantry squad soldiers firing/advancing,
##         sandbag bunkers, blast craters, burning hut ruins, downed Huey wreckage, 3 airborne Hueys, mortar blasts
## 25-43s: Helicopter impact and distance-sampled armed sprint
## 43-52s: Hurdle, concealed pit collapse and hard cut to black
## 52-60s: Silence -> piano and surf -> Interactive Distressed Title Screen

signal cue_started(at: float, path: String, db: float, pitch: float)

signal opening_finished(skipped: bool)

const CharacterRigScript := preload("res://scripts/character/character_rig.gd")
const QualityManagerScript := preload("res://cinematics/opening/quality_manager.gd")
const TitleOverlayScript := preload("res://cinematics/opening/title/title_overlay.gd")

const GET_UP := preload("res://assets/kits/cast/wilhelm_lay_to_idle.tres")
const HUEY := "res://assets/kits/vehicles/valley_huey.glb"
const HUTS := [Vector3(10.8, 0.0, -26.5), Vector3(-10.6, 0.0, -48.5)]
const RUINS := [Vector3(-8.8, 0.0, -19.5), Vector3(9.2, 0.0, -38.5), Vector3(-8.6, 0.0, -61.5)]
const WRECK := Vector3(7.4, 0.0, -51.0)
const IMPACT_TIME := 27.0
const OPENING_DURATION_SECONDS := 30.0
const TIMELINE_SCALE := 52.0 / OPENING_DURATION_SECONDS

var elapsed: float = 0.0
var is_running: bool = false
var current_sequence: int = 1

var _cam: Camera3D = null
var _wilhelm: Node3D = null
var _rise_player: AnimationPlayer
var _rise_skeleton: Skeleton3D
var _wilhelm_rifle: Node3D = null
var _wilhelm_hand_attach: BoneAttachment3D = null
var _ground_rifle: Node3D = null
var _dropped_trap_rifle: Node3D = null

var _squad_soldiers: Array[Dictionary] = []
var _fire_lights: Array[OmniLight3D] = []
var _mortar_events: Array[Dictionary] = []

var _huey_a: Node3D = null
var _huey_b: Node3D = null
var _huey_crash: Node3D = null
var _wreck: Node3D
var _crash_smoke: CPUParticles3D = null
var _mud_splash: CPUParticles3D = null
var _last_stride := -1
var _trap_node: Node3D = null
var _title_ui: CanvasLayer = null
var _quality_mgr: Node = null

var _breathing: AudioStreamPlayer
var _body_audio: AudioStreamPlayer
var _impact_audio: AudioStreamPlayer
var _gun_audio: AudioStreamPlayer
var _opponent: Node3D
var _log_bounds: AABB
var _flash: MeshInstance3D
var _blast: AudioStreamPlayer
var _sfx_ambience: AudioStreamPlayer = null
var _sfx_heartbeat: AudioStreamPlayer = null
var _sfx_huey: AudioStreamPlayer = null
var _sfx_steps: AudioStreamPlayer = null
var _sfx_climax: AudioStreamPlayer = null
var _title_music: AudioStreamPlayer = null

var _seq_entered := {}
var _finished := false
var _look := Vector2.ZERO
var _suspended_world: Array[Dictionary] = []


func _ready() -> void:
	_quality_mgr = Node.new()
	_quality_mgr.name = "QualityManager"
	_quality_mgr.set_script(QualityManagerScript)
	add_child(_quality_mgr)

	_build_environment_and_lighting()
	_build_vietnam_valley()
	_spawn_cast_and_helicopters()
	_build_audio_players()

	_cam = Camera3D.new()
	_cam.name = "OpeningCamera"
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cam.fov = 38.0
	_cam.current = true
	add_child(_cam)

	_title_ui = CanvasLayer.new()
	_title_ui.name = "OpeningTitleOverlay"
	_title_ui.set_script(TitleOverlayScript)
	add_child(_title_ui)
	_title_ui.start_requested.connect(_on_title_start_pressed)
	_title_ui.skip_requested.connect(skip_to_title_or_exit)

	_quality_mgr.call("apply_profile", _quality_mgr.call("detect_default_quality"), self)
	AccessibilityManager.settings_changed.connect(_refresh_quality)
	start_opening()


func _refresh_quality() -> void:
	if _quality_mgr.current_level != AccessibilityManager.opening_quality:
		_quality_mgr.apply_profile(AccessibilityManager.opening_quality,self)


func start_opening() -> void:
	_restore_world()
	_finished = false
	_look = Vector2.ZERO
	elapsed = 0.0
	is_running = true
	current_sequence = 1
	_seq_entered.clear()
	_last_stride = -1
	for ev in _mortar_events:
		ev["triggered"] = false
	_set_lowpass_cutoff(320.0)
	if _cam:
		_cam.current = true
	if _trap_node:
		_collapse_cover(0.0)
	if _ground_rifle:
		_ground_rifle.visible = true
	if _dropped_trap_rifle:
		_dropped_trap_rifle.visible = false
	if _wilhelm_rifle:
		_wilhelm_rifle.visible = false
	if _title_ui:
		_title_ui.reset_title()
		_title_ui.call("set_eyelid_state", 0.0, 0.65, 0.0)
	# The studio is silent; environmental sound enters with the first visual beat.
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_sfx_ambience.bus = "BattlefieldAmbience"
	_play_stream(_sfx_ambience, "res://assets/audio/ambience/valley_rain.wav", -28.0)
	_play_stream(_breathing, "res://assets/audio/sfx/field_breathing.wav", -24.0)
	var fade := create_tween().set_parallel(true)
	fade.tween_property(_sfx_ambience,"volume_db",-5.0,1.5)
	fade.tween_property(_breathing,"volume_db",-9.0,1.8)
	advance_to_time(0.0)


func skip_to_title_or_exit() -> void:
	if elapsed < 52.0:
		elapsed = 52.0
		_enter_sequence_6()
	else:
		_finish(true)


func _on_title_start_pressed() -> void:
	_finish(false)


func _finish(skipped: bool) -> void:
	if _finished: return
	_finished = true
	is_running = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_set_lowpass_cutoff(18000.0)
	for p in [_body_audio, _impact_audio, _gun_audio, _breathing, _blast, _sfx_ambience, _sfx_heartbeat, _sfx_huey, _sfx_steps, _sfx_climax, _title_music]:
		if p and is_instance_valid(p):
			p.stop()
	opening_finished.emit(skipped)


func get_squad_soldier_count() -> int:
	return _squad_soldiers.size()


func has_wilhelm_rifle() -> bool:
	return _wilhelm_rifle != null and is_instance_valid(_wilhelm_rifle)


func _set_lowpass_cutoff(hz: float) -> void:
	var bus_idx := AudioServer.get_bus_index("BattlefieldAmbience")
	if bus_idx == -1 or AudioServer.get_bus_effect_count(bus_idx) == 0:
		return
	var eff := AudioServer.get_bus_effect(bus_idx, 0)
	if eff is AudioEffectLowPassFilter:
		eff.cutoff_hz = clampf(hz, 240.0, 18000.0)


func _play_stream(player: AudioStreamPlayer, path: String, vol_db: float) -> void:
	if not player or not ResourceLoader.exists(path):
		return
	player.stream = load(path)
	player.volume_db = vol_db
	cue_started.emit(elapsed,path,vol_db,player.pitch_scale)
	player.play()


func _loud_cue(player: AudioStreamPlayer, cue: String, db: float) -> void:
	var amount := AccessibilityManager.get_effective_sudden_noise()
	if amount > 0.01:
		_play_stream(player,"res://assets/audio/sfx/"+cue+".wav",db+linear_to_db(amount))


func _play_blast(cue: String, volume: float) -> void:
	var intensity := AccessibilityManager.get_effective_sudden_noise()
	if intensity > 0.01:
		_play_stream(_blast, "res://assets/audio/sfx/" + cue + ".wav", volume + linear_to_db(intensity))


func _build_environment_and_lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = Color(0.17, 0.20, 0.21)     # Smoke Charcoal overcast (#1E2022)
	smat.sky_horizon_color = Color(0.56, 0.43, 0.28) # Filtered Amber haze (#C68B46)
	smat.ground_bottom_color = Color(0.15, 0.13, 0.10)
	sky.sky_material = smat
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.94
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.34, 0.28)
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color(0.38, 0.41, 0.34)
	env.fog_density = 0.011
	env.volumetric_fog_enabled = RenderingServer.get_current_rendering_method() == "forward_plus"
	env.volumetric_fog_density = 0.016
	env.volumetric_fog_albedo = Color(0.39, 0.42, 0.34)

	var we := WorldEnvironment.new()
	we.name = "OpeningWorldEnv"
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "ValleySun"
	sun.light_color = Color(0.95, 0.81, 0.64) # Filtered Amber sunlight
	sun.light_energy = 1.28
	sun.rotation_degrees = Vector3(-25.0, 38.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.72,0.82,0.91)
	fill.light_energy = 0.34
	fill.rotation_degrees = Vector3(-32,-145,0)
	add_child(fill)


func _earth(pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	part.material_override = mat
	part.position = pos
	add_child(part)
	return part


func _collapse_cover(seconds: float) -> void:
	for hinge in _trap_node.get_children():
		var delay := 0.055 if hinge.position.x > 0 else 0.0
		hinge.rotation.z = signf(hinge.position.x) * 1.52 * smoothstep(delay,delay+0.38,seconds)


const BOOT_ORDER := [0,1,2,3,1,0,3,2,0,3,1,2]


func _stride(step: int, running: bool) -> void:
	var key := step+100 if running else step
	if step < 0 or key == _last_stride:
		return
	_last_stride = key
	var variant: int = BOOT_ORDER[step % BOOT_ORDER.size()]
	var gait := "run" if running else "walk"
	var db := -11.0 if running else -15.0
	# Pull the boots back when the edit cuts away from Wilhelm.
	if (elapsed >= 15.6 and elapsed < 18.25) or (elapsed >= 25 and elapsed < 28.65):
		db -= 9.0
	_sfx_steps.pitch_scale = 1.0 + 0.026*sin(step*4.3)
	_play_stream(_sfx_steps,"res://assets/audio/sfx/field_%s_%d.wav"%[gait,variant],db+0.8*sin(step*2.4))


func _build_log() -> void:
	var trunk := _spawn_glb("res://cinematics/opening/environment/fallen_mossy_log.glb",Vector3(0,0,-76),6)
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = preload("res://assets/kits/nature/Bark_NormalTree.png")
	bark.normal_texture = preload("res://assets/kits/nature/Bark_NormalTree_Normal.png")
	bark.normal_enabled = true
	bark.uv1_triplanar = true
	bark.uv1_scale = Vector3.ONE*1.2
	bark.albedo_color = Color("826c51")
	bark.roughness = 0.88
	for part: MeshInstance3D in trunk.find_children("*","MeshInstance3D"):
		if part.name.begins_with("MossCap"):
			part.hide()
			continue
		part.material_override = bark
		if part.name == "LogTrunk":
			_log_bounds = part.global_transform * part.get_aabb()
			part.create_trimesh_collision()
	for i in 7:
		var branch := MeshInstance3D.new()
		var wood := CylinderMesh.new()
		wood.top_radius = 0.025
		wood.bottom_radius = 0.086
		wood.height = 0.58
		wood.material = bark
		branch.mesh = wood
		trunk.add_child(branch)
		branch.position = Vector3((1.05+0.19*i)*(-1 if i%2 else 1),0.53,sin(i)*0.17)
		branch.rotation = Vector3(sin(i)*1.1,0,cos(i)*0.9)


func _build_vietnam_valley() -> void:
	# Split muddy jungle valley floor (Wet Earth Mud #4A3B2C — matte earth so OmniLights never cast harsh specular ovals, while craters hold glossy water puddles!)
	var mud_mat := StandardMaterial3D.new()
	mud_mat.albedo_texture = preload("res://assets/textures/pbr/coastal_sand/albedo.jpg")
	mud_mat.normal_texture = preload("res://assets/textures/pbr/coastal_sand/normal.jpg")
	mud_mat.normal_enabled = true
	mud_mat.normal_scale = 0.6
	mud_mat.uv1_triplanar = true
	mud_mat.uv1_scale = Vector3.ONE * 0.35
	mud_mat.albedo_color = Color(0.42, 0.35, 0.26)
	mud_mat.roughness = 0.78
	mud_mat.metallic_specular = 0.22

	# Share world-space UVs across the four banks. The shaft spans z=-83.7..-81.3.
	mud_mat.uv1_world_triplanar = true
	for bank in [[0,-27.15,130,108.3],[0,-113.35,130,59.3],[-33.1,-82.5,63.8,2.4],[33.1,-82.5,63.8,2.4]]:
		_earth(Vector3(bank[0],-2.5,bank[1]),Vector3(bank[2],5,bank[3]),mud_mat)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("100d09")
	_earth(Vector3(0,-4.95,-82.5),Vector3(2.4,0.1,2.4),dark)
	_trap_node = Node3D.new()
	add_child(_trap_node)
	_trap_node.position.z = -82.5
	for side in [-1,1]:
		var hinge := Node3D.new()
		_trap_node.add_child(hinge)
		hinge.position.x = side * 1.2
		for i in 9:
			var slat := _earth(Vector3(-side*0.6,0,-1.064+i*0.266),Vector3(1.2,0.06,0.262),mud_mat)
			slat.reparent(hinge,false)
			slat.rotation.x = sin(i*7.3)*0.06

	var bounce := OmniLight3D.new()
	add_child(bounce)
	bounce.position = Vector3(0.4,-0.72,-83.35)
	bounce.light_color = Color("ffbb82")
	bounce.omni_range = 3.0
	bounce.light_energy = 0.58
	for i in 32:
		var side := -1 if i%2 else 1
		var clod := _earth(Vector3(side*1.22,-0.035,-83.64+(i/2.0)*0.144),Vector3(0.18,0.15,0.22),mud_mat)
		clod.rotation = Vector3(sin(i),i*3.4,cos(i))

	# 3 Stacked Sandbag Defensive Bunkers with ammo crates right along the battle corridor
	for b_cfg in [
		[Vector3(-4.2, 0.0, -14.2), 18.0],
		[Vector3(4.6, 0.0, -32.0), -22.0],
		[Vector3(-4.8, 0.0, -56.0), 15.0],
	]:
		_spawn_glb("res://cinematics/opening/environment/sandbag_bunker_1968.glb", b_cfg[0], float(b_cfg[1]))

	# Rain hollows along the trail shoulders.
	for c_pos in [
		Vector3(3.6, 0.0, -9.5),
		Vector3(-4.0, 0.0, -23.5),
		Vector3(4.4, 0.0, -41.5),
		Vector3(-3.9, 0.0, -63.0),
		Vector3(4.1, 0.0, -71.5),
	]:
		var pond := _spawn_glb("res://cinematics/opening/environment/valley_pond.glb",c_pos,c_pos.z*7.0)
		var surface := pond.find_child("RainSurface",true,false) as MeshInstance3D
		var water := ShaderMaterial.new()
		water.shader = preload("res://cinematics/opening/vfx/pond.gdshader")
		surface.material_override = water
		pond.add_to_group("valley_ponds")

	# 3 Charred Burning Hut Ruins w/ glowing ember rafters, flickering firelight & ember plumes
	for r_pos in RUINS:
		_spawn_glb("res://cinematics/opening/environment/burning_hut_ruin.glb", r_pos, r_pos.x * 6.0)
		_add_smoke_plume(r_pos + Vector3(0.0, 1.8, 0.0), 22, Color(0.11, 0.11, 0.12, 0.55))
		_add_ember_sparks(r_pos + Vector3(0.0, 0.9, 0.0), 16)
		var fl := OmniLight3D.new()
		fl.position = r_pos + Vector3(0.0, 2.4, 0.0)
		fl.light_color = Color(1.0, 0.48, 0.16)
		fl.light_energy = 1.8
		fl.omni_range = 16.0
		fl.omni_attenuation = 1.35
		add_child(fl)
		_fire_lights.append(fl)

	# 2 Weathered Stilt Jungle Huts + smoke
	for hpos in HUTS:
		_spawn_glb("res://cinematics/opening/environment/vietnam_jungle_hut.glb", hpos, hpos.x * 4.0)
		_add_smoke_plume(hpos + Vector3(0.0, 3.2, 0.0), 14, Color(0.15, 0.15, 0.16, 0.45))

	# Downed Battle-Damaged UH-1 Huey Wreckage burning in the midfield
	_wreck = _spawn_glb("res://cinematics/opening/environment/uh1_huey_wreckage.glb", WRECK, -34.0)
	if _wreck:
		var smoke := _add_smoke_plume(WRECK + Vector3.UP * 2.0, 26, Color(0.09, 0.09, 0.10, 0.65))
		smoke.reparent(_wreck)
		_add_ember_sparks(WRECK + Vector3.UP * 1.4, 20).reparent(_wreck)
		var wl := OmniLight3D.new()
		wl.position = Vector3(7.2, 2.2, -50.8)
		wl.light_color = Color(1.0, 0.42, 0.12)
		wl.light_energy = 3.4
		wl.omni_range = 16.0
		add_child(wl)
		wl.reparent(_wreck)
		_fire_lights.append(wl)

	# Timed Distant Mortar Blast Events (amber flash + mud-debris fountain)
	for m_cfg in [
		[IMPACT_TIME, WRECK],
		[8.5, Vector3(5.8, 0.2, -16.0)],
		[16.8, Vector3(-6.2, 0.2, -25.0)],
		[22.4, Vector3(6.5, 0.2, -36.5)],
		[30.5, Vector3(-5.8, 0.2, -49.0)],
		[38.2, Vector3(5.9, 0.2, -66.5)],
	]:
		_create_mortar_event(float(m_cfg[0]), m_cfg[1])

	# Sequence 5 Obstacle: Fallen Mossy Log at Z = -76.0, Concealed Pit Trap at Z = -82.5
	_build_log()


	# Ground M16A1 lying in the mud beside Wilhelm at t=0..11.2s before he grabs it, plus pit-rim dropped rifle
	_ground_rifle = _spawn_glb("res://assets/weapons/m16a1_service_rifle_1968.glb", Vector3(0.195, 0.055, -0.51), 52.0)
	if _ground_rifle:
		_ground_rifle.rotation_degrees.z = -84.0
	_dropped_trap_rifle = _spawn_glb("res://assets/weapons/m16a1_service_rifle_1968.glb", Vector3(0.42, 0.06, -80.96), 32.0)
	if _dropped_trap_rifle:
		_dropped_trap_rifle.rotation_degrees.z = 82.0
		_dropped_trap_rifle.visible = false

	# Mixed canopy and low cover from the supplied nature kit.
	var planted: Array[Vector3] = []
	for i in range(48):
		var side := -1.0 if i % 2 == 0 else 1.0
		var tx := side * (8.2 + fmod(float(i) * 5.3, 22.0))
		var tz := 6.0 - float(i) * 2.35
		var tree := "res://assets/kits/coast/PalmTree_4.glb" if i % 3 == 0 else "res://assets/kits/nature/CommonTree_1.gltf"
		var spot := Vector3(tx, 0.0, tz)
		# Allow for the widest crown, the roof overhang and the descending tail.
		if not _tree_clear(spot, planted):
			continue
		var t_inst := _spawn_glb(tree, spot, tx * 13.0)
		if t_inst:
			planted.append(spot)
			t_inst.add_to_group("opening_trees")
			var sc := 0.88 + fmod(absf(tz) * 0.07, 0.44)
			t_inst.scale = Vector3.ONE * sc * (2.6 if i % 3 == 0 else 1.7)

	# Continue the canopy behind the wreck and the side-on hurdle shot.
	for flank in [-1,1]:
		for i in 19:
			var ridge := Vector3(flank*(34+5*sin(i*1.9)),0,-16-i*5)
			var tree := _spawn_glb("res://assets/kits/nature/CommonTree_1.gltf",ridge,i*73)
			tree.scale = Vector3.ONE*(2.1+0.45*cos(i))
			for part in tree.find_children("*","MeshInstance3D"):
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Foreground lush jungle ferns & scattered M1 helmets along trail shoulders
	for tz in [-6.0, -16.0, -26.0, -36.0, -46.0, -56.0, -66.0, -76.0, -86.0]:
		_spawn_glb("res://assets/kits/nature/Fern_1.gltf", Vector3(-4.4, 0.0, tz + 1.5), tz * 11.0)
		if tz < -69:
			continue
		_spawn_glb("res://assets/kits/nature/Fern_1.gltf", Vector3(4.5, 0.0, tz - 1.5), tz * 9.0)
	for j in 64:
		var side := -1.0 if j % 2 == 0 else 1.0
		var pos := Vector3(side * (2.5 + fmod(float(j)*1.73, 4.5)),0.01, -j*1.45)
		if pos.z < -69 and pos.x > 0:
			continue
		var shrub := _spawn_glb("res://assets/kits/nature/Bush_Common.gltf" if j % 3 == 0 else "res://assets/kits/nature/Fern_1.gltf",pos,j*28.0)
		if shrub:
			shrub.scale = Vector3.ONE * (0.85 + fmod(float(j), 4.0)*0.27)
	_spawn_glb("res://cinematics/opening/environment/m1_helmet_1968.glb", Vector3(-1.35, 0.04, -1.6), 40.0)
	_spawn_glb("res://cinematics/opening/environment/m1_helmet_1968.glb", Vector3(2.85, 0.04, -10.2), -65.0)


func _spawn_cast_and_helicopters() -> void:
	# Wilhelm uses the same modular head as the airport and home scenes.
	_wilhelm = Node3D.new()
	_wilhelm.name = "OpeningWilhelm"
	_wilhelm.set_script(CharacterRigScript)
	_wilhelm.set("character_id", "opening_wilhelm")
	_wilhelm.set("model_path", "res://assets/kits/cast/wilhelm_field.glb")
	_wilhelm.position = Vector3(0.0, 0.0, 0.0)
	add_child(_wilhelm)
	_rise_player = _wilhelm.get("_anim_player")
	_rise_skeleton = _find_skeleton(_wilhelm)
	var library := AnimationLibrary.new()
	library.add_animation("LayToIdle", GET_UP)
	_rise_player.add_animation_library("opening", library)

	var w_attach := _attach_rifle_to_actor(_wilhelm, "WilhelmM16A1")
	_wilhelm_rifle = w_attach.get("rifle")
	_wilhelm_hand_attach = w_attach.get("bone_attach")
	if _wilhelm_rifle:
		_wilhelm_rifle.visible = false

	# 7 Animated 3D US Infantry Squad Soldiers filling the flanks (kept outside |X| >= 4.0m camera track corridor so they never occlude the lens!)
	var squad_specs := [
		{"pos": Vector3(-4.1, 0.0, -13.4), "rot": 8.0, "role": "cover_fire", "speed": 0.0, "phase": 0.2},
		{"pos": Vector3(-1.85, 0.0, -10.6), "rot": 0.0, "role": "rifleman", "speed": 1.85, "phase": 0.0},
		{"pos": Vector3(4.5, 0.0, -31.2), "rot": -10.0, "role": "cover_fire", "speed": 0.0, "phase": 1.4},
		{"pos": Vector3(4.4, 0.0, -8.5), "rot": 0.0, "role": "flank_sprint", "speed": 3.35, "phase": 0.5},
		{"pos": Vector3(-1.42, 0.0, -28.5), "rot": 0.0, "role": "squad_advance", "speed": 2.35, "phase": 1.1},
		{"pos": Vector3(-4.7, 0.0, -55.2), "rot": 12.0, "role": "cover_fire", "speed": 0.0, "phase": 2.3},
		{"pos": Vector3(4.9, 0.0, -34.0), "rot": 0.0, "role": "flank_sprint", "speed": 3.15, "phase": 1.8},
	]
	for i in range(squad_specs.size()):
		var sp: Dictionary = squad_specs[i]
		var sol := Node3D.new()
		sol.name = "SquadSoldier_%d" % i
		sol.set_script(CharacterRigScript)
		sol.set("character_id", "squad_soldier_%d" % i)
		sol.set("model_path", "res://assets/kits/cast/solis_squad_%d_field.glb" % i)
		sol.position = sp["pos"]
		sol.rotation_degrees.y = float(sp["rot"])
		add_child(sol)

		var r_info := _attach_rifle_to_actor(sol, "SoldierM16_%d" % i)
		var muzzle: OmniLight3D = null
		if sp["role"] in ["cover_fire", "squad_advance", "rifleman"]:
			muzzle = OmniLight3D.new()
			muzzle.light_color = Color(1.0, 0.72, 0.28)
			muzzle.light_energy = 0.0
			muzzle.omni_range = 6.5
			r_info.rifle.add_child(muzzle)
			muzzle.position = Vector3(0.0,0.07,-0.65)

		_squad_soldiers.append({
			"node": sol,
			"rifle": r_info.get("rifle"),
			"skel": r_info.get("skel"),
			"muzzle": muzzle,
			"base_pos": sp["pos"],
			"role": sp["role"],
			"speed": float(sp["speed"]),
			"phase": float(sp["phase"]),
		})

	_flash = MeshInstance3D.new()
	var spark := SphereMesh.new()
	spark.radius = 0.055
	spark.height = 0.24
	var flame := StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.albedo_color = Color(4.0,1.9,0.48)
	spark.material = flame
	_flash.mesh = spark
	_flash.rotation.x = PI/2
	_squad_soldiers[1].muzzle.add_child(_flash)
	# Distant opposing rifleman stays behind cover, facing only the squad.
	_opponent = CharacterRigScript.new()
	_opponent.character_id = "memory_opponent"
	_opponent.model_path = "res://assets/kits/cast/solis_memory_field.glb"
	add_child(_opponent)
	_opponent.position = Vector3(-1.85,0,-24)
	_opponent.rotation.y = PI
	_attach_rifle_to_actor(_opponent,"OpposingRifle")
	_opponent.field_pose.armed = true
	_opponent.play_animation("Idle_Gun_Pointing")
	_mud_splash = _add_smoke_plume(Vector3.ZERO, 18, Color(0.28, 0.22, 0.16, 0.22))
	var spray_qm := QuadMesh.new()
	spray_qm.size = Vector2(0.28, 0.28)
	var spray_mat := StandardMaterial3D.new()
	spray_mat.albedo_texture = _mist_texture()
	spray_mat.albedo_color = Color(0.28, 0.22, 0.16, 0.22)
	spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spray_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	spray_qm.material = spray_mat
	_mud_splash.mesh = spray_qm
	_mud_splash.lifetime = 0.42
	_mud_splash.gravity = Vector3(0.0, -4.5, 0.0)
	_mud_splash.initial_velocity_min = 0.9
	_mud_splash.initial_velocity_max = 1.9
	_mud_splash.emitting = false

	# 3 Sculpted UH-1 Huey Helicopters (2 overhead flyby down valley, 1 banking crash trailing dark smoke)
	_huey_a = _spawn_glb(HUEY, Vector3(-28.0, 13.5, -18.0), -35.0)
	_huey_b = _spawn_glb(HUEY, Vector3(-38.0, 17.5, -34.0), -30.0)
	_huey_crash = _spawn_glb(HUEY, Vector3(24.0, 17.0, -48.0), 42.0)
	if _huey_crash:
		_crash_smoke = _add_smoke_plume(Vector3(0.0, 1.5, -2.0), 28, Color(0.10, 0.10, 0.11, 0.78))
		_crash_smoke.reparent(_huey_crash, false)


func _attach_rifle_to_actor(actor: Node3D, rifle_name: String) -> Dictionary:
	var skel: Skeleton3D = _find_skeleton(actor)
	var ba: BoneAttachment3D = null
	if skel:
		ba = BoneAttachment3D.new()
		ba.name = rifle_name + "_HandAttach"
		ba.bone_name = "Wrist.R"
		skel.add_child(ba)
	var rifle: Node3D = null
	if ResourceLoader.exists("res://assets/weapons/m16a1_service_rifle_1968.glb"):
		var packed: PackedScene = load("res://assets/weapons/m16a1_service_rifle_1968.glb")
		if packed:
			rifle = packed.instantiate()
			rifle.name = rifle_name
			actor.add_child(rifle)
			actor.field_pose.modification_processed.connect(_sync_two_hand_rifle.bind(rifle,skel))
		if actor == _wilhelm:
			actor.field_pose.modification_processed.connect(_align_pickup.bind(skel))
	return {"rifle": rifle, "skel": skel, "bone_attach": ba}


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for ch in node.get_children():
		var found := _find_skeleton(ch)
		if found:
			return found
	return null


func _sync_two_hand_rifle(rifle: Node3D, skel: Skeleton3D) -> void:
	if not rifle or not rifle.visible or not skel:
		return
	var idx_r := skel.find_bone("Wrist.R")
	var idx_l := skel.find_bone("Wrist.L")
	if idx_r == -1 or idx_l == -1:
		return
	var pos_r := skel.global_transform * skel.get_bone_global_pose(idx_r).origin
	var pos_l := skel.global_transform * skel.get_bone_global_pose(idx_l).origin
	rifle.global_position = pos_r
	if pos_r.distance_to(pos_l) > 0.05:
		var up_v := Vector3.UP
		var idx_c := skel.find_bone("Chest")
		if idx_c != -1:
			var chest_up := (skel.global_transform.basis * skel.get_bone_global_pose(idx_c).basis.y).normalized()
			if chest_up.length_squared() > 0.5 and absf(chest_up.dot((pos_l - pos_r).normalized())) < 0.94:
				up_v = chest_up
		rifle.look_at(pos_l, up_v)
		rifle.global_position += -rifle.global_basis.z * 0.095 - up_v * 0.055
	if rifle == _wilhelm_rifle and _ground_rifle and current_sequence == 2:
		var lift: float = _wilhelm.field_pose.lift
		rifle.global_basis = _ground_rifle.global_basis.slerp(rifle.global_basis, lift)
		# Use the identical world transform on the transfer frame.
		var anchor := _ground_rifle.to_global(Vector3(0,0,0.045))+Vector3.UP*0.14
		rifle.global_position = pos_r + (_ground_rifle.global_position-anchor).lerp(-rifle.global_basis.z*0.095-Vector3.UP*0.055,lift)
		rifle.global_transform = _ground_rifle.global_transform.interpolate_with(rifle.global_transform,smoothstep(0.0,0.09,lift))


func _align_pickup(skel: Skeleton3D) -> void:
	if current_sequence != 2 or not _ground_rifle or not _wilhelm_rifle: return
	var weight := smoothstep(10.12,10.55,elapsed)*(1.0-smoothstep(14.45,15.0,elapsed))
	if weight <= 0: return
	var prop := _wilhelm_rifle if _wilhelm_rifle.visible else _ground_rifle
	for side in [".R",".L"]:
		var part := prop.get_node("PistolGrip" if side == ".R" else "TriHandguard") as MeshInstance3D
		var bounds := part.get_aabb()
		var surface := bounds.get_center()
		surface.x += bounds.size.x*0.48*(1 if side == ".R" else -1)
		_wilhelm.field_pose.align_grip(skel,side,part.to_global(surface),weight)


func _create_mortar_event(trigger_t: float, pos: Vector3) -> void:
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 1.5, 0.0)
	light.light_color = Color(1.0, 0.56, 0.18)
	light.light_energy = 0.0
	light.omni_range = 20.0
	add_child(light)

	var burst := preload("res://cinematics/opening/vfx/ground_blast.gd").new()
	add_child(burst)
	burst.position = Vector3(pos.x,0,pos.z)
	burst.build(trigger_t == IMPACT_TIME, int(trigger_t*100))
	_mortar_events.append({
		"time": trigger_t,
		"pos": pos,
		"light": light,
		"burst": burst,
		"triggered": false,
	})


func _add_ember_sparks(pos: Vector3, amt: int) -> CPUParticles3D:
	var cp := CPUParticles3D.new()
	cp.position = pos
	cp.amount = amt
	cp.set_meta("base_amount", amt)
	cp.lifetime = 2.0
	cp.direction = Vector3(0.1, 1.0, 0.05)
	cp.spread = 32.0
	cp.gravity = Vector3(0.3, 1.2, 0.0)
	cp.initial_velocity_min = 0.8
	cp.initial_velocity_max = 2.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.52, 0.14, 0.90)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = mat
	cp.mesh = qm
	add_child(cp)
	return cp


func _build_audio_players() -> void:
	_breathing = _mk_audio("VocalPerformance")
	_body_audio = _mk_audio("CharacterFoley")
	_impact_audio = _mk_audio("BattlefieldAmbience")
	_gun_audio = _mk_audio("BattlefieldAmbience")
	_blast = _mk_audio("BattlefieldAmbience")
	_sfx_ambience = _mk_audio("BattlefieldAmbience")
	_sfx_heartbeat = _mk_audio("VocalPerformance")
	_sfx_huey = _mk_audio("Vehicles")
	_sfx_steps = _mk_audio("CharacterFoley")
	_sfx_climax = _mk_audio("VocalPerformance")
	_title_music = _mk_audio("CinematicMusic")


func _mk_audio(bus_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	add_child(p)
	return p


func _tree_clear(spot: Vector3, planted: Array[Vector3]) -> bool:
	for building in HUTS + RUINS:
		if spot.distance_to(building) < 9.5:
			return false
	if spot.distance_to(WRECK) < 12.0 or (spot.x > 0.0 and absf(spot.z - WRECK.z) < 12.0):
		return false
	for other in planted:
		if spot.distance_to(other) < 8.5:
			return false
	return true


func _spawn_glb(path: String, pos: Vector3, rot_y_deg: float) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed: PackedScene = load(path)
	if not packed:
		return null
	var inst: Node3D = packed.instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	add_child(inst)
	return inst


func _mist_texture() -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5,0.5)
	texture.fill_to = Vector2(1,0.5)
	return texture


func _add_smoke_plume(pos: Vector3, amt: int, col: Color) -> CPUParticles3D:
	var cp := CPUParticles3D.new()
	cp.position = pos
	cp.amount = amt
	cp.set_meta("base_amount", amt)
	cp.lifetime = 3.2
	cp.direction = Vector3(0.15, 1.0, 0.05)
	cp.spread = 28.0
	cp.gravity = Vector3(0.2, 0.4, 0.0)
	cp.initial_velocity_min = 1.2
	cp.initial_velocity_max = 2.6
	var qm := QuadMesh.new()
	qm.size = Vector2(2.2, 2.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _mist_texture()
	mat.albedo_color = Color(col.r, col.g, col.b, minf(col.a, 0.16))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	qm.material = mat
	cp.mesh = qm
	add_child(cp)
	return cp


func _spin_huey_rotors(huey: Node3D, t: float) -> void:
	if not huey:
		return
	var mr := huey.find_child("MainRotor", true, false)
	if mr:
		mr.rotation.y = fmod(t * 32.0, TAU)
	var tr := huey.find_child("TailRotor", true, false)
	if tr:
		tr.rotation.x = fmod(t * 58.0, TAU)


func _update_battlefield_actors_and_fx(t: float) -> void:
	# 1. Flickering firelights on burning huts & downed Huey wreckage
	for i in range(_fire_lights.size()):
		var fl := _fire_lights[i]
		if is_instance_valid(fl):
			fl.light_energy = 1.75 + 0.55 * sin(t * 9.5 + float(i) * 2.1) + 0.22 * cos(t * 17.0 + float(i))

	# 2. Timed mortar explosions & amber blast flash decay
	for ev in _mortar_events:
		var trig_t: float = float(ev["time"])
		var light: OmniLight3D = ev["light"]
		var dt := t-trig_t
		var crash := trig_t == IMPACT_TIME
		var intensity := AccessibilityManager.get_effective_distortion()
		ev.burst.sample_at(dt,intensity)
		light.light_energy = 0
		if dt >= 0 and dt < 1.2:
			if not ev.triggered:
				ev.triggered = true
				if crash:
					_loud_cue(_impact_audio,"valley_impact",-2)
				else:
					_play_blast("distant_blast", 2.0)
			light.light_energy = intensity*(23.0 if crash else 9.5)*exp(-dt*4.8)

	for aircraft in [_huey_a, _huey_b, _huey_crash]:
		_spin_huey_rotors(aircraft, t)
	if _wreck:
		_wreck.visible = t >= IMPACT_TIME

	# 3. Continuous airborne UH-1 Huey gunships sweeping down the valley across Sequences 2-5
	if t >= 7.0 and t < 52.0:
		var hp := (t - 7.0) / 38.0
		if _huey_a:
			_huey_a.position = Vector3(-24.0 + hp * 52.0, 14.0 + sin(t * 0.7) * 0.45, -12.0 - hp * 78.0)
		if _huey_b:
			_huey_b.position = Vector3(-34.0 + hp * 48.0, 16.5 + cos(t * 0.6) * 0.45, -24.0 - hp * 82.0)
	if _huey_crash:
		_huey_crash.visible = t >= 13.0 and t < IMPACT_TIME
	if _huey_crash and _huey_crash.visible:
		var cp := (t - 13.0) / (IMPACT_TIME - 13.0)
		_huey_crash.position = Vector3(24.0, 17.5, -44.0).lerp(WRECK, cp)
		_huey_crash.position.y = 17.5 - cp * cp * 15.7
		_huey_crash.rotation_degrees.z = 10.0 + cp * 46.0
		_huey_crash.rotation_degrees.x = -8.0 - cp * 22.0

	_opponent.visible = t < 25
	_opponent.field_pose.crouch = smoothstep(17.25,17.65,t)
	_opponent.position.x = -1.85 - 2.1*smoothstep(17.3,19.3,t)
	# Keep runners in clear lanes inside the bunker and crater line.
	for i in range(_squad_soldiers.size()):
		var s: Dictionary = _squad_soldiers[i]
		var sol: Node3D = s["node"]
		var role: String = s["role"]
		var base_p: Vector3 = s["base_pos"]
		var spd: float = float(s["speed"])
		var ph: float = float(s["phase"])
		var muzzle: OmniLight3D = s["muzzle"]

		sol.field_pose.armed = true
		s["rifle"].visible = sol.field_pose.armed
		if role == "cover_fire":
			sol.field_pose.crouch = 1.0
			sol.position = base_p
			sol.call("play_animation", "CrouchFireCover", 0.2, 1.0)
			if muzzle:
				var pulse := sin(t * 18.0 + ph * 5.0)
				var burst_gate := sin(t * 2.4 + ph * 3.0)
				muzzle.light_energy = 4.2*AccessibilityManager.get_effective_distortion() if (burst_gate > 0.25 and pulse > 0.45 and t < 52.0) else 0.0
		elif role == "rifleman":
			sol.position = base_p
			sol.play_animation("Idle_Gun_Pointing",0.16)
			var kick := 0.0
			for cue in [4.3,9.6,16.7]:
				var dt: float = t-cue
				if dt >= 0 and dt < 0.46:
					if not _seq_entered.has(cue):
						_seq_entered[cue] = true
						_loud_cue(_gun_audio,"valley_burst",-9)
					kick = exp(-fmod(dt,0.155)*33.0)
			muzzle.light_energy = 7.0*kick*AccessibilityManager.get_effective_distortion()
			_flash.visible = muzzle.light_energy > 0.8
			sol.field_pose.recoil = kick
			sol.field_pose.aiming = true
		elif role == "flank_sprint":
			var run_t := maxf(0.0, t - 5.0 - ph * 2.0)
			var dz := run_t * spd
			sol.visible = base_p.z-dz > -71
			sol.position = Vector3(1.48 + 0.12*sin(run_t + ph), 0.0, base_p.z - dz)
			if run_t > 0:
				_sample_stride(sol,dz)
			else:
				sol.field_pose.stride_phase = -1.0
				sol.play_animation("Idle_Gun")
		elif role == "squad_advance":
			var adv_t2 := maxf(0.0, t - 2.0)
			var dz2 := adv_t2 * spd
			sol.visible = base_p.z-dz2 > -71
			sol.position = Vector3(-1.42 + 0.1*cos(adv_t2 + ph), 0.0, base_p.z - dz2)
			_sample_stride(sol,dz2)
			if muzzle:
				muzzle.light_energy = 3.5*AccessibilityManager.get_effective_distortion() if (sin(t * 3.1 + ph) > 0.55 and sin(t * 21.0) > 0.5 and t < 52.0) else 0.0


func _unhandled_input(event: InputEvent) -> void:
	if current_sequence == 1 and is_running and event is InputEventMouseMotion and not AccessibilityManager.reduced_motion:
		_look += event.relative * Vector2(-0.0017,-0.0017)
		_look = _look.clamp(Vector2(-0.15,-0.095),Vector2(0.15,0.095))


func _process(delta: float) -> void:
	if not is_running:
		return
	if current_sequence == 1 and not AccessibilityManager.reduced_motion:
		var stick := Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
		if stick.length() > 0.18:
			_look -= stick*delta*0.4
		_look = _look.clamp(Vector2(-0.15,-0.095),Vector2(0.15,0.095))
	else:
		_look = Vector2.ZERO
	elapsed += delta * TIMELINE_SCALE
	advance_to_time(elapsed)


func advance_to_time(t: float) -> void:
	elapsed = t
	_wilhelm.visible = t >= 7.0
	if t >= 52.0:
		_enter_sequence_6()
		return
	_title_ui.set_observation_enabled(t < 7.0 and not AccessibilityManager.reduced_motion)
	_update_battlefield_actors_and_fx(t)
	if t < 7.0:
		_update_sequence_1(t)
	elif t < 15.0:
		_update_sequence_2(t)
	elif t < 25.0:
		_update_sequence_3(t)
	elif t < 43.0:
		_update_sequence_4(t)
	elif t < 52.0:
		_update_sequence_5(t)
	else:
		_enter_sequence_6()
	if current_sequence < 6:
		_wilhelm.field_pose.armed = _wilhelm_rifle.visible
		if current_sequence != 2:
			_wilhelm.field_pose.recovery = -1.0
			_wilhelm.field_pose.pickup = 0.0
			_wilhelm.field_pose.brace = 0.0
		_wilhelm.field_pose.jump = clampf(_wilhelm.position.y / 0.708, 0.0, 1.0)
		_wilhelm.field_pose.hurdle_reach = smoothstep(45.0,45.22,t)*(1.0-smoothstep(45.4,45.62,t))
		_wilhelm.field_pose.landing = smoothstep(45.29,45.41,t)*(1.0-smoothstep(45.41,45.65,t))
		if t < 25 or t >= 47.5:
			_wilhelm.field_pose.stride_phase = -1.0
		_wilhelm.field_pose.fall = smoothstep(47.5, 48.4, t)


func _update_sequence_1(t: float) -> void:
	current_sequence = 1
	# 0-7s: Blackout -> Eyelids flutter open -> LowPass filter restores audio spectrum amidst crossfire
	var open_p := clampf((t - 1.2) / 5.4, 0.0, 1.0)
	var blink_dip := 0.18 * sin(t * 2.4) if (t > 2.2 and t < 4.5 and not AccessibilityManager.reduced_motion) else 0.0
	_title_ui.call("set_eyelid_state", maxf(0.0, open_p - maxf(0.0, blink_dip)), 0.65 - open_p * 0.25, 0.0)
	_set_lowpass_cutoff(lerpf(320.0, 4200.0, open_p))

	if _wilhelm_rifle:
		_wilhelm_rifle.visible = false
	if _ground_rifle:
		_ground_rifle.visible = true

	_wilhelm.position = Vector3(0.0, 0.0, 0.0)
	_wilhelm.visible = false
	if not _seq_entered.has(1):
		_seq_entered[1] = true
		_wilhelm.call("play_animation", "opening/LayToIdle", 0.0, 1.0)
		_rise_player.seek(0.0, true)
		_rise_player.pause()
	_wilhelm.call("set_expression", "fatigue")
	# First-person mud-level POV looking past his M16A1 in the mud toward squadmates firing behind sandbags
	_cam.fov = 40.0
	_cam.global_position = Vector3(0.05, 0.22 + open_p * 0.12, 0.78)
	_cam.look_at(Vector3(-1.4, 0.95, -14.5), Vector3.UP)
	if not AccessibilityManager.reduced_motion:
		var envelope := smoothstep(0.5,1.7,t)*(1.0-smoothstep(5.5,7.0,t))
		_cam.rotate_object_local(Vector3.UP,_look.x*envelope)
		_cam.rotate_object_local(Vector3.RIGHT,_look.y*envelope)


func _update_sequence_2(t: float) -> void:
	current_sequence = 2
	_wilhelm.visible = true
	var p := clampf((t - 7.0) / 8.0, 0.0, 1.0)
	_title_ui.call("set_eyelid_state", 1.0, 0.30, 0.0)
	_set_lowpass_cutoff(lerpf(4200.0, 18000.0, p))
	if not _seq_entered.has(2):
		_seq_entered[2] = true
		if _rise_player.assigned_animation != "opening/LayToIdle":
			_wilhelm.call("play_animation", "opening/LayToIdle", 0.0, 1.0)
			_rise_player.pause()
		_wilhelm.call("set_expression", "concern")
		_play_stream(_sfx_climax, "res://assets/audio/sfx/startled_gasp.wav", 0.0)

	# Sample the recovery on the cinematic clock so skipping and replay match.
	var rise := clampf((t - 7.25) / 3.0, 0.0, 1.0)
	_rise_player.seek(GET_UP.length * rise, true)
	_wilhelm.field_pose.recovery = rise
	var lift := smoothstep(10.55, 12.1, t)
	var reach := smoothstep(9.43, 10.55, t) * (1.0 - lift)
	_wilhelm.field_pose.brace = smoothstep(7.55, 8.0, t) * (1.0 - smoothstep(8.75, 9.3, t))
	_wilhelm.field_pose.pickup = reach
	_wilhelm.field_pose.lift = lift
	if _ground_rifle:
		var grip := _ground_rifle.to_global(Vector3(0,0,0.045))
		_wilhelm.field_pose.grip_target = _rise_skeleton.to_local(grip + Vector3.UP*0.14)
		_wilhelm.field_pose.support_target = _rise_skeleton.to_local(_ground_rifle.to_global(Vector3(0,0,-0.24)) + Vector3.UP*0.14)
	var armed_now := t >= 10.55
	if _wilhelm_rifle:
		_wilhelm_rifle.visible = armed_now
	if _ground_rifle:
		_ground_rifle.visible = not armed_now

	# Smooth FP -> Over-the-Shoulder Third-Person camera transition
	var cam_fp := Vector3(2.15, 0.82, -1.04).lerp(Vector3(1.42,0.23,-1.24),reach)
	var cam_ots := Vector3(1.05, 1.65, 2.75)
	var follow := smoothstep(11.8, 15.0, t)
	_cam.fov = lerpf(52.0, 46.0, follow)
	_cam.global_position = cam_fp.lerp(cam_ots, follow)
	_cam.global_position.y += smoothstep(8.0, 10.25, t) * (1.0 - follow) * 0.75
	var focus := Vector3(0.0, 0.26 + 0.72 * smoothstep(8.0, 10.25, t) - reach * 0.52, 0.15 - reach*0.47)
	_cam.look_at(focus.lerp(Vector3(-0.12, 1.16, -0.85), follow), Vector3.UP)


func _update_sequence_3(t: float) -> void:
	current_sequence = 3
	var p := clampf((t - 15.0) / 10.0, 0.0, 1.0)
	var sp := p * p * (3.0 - 2.0 * p)
	if _wilhelm_rifle:
		_wilhelm_rifle.visible = true
	if _ground_rifle:
		_ground_rifle.visible = false
	if not _seq_entered.has(3):
		_seq_entered[3] = true
		_play_stream(_sfx_huey, "res://assets/audio/sfx/military_flyover.wav", 1.0)
		_wilhelm.call("set_expression", "distressed")

	# Wilhelm takes cautious armed tactical steps forward (-Z: 0 -> -4.5m) surveying the burning valley
	var wz := -sp * 4.5
	_wilhelm.position = Vector3(0.0, 0.0, wz)
	# Both heels reach the ground at 1/8 and 5/8 of the source cycle.
	var cycles := -wz/1.50
	_wilhelm.play_animation("SquadAdvanceRifle",0.0)
	var walk: AnimationPlayer = _wilhelm._anim_player
	walk.speed_scale = 0
	walk.seek(fposmod(cycles,1.0)*walk.current_animation_length,true)
	_stride(floori((cycles-0.125)*2.0),false)

	if t >= 15.6 and t < 18.25:
		_cam.fov = 38
		_cam.global_position = Vector3(-1.06,1.55,-8.9-(t-15.6)*0.16)
		_cam.look_at(Vector3(-2.2,1.24,-14),Vector3.UP)
		return
	# Sweeping establishing battlefield crane shot behind armed Wilhelm revealing Hueys, bunkers, soldiers & fire
	_cam.fov = lerpf(46.0, 54.0, sp)
	_cam.global_position = Vector3(1.1 + sp * 2.4, 1.65 + sp * 2.1, wz + 2.8 + sp * 1.8)
	_cam.look_at(Vector3(-1.4, 1.8 + 5.3 * sin(p * PI), -36.0), Vector3.UP)


# One 0.875 s source cycle contains two foot contacts. Sample by distance so
# changes of speed, frame rate and camera cuts never reset the planted foot.
func _sample_stride(actor: Node3D, distance: float) -> void:
	var phase := fposmod(distance/2.56,1.0)
	actor.play_animation("TacticalSprintRifle",0.0)
	var player: AnimationPlayer = actor._anim_player
	player.speed_scale = 0
	player.seek(phase*player.current_animation_length,true)
	actor.field_pose.stride_phase = phase


func _run_pose(distance: float, airborne: bool) -> void:
	# Align the left heel strike to the landing, 72.70 m along the run.
	distance += 0.26
	_sample_stride(_wilhelm,distance)
	if not airborne:
		_stride(floori(distance/1.28),true)


func _update_sequence_4(t: float) -> void:
	current_sequence = 4
	var local_t := t - 25.0 # 0..18.0s
	var p := clampf(local_t / 18.0, 0.0, 1.0)
	if _wilhelm_rifle:
		_wilhelm_rifle.visible = true
	if not _seq_entered.has(4):
		_seq_entered[4] = true
		_play_stream(_breathing, "res://assets/audio/sfx/field_breathing.wav", -3.0)

		_mud_splash.emitting = true

	# Integrate the acceleration, cruise, then two seconds of braking before the log.
	var accel := minf(local_t,4)
	var brake := maxf(0,local_t-16)
	var distance := accel*(1.6+0.285*accel)+3.88*maxf(local_t-4,0)-0.115*brake*brake
	var wz := -4.5-distance
	var wx := 0.21*sin(p*TAU)
	_wilhelm.position = Vector3(wx,0,wz)
	_wilhelm.rotation.y = 0
	_mud_splash.position = Vector3(wx,0.06,wz+0.18)
	_run_pose(distance,false)
	_wilhelm.call("set_expression", "distressed")

	# Cut back to Wilhelm once the wreck is visible through the fire.
	# Shot 4B (31-37.5s): Dynamic Front-Quarter Side Tracking showing Wilhelm's face & two-handed M16A1 carry!
	# Shot 4C (37.5-43s): Wide High Tracking Shot revealing burning Huey wreckage & advancing squad behind him
	# Return to his breath and expression instead of holding the distant wreck.
	if t >= 38.6 and t < 41.3:
		_cam.fov = 39
		_cam.global_position = Vector3(wx-0.87,1.58,wz-1.53)
		_cam.look_at(Vector3(wx,1.44,wz),Vector3.UP)
	elif t < 28.65:
		_cam.fov = 48
		_cam.global_position = WRECK + Vector3(-9,4.1,17-t+25)
		_cam.look_at(WRECK+Vector3(1,5.3-3.1*smoothstep(25,27,t),0),Vector3.UP)
	elif local_t < 6.0:
		_cam.fov = 45.0
		_cam.global_position = Vector3(wx + 1.05, 1.52, wz + 3.1)
		_cam.look_at(Vector3(wx - 0.15, 1.28, wz - 6.5), Vector3.UP)
	elif local_t < 12.5:
		_cam.fov = 40.0
		_cam.global_position = Vector3(wx + 2.65, 1.38, wz - 2.85)
		_cam.look_at(Vector3(wx, 1.22, wz - 0.35), Vector3.UP)
	else:
		_cam.fov = 50.0
		_cam.global_position = Vector3(wx - 3.6, 2.85, wz + 4.8)
		_cam.look_at(Vector3(wx + 0.4, 1.20, wz - 6.0), Vector3.UP)


func _update_sequence_5(t: float) -> void:
	current_sequence = 5
	var local_t := t - 43.0 # 0..9.0s
	if local_t < 4.5:
		# Maintain forward momentum through the hurdle and recovery.
		if _wilhelm_rifle:
			_wilhelm_rifle.visible = true
		if _dropped_trap_rifle:
			_dropped_trap_rifle.visible = false
		_collapse_cover(0.0)
		# Carry speed across the obstacle, then shorten the recovery strides.
		var slow := clampf(local_t-2.35,0,1.1)
		var wz := -69.32-3.42*local_t+0.826704545*slow*slow+1.81875*maxf(local_t-3.45,0)
		# Timed to put the apex directly above the trunk at -76 m.
		var apex := (-_log_bounds.get_center().z-69.32)/3.42
		var air := clampf(local_t-apex+0.38,0,0.76)
		var arc_y := 4.905*air*(0.76-air)
		_wilhelm.position = Vector3(0,arc_y,wz)
		_mud_splash.position = Vector3(0,0.06,wz+0.18)
		_mud_splash.emitting = arc_y <= 0
		if air > 0 and air < 0.76 and not _seq_entered.has("push"):
			_seq_entered.push = true
			_play_stream(_body_audio,"res://assets/audio/sfx/startled_gasp.wav",-10)
		if air >= 0.76 and not _seq_entered.has("land"):
			_seq_entered.land = true
			_play_stream(_body_audio,"res://assets/audio/sfx/field_run_2.wav",-3)
		if arc_y > 0:
			_sfx_steps.stop()
		_run_pose(-wz-4.5,arc_y>0)
		_wilhelm.rotation.y = 0
		_cam.fov = 46.0
		_cam.global_position = Vector3(3.18, 1.18 + arc_y * 0.18, wz + 1.55)
		_cam.look_at(Vector3(0.0, 0.91 + arc_y * 0.43, wz), Vector3.UP)
	else:
		# 47.5-52.0s: Concealed jungle pit trap collapse! Rifle drops at rim as Wilhelm plummets screaming -> hard cut to black!
		var falling := local_t - 4.5
		if _wilhelm_rifle:
			_wilhelm_rifle.visible = false
		if _dropped_trap_rifle:
			_dropped_trap_rifle.visible = true
		if not _seq_entered.has(55):
			_seq_entered[55] = true
			_mud_splash.emitting = false
			if _sfx_steps:
				_sfx_steps.stop()
			_play_blast("wood_debris", 1.0)
			var loud := AccessibilityManager.get_effective_sudden_noise()
			if loud > 0.01:
				_play_stream(_sfx_climax, "res://cinematics/opening/audio/climax_scream_cut.wav", -4.0+linear_to_db(loud))
			_wilhelm.call("play_animation", "FallIntoTrap", 0.10, 0.75)
			_wilhelm.call("set_expression", "fear")
			_wilhelm.call("begin_speech", "Aaaahhh!", 2.0)
		if _trap_node:
			_collapse_cover(falling)
		var drop_y := -minf(3.1, 4.905 * falling * falling)
		if falling >= 0.79 and not _seq_entered.has("ground"):
			_seq_entered.ground = true
			_loud_cue(_body_audio,"wood_debris",-9)
		_wilhelm.position = Vector3(0.0, drop_y, -81.8 - 0.7 * smoothstep(0,0.58,falling))
		# Front-facing high-angle pit-rim camera looking directly at Wilhelm's face & outstretched hands as he plummets!
		_cam.fov = 46.0
		_cam.global_position = Vector3(0.65, 3.65, -84.25)
		_cam.look_at(Vector3(0.0, 0.66 + drop_y * 0.58, -82.5), Vector3.UP)
		if falling > 1.44:
			for track in [_body_audio, _impact_audio, _gun_audio, _breathing, _blast, _sfx_ambience, _sfx_huey, _sfx_climax]:
				if track and track.playing:
					track.stop()
			if not _seq_entered.has("heartbeat"):
				_seq_entered.heartbeat = true
				_play_stream(_sfx_heartbeat, "res://cinematics/opening/audio/heartbeat_tinnitus.wav", -14.0)
			_title_ui.call("set_eyelid_state", 0.0, 1.0, 1.0)


func _enter_sequence_6() -> void:
	current_sequence = 6
	if _seq_entered.has(6):
		return
	_seq_entered[6] = true
	is_running = false
	_suspend_world()
	for p in [_body_audio, _impact_audio, _gun_audio, _breathing, _blast, _sfx_ambience, _sfx_heartbeat, _sfx_huey, _sfx_steps, _sfx_climax]:
		if p:
			p.stop()
	_title_ui.call("set_eyelid_state", 0.0, 1.0, 1.0)
	_title_ui.call("show_title_screen")
	_set_lowpass_cutoff(18000.0)
	_play_stream(_title_music, "res://assets/audio/music/warsaw_soft_piano.wav", -7.0)
	_sfx_ambience.bus = "Ambience"
	_play_stream(_sfx_ambience, "res://assets/audio/ambience/coastal_waves.wav", -20.0)
	var fade := create_tween()
	fade.tween_property(_sfx_ambience, "volume_db", -4.0, 2.0)
	fade.tween_interval(11.0)
	fade.tween_property(_sfx_ambience, "volume_db", -60.0, 2.0)


func _suspend_world() -> void:
	# The title is opaque. Stop skeletons, particles and scene updates while the player reads.
	for child in get_children():
		if child is Node3D and child != _cam:
			_suspended_world.append({"node":child,"visible":child.visible,"mode":child.process_mode})
			child.hide()
			child.process_mode = Node.PROCESS_MODE_DISABLED


func _restore_world() -> void:
	for state in _suspended_world:
		if is_instance_valid(state.node):
			state.node.visible = state.visible
			state.node.process_mode = state.mode
	_suspended_world.clear()


func _exit_tree() -> void:
	# Also restore the shared filter if the pause menu exits without finishing.
	_set_lowpass_cutoff(18000.0)
