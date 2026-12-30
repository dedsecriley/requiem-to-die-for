extends Node3D
## 1976 Isla Libre coastal region — seamlessly integrated into the campaign (with isolated sandbox fallback for --island tests).
const Terrain := preload("res://scripts/world/island_terrain.gd")
const Geo := preload("res://scripts/world/island_geography.gd")
const Catalog := preload("res://scripts/ui/atlas_catalog.gd")
const Player := preload("res://scripts/character/player_controller.gd")
const Rig := preload("res://scripts/character/character_rig.gd")
const Sedan := preload("res://scripts/vehicle/classic_vehicle.gd")
const RegionalCoachStopScript := preload("res://scripts/world/regional_coach_stop.gd")
const START := Vector2(9,89)
var player: CharacterBody3D
var mateo_car: VehicleBody3D
var terrain: Node3D
var catalog := Catalog.new(Geo.PATH)
var campaign_integrated := false
var _last_player := Vector2.INF
var _last_car := Vector2.INF
var _last_safe := START
var _campaign_state: Dictionary
var _campaign_mission: Dictionary
var _campaign_health: Dictionary
var previous_weather: Array
var street
var _campaign_hour: float
var _campaign_mode: int
@onready var hud: CanvasLayer = $HUD

func atlas_profile() -> String: return "island"
func navigation_goal() -> Dictionary: return {}

func _ready() -> void:
	var resume_slot := SaveManager.consume_resume_slot()
	var saved_world := {}
	if not resume_slot.is_empty() and SaveManager.valid_checkpoint(resume_slot):
		var peek := SaveManager.read_payload(resume_slot)
		if str(peek.world_state.get("region", "")) == "isla_libre":
			saved_world = SaveManager.load_game(resume_slot)
			campaign_integrated = true
	if SaveManager.pending_island_campaign:
		campaign_integrated = true
		SaveManager.pending_island_campaign = false
	if not campaign_integrated:
		_campaign_state = GameState.serialize()
		_campaign_mission = MissionManager.serialize()
		_campaign_health = HealthSystem.serialize()
		_campaign_hour = TimeWeatherManager.time_of_day_hours
		var clock = TimeWeatherManager
		previous_weather = [clock.current_weather,clock.climate,clock.forecast,clock.wetness]
		clock.set_weather(0)
		clock.forecast = 2.0
		clock.climate = Vector4.ZERO
		clock.wetness = 0
		_campaign_mode = GameState.player_mode
	else:
		GameState.active_region = "isla_libre"
	AudioManager.stop_all()
	GameState.combat_authorized = false
	if not campaign_integrated:
		MissionManager.active_mission_id = "island_exploration"
		MissionManager.current_phase = MissionManager.Phase.GAMEPLAY
	var spawn_2d := START
	var stop_poi := catalog.find_poi(SaveManager.pending_island_stop if not SaveManager.pending_island_stop.is_empty() else GameState.island_spawn_stop, true)
	if not stop_poi.is_empty():
		spawn_2d = catalog.point(stop_poi, true)
	var car_2d := spawn_2d + Vector2(-8, -9)
	if saved_world.has("position") and saved_world.position is Array and saved_world.position.size() == 3:
		spawn_2d = Vector2(float(saved_world.position[0]), float(saved_world.position[2]))
	if saved_world.has("car") and saved_world.car is Array and saved_world.car.size() == 3:
		car_2d = Vector2(float(saved_world.car[0]), float(saved_world.car[2]))
	if saved_world.has("hour"):
		TimeWeatherManager.time_of_day_hours = float(saved_world.hour)
	_last_safe = spawn_2d
	terrain = Terrain.new()
	add_child(terrain)
	terrain.stream_at(spawn_2d, car_2d)
	player = CharacterBody3D.new()
	player.set_script(Player)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.75
	_collision(player,shape,Vector3(0,0.88,0))
	player.position = _ground(spawn_2d,0.2)
	add_child(player)
	var rig := Node3D.new()
	rig.set_script(Rig)
	rig.character_id = "char_wilhelm"
	rig.model_path = "res://assets/kits/cast/wilhelm.glb"
	player.attach_rig(rig)
	mateo_car = VehicleBody3D.new()
	mateo_car.set_script(Sedan)
	var box := BoxShape3D.new()
	box.size = Vector3(1.86,1.12,4.55)
	_collision(mateo_car,box,Vector3(0,0.88,0))
	mateo_car.position = _ground(car_2d,0.65)
	mateo_car.rotation.y = float(saved_world.get("yaw", PI / 2.0))
	add_child(mateo_car)
	mateo_car.attach_model("res://assets/vehicles/mateo_sedan_1974.glb")
	if saved_world.has("damage"):
		mateo_car.apply_vehicle_damage(float(saved_world.damage))
	if saved_world.has("fuel"):
		mateo_car.fuel_level = float(saved_world.fuel)
	player.register_interactable(mateo_car)
	var fleet := preload("res://scripts/world/training_fleet.gd")
	var ids := ["SUV","SportsCar2","Cop","NormalCar1"]
	for i in ids.size():
		fleet.car(self,player,ids[i],_ground(START+Vector2(18+i*4,20),.4))
	for i in 4:
		fleet.target(self,player,"range","Range target %d" % (i+1),_ground(START+Vector2(18+i*2,34),.04))
	fleet.gazebo(self,_ground(START+Vector2(-16,18)))
	player.interaction_prompt_changed.connect(hud.show_interaction_prompt)
	_build_landmarks()
	hud.bind_navigation(self)
	hud.dismiss_intro()
	GameState.set_mode(GameState.PlayerMode.ON_FOOT)
	if not campaign_integrated or MissionManager.current_objective.is_empty():
		MissionManager.set_objective("Explore Isla Libre · [M] Atlas · Board Coach to return to Puerto Solís")
	player.face_destination(mateo_car.position)
	if campaign_integrated:
		save_island_checkpoint()
	var practice := preload("res://scripts/world/island_practice.gd").new()
	practice.name = "Practice"
	add_child(practice)
	_station_life()
	_build_lights()
	add_child(preload("res://scripts/world/station_outdoors.gd").new())
	_setup_needs()
	street = preload("res://scripts/world/station_conflict.gd").new()
	add_child(street)

