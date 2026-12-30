extends "res://scripts/main/airport_preview.gd"
const Sets := preload("res://scripts/world/chapter_sets.gd")
const W := "char_wilhelm"
const M := "char_mateo"
const E := "char_elena"
const A := "char_antagonist"
const C := "char_graviera_customer"
const STEPS := [
	"ride","street","enter","bag","rooms","hall","photo","radio","bedroom","rest","nightmare",
	"clinic","therapy","choice","exit","shop","reunion","beach","drive","offer","spare","overnight",
	"garage","clean","inspect","repair","oil","parts","test","road","return","payment","visitor","truth",
	"day","work","memory","customer","incident","returning","hospital","ending","complete"]
const TASKS := {
	"street": [Vector3(35.2,0.05,7.2), "Walk home from the taxi",Vector3(40,0.17,20.6)],
	"enter": [Vector3(35,0.1,4.6), "Open the front door"],
	"bag": [Vector3(33.4,0.1,2.6), "Put down the duffel", Vector3(34.9,0.1,3.2)],
	"rooms": [Vector3(30,0.1,0), "Explore the kitchen"],
	"hall": [Vector3(33.5,0.1,0.8), "Return to the living room"],
	"photo": [Vector3(35.1,0.1,-2.45), "Inspect the photograph"],
	"radio": [Vector3(35.8,0.1,-2.45), "Inspect the radio"],
	"bedroom": [Vector3(36.8,0.1,1.0), "Walk into the bedroom"],
	"rest": [Vector3(39.4,0.1,0.8), "Rest on the bed"],
	"clinic": [Vector3(70,0.1,5), "Enter Dr. Ruiz’s clinic",Vector3(66,0.1,11)],
	"exit": [Vector3(70,0.1,5), "Leave the clinic",Vector3(69,0.1,1.7)],
	"shop": [Vector3(-9,0.05,71), "Greet Mateo at the shop",Vector3(-7,0.05,62)],
	"beach": [Vector3(-11,0.05,103), "Walk along the beach with Mateo",Vector3(-8.0,0.05,73)],
	"spare": [Vector3(13,0.1,119), "Rest in the spare room",Vector3(11.85,0.1,115)],
	"clean": [Vector3(11.5,0.1,142), "Organize the workshop",Vector3(10,0.05,143)],
	"inspect": [Vector3(12.4,0.1,146.8), "Inspect the customer’s vehicle"],
	"repair": [Vector3(12.4,0.1,143), "Repair the belt and hose"],
	"oil": [Vector3(15.6,0.1,141), "Change the oil"],
	"parts": [Vector3(13.5,0.1,142.3), "Replace the damaged plugs"],
	"test": [Vector3(1.6,0.1,141), "Enter the repaired vehicle"],
	"road": [Vector3(0,0.1,169), "Test drive south to the marker"],
	"return": [Vector3(0,0.1,142), "Return to the garage"],
	"payment": [Vector3(12,0.05,146), "Collect $45 for the repair",Vector3(10,0.05,143)],
	"work": [Vector3(15,0.1,142), "Check the tools for today’s work",Vector3(10,0.05,143)]}
var interiors := preload("res://scripts/world/interior_activities.gd").new()
var sets: Node3D
var stage := ""
var chapter: Array
var actors: Dictionary
var player: CharacterBody3D
var sedan: VehicleBody3D
const CHECK_IN := preload("res://scripts/world/story_rooms.gd").CHECK_IN
var target: Vector3
var walk_line := 0
var speech_time := 0.0
var trip: Tween
var gestures: Array[Tween] = []
var ride_car: Node3D
var choice_panel: VBoxContainer
var chapter_finished := false
var last_cut := ""
var replay_state := {}


var coast: Node3D
var exploration_buttons: Array[Button] = []

func _ready() -> void:
	connected_highway = true
	super()
	cinematic_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	player = _mission_scene.player
	sedan = _mission_scene.mateo_car
	sets = Sets.new()
	_mission_scene.add_child(sets)
	sets.build(_mission_scene)
	sets.door.position.z = 4.15
	sets.door.open_angle_deg = 90
	player._interactables.clear()
	for node_name in ["RegularPump","LivingRoomSofaAnchor","CafeBenchAnchor","ViewpointBenchAnchor","npc_dona_rosa","npc_tomas","npc_neighbor_01","npc_neighbor_02","npc_fisherman","DonaRosaProduceCrate","DonaRosaFruitBasketPickup","WilhelmDoorstepGift","CafeRefreshmentPickup","TerminalCoachStop","ViewpointCoachStop"]:
		if _mission_scene.has_node(node_name):
			player.register_interactable(_mission_scene.get_node(node_name))
	for node: Node in get_tree().get_nodes_in_group("fleet_vehicle")+get_tree().get_nodes_in_group("combat_targets"):
		if _mission_scene.is_ancestor_of(node): player.register_interactable(node)
	for endpoint in [_mission_scene.community_delivery.pickup,_mission_scene.community_delivery.drop]:
		player.register_interactable(endpoint)
	# Re-register Puerto Solís parity interactables (zipline, climb routes, neighborhood doors, pettable dogs)
	if is_instance_valid(_mission_scene.climb_tower):
		for n in _mission_scene.climb_tower.find_children("*", "", true, false):
			if n.has_method("get_interaction_prompt"):
				player.register_interactable(n)
	for animal in _mission_scene.solis_animals:
		if is_instance_valid(animal):
			for child in animal.get_children():
				if child.has_method("get_interaction_prompt"):
					player.register_interactable(child)
	if is_instance_valid(solis_neighborhood_doors):
		for door_act in solis_neighborhood_doors.doors:
			if is_instance_valid(door_act):
				player.register_interactable(door_act)
	if is_instance_valid(inter_island_transit):
		for transit_stop in inter_island_transit.stops:
			if is_instance_valid(transit_stop):
				player.register_interactable(transit_stop)
	sedan.can_sleep = false
	ride_car = _mission_scene.street_car(sets,Sets.Cars.SEDAN,Vector3.ZERO,0)
	ride_car.hide()
	actors = {W: _mission_scene.wilhelm_rig, M: sets.mateo, E: _mission_scene.get_node(E),
		A: sets.visitor, C: sets.customer}
	add_child(interiors)
	interiors.install(self)
	chapter = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/chapter_one.json"))
	CinematicDirector.beat_changed.connect(_stage_shot)
	TimeWeatherManager.weather_changed.connect(_on_live_weather_changed)
	actors[W].field_pose.modification_processed.connect(_follow_hand)
	if saved_chapter.has("stage") and STEPS.has(saved_chapter.stage):
		_enter(saved_chapter.stage, true)
	coast = preload("res://scripts/world/chapter_coast.gd").new()
	add_child(coast)


