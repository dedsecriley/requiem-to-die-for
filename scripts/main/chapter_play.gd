extends "res://scripts/main/airport_preview.gd"
const Sets := preload("res://scripts/world/chapter_sets.gd")
const W := "char_wilhelm"
const M := "char_mateo"
const E := "char_elena"
const A := "char_antagonist"
const C := "char_graviera_customer"
const STEPS := [
	"ride","enter","bag","rooms","hall","photo","radio","bedroom","rest","nightmare",
	"clinic","therapy","choice","exit","shop","reunion","beach","drive","offer","spare","overnight",
	"garage","clean","inspect","repair","oil","parts","test","road","return","payment","visitor","truth",
	"day","work","memory","customer","incident","returning","hospital","ending","complete"]
const TASKS := {
	"enter": [Vector3(34.5,0.1,3.7), "Open the front door", Vector3(34.5,0.1,5.4)],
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
	"beach": [Vector3(-11,0.05,103), "Walk along the beach with Mateo",Vector3(-10,0.05,73)],
	"spare": [Vector3(13,0.1,118), "Rest in the spare room",Vector3(9,0.1,115)],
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
var sets: Node3D
var stage := ""
var chapter: Array
var actors: Dictionary
var player: CharacterBody3D
var sedan: VehicleBody3D
var target: Vector3
var walk_line := 0
var speech_time := 0.0
var trip: Tween
var ride_car: Node3D
var choice_panel: VBoxContainer
var chapter_finished := false
var last_cut := ""
var replay_state := {}



func _ready() -> void:
	super()
	cinematic_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	player = _mission_scene.player
	sedan = _mission_scene.mateo_car
	sets = Sets.new()
	_mission_scene.add_child(sets)
	sets.build(_mission_scene)
	sets.door.open_angle_deg = -95
	player._interactables.clear()
	for seat in ["LivingRoomSofaAnchor","CafeBenchAnchor","ViewpointBenchAnchor"]:
		player.register_interactable(_mission_scene.get_node(seat))
	sedan.can_sleep = false
	ride_car = _mission_scene._add_prop(sets,"res://assets/vehicles/mateo_sedan_1974.glb",Vector3.ZERO,180)
	ride_car.hide()
	actors = {W: _mission_scene.wilhelm_rig, M: sets.mateo, E: _mission_scene.get_node(E),
		A: sets.visitor, C: sets.customer}
	chapter = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/chapter_one.json"))
	CinematicDirector.beat_changed.connect(_stage_shot)
	if saved_chapter.has("stage") and STEPS.has(saved_chapter.stage):
		_enter(saved_chapter.stage, true)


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
	if stage == "hospital":
		actors[W].set_seated(false)
		actors[M].set_seated(false)
	sets.wrench.hide()
	hud.set_nightmare_overlay(false)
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


func _next() -> void:
	_enter(STEPS[STEPS.find(stage) + 1])


func _enter(id: String, restoring := false) -> void:
	stage = id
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
	sets.taxi.visible = stage == "ride"
	if index > STEPS.find("bag") and sets.bag.get_parent() != sets:
		sets.bag.set_process(false)
		sets.bag.reparent(sets, false)
		sets.bag.transform = Transform3D(Basis.IDENTITY, Vector3(33.4,-0.66,2.5))
	if index > STEPS.find("enter") and not sets.door.is_open:
		sets.door.interact(player)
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
		chapter_finished = true
		GameState.set_flag("CH01_COMPLETE", true)
		MissionManager.current_phase = MissionManager.Phase.COMPLETE
		MissionManager.set_objective("Chapter I complete")
		GameState.set_mode(GameState.PlayerMode.MENU)
		hud.show_title_card("CHAPTER I COMPLETE", "THE WAR WITHIN", 86400)
	elif stage == "choice":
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
	_save_stage()


func _save_stage() -> void:
	var pos := player.global_position
	var car := sedan.global_position
	var payload := {"stage":stage, "position":[pos.x,pos.y,pos.z], "car":[car.x,car.y,car.z],
		"yaw":sedan.rotation.y, "damage":sedan.damage_pct, "fuel":sedan.fuel_level, "walk_line":walk_line, "hour":TimeWeatherManager.time_of_day_hours}
	if not SaveManager.save_game(save_slot, payload):
		push_error("Chapter checkpoint could not be saved")


func _task(restoring: bool) -> void:
	var info: Array = TASKS[stage]
	target = info[0]
	var text: String = info[1]
	var driving := stage in ["road","return"]
	var auto := driving or stage in ["rooms","beach","exit"]
	_mission_scene.chapter_goal = {"point":target,"label":text}
	MissionManager.set_objective(text + ("" if auto else "  ·  [E]"))
	var spawn: Vector3 = info[2] if info.size() > 2 else player.global_position
	if stage == "exit":
		actors[W].set_seated(false)
		actors[E].set_seated(false)
		_place(E,Vector3(71.4,0.1,-0.6),60)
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
	if stage == "beach":
		actors[M].position = Vector3.ZERO
		_mission_scene.mateo_companion.position = spawn + Vector3(-1.3,0,0.6)
		_mission_scene.mateo_companion.visible = true
		_mission_scene.mateo_companion.active_following = true
		_mission_scene.mateo_companion.side_offset = Vector3(-1.3,0,0.6)
		AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav", -6)
	elif stage == "shop":
		AudioManager.play_ambience("res://assets/audio/ambience/market_square.wav", -12)
		_place(M, target + Vector3(-1,0,0), -110)
	elif stage in ["clean","inspect","repair","oil","parts","payment"]:
		_place(M, Vector3(12,0.1,142), 75)
	elif stage == "test":
		sedan.repair_vehicle()


func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		if not last_cut.is_empty() and not CinematicDirector.is_playing and GameState.player_mode == GameState.PlayerMode.ON_FOOT:
			_replay_cut()
			get_viewport().set_input_as_handled()
			return
	if stage in ["road","return"] and not sedan.is_occupied and event.is_action_pressed("interact"):
		if player.global_position.distance_to(sedan.global_position) < 3.5:
			sedan.interact(player)
			get_viewport().set_input_as_handled()
	if stage == "choice" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			_choose(event.keycode - KEY_1)
			get_viewport().set_input_as_handled()
	if player._active_anchor or not TASKS.has(stage) or GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return
	if event.is_action_pressed("interact") and _near(2.1) and stage not in ["rooms","hall","bedroom","exit","beach"]:
		get_viewport().set_input_as_handled()
		_interact()


func _replay_cut() -> void:
	CinematicDirector.begin_preview()
	replay_state = {"stage":stage, "nodes":{}, "hour":TimeWeatherManager.time_of_day_hours}
	for node in [player, _mission_scene.mateo_companion, sets.taxi, ride_car, sedan, sets.wrench, sets.visitor_car]:
		replay_state.nodes[node] = [node.transform,node.visible]
	stage = last_cut
	if last_cut in ["airport_preview","ch01_taxi"]:
		_show_sequence(ARRIVAL if last_cut == "airport_preview" else TAXI)
	elif last_cut in ["photo","radio"]:
		_inspect(last_cut)
	else:
		_scene()


func _end_replay() -> void:
	if trip and trip.is_valid():
		trip.kill()
	if stage in ["therapy","hospital"]:
		actors[W].set_seated(false)
		actors[M].set_seated(false)
		actors[E].set_seated(false)
	stage = replay_state.stage
	TimeWeatherManager.time_of_day_hours = replay_state.hour
	for node in replay_state.nodes:
		var saved: Array = replay_state.nodes[node]
		node.transform = saved[0]
		node.visible = saved[1]
	replay_state.clear()
	hud.set_nightmare_overlay(false)
	_apply_lighting_preset("afternoon_coast")
	player.activate_camera()


func _near(radius: float) -> bool:
	var pos := sedan.global_position if sedan.is_occupied else player.global_position
	return Vector2(pos.x, pos.z).distance_to(Vector2(target.x,target.z)) <= radius


func _interact() -> void:
	match stage:
		"enter": sets.door.interact(player)
		"photo", "radio":
			_inspect(stage)
			return
		"rest","spare": HealthSystem.rest_and_recover()
		"test":
			sedan.sleeping = false
			sedan.interact(player)
		"payment":
			if not GameState.get_flag("chapter_paid"):
				GameState.business_state["cash"] = 45
				GameState.business_state.contracts_completed += 1
				GameState.set_flag("chapter_paid", true)
		"clean","repair","oil","parts","work":
			AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav", false, -6)
			_mission_scene.details.set_tools_open(stage != "parts",true)
			if stage == "parts":
				sedan.repair_vehicle()
	_next()


func _process(delta: float) -> void:
	super(delta)
	if not replay_state.is_empty() or not TASKS.has(stage) or player._active_anchor:
		return
	if stage in ["rooms","hall","bedroom","exit"] and _near(1.25):
		_next()
	elif stage == "beach":
		_walk_talk(delta)
	elif stage == "road" and sedan.is_occupied and sedan.global_position.z >= 166:
		_next()
	elif stage == "return" and sedan.is_occupied and _near(6):
		sedan.exit_vehicle()
		_next()


func _walk_talk(delta: float) -> void:
	speech_time -= delta
	if speech_time > 0:
		return
	if walk_line < 6:
		if player.velocity.length() < 0.5 and not _near(3.0):
			return
		var line: Dictionary = chapter[3].dialogue[5 + walk_line]
		speech_time = DialogueManager.play_line(line.dialogue_id)
		if walk_line == 2:
			speech_time += 1.5
		actors[line.character_id].begin_speech(line.spoken_text, speech_time - 0.5)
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
	choice_panel.position -= Vector2(160,240)
	for i in 4:
		var button := Button.new()
		button.text = ["1  Nightmares", "2  Isolation", "3  Ask about treatment", "4  Remain silent"][i]
		button.custom_minimum_size = Vector2(320,42)
		button.pressed.connect(_choose.bind(i))
		choice_panel.add_child(button)


func _choose(index: int) -> void:
	if stage != "choice":
		return
	choice_panel.queue_free()
	GameState.set_flag("clinic_response", index)
	GameState.set_flag("treatment_plan", true)
	_next()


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
	actors[W].set_seated(true)
	actors[E].set_seated(true)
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
		if stage in ["therapy","hospital"]:
			eye = point + Vector3(forward.x * 1.15,0.13,forward.z * 1.1 + 0.65)
		if stage == "visitor" and line.character_id == A:
			eye = point + Vector3(0.95,0.12,1.45)
		if stage == "returning" and line.character_id == W:
			point = Vector3(11.8,0.35,144)
			eye = point + Vector3(-0.9,1.2,1.35)
		var beat := _shot(line.dialogue_id,eye,point,2.0,eye.lerp(point,0.07))
		beat.camera.fov = 38
		beat.dialogue_id = line.dialogue_id
		beat.actors = [{"actor_id":line.character_id,"animation":"Converse"}]
		beats.append(beat)


func _inspect(item: String) -> void:
	if item == "radio":
		AudioManager.play_music("res://assets/audio/music/puerto_solis_radio_1976.wav",-14)
	var focus: Vector3 = sets.photo.global_position if item == "photo" else Vector3(35.6,1.03,-3.2)
	_play_cut([_shot(item,focus+Vector3(0.15,0.1,0.75),focus,3.0)])


func _play_cut(beats: Array) -> void:
	CinematicDirector.play_sequence({"sequence_id":"chapter_"+stage,"beats":beats,"end_state":{"player_mode":"ON_FOOT"}})


func _scene() -> void:
	var beats := []
	var garage := Vector3(11,0.08,144)
	_apply_lighting_preset("afternoon_coast")
	AudioManager.play_ambience("res://assets/audio/ambience/interior_quiet.wav", -12)
	match stage:
		"ride":
			_travel(sets.taxi,[Vector3(4,0.05,1),Vector3(1,0.05,26),Vector3(35,0.05,26),Vector3(35,0.05,7)],beats)
		"nightmare":
			_place(W,Vector3(38.7,0.82,-1.6),-90)
			actors[W].rotation_degrees.z = 90
			beats.append(_shot("sleep",Vector3(38,1.8,0),Vector3(39.4,0.8,-1.6),2.5))
			var memory: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cinematics/mission_01/opening_memory.json"))
			for i in [0,2,4]:
				var fragment: Dictionary = memory.beats[i]
				fragment.duration = 1.8
				beats.append(fragment)
			var waking := _shot("wake",Vector3(38.2,1.7,0.2),Vector3(39.4,1.5,-1.6),3.0)
			waking.lighting_preset = "predawn_bedroom"
			waking.ambience_cue = "res://assets/audio/ambience/interior_quiet.wav"
			waking.music_cue = "none"
			waking.dialogue_id = "ch01_m01_05"
			beats.append(waking)
		"therapy":
			_seat_clinic()
			_lines(2,1,9,beats)
		"reunion":
			_place(W,Vector3(-8,0.05,71),70)
			_place(M,Vector3(-9.3,0.05,71),-70)
			_lines(3,1,5,beats)
			beats.insert(2,_shot("reunion",Vector3(-8.6,1.6,74),Vector3(-8.6,1.3,71),2))
		"drive":
			_travel(ride_car,[Vector3(0,0.05,103),Vector3(0,0.05,115),Vector3(7,0.05,115)],beats)
		"offer","overnight":
			_place(W,Vector3(10,0.1,116),-90)
			_place(M,Vector3(11.5,0.1,116),90)
			if stage == "offer":
				_lines(3,17,19,beats)
				beats.append(_shot("dinner",Vector3(8,1.7,115),Vector3(10,0.85,118),3))
			else:
				_apply_lighting_preset("predawn_bedroom")
				_place(W,Vector3(14,0.6,119),90)
				actors[W].rotation_degrees.z = 90
				_place(M,Vector3(12,0.1,116),160)
				beats.append(_shot("night",Vector3(9,1.6,115),Vector3(13,1.2,118),5))

		"garage","visitor","truth","day","customer","incident","returning","hospital","ending","memory":
			_garage_scene(beats,garage)
	_play_cut(beats)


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
			AudioManager.play_sfx("res://assets/audio/sfx/wood_door_close.wav",true,-8)
			beats.append(_shot("metal",Vector3(10,1.8,146),Vector3(11,1.5,144),1.5))
			var memory: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cinematics/mission_01/opening_memory.json"))
			var flash: Dictionary = memory.beats[3]
			flash.duration = 1.5
			flash.lighting_preset = "nightmare_monsoon"
			beats.append(flash)
			beats.append(_shot("recover",Vector3(10,1.7,146),Vector3(11,1.45,144),2.5))
		"customer","incident":
			_mission_scene.mateo_companion.hide()
			_place(C,origin + Vector3(1.25,0,0),90)
			AudioManager.play_ambience("res://assets/audio/ambience/monsoon_rain.wav")
			if stage == "customer":
				_lines(5,3,7,beats)
			else:
				beats.append(_shot("strike",Vector3(9,1.5,146),Vector3(11.5,1.35,144),1.6))
				beats.append(_shot("wrench",Vector3(11,0.9,145),Vector3(11.6,0.1,144),2.0))
				beats.append(_shot("shock",Vector3(11.7,1.6,146),Vector3(11,1.5,144),3.5))
		"returning":
			_place(M,Vector3(8,0.05,144),-70)
			_place(C,origin+Vector3(1.2,0,0),90)
			actors[C].rotation_degrees.z = 90
			actors[W].rotation_degrees.z = -90
			actors[W].position.y += 0.2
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
	AudioManager.play_ambience("res://assets/audio/sfx/car_engine_1974.wav",-9)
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
			offset = [Vector3(4,2,-5),Vector3(-4,2,-5),Vector3(-3,2,5)][i]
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


func _stage_shot(sequence: String, id: String, beat: Dictionary) -> void:
	if sequence != "chapter_" + stage:
		return
	if beat.has("route"):
		var car: Node3D = sets.taxi if stage == "ride" else ride_car
		var from: Vector3 = beat.route[0]
		var to: Vector3 = beat.route[1]
		if stage == "ride":
			_mission_scene.get_node("char_taxi_driver").hide()
			player.hide()
		car.visible = id != "taxi_route_1"
		car.global_position = from
		car.rotation.y = atan2(from.x-to.x,from.z-to.z)
		trip = create_tween()
		trip.tween_property(car,"global_position",to,CinematicDirector._beat_duration)
	match id:
		"wake":
			_place(W,Vector3(39.4,0.1,-1.6),90)
			actors[W].set_expression("recovery_breath")
		"reunion":
			actors[M].play_animation("Interact")
			actors[W].play_animation("Interact")
			trip = create_tween()
			trip.tween_property(actors[M],"global_position:x",-8.75,0.65)
		"strike":
			sets.wrench.show()
			sets.wrench.position = Vector3(11.25,1.2,144)
			actors[W].play_animation("Interact")
			sets.wrench.rotation.z = 0.6
			trip = create_tween()
			trip.tween_property(sets.wrench,"rotation:z",-1.7,0.55)
			trip.tween_property(actors[C],"rotation:z",PI/2,0.6)
		"wrench":
			actors[C].rotation.z = PI/2
			sets.wrench.position = Vector3(11.6,0.1,144)
			sets.wrench.rotation.z = PI/2
			AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-4)
		"shock":
			actors[W].set_expression("distressed")
			actors[W].play_animation("Idle")
			actors[W].rotation.x = 0.2
		"recover":
			_apply_lighting_preset("afternoon_coast")
			AudioManager.stop_music()
			AudioManager.play_ambience("res://assets/audio/ambience/monsoon_rain.wav")