func _station_life() -> void:
	for row in [
		["rosa_vendor","Mar","market",Vector2(6,94.35),Vector3(-1,0,0),"stall"],
		["ines","Inés","market",Vector2(4,89),Vector3(0,0,4),"bench"],
		["raul","Raúl","driver",Vector2(14,85),Vector3(0,0,-6),"exercise"],
		["luz","Luz","traveler",Vector2(5,86),Vector3(-2,0,0),"walk"],
		["mario","Mario","attendant",Vector2(18,91),Vector3(0,0,-16),"cycle"]
	]:
		var npc := preload("res://scripts/npc/ambient_npc.gd").new()
		npc.name = row[0]
		npc.npc_id = "station_" + row[0]
		npc.display_name = row[1]
		npc.position = _ground(row[3])
		add_child(npc)
		var actor := Rig.new()
		actor.character_id = npc.npc_id
		actor.model_path = "res://assets/kits/cast/%s.glb" % row[2]
		npc.add_child(actor)
		npc.rig = actor
		npc.pastime = row[5]
		npc.start_day(player,row[4])
		player.register_interactable(npc)
		if npc.pastime == "bench":
			var bench := preload("res://assets/architecture/prop_bench_1976.glb").instantiate()
			bench.position = npc.position
			add_child(bench)
		if npc.pastime == "cycle":
			actor.add_child(preload("res://scripts/world/station_bicycle.gd").new())

func _collision(parent: Node3D, shape: Shape3D, offset: Vector3) -> void:
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = offset
	parent.add_child(col)

func _ground(p: Vector2, offset := 0.0) -> Vector3:
	return Vector3(p.x,terrain.geography.height(p)+offset,p.y)

func _xz(p: Vector3) -> Vector2: return Vector2(p.x,p.z)

var chat_timer := 3.0
var chat_line := 0
var chat_active := false

func _station_chat(delta: float) -> void:
	var a = $ines
	var b = $luz
	var close_enough: bool = a.position.distance_to(b.position) < 5 and player.position.distance_to(a.position) < 10
	if a.busy or b.busy or a.schedule!="" or b.schedule!="" or not close_enough or a.alarm > 0 or b.alarm > 0 or player.get_meta("armed", false) or a._greeting > 0 or b._greeting > 0 or GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		if chat_active:
			a.rig.set_speaking(false)
			b.rig.set_speaking(false)
			a.chat_with = null
			b.chat_with = null
			hud.end_overheard()
			chat_active = false
			chat_timer = 18
			chat_line = 0
		return
	chat_timer -= delta
	if chat_timer > 0: return
	if chat_active and chat_line % 2 == 0:
		a.chat_with = null
		b.chat_with = null
		chat_active = false
		chat_timer = 38
		return
	if not hud._is_map_available() or hud._toast_timer > 0: return
	var lines: Array = DialogueManager.station_lines
	if lines.is_empty(): return
	var speaker = a if chat_line % 2 == 0 else b
	var line: Dictionary = lines[chat_line]
	chat_active = true
	a.chat_with = b
	b.chat_with = a
	speaker.rig.begin_speech(line.spoken_text,2.6)
	hud.show_overheard(speaker.display_name + ": " + line.spoken_text)
	chat_line = (chat_line+1)%lines.size()
	chat_timer = 3.6