func is_free_roam_active() -> bool:
	return stage == "complete" and not CinematicDirector.is_playing and GameState.player_mode in [GameState.PlayerMode.ON_FOOT, GameState.PlayerMode.IN_VEHICLE]


func _on_live_weather_changed(_w: int, _weather_name: String) -> void:
	if CinematicDirector.is_playing:
		return
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT and GameState.player_mode != GameState.PlayerMode.IN_VEHICLE:
		return
	_apply_live_weather()


func _apply_live_weather() -> void:
	var wet := TimeWeatherManager.is_wet_weather()
	if sets and sets.storm:
		sets.storm.emitting = wet
	var rain_path := "res://assets/audio/ambience/monsoon_rain.wav"
	if wet:
		if AudioManager.current_ambience_cue != rain_path:
			AudioManager.play_ambience(rain_path, -20.0 if GameState.player_mode == GameState.PlayerMode.IN_VEHICLE else -16.0)
	elif AudioManager.current_ambience_cue == rain_path:
		AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav", -15.0)
	if world_env and world_env.environment:
		var env := world_env.environment
		var targets := TimeWeatherManager.weather_targets(TimeWeatherManager.current_weather)
		env.fog_enabled = true
		env.fog_density = lerpf(0.0022, 0.042, targets.w)
		if sun_light:
			sun_light.light_energy = 1.0 * (1.0 - 0.65 * targets.x)


func _on_cinematic_finished(sequence: String, skipped: bool) -> void:
	if not replay_state.is_empty():
		_end_replay()
		return
	if sequence in ["airport_preview","ch01_taxi"]:
		last_cut = sequence
		super(sequence, skipped)
		if sequence == "ch01_taxi":
			_enter("ride")
		return
	if sequence != "chapter_" + stage:
		return
	last_cut = stage
	if trip and trip.is_valid():
		trip.kill()
	actors[W].rotation = Vector3.ZERO
	actors[W].position = Vector3.ZERO
	if stage in ["radio","nightmare","memory"]:
		AudioManager.stop_music()
	sets.wrench.hide()
	hud.set_nightmare_overlay(false)
	_reset_performances()
	if stage == "ride":
		_mission_scene.get_node("char_taxi_driver").show()
	if stage == "drive":
		ride_car.hide()
		sedan.show()
	if stage == "incident":
		GameState.set_flag("graviera_customer_dead", true)
		GameState.set_flag("garage_incident", true)
	if stage == "returning":
		GameState.set_flag("mateo_involved", true)
	if stage == "ending":
		GameState.set_flag("graviera_investigating", true)
	_next()


func _reset_performances() -> void:
	for tween in gestures:
		if tween.is_valid():
			tween.kill()
	gestures.clear()
	_mission_scene.get_node("char_wilhelm_memory").field_pose.reset()
	for rig in actors.values():
		rig.field_pose.reset()
		if rig == actors[W]:
			rig.set_glasses_visible(interiors.state.get("glasses",false))
		rig.field_pose.nod = 0
		rig.set_gaze_target(null)
		rig.set_expression("neutral")
		if rig == actors[W] or rig == actors[M] or rig == actors[E]:
			rig.set_seated(false)


func _next() -> void:
	_enter(STEPS[STEPS.find(stage) + 1])


func _enter(id: String, restoring := false) -> void:
	stage = id
	interiors.routine_step = -1
	var index := STEPS.find(id)
	var mission := 1
	for boundary in ["clinic","shop","garage","day"]:
		if index >= STEPS.find(boundary):
			mission += 1
	MissionManager.active_mission_id = chapter[mission].id
	MissionManager.current_phase = MissionManager.Phase.GAMEPLAY
	if stage in ["ride","therapy","reunion","garage","day"]:
		MissionManager.current_phase = MissionManager.Phase.PROLOGUE
	elif stage in ["nightmare","overnight","truth","hospital","ending"]:
		MissionManager.current_phase = MissionManager.Phase.EPILOGUE
	MissionManager.set_checkpoint(chapter[mission].id + "/" + stage)
	_mission_scene.chapter_goal = {}
	_mission_scene.arrival_target = Vector3.INF
	_mission_scene.mateo_companion.active_following = false
	_mission_scene.mateo_companion.visible = false
	# Keep the service bay private until Mateo returns. The fisherman is a separate ambient actor.
	_mission_scene.get_node("npc_fisherman").visible = stage not in ["memory","customer","incident","returning"]
	sets.visitor.hide()
	sets.customer.hide()
	sets.visitor_car.hide()
	sets.customer_car.visible = index >= STEPS.find("customer")
	sets.shutter.visible = index >= STEPS.find("ending")
	sets.storm.emitting = index >= STEPS.find("memory") and index < STEPS.find("hospital")
	TimeWeatherManager.set_weather(TimeWeatherManager.Weather.RAIN if sets.storm.emitting else TimeWeatherManager.Weather.CLEAR)
	if restoring:
		TimeWeatherManager.time_of_day_hours = float(saved_chapter.hour)
		sedan.global_position = _vector(saved_chapter.car)
		sedan.rotation.y = float(saved_chapter.yaw)
		sedan.apply_vehicle_damage(float(saved_chapter.get("damage",0)))
		sedan.fuel_level = float(saved_chapter.get("fuel",0.78))
		walk_line = int(saved_chapter.get("walk_line",0))
	elif stage == "overnight":
		TimeWeatherManager.time_of_day_hours = 7.0
	elif stage == "hospital":
		TimeWeatherManager.time_of_day_hours = 10.0
	sets.taxi.visible = stage in ["ride","street","enter"]
	if stage in ["street","enter"]:
		sets.taxi.position = Vector3(40,0.05,23.8)
		sets.taxi.rotation.y = PI/2
	sets.night_light.visible = stage in ["offer","spare","overnight"]
	sets.supper.visible = stage in ["offer","spare","overnight"]
	if index > STEPS.find("bag") and sets.bag.get_parent() != sets:
		sets.bag.set_process(false)
		sets.bag.reparent(sets, false)
		sets.bag.transform = Transform3D(Basis.IDENTITY, Vector3(33.4,-0.66,2.5))
	if restoring:
		sets.door.restore(interiors.state.get("home",index > STEPS.find("enter")))
	if stage in ["therapy","choice","exit"] and not restoring:
		interiors.doors.ClinicDoor.restore(true)
		interiors.state.ClinicDoor = true
	if index >= STEPS.find("shop"):
		GameState.set_flag("clinic_followup", true)
	if index >= STEPS.find("garage"):
		GameState.set_flag("mateo_safehouse", true)
	if index >= STEPS.find("day"):
		GameState.business_state.founded = true
		GameState.set_flag("graviera_protection", true)
	if stage in ["clinic","shop","garage","day","complete"]:
		var prior: String = chapter[mission if stage == "complete" else mission-1].id
		if prior not in MissionManager.completed_missions:
			MissionManager.completed_missions.append(prior)
	if stage == "complete":
		GameState.unlock_isla_libre()
		if restoring and saved_chapter.get("exploring",false):
			# Seed terrain streaming before the completion menu's first frame.
			player.global_position = _vector(saved_chapter.position)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			cinematic_camera.global_position = player.global_position + Vector3(4,3,6)
			cinematic_camera.look_at(player.global_position + Vector3.UP)
			cinematic_camera.current = true
			_apply_lighting_preset("afternoon_coast")
		chapter_finished = true
		GameState.set_flag("CH01_COMPLETE", true)
		MissionManager.current_phase = MissionManager.Phase.COMPLETE
		MissionManager.set_objective("Chapter I complete")
		GameState.set_mode(GameState.PlayerMode.MENU)
		hud.show_title_card("CHAPTER I COMPLETE", "THE WAR WITHIN    ·    [E] Explore Puerto Solís", 86400)
		var explore := Button.new()
		explore.text = "Board Coach to Isla Libre"
		hud.add_child(explore)
		explore.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		explore.offset_left = -140
		explore.offset_right = 140
		explore.offset_top = -96
		explore.offset_bottom = -48
		explore.pressed.connect(func(): travel_to_region("isla_libre", "island_station"))
		var home := Button.new()
		home.text = "Return to title"
		hud.add_child(home)
		exploration_buttons.assign([explore, home])
		home.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		home.offset_left = -130
		home.offset_right = 130
		home.offset_top = -45
		home.offset_bottom = -8
		home.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main/title_screen.tscn"))
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif stage == "choice":
		_apply_lighting_preset("afternoon_coast")
		cinematic_camera.fov = 46.0
		_seat_clinic()
		var focus := Vector3(70,1.14,0)
		cinematic_camera.global_position = Vector3(70,1.7,4)
		cinematic_camera.current = true
		cinematic_camera.look_at(focus)
		_show_choices()
	elif TASKS.has(stage):
		_task(restoring)
	else:
		_scene()
	if not (restoring and stage == "complete"):
		_save_stage()


