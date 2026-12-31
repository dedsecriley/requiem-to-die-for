extends Node3D
## Continuous dynamic sky, sun, night streetlamps, rain particles, puddles, wind leaves,
## wet-asphalt reflections, underwater camera tint, and ambient audio for Puerto Solís.
## Always yields to CinematicDirector and MENU lighting presets.
const Decor := preload("res://scripts/world/station_outdoors.gd")
const Water := preload("res://scripts/world/water_volume.gd")
const PBRRig := preload("res://scripts/engine/pbr_render_rig.gd")

var root_ctrl: Node
var mission_world: Node3D
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D

var rain := CPUParticles3D.new()
var pools: Array[MeshInstance3D] = []
var leaves: Array[Node3D] = []
var lamps: Array[Light3D] = []
var moths: Array[Node3D] = []
var asphalt_mats: Array[StandardMaterial3D] = []
var marine_env := Environment.new()
var _submerged_cam: Camera3D = null
var _prev_cam_env: Environment = null
var _elapsed := 0.0
var _sound_tick := 0.0


func setup(controller: Node, world: Node3D, env_node: WorldEnvironment, sun: DirectionalLight3D) -> void:
	name = "SolisAtmosphere"
	root_ctrl = controller
	mission_world = world
	world_env = env_node
	sun_light = sun


func _ready() -> void:
	marine_env.fog_enabled = true
	marine_env.fog_light_color = Color("216478")
	marine_env.fog_density = 0.08
	marine_env.background_mode = Environment.BG_COLOR
	marine_env.background_color = Color("103446")

	# Discover Puerto Solís streetlamps & asphalt materials
	if is_instance_valid(mission_world):
		for child in mission_world.find_children("*", "SpotLight3D", true, false):
			lamps.append(child as Light3D)
			for _m in 3:
				moths.append(Decor.part(child, Vector3.ZERO, Vector3.ONE * 0.025, Color("#ffe2a0")))
		for mi in mission_world.find_children("*", "MeshInstance3D", true, false):
			var mesh_inst := mi as MeshInstance3D
			if mesh_inst.material_override is StandardMaterial3D:
				var sb := mesh_inst.get_node_or_null("StaticBody3D")
				if sb and str(sb.get_meta("surface_type", "")) == "dry_asphalt":
					var sm := mesh_inst.material_override as StandardMaterial3D
					if not asphalt_mats.has(sm):
						asphalt_mats.append(sm)

	# Dynamic plaza & roadside puddles
	for pt in [Vector3(6.5, 0.04, 28.0), Vector3(16.0, 0.04, 52.0), Vector3(5.0, 0.04, 95.0), Vector3(11.0, 0.04, 140.0)]:
		var pool := Decor.part(self, pt, Vector3(2.2, 0.02, 1.5), Color("#55738eaa"), true)
		pool.material_override.roughness = 0.05
		pool.visible = false
		pools.append(pool)

	# Wind-blown tropical leaves
	for i in 14:
		var lf := Decor.part(self, Vector3(10.0, 1.5, 30.0), Vector3(0.14, 0.012, 0.07), Color("#c8a04c") if i % 2 else Color("#597335"), true)
		lf.visible = false
		leaves.append(lf)

	# 850-drop rain particle cloud following player/car
	rain.emitting = false
	rain.amount = 850
	rain.lifetime = 1.2
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(11.0, 0.2, 11.0)
	rain.direction = Vector3.DOWN
	rain.spread = 3.0
	rain.initial_velocity_min = 10.0
	rain.initial_velocity_max = 13.0
	rain.mesh = BoxMesh.new()
	rain.mesh.size = Vector3(0.018, 0.42, 0.018)
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.vertex_color_use_as_albedo = true
	rain.mesh.material = rmat
	add_child(rain)


func _under_cover(pos: Vector3) -> bool:
	if pos.y > 100.0:
		return true
	# Wilhelm's house, clinic, café porch, Warsaw Motor Works bay
	if pos.x > 16.0 and pos.x < 34.0 and pos.z > 20.0 and pos.z < 36.0:
		return true
	if pos.x > 55.0 and pos.x < 75.0 and pos.z > -6.0 and pos.z < 12.0:
		return true
	if pos.x > 10.0 and pos.x < 28.0 and pos.z > 134.0 and pos.z < 156.0:
		return true
	return false