func _process(_delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(mateo_car): return
	_sky()
	_needs(_delta)
	_station_chat(_delta)
	var driving: bool = is_instance_valid(player.active_vehicle)
	var actor: Node3D = player.active_vehicle if driving else player
	var p := _xz(actor.global_position)
	var c := _xz(mateo_car.global_position)
	if not Geo.is_land(p) or actor.global_position.y < -1.0:
		terrain.stream_at(_last_safe,c if not driving else _last_safe)
		actor.global_position = _ground(_last_safe,0.7)
		if driving:
			actor.linear_velocity = Vector3.ZERO
			actor.angular_velocity = Vector3.ZERO
			actor.rotation = Vector3(0,actor.rotation.y,0)
		else:
			player.velocity = Vector3.ZERO
		p = _last_safe
	elif actor.global_position.y >= 2.0:
		_last_safe = p
	if terrain._key(p) != terrain._key(_last_player if _last_player.is_finite() else p+Vector2(512,0)) or terrain._key(c) != terrain._key(_last_car if _last_car.is_finite() else c+Vector2(512,0)):
		terrain.stream_at(p,c)
		_last_player = p
		_last_car = c
		for car: VehicleBody3D in get_tree().get_nodes_in_group("fleet_vehicle"):
			if is_ancestor_of(car) and not car.is_occupied:
				car.freeze = not terrain.chunks.has(terrain._key(_xz(car.global_position)))
	var active: VehicleBody3D = actor if driving else mateo_car
	hud.set_vehicle_camera_hud(driving and active.camera_mode == Sedan.CameraMode.COCKPIT,active.get_speed_kmh(),active.current_gear,active.damage_pct)

func can_travel_to(id: String, discovered: Dictionary) -> bool:
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT or GameState.combat_authorized or CinematicDirector.is_playing or CinematicDirector.is_previewing():
		return false
	var dest := catalog.find_poi(id,true)
	if dest.is_empty() or dest.category != "transport" or not discovered.has(id):
		return false
	var here := _xz(player.global_position)
	for p in catalog.pois:
		if p.category == "transport" and p.id != id and discovered.has(str(p.id)) and here.distance_to(catalog.point(p,true)) <= 22:
			return not terrain.geography.roads.route(here,catalog.point(dest,true)).points.is_empty()
	return false

func travel_to(id: String, discovered: Dictionary) -> bool:
	if not can_travel_to(id,discovered): return false
	var dest := catalog.point(catalog.find_poi(id,true),true)
	var leg: Dictionary = terrain.geography.roads.route(_xz(player.global_position),dest)
	terrain.stream_at(dest,_xz(mateo_car.global_position))
	player.global_position = _ground(dest,0.5)
	player.velocity = Vector3.ZERO
	_last_safe = dest
	TimeWeatherManager.advance_time(0.12 + leg.distance / 26000.0)
	return true

func _build_landmarks() -> void:
	for p in catalog.pois:
		var at := catalog.point(p,true)
		var base := Node3D.new()
		base.position = _ground(at + Vector2(5,3))
		add_child(base)
		var color := catalog.category_color(p.category)
		_box(base,Vector3(0,1.5,0),Vector3(0.3,3,0.3),Color("#e2d2ab"))
		_box(base,Vector3(0,2.75,0),Vector3(3.8,0.8,0.18),color)
		var sign_text := Label3D.new()
		sign_text.text = p.name
		sign_text.position = Vector3(0,2.75,0.11)
		sign_text.font_size = 48
		sign_text.pixel_size = 0.008
		sign_text.modulate = Color.WHITE
		sign_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		base.add_child(sign_text)
		if p.category == "transport" or p.category == "service":
			base.set_meta("shop",true)
			_box(base,Vector3(4,1.4,0),Vector3(4,2.8,3),Color("#bfad88"))
			_box(base,Vector3(4,2.95,0),Vector3(4.6,0.35,3.6),Color("#a06647"))
		elif p.category == "landmark":
			_box(base,Vector3(4,2,0),Vector3(2,4,2),Color("#d7c29a"))
			_box(base,Vector3(4,4.3,0),Vector3(2.5,0.6,2.5),color)
		if p.id in ["island_station", "island_harbor"]:
			var coach := Node3D.new()
			coach.name = "ReturnCoach_" + str(p.id)
			coach.set_script(RegionalCoachStopScript)
			coach.set("destination_region", "puerto_solis")
			coach.set("destination_stop", "terminal")
			coach.set("prompt_label", "Board 1976 Coach back to Puerto Solís")
			coach.position = _ground(at + Vector2(2, 1.5))
			add_child(coach)
			player.register_interactable(coach)

func _box(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	mesh.mesh = box
	body.add_child(mesh)
	var shape := BoxShape3D.new()
	shape.size = dimensions
	_collision(body,shape,Vector3.ZERO)
	parent.add_child(body)

func save_island_checkpoint() -> bool:
	if not campaign_integrated or not is_instance_valid(player) or not is_instance_valid(mateo_car):
		return false
	GameState.active_region = "isla_libre"
	var pos := player.global_position
	var car := mateo_car.global_position
	return SaveManager.save_game(SaveManager.CHAPTER_AUTOSAVE, {
		"region": "isla_libre",
		"position": [pos.x, pos.y, pos.z],
		"car": [car.x, car.y, car.z],
		"yaw": mateo_car.rotation.y,
		"damage": mateo_car.damage_pct,
		"fuel": mateo_car.fuel_level,
		"hour": TimeWeatherManager.time_of_day_hours,
	})


func can_travel_to_region(region: String) -> bool:
	if region != "puerto_solis":
		return false
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT \
		and not CinematicDirector.is_playing \
		and not CinematicDirector.is_previewing() \
		and not GameState.combat_authorized


func travel_to_region(region: String, _stop_id: String = "terminal") -> bool:
	if not can_travel_to_region(region):
		return false
	GameState.active_region = "puerto_solis"
	TimeWeatherManager.advance_time(0.35)
	if SaveManager.valid_checkpoint("puerto_solis_return"):
		# Preserve live GameState (morality, rewards, atlas) while restoring Puerto Solís world stage
		var ret := SaveManager.read_payload("puerto_solis_return")
		if not ret.is_empty():
			SaveManager.save_game(SaveManager.CHAPTER_AUTOSAVE, ret.world_state)
			SaveManager.request_resume(SaveManager.CHAPTER_AUTOSAVE)
	CinematicDirector.abort_for_scene_change()
	AudioManager.stop_all()
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/main/chapter_play.tscn")
	return true


func return_to_title() -> void:
	get_tree().change_scene_to_file("res://scenes/main/title_screen.tscn")

func _exit_tree() -> void:
	if not campaign_integrated and not _campaign_state.is_empty():
		GameState.deserialize(_campaign_state)
		HealthSystem.reset_condition()
		MissionManager.deserialize(_campaign_mission)
		HealthSystem.deserialize(_campaign_health)
		TimeWeatherManager.time_of_day_hours = _campaign_hour
		TimeWeatherManager.set_weather(previous_weather[0])
		TimeWeatherManager.climate = previous_weather[1]
		TimeWeatherManager.forecast = previous_weather[2]
		TimeWeatherManager.wetness = previous_weather[3]
		GameState.set_mode(_campaign_mode)

var lamps: Array[OmniLight3D] = []

func _build_lights() -> void:
	for point in [Vector2(3,88),Vector2(13,90),Vector2(16,79)]:
		var base := _ground(point)
		_box(self,base+Vector3.UP*1.6,Vector3(0.1,3.2,0.1),Color("#453936"))
		var lamp := OmniLight3D.new()
		add_child(lamp)
		lamp.position = base+Vector3.UP*3.3
		lamp.light_color = Color("#ffbd74")
		lamp.omni_range = 9
		lamps.append(lamp)
		_box(self,lamp.position+Vector3.UP*0.2,Vector3(0.37,0.25,0.37),Color("#ffdfac"))

func _sky() -> void:
	var clock = TimeWeatherManager
	var day: float = clock.daylight()
	var cloud: float = clock.climate.x
	var env: Environment = $WorldEnvironment.environment
	var sky: ProceduralSkyMaterial = env.sky.sky_material
	var edge := Color("#111528").lerp(Color("#f89e63"),smoothstep(0,0.55,day)).lerp(Color("#c0dcee"),smoothstep(0.55,1,day))
	sky.sky_horizon_color = edge.lerp(Color("#82919d")*maxf(day,0.15),cloud)
	sky.sky_top_color = Color("#080e20").lerp(Color("#448ccc").lerp(Color("#6e7882"),cloud),day)
	env.ambient_light_energy = 0.16 + day*0.43
	env.fog_enabled = clock.climate.w > 0.01
	env.fog_density = clock.climate.w*0.047
	env.fog_light_color = sky.sky_horizon_color
	$SunLight.rotation_degrees = Vector3(minf(-2,clock.get_sun_pitch_deg()),90-clock.time_of_day_hours*15,0)
	$SunLight.light_energy = 1.4*day*(1-0.8*cloud)
	$SunLight.light_color = Color("#ff985b").lerp(Color("#ffefcf"),day)
	for i in lamps.size():
		lamps[i].light_energy = 3.4*(1-smoothstep(0.1+i*0.13,0.45+i*0.13,day))

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or not $Practice.available(): return
	match event.keycode:
		KEY_5: serve("bite")
		KEY_6: serve("sip")
		KEY_7: serve("medicine")
		KEY_8: if OS.is_debug_build(): HealthSystem.fever = 1.0
	if event.keycode == KEY_Y:
		TimeWeatherManager.set_weather((TimeWeatherManager.current_weather+1)%6)
		TimeWeatherManager.forecast = 2

var last_hour := 0.0
var cough_in := 8.0
var serving
var condition := Label.new()
var haze := ColorRect.new()
var bench
var supplies := {"bite":3,"sip":3,"medicine":1}

func _setup_needs() -> void:
	HealthSystem.reset_condition()
	last_hour = TimeWeatherManager.time_of_day_hours
	for actor in [player,$ines,$luz,$raul,$mario,$rosa_vendor]:
		var gestures = preload("res://scripts/character/daily_gestures.gd").new()
		gestures.name = "Gestures"
		actor.rig.add_child(gestures)
		if actor==player: serving = gestures
	bench = preload("res://scripts/world/interaction_anchor.gd").new()
	bench.prompt_label = "covered bench"
	bench.anchor_kind = 1
	bench.position = _ground(Vector2(8,93))
	add_child(bench)
	bench.add_child(preload("res://assets/architecture/prop_bench_1976.glb").instantiate())
	player.register_interactable(bench)
	hud.add_child(condition)
	condition.position = Vector2(24,190)
	condition.add_theme_constant_override("outline_size",4)
	hud.add_child(haze)
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; uniform float heat; void fragment(){ COLOR=vec4(0.9,0.34,0.15,heat*smoothstep(0.28,0.72,length(UV-0.5))); }"
	haze.material = ShaderMaterial.new()
	haze.material.shader = shader

func under_cover(pos: Vector3) -> bool:
	return absf(pos.x-6)<3 and absf(pos.z-94)<1.8

func serve(kind: String) -> void:
	if street.enabled or serving.timer>0 or $Practice.active or player.velocity.length()>1.5: return
	if supplies[kind]<=0:
		hud.show_morality_notification("Return to the covered counter for supplies.")
		return
	supplies[kind] -= 1
	serving.start(kind)

func _needs(delta: float) -> void:
	var h = HealthSystem
	var clock = TimeWeatherManager
	var seated: bool = bench.occupant==player
	var cover: bool = under_cover(player.position) or mateo_car.is_occupied
	var hours := fposmod(clock.time_of_day_hours-last_hour,24)
	last_hour = clock.time_of_day_hours
	h.live_hours(hours,cover,seated)
	if under_cover(player.position) and not mateo_car.is_occupied and supplies.values().min()==0:
		supplies = {"bite":3,"sip":3,"medicine":1}
	var cold: bool = not cover and (clock.daylight()<0.25 or clock.climate.y>0.65) and h.warmth<=0
	player.rig.field_pose.stoop = h.fever*0.15+player.wear*0.16+(0.024*sin(Time.get_ticks_msec()*0.033) if cold else 0.0)
	haze.material.set_shader_parameter("heat",smoothstep(0.6,1,h.fever)*0.26)
	condition.visible = $Practice.available() and not $Practice.active
	haze.visible = condition.visible and AccessibilityManager.screen_distortion_enabled and not AccessibilityManager.reduced_motion
	condition.text = "%s   ·   Food %d%%   Water %d%%   %s" % [clock.phase_name(),roundi(100-h.hunger*100),roundi(100-h.thirst*100),"Fever" if h.fever>=0.7 else ("Chills" if cold or h.fever>0.35 else ("Warm" if h.warmth>0 else ""))]
	if not street.enabled and h.fever>0.48 and condition.visible and serving.timer<=0:
		cough_in -= delta
		if cough_in<=0:
			serving.start("cough")
			cough_in = 13
			for npc in [$ines,$luz,$raul]:
				if npc.position.distance_to(player.position)<4 and npc.alarm<=0:
					hud.show_morality_notification(npc.display_name+" · Sit under the awning a while, Wilhelm.")
					break