func save_coast_checkpoint() -> bool:
	if stage != "complete" or not replay_state.is_empty() or CinematicDirector.is_playing:
		return false
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT or (coast.village and coast.village.inside):
		return false
	return _save_stage()


func _save_stage() -> bool:
	GameState.active_region = "puerto_solis"
	var pos: Vector3 = player._before_anchor if player._active_anchor else player.global_position
	var car := sedan.global_position
	var payload := {"region":"puerto_solis","exploring":stage=="complete" and GameState.player_mode==GameState.PlayerMode.ON_FOOT,"interiors":interiors.state,"stage":stage, "position":[pos.x,pos.y,pos.z], "car":[car.x,car.y,car.z],
		"yaw":sedan.rotation.y, "damage":sedan.damage_pct, "fuel":sedan.fuel_level, "walk_line":walk_line, "hour":TimeWeatherManager.time_of_day_hours}
	if not SaveManager.save_game(save_slot, payload):
		push_error("Chapter checkpoint could not be saved")
		return false
	return true


func can_travel_to_region(region: String) -> bool:
	if region != "isla_libre":
		return false
	if CinematicDirector.is_playing or CinematicDirector.is_previewing() or GameState.combat_authorized:
		return false
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT or stage == "complete"


func travel_to_region(region: String, stop_id: String = "island_station") -> bool:
	if not can_travel_to_region(region):
		return false
	var pos: Vector3 = player._before_anchor if player._active_anchor else player.global_position
	GameState.puerto_solis_return_pos = [pos.x, pos.y, pos.z]
	if not stage.is_empty():
		_save_stage()
		SaveManager.save_game("puerto_solis_return", {
			"region": "puerto_solis",
			"exploring": stage == "complete",
			"interiors": interiors.state,
			"stage": stage,
			"position": [pos.x, pos.y, pos.z],
			"car": [sedan.global_position.x, sedan.global_position.y, sedan.global_position.z],
			"yaw": sedan.rotation.y,
			"damage": sedan.damage_pct,
			"fuel": sedan.fuel_level,
			"walk_line": walk_line,
			"hour": TimeWeatherManager.time_of_day_hours,
		})
	GameState.active_region = "isla_libre"
	GameState.island_spawn_stop = stop_id
	SaveManager.pending_island_campaign = true
	SaveManager.pending_island_stop = stop_id
	TimeWeatherManager.advance_time(0.35)
	CinematicDirector.abort_for_scene_change()
	AudioManager.stop_all()
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/main/island_exploration.tscn")
	return true