func _process(delta: float) -> void:
	if not is_instance_valid(mission_world) or not is_instance_valid(world_env):
		return
	var in_play := GameState.player_mode in [GameState.PlayerMode.ON_FOOT, GameState.PlayerMode.IN_VEHICLE]
	if CinematicDirector.is_playing or not in_play:
		rain.emitting = false
		return

	_elapsed += delta
	var clock := TimeWeatherManager
	var day: float = clock.daylight()
	var c: Vector4 = clock.climate
	var env := world_env.environment
	if env and env.sky and env.sky.sky_material is ProceduralSkyMaterial:
		var sky := env.sky.sky_material as ProceduralSkyMaterial
		var edge := Color("#111528").lerp(Color("#f89e63"), smoothstep(0.0, 0.55, day)).lerp(Color("#c0dcee"), smoothstep(0.55, 1.0, day))
		sky.sky_horizon_color = edge.lerp(Color("#82919d") * maxf(day, 0.15), c.x)
		sky.sky_top_color = Color("#080e20").lerp(Color("#448ccc").lerp(Color("#6e7882"), c.x), day)
		env.ambient_light_energy = 0.18 + day * 0.40
		env.fog_enabled = true
		env.fog_density = lerpf(0.0022, 0.044, c.w)
		env.fog_light_color = sky.sky_horizon_color
	if sun_light:
		sun_light.rotation_degrees = Vector3(minf(-4.0, clock.get_sun_pitch_deg()), 90.0 - clock.time_of_day_hours * 15.0, 0.0)
		sun_light.light_energy = 1.32 * day * (1.0 - 0.72 * c.x)
		sun_light.light_color = Color("#ff985b").lerp(Color("#ffefcf"), day)

	var night_power := 1.0 - smoothstep(0.12, 0.48, day)
	for i in lamps.size():
		if is_instance_valid(lamps[i]):
			lamps[i].light_energy = 2.6 * night_power
	for i in moths.size():
		var m := moths[i]
		if not is_instance_valid(m):
			continue
		m.visible = night_power > 0.25 and not AccessibilityManager.reduced_motion
		if m.visible:
			var a := _elapsed * 3.8 + i * 1.4
			m.position = Vector3(cos(a) * 0.35, -0.35 + sin(a * 1.7) * 0.18, sin(a) * 0.35)

	var player: Node3D = mission_world.get("player")
	var driving: bool = is_instance_valid(player) and is_instance_valid(player.get("active_vehicle"))
	var actor: Node3D = player.active_vehicle if driving else player
	if not is_instance_valid(actor):
		return
	var pos := actor.global_position
	var indoors := pos.y > 100.0
	rain.position = pos + Vector3.UP * 9.0
	rain.emitting = c.y > 0.05 and not indoors and not _under_cover(pos)
	rain.color = Color(0.8, 0.91, 1.0, c.y * 0.72)
	rain.gravity = Vector3(c.z * 5.0, -9.0, 0.0)

	for mat in asphalt_mats:
		mat.roughness = clampf(0.88 - clock.wetness * 0.65, 0.18, 0.88)
	if env:
		PBRRig.apply_to_environment(env, AccessibilityManager.opening_quality, clock.wetness)
		PBRRig.apply_wetness_to_materials(asphalt_mats, clock.wetness)

	for pool in pools:
		pool.visible = clock.wetness > 0.14
		if pool.visible:
			var sc := clampf(clock.wetness, 0.2, 1.0)
			pool.scale = Vector3(2.2 * sc, 0.02, 1.5 * sc)

	var gust := c.z * (0.22 if AccessibilityManager.reduced_motion else 1.0)
	for i in leaves.size():
		var lf := leaves[i]
		lf.visible = gust > 0.16 and not indoors
		if lf.visible:
			var t := fposmod(_elapsed * (0.55 + 0.12 * (i % 4)) + i * 0.37, 1.0)
			lf.position = pos + Vector3(lerpf(-10.0, 10.0, t), 2.4 - 1.8 * t + sin(_elapsed * 4.0 + i) * 0.25, sin(i * 1.9 + _elapsed) * 6.0)
			lf.rotation = Vector3(_elapsed * 2.5 + i, _elapsed * 1.9, sin(_elapsed * 3.0 + i))

	# Underwater camera fog/tint when submerged in PuertoSolisOceanVolume
	var cam := get_viewport().get_camera_3d()
	if is_instance_valid(cam):
		var wv: Node = Water.at(get_tree(), cam.global_position)
		var under: bool = wv != null and float(wv.surface_at(cam.global_position)) > cam.global_position.y + 0.05
		if under and _submerged_cam != cam:
			_prev_cam_env = cam.environment
			cam.environment = marine_env
			_submerged_cam = cam
		elif not under and _submerged_cam == cam:
			cam.environment = _prev_cam_env
			_submerged_cam = null

	# Ambient soundscape (yields when paused or in radio)
	_sound_tick -= delta
	if _sound_tick <= 0.0:
		_sound_tick = 0.5
		if indoors:
			if AudioManager.current_ambience_cue != "res://assets/audio/ambience/interior_quiet.wav":
				AudioManager.play_ambience("res://assets/audio/ambience/interior_quiet.wav", -21.0)
		elif driving:
			var rp := "res://assets/audio/ambience/monsoon_rain.wav"
			if c.y > 0.18 or clock.is_wet_weather():
				if AudioManager.current_ambience_cue != rp:
					AudioManager.play_ambience(rp, -20.0)
			elif AudioManager.current_ambience_cue == rp:
				AudioManager.play_ambience("")
		else:
			var cue := "monsoon_rain" if (c.y > 0.18 or clock.is_wet_weather()) else ("coastal_waves" if pos.x < -10.0 else ("market_square" if pos.z > 30.0 and pos.z < 90.0 and day > 0.5 else "coastal_waves"))
			var path := "res://assets/audio/ambience/" + cue + ".wav"
			if path != AudioManager.current_ambience_cue:
				AudioManager.play_ambience(path, -17.0 if cue == "monsoon_rain" else -21.0)