func _task(restoring: bool) -> void:
	var info: Array = TASKS[stage]
	target = info[0]
	var text: String = info[1]
	var driving := stage in ["road","return"]
	var auto := driving or stage in ["street","rooms","hall","bedroom","beach","exit"]
	_mission_scene.chapter_goal = {"point":target,"label":text}
	MissionManager.set_objective(text + ("" if auto else "  ·  [E]"))
	var spawn: Vector3 = info[2] if info.size() > 2 else player.global_position
	if stage == "exit":
		actors[W].set_seated(false)
		actors[E].set_seated(false)
		_place(E,Vector3(67.1,0.1,-1.95),0)
	if stage == "clinic" and not restoring:
		TimeWeatherManager.time_of_day_hours = 9.0
	if stage == "clean" and not restoring:
		sedan.global_position = Vector3(0,0.45,141)
		sedan.linear_velocity = Vector3.ZERO
		sedan.angular_velocity = Vector3.ZERO
		sedan.rotation.y = PI
		sedan.sleeping = false
		sedan.apply_vehicle_damage(20)
	if restoring:
		spawn = _vector(saved_chapter.position)
		if driving:
			sedan.interact(player)
	if driving:
		return
	GameState.set_mode(GameState.PlayerMode.ON_FOOT)
	_apply_lighting_preset("afternoon_coast")
	AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav", -15)
	player.global_position = spawn
	player.velocity = Vector3.ZERO
	player.visible = true
	actors[W].visible = not player.is_first_person
	actors[W].position = Vector3.ZERO
	actors[W].rotation = Vector3.ZERO
	player.face_destination(target)
	if stage in ["enter","bag","rooms","hall","photo","radio","bedroom","rest"]:
		AudioManager.play_ambience("res://assets/audio/ambience/interior_quiet.wav", -12)
	if stage in ["clean","inspect","repair","oil","parts","test","payment","work"]:
		AudioManager.play_ambience("res://assets/audio/ambience/workshop_room.wav", -3)
	if stage == "beach":
		actors[M].position = Vector3.ZERO
		_mission_scene.mateo_companion.position = spawn + Vector3(-1.3,0,0.6)
		_mission_scene.mateo_companion.visible = true
		_mission_scene.mateo_companion.active_following = true
		_mission_scene.mateo_companion.side_offset = Vector3(-1.3,0,0.6)
		AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav", -6)
	elif stage == "shop":
		AudioManager.play_ambience("res://assets/audio/ambience/market_square.wav", -12)
		_place(M, target + Vector3(-1,0,0), 90)
		actors[M].play_animation("Interact")
	elif stage in ["clean","inspect","repair","oil","parts","payment"]:
		_place(M, Vector3(12,0.1,142), 75)
	elif stage == "test":
		sedan.repair_vehicle()


func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])


func _input(event: InputEvent) -> void:
	if stage == "complete" and GameState.player_mode == GameState.PlayerMode.MENU and event.is_action_pressed("interact"):
		for button in exploration_buttons:
			button.hide()
		player.register_interactable(sedan)
		hud._title_card_overlay.hide()
		hud._title_card_timer = 0
		GameState.set_mode(GameState.PlayerMode.ON_FOOT)
		player.global_position = _vector(saved_chapter.position) if saved_chapter.get("exploring",false) else Vector3(35,0.12,6.5)
		player.velocity = Vector3.ZERO
		player.show()
		actors[W].transform = Transform3D.IDENTITY
		player.face_destination(Vector3(35,0,4))
		player.activate_camera()
		_apply_lighting_preset("afternoon_coast")
		MissionManager.set_objective("Explore Puerto Solís  ·  Take the coastal highway south to Isla Libre")
		AudioManager.stop_music()
		AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav",-15)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		# Chapter input runs before the player's reload handler. Even a full
		# magazine must not let an attempted reload start a cinematic.
		if player.weapons.is_ranged() or player.swimming or is_instance_valid(player.climbing_route):
			return
		if not player._active_anchor and not last_cut.is_empty() and not CinematicDirector.is_playing and GameState.player_mode == GameState.PlayerMode.ON_FOOT:
			_replay_cut()
			get_viewport().set_input_as_handled()
			return
	if stage in ["road","return"] and not sedan.is_occupied and event.is_action_pressed("interact") and sedan.can_interact() and not player.swimming and not is_instance_valid(player.climbing_route):
		if player.global_position.distance_to(sedan.global_position) < 3.5:
			sedan.board(player)
			get_viewport().set_input_as_handled()
	if stage == "choice" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			_choose(event.keycode - KEY_1)
			get_viewport().set_input_as_handled()
	if player._active_anchor or player.swimming or is_instance_valid(player.climbing_route) or not TASKS.has(stage) or GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return
	if event.is_action_pressed("interact") and _near(2.1) and stage not in ["street","rooms","hall","bedroom","exit","beach"]:
		get_viewport().set_input_as_handled()
		_interact()


func _replay_cut() -> void:
	CinematicDirector.begin_preview()
	replay_state = {"stage":stage, "nodes":{}, "hour":TimeWeatherManager.time_of_day_hours}
	for node in [player, actors[W], actors[M], actors[E], actors[A], actors[C], _mission_scene.mateo_companion, sets.taxi, ride_car, sedan, sets.wrench, sets.visitor_car, _mission_scene.get_node("npc_fisherman"), sets.night_light, sets.supper]:
		replay_state.nodes[node] = [node.transform,node.visible]
	stage = last_cut
	if stage in ["incident","customer","returning","memory"]: _mission_scene.get_node("npc_fisherman").hide()
	if last_cut in ["airport_preview","ch01_taxi"]:
		exit_step = -1
		_show_sequence(ARRIVAL if last_cut == "airport_preview" else TAXI)
	elif last_cut in ["photo","radio"]:
		_inspect(last_cut)
	else:
		_scene()


func _end_replay() -> void:
	if stage == "airport_preview": actors[W].play_animation("Idle",0.1,1.0)
	if trip and trip.is_valid():
		trip.kill()
	_reset_performances()
	stage = replay_state.stage
	if stage == "complete":
		AudioManager.stop_music()
		AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav",-15)
	TimeWeatherManager.time_of_day_hours = replay_state.hour
	for node in replay_state.nodes:
		var saved: Array = replay_state.nodes[node]
		node.transform = saved[0]
		node.visible = saved[1]
	replay_state.clear()
	hud.set_nightmare_overlay(false)
	_apply_lighting_preset("afternoon_coast")
	player.activate_camera()


func _update_clinic_goal() -> void:
	var at := Vector2(player.global_position.x,player.global_position.z)
	var inside := Rect2(65.5,-4,9,8).has_point(at)
	var point: Vector3 = CHECK_IN if inside else TASKS.clinic[0]
	if target == point:
		return
	target = point
	var label: String = "Check in with Carmen" if inside else TASKS.clinic[1]
	_mission_scene.chapter_goal = {"point":point,"label":label}
	MissionManager.set_objective(label+"  ·  [E]")


func _near(radius: float) -> bool:
	if stage == "clinic" and target == CHECK_IN and player.global_position.z < 1.6:
		return false
	if stage == "spare" and player.global_position.x < 12.0:
		return false
	if stage == "spare" and player.global_position.z < 117.5:
		return false
	var occupied: Node3D = player.active_vehicle if is_instance_valid(player.active_vehicle) else player
	var pos := occupied.global_position
	return Vector2(pos.x, pos.z).distance_to(Vector2(target.x,target.z)) <= radius


func _interact() -> void:
	match stage:
		"enter":
			interiors.state.home = true
			if not sets.door.is_open:
				sets.door.interact(player)
		"photo", "radio":
			_inspect(stage)
			return
		"rest","spare": HealthSystem.rest_and_recover()
		"test":
			sedan.sleeping = false
			if sedan.transitioning: return
			await sedan.board(player)
			if not sedan.is_occupied or stage != "test": return
		"payment":
			if not GameState.get_flag("chapter_paid"):
				GameState.business_state["cash"] = 45
				GameState.business_state.contracts_completed += 1
				GameState.set_flag("chapter_paid", true)
		"clean","repair","oil","parts","work":
			var tool := "workshop_drill" if stage in ["parts","work"] else "workshop_clamp"
			AudioManager.play_sfx("res://assets/audio/sfx/" + tool + ".wav", false, 1.0)
			_mission_scene.details.set_tools_open(stage != "parts",true)
			if stage == "parts":
				sedan.repair_vehicle()
	_next()


func _process(delta: float) -> void:
	# Keep the restored location in view instead of drifting back to the airport.
	if stage == "complete" and saved_chapter.get("exploring",false) and GameState.player_mode == GameState.PlayerMode.MENU:
		return
	super(delta)
	if not replay_state.is_empty() or not TASKS.has(stage) or player._active_anchor:
		return
	if stage == "clinic":
		_update_clinic_goal()
	elif stage in ["street","rooms","hall","bedroom","exit"] and _near(1.25):
		_next()
	elif stage == "beach":
		_walk_talk(delta)
	elif stage == "road" and sedan.is_occupied and sedan.global_position.z >= 166:
		_next()
	elif stage == "return" and _near(6):
		if not sedan.is_occupied:
			if not sedan.transitioning and sedan.global_position.distance_to(target) < 6: _next()
			return
		if sedan.transitioning or sedan.linear_velocity.length() > 2.5: return
		await sedan.disembark()
		if not sedan.is_occupied and stage == "return": _next()


func _walk_talk(delta: float) -> void:
	speech_time -= delta
	if speech_time > 0:
		return
	if walk_line < 6:
		if player.velocity.length() < 0.5 and not _near(3.0):
			return
		var line: Dictionary = chapter[3].dialogue[5 + walk_line]
		speech_time = DialogueManager.play_line(line.dialogue_id, actors[line.character_id])
		if walk_line == 2:
			speech_time += 1.5
		walk_line += 1
		_save_stage()
	elif _near(3.0):
		DialogueManager.clear_subtitle()
		_next()


func _show_choices() -> void:
	GameState.set_mode(GameState.PlayerMode.CINEMATIC)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	choice_panel = VBoxContainer.new()
	hud.add_child(choice_panel)
	choice_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	# Anchors alone preserve the old screen position. Set offsets relative
	# to bottom center so the responses follow viewport changes.
	choice_panel.offset_left = -160
	choice_panel.offset_right = 160
	choice_panel.offset_top = -240
	choice_panel.offset_bottom = -60
	for i in 4:
		var button := Button.new()
		button.text = ["1  Nightmares", "2  Isolation", "3  Ask about treatment", "4  Remain silent"][i]
		button.custom_minimum_size = Vector2(320,42)
		button.pressed.connect(_choose.bind(i))
		choice_panel.add_child(button)
	choice_panel.get_child(0).grab_focus()


func _choose(index: int) -> void:
	if stage != "choice" or index < 0 or index > 3 or CinematicDirector.is_playing:
		return
	choice_panel.queue_free()
	GameState.set_flag("clinic_response", index)
	GameState.set_flag("treatment_plan", true)
	_scene()


func _place(id: String, pos: Vector3, yaw: float) -> void:
	var rig: Node3D = actors[id]
	if id == M:
		_mission_scene.mateo_companion.visible = true
	if id == W:
		player.visible = true
	rig.visible = true
	rig.global_position = pos
	rig.rotation_degrees = Vector3(0,yaw,0)
	rig.play_animation("Idle")


func _shot(id: String, eye: Vector3, focus: Vector3, seconds := 3.0, end := Vector3.INF) -> Dictionary:
	var camera := {"position": [eye.x,eye.y,eye.z], "look_at": [focus.x,focus.y,focus.z], "fov": 46}
	if end.is_finite():
		camera.end_position = [end.x,end.y,end.z]
	return {"id":id,"duration":seconds,"camera":camera}


func _seat_clinic() -> void:
	_place(W,Vector3(69,0.1,0.6),-60)
	_place(E,Vector3(71.4,0.1,-0.6),120)
	actors[W].set_seated(true,0.35)
	actors[E].set_seated(true,0.315)
	actors[W].set_gaze_target(actors[E])
	actors[E].set_gaze_target(actors[W])


func _lines(mission: int, first: int, last: int, beats: Array) -> void:
	for number in range(first,last + 1):
		var line: Dictionary = chapter[mission].dialogue[number - 1]
		var speaker: Node3D = actors[line.character_id]
		var point := speaker.global_position + Vector3.UP * 1.48
		if stage in ["therapy","hospital"]:
			point.y -= 0.44
		var forward := -speaker.global_basis.z
		var eye := point + Vector3(forward.x * 0.92,0.08,1.42)
		if stage == "reunion":
			eye = point + Vector3(forward.x * 1.2,0.1,1.1)
		if stage in ["therapy","hospital"]:
			eye = point + Vector3(forward.x * 1.15,0.13,forward.z * 1.1 + 0.65)
		if stage == "visitor" and line.character_id == A:
			eye = point + Vector3(0.95,0.12,1.45)
		if stage == "returning" and line.character_id == W:
			point = Vector3(11.38,0.35,144)
			eye = point + Vector3(-0.9,1.2,1.35)
		var beat := _shot(line.dialogue_id,eye,point,2.0,eye.lerp(point,0.07))
		beat.camera.fov = 38
		beat.dialogue_id = line.dialogue_id
		beat.actors = [{"actor_id":line.character_id,"animation":"Converse"}]
		beats.append(beat)


func _inspect(item: String) -> void:
	if item == "radio":
		AudioManager.play_music("res://assets/audio/music/puerto_solis_radio_1976.wav",-14)
	var photo := item == "photo"
	var focus: Vector3 = sets.photo.global_position + Vector3(0,0.096,0.015) if photo else Vector3(35.57,0.96,-3.085)
	var offset := Vector3(0.054,0.029,0.356) if photo else Vector3(-0.064,0.053,0.406)
	_play_cut([_shot(item,focus+offset,focus,3.0,focus+offset*0.92)])


func _play_cut(beats: Array) -> void:
	CinematicDirector.play_sequence({"sequence_id":"chapter_"+stage,"beats":beats,"end_state":{"player_mode":"ON_FOOT"}})


func _memory_beats() -> Array:
	var data := JSON.new()
	var path := "res://data/cinematics/mission_01/opening_memory.json"
	if data.parse(FileAccess.get_file_as_string(path)) == OK and data.data is Dictionary:
		var beats = data.data.get("beats")
		if beats is Array and beats.size() >= 5:
			if beats.slice(0,5).all(func(beat): return beat is Dictionary and beat.has("id")):
				return beats
	push_warning("Memory shots unavailable. Continuing with the surrounding scene.")
	return []


func _scene() -> void:
	var beats := []
	var garage := Vector3(11,0.08,144)
	_apply_lighting_preset("afternoon_coast")
	AudioManager.play_ambience("res://assets/audio/ambience/interior_quiet.wav", -12)
	match stage:
		"ride":
			_travel(sets.taxi,[Vector3(3.45,0.05,1),Vector3(2.4,0.05,23.8),Vector3(31,0.05,23.8),Vector3(40,0.05,23.8)],beats)
		"nightmare":
			beats.append(_shot("sleep",Vector3(38.2,2.05,0.3),Vector3(39.4,0.78,-1.62),3.5,Vector3(38.3,1.8,-0.25)))
			var memory := _memory_beats()
			for i in [0,2,4] if not memory.is_empty() else []:
				var fragment: Dictionary = memory[i]
				fragment.duration = 1.8
				fragment.ambience_cue = "res://assets/audio/ambience/valley_rain.wav"
				beats.append(fragment)
			var waking := _shot("wake",Vector3(37.95,1.55,-0.65),Vector3(39,1.52,-1.6),3.0)
			waking.lighting_preset = "predawn_bedroom"
			waking.ambience_cue = "res://assets/audio/ambience/interior_quiet.wav"
			waking.music_cue = "none"
			waking.dialogue_id = "ch01_m01_05"
			beats.append(waking)
		"choice":
			_seat_clinic()
			var answer := clampi(int(GameState.get_flag("clinic_response", 3)),0,3)
			var reply := "ch01_ruiz_" + str(answer)
			var pause := [0.7,1.1,0.45,2.6]
			beats.append(_shot("listen",Vector3(70,1.48,3.5),Vector3(70,1.14,0),pause[answer]))
			var close := _shot(reply,Vector3(70.38,1.32,0.78),Vector3(71.4,1.16,-0.6),3.0)
			close.dialogue_id = reply
			close.actors = [{"actor_id":E,"animation":"Converse"}]
			beats.append(close)
		"therapy":
			_seat_clinic()
			_lines(2,1,9,beats)
		"reunion":
			_place(W,Vector3(-8,0.05,71),70)
			_place(M,Vector3(-9.3,0.05,71),-70)
			actors[M].set_gaze_target(actors[W])
			actors[W].set_gaze_target(actors[M])
			_lines(3,1,5,beats)
			beats[0].actors[0].animation = "Wave"
			beats[2].actors[0].animation = "Interact"
			beats.insert(2,_shot("reunion",Vector3(-8.6,1.6,74),Vector3(-8.6,1.3,71),2))
		"drive":
			_travel(ride_car,[Vector3(1.5,0.05,103),Vector3(1.5,0.05,112),Vector3(4,0.05,114)],beats)
		"offer","overnight":
			_place(W,Vector3(10,0.1,116),-90)
			_place(M,Vector3(11.5,0.1,116),90)
			if stage == "offer":
				_apply_lighting_preset("dusk_home")
				_lines(3,17,19,beats)
				beats.append(_shot("dinner",Vector3(9.8,1.52,115.55),Vector3(10,1.04,118),5,Vector3(9.3,1.65,115.95)))
			else:
				_apply_lighting_preset("predawn_bedroom")
				_place(M,Vector3(11.63,0.1,118),90)
				beats.append(_shot("clear_table",Vector3(9.5,1.7,115.5),Vector3(11,1.15,118),3))
				beats.append(_shot("night",Vector3(12.1,1.85,119.4),Vector3(14,0.78,119),5,Vector3(12.65,1.55,119.8)))

		"garage","visitor","truth","day","customer","incident","returning","hospital","ending","memory":
			_garage_scene(beats,garage)
	_play_cut(beats)


func _lie_down(feet: Vector3) -> void:
	player.velocity = Vector3.ZERO
	_place(W,feet,180)
	actors[W].rotation.x = PI/2
	actors[W].set_glasses_visible(false)
	actors[W].set_seated(false)
	actors[W].field_pose.reset()
	actors[W].field_pose.sleeping = true
	actors[W].set_expression("asleep")


func _gesture(rig: Node3D, action: String, hold: float) -> void:
	rig.field_pose.gesture = action
	var movement := create_tween()
	gestures.append(movement)
	movement.tween_property(rig.field_pose,"amount",1.0,0.35).set_trans(Tween.TRANS_SINE)
	movement.tween_interval(hold)
	movement.tween_property(rig.field_pose,"amount",0.0,0.4).set_trans(Tween.TRANS_SINE)


func _garage_scene(beats: Array, origin: Vector3) -> void:
	_place(W,origin,-90)
	_place(M,origin + Vector3(1.4,0,0),90)
	match stage:
		"garage":
			_lines(4,1,5,beats)
		"visitor":
			sets.visitor_car.show()
			_place(A,origin + Vector3(-1.4,0,0),-65)
			beats.append(_shot("visitor",Vector3(5,2.3,140),Vector3(10,1,144),2.5))
			_lines(4,6,10,beats)
		"truth":
			_lines(4,11,17,beats)
			beats[-1].duration = 4.5
		"day":
			_lines(5,1,2,beats)
		"memory":
			_mission_scene.mateo_companion.hide()
			AudioManager.play_ambience("res://assets/audio/ambience/monsoon_rain.wav")
			AudioManager.play_sfx("res://assets/audio/sfx/metal_drop.wav",true,0)
			beats.append(_shot("metal",Vector3(10,1.8,146),Vector3(11,1.5,144),1.5))
			var memory := _memory_beats()
			if not memory.is_empty():
				var flash: Dictionary = memory[3]
				flash.duration = 1.5
				flash.ambience_cue = "res://assets/audio/ambience/valley_rain.wav"
				flash.lighting_preset = "nightmare_monsoon"
				beats.append(flash)
			beats.append(_shot("recover",Vector3(10,1.7,146),Vector3(11,1.45,144),2.5))
		"customer","incident":
			_mission_scene.mateo_companion.hide()
			_place(C,origin + Vector3(1.25,0.04,0),90)
			AudioManager.play_ambience("res://assets/audio/ambience/monsoon_rain.wav")
			if stage == "customer":
				_lines(5,3,7,beats)
			else:
				beats.append(_shot("strike",Vector3(10.15,1.56,146.95),Vector3(11.86,1.18,144),2.22,Vector3(10.48,1.14,146.87)))
				beats[-1].camera.end_look_at = [12.15,0.73,144]
				beats.append(_shot("wrench",Vector3(11.5,0.92,145.9),Vector3(11.85,0.16,144.85),2.0))
				beats.append(_shot("shock",Vector3(12.6,1.58,146),Vector3(11,1.25,144),3.5,Vector3(12.2,1.25,146.8)))
				beats[-1].camera.end_look_at = [10.2,0.45,143.1]
		"returning":
			_place(M,Vector3(8,0.05,144),-70)
			_place(C,Vector3(12.25,0.12,144),90)
			_place(W,Vector3(11.38,0.08,144),-90)
			actors[C].field_pose.collapse = 1.0
			actors[W].field_pose.faint = true
			actors[W].field_pose.collapse = 1.0
			_lines(5,8,10,beats)
			beats.append(_shot("outside",Vector3(4,2,150),Vector3(13,1.5,145),4))
		"hospital":
			_place(W,Vector3(46,0.6,164),-65)
			_place(M,Vector3(47.4,0.1,164),65)
			actors[W].set_seated(true)
			actors[M].set_seated(true)
			_apply_lighting_preset("clinic_midday")
			_lines(5,11,20,beats)
		"ending":
			_place(A,Vector3(9,0.05,144),120)
			_place(M,Vector3(47.5,0.1,165),180)
			_place(W,Vector3(46,0.1,165.8),180)
			AudioManager.play_ambience("res://assets/audio/ambience/monsoon_rain.wav")
			AudioManager.play_music("res://assets/audio/music/nightmare_pad_soft.wav",-12)
			beats.append(_shot("closed",Vector3(2,2,150),Vector3(12,1,145),4))
			beats.append(_shot("graviera",Vector3(8,1.7,146),Vector3(9,1.5,144),3))
			beats.append(_shot("window",Vector3(44,1.7,163),Vector3(46,1.5,166),4))


func _travel(vehicle: Node3D, points: Array, beats: Array) -> void:
	vehicle.show()
	if vehicle == ride_car:
		sedan.hide()
		_lines(3,12,16,beats)
	else:
		for i in points.size() - 1:
			beats.append({"id":"taxi_route_%d" % i,"duration":5.0})
	AudioManager.play_ambience("res://assets/audio/ambience/period_engine.wav",-3)
	for i in beats.size():
		var from: Vector3 = points[0]
		var to: Vector3 = points[1]
		if vehicle == ride_car:
			if i < 3:
				from = points[0].lerp(points[1],i/3.0)
				to = points[0].lerp(points[1],(i+1)/3.0)
			else:
				from = points[1].lerp(points[2],(i-3)/2.0)
				to = points[1].lerp(points[2],(i-2)/2.0)
		else:
			from = points[i]
			to = points[i+1]
		var offset: Vector3 = Vector3(4,2.1,-5) if i % 2 == 0 else Vector3(4,1.6,5)
		if vehicle == sets.taxi:
			offset = [Vector3(4,2,-5),Vector3(-4,2,-5),Vector3(-5,1.75,-3)][i]
			if i == 1:
				offset = Vector3(0,1.6,0.05)
		var shot := _shot("route",from + offset,from + Vector3.UP,5,to + offset)
		if vehicle == sets.taxi and i == 1:
			shot.camera.look_at = [from.x+5,from.y+1.6,from.z+2]
			shot.camera.fov = 58
		beats[i].camera = shot.camera
		beats[i].camera.end_look_at = [to.x,to.y+1,to.z]
		if vehicle == sets.taxi and i == 1:
			beats[i].camera.end_look_at = [to.x+5,to.y+1.6,to.z+2]
		beats[i].route = [from,to]


func _drive_segment(fraction: float, car: Node3D, from: Vector3, to: Vector3) -> void:
	car.global_position = from.lerp(to,fraction)
	car.roll(from.distance_to(to) * fraction)


func _follow_hand() -> void:
	if not sets.wrench.visible or actors[W].field_pose.gesture != "strike":
		return
	var skeleton: Skeleton3D = actors[W]._skeleton
	var wrist := skeleton.get_bone_global_pose(skeleton.find_bone("Wrist.R"))
	sets.wrench.global_position = skeleton.to_global(wrist.origin + wrist.basis.y.normalized()*0.065)
	sets.wrench.rotation.z = lerpf(0.42,-1.36,actors[W].field_pose.swing)


func _stage_shot(sequence: String, id: String, beat: Dictionary) -> void:
	if sequence != "chapter_" + stage:
		return
	if beat.has("route"):
		var car: Node3D = sets.taxi if stage == "ride" else ride_car
		var from: Vector3 = beat.route[0]
		var to: Vector3 = beat.route[1]
		player.hide()
		_mission_scene.mateo_companion.hide()
		if stage == "ride":
			_mission_scene.get_node("char_taxi_driver").hide()
		car.visible = id != "taxi_route_1"
		car.global_position = from
		car.rotation.y = atan2(to.x-from.x,to.z-from.z)
		trip = create_tween()
		trip.tween_method(_drive_segment.bind(car,from,to),0.0,1.0,CinematicDirector._beat_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	match id:
		# Enter the pose only once the director owns movement and the camera.
		"sleep":
			_lie_down(Vector3(39.4,0.69,-0.72))
		"listen":
			actors[E].set_expression("concern")
			actors[W].field_pose.nod = 0.21 if GameState.get_flag("clinic_response") == 3 else 0.08
		"ch01_ruiz_0","ch01_ruiz_1","ch01_ruiz_2","ch01_ruiz_3":
			if id == "ch01_ruiz_2": _gesture(actors[E],"work",1.0)
			if id == "ch01_ruiz_3": actors[E].field_pose.nod = 0.12
		"wake":
			actors[W].field_pose.sleeping = false
			_place(W,Vector3(39.0,0.55,-1.6),90)
			actors[W].set_seated(true)
			_gesture(actors[W],"shock",0.8)
			actors[W].set_expression("recovery_breath")
			AudioManager.play_sfx("res://assets/audio/sfx/startled_gasp.wav",false,0)
		"reunion":
			actors[M].set_expression("smile_genuine")
			actors[W].set_expression("relief")
			trip = create_tween()
			for person in [actors[W],actors[M]]:
				_gesture(person,"embrace",0.85)
			trip.tween_property(actors[M],"global_position:x",-8.46,0.52)
			trip.parallel().tween_property(actors[M],"rotation:y",-PI/2,0.52)
			trip.parallel().tween_property(actors[W],"rotation:y",PI/2,0.52)
			trip.tween_interval(0.8)
			trip.tween_property(actors[M],"global_position:x",-9.3,0.52)
			trip.parallel().tween_property(actors[M],"rotation:y",deg_to_rad(-70),0.52)
			trip.parallel().tween_property(actors[W],"rotation:y",deg_to_rad(70),0.52)
		"dinner":
			_place(W,Vector3(9,0.1,118),-90)
			_place(M,Vector3(11,0.1,118),90)
			for person in [actors[W],actors[M]]:
				person.set_seated(true)
				person.set_expression("smile_warm")
				_gesture(person,"meal",1.0)
		"clear_table":
			_lie_down(Vector3(14,0.69,119.88))
			_gesture(actors[M],"meal",1.1)
			trip = create_tween()
			trip.tween_callback(actors[M].play_animation.bind("Walk")).set_delay(1.1)
			trip.tween_property(actors[M],"global_position:z",116.7,1.5)
		"night":
			actors[M].play_animation("Walk")
			actors[M].rotation.y = PI/2
			trip = create_tween()
			trip.tween_property(actors[M],"global_position:x",8.5,1.6)
			trip.tween_callback(sets.night_light.hide)
		"shot_1_darkness_jungle_rain","shot_3_controlled_wall_impact","shot_5_fragmented_memory_help","shot_4_wilhelm_human_closeup":
			var memory_actor: Node3D = _mission_scene.get_node("char_wilhelm_memory")
			world_env.environment.ambient_light_energy = 0.72
			world_env.environment.ambient_light_color = Color(0.32,0.39,0.46)
			memory_actor.set_expression("distressed")
			_mission_scene.get_node("char_memory_01").play_animation("Wave")
			if id == "shot_3_controlled_wall_impact" or id == "shot_5_fragmented_memory_help":
				_gesture(memory_actor,"reach",0.85)
			else:
				memory_actor.play_animation("Walk")
				memory_actor.field_pose.crouch = 0.4
			AudioManager.play_sfx("res://assets/audio/sfx/distant_blast.wav",true,-3)
		"ch01_m03_01","ch01_m03_03","ch01_m03_05":
			actors[M].set_expression("smile_genuine")
		"ch01_m03_02":
			actors[W].set_expression("slight_wry_smile")
		"ch01_m03_04":
			actors[W].set_expression("reflective")
		"ch01_m05_13","ch01_m05_15":
			actors[M].set_expression("sadness")
		"ch01_m05_14","ch01_m05_16":
			actors[W].set_expression("concern")
		"strike":
			sets.wrench.show()
			sets.wrench.rotation = Vector3.ZERO
			var pose = actors[W].field_pose
			pose.gesture = "strike"
			pose.amount = 0.0
			pose.swing = 0.0
			_follow_hand()
			trip = create_tween()
			trip.tween_property(pose,"amount",1.0,0.52).set_trans(Tween.TRANS_SINE)
			trip.parallel().tween_property(actors[W],"rotation:y",deg_to_rad(-74),0.52)
			trip.tween_property(pose,"swing",1.0,0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			trip.parallel().tween_property(actors[W],"rotation:y",deg_to_rad(-98),0.26)
			trip.parallel().tween_property(actors[W],"global_position:x",11.38,0.26)
			trip.tween_property(actors[C].field_pose,"collapse",1.0,1.28)
			trip.parallel().tween_property(pose,"amount",0.12,0.65)
		"wrench":
			actors[W].field_pose.gesture = ""
			actors[W].field_pose.amount = 0
			# Release from the last sampled palm position. Lay the broad face flat.
			var landing := Vector3(11.99,0.132,144.85)
			trip = create_tween()
			trip.tween_property(sets.wrench,"position:y",landing.y,0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			trip.parallel().tween_property(sets.wrench,"position:x",landing.x,0.4)
			trip.parallel().tween_property(sets.wrench,"position:z",landing.z,0.4)
			trip.parallel().tween_property(sets.wrench,"rotation",Vector3(PI/2,0.28,-PI/2),0.4)
			trip.tween_callback(AudioManager.play_sfx.bind("res://assets/audio/sfx/metal_drop.wav",false,0))
			trip.tween_property(sets.wrench,"position:y",landing.y+0.026,0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			trip.tween_property(sets.wrench,"position:y",landing.y,0.075).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"shock":
			actors[W].set_expression("distressed")
			actors[W].play_animation("Idle")
			_gesture(actors[W],"shock",1.8)
			trip = create_tween()
			actors[W].field_pose.faint = true
			trip.tween_property(actors[W],"rotation:y",-PI/2,0.8)
			trip.tween_interval(0.48)
			trip.tween_property(actors[W].field_pose,"collapse",1.0,1.82)
			AudioManager.play_sfx("res://assets/audio/sfx/field_breathing.wav",false,-3)
		"recover":
			_gesture(actors[W],"shock",0.75)
			actors[W].set_expression("recovery_breath")
			_apply_lighting_preset("afternoon_coast")
			AudioManager.stop_music()
			AudioManager.play_ambience("res://assets/audio/ambience/monsoon_rain.wav")

func _save_community_checkpoint() -> void:
	# Do not overwrite a Chapter I checkpoint with the inherited legacy save format.
	if TASKS.has(stage) and stage not in ["road","return"] and GameState.player_mode == GameState.PlayerMode.ON_FOOT and MissionManager.current_phase == MissionManager.Phase.GAMEPLAY and not CinematicDirector.is_playing and not CinematicDirector.is_previewing():
		_save_stage()
