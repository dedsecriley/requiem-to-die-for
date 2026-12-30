extends "res://scripts/main/main.gd"
## Independent checkpoint namespace while the legacy campaign remains playable.

const PICKUP := Vector3(0.65, 0.05, 1.1)
const ARRIVAL := "res://data/cinematics/mission_01/airport_preview.json"
const TAXI := "res://data/cinematics/mission_01/taxi.json"
const ARRIVALS := "res://assets/audio/ambience/airport_arrivals.wav"
const AIRCRAFT := "res://assets/audio/sfx/solis_landing.wav"
const CABIN := "res://assets/audio/ambience/solis_cabin.wav"
var flight_beat := {}
var exit_step := -1
const Flight = preload("res://scripts/main/arrival_flight.gd")
var flight: Flight
var flight_shot := ""
var walking := false
var saved_chapter := {}
var aircraft: AudioStreamPlayer
var finished := false


func _ready() -> void:
	use_modular_cast = true
	super()
	AudioManager.stop_music()
	save_slot = "chapter_one_preview"
	hud.dismiss_intro()
	_mission_scene.dress_airport()
	_stage_reunion()
	_mission_scene.get_node("char_security_01").position = Vector3(-6.4, 0.05, -2.8)
	_mission_scene.get_node("char_security_01").rotation_degrees.y = 155
	_mission_scene.player.global_position = Vector3(-2.6, 0.05, 0.5)
	_mission_scene.player.visible = true
	_mission_scene.get_node("char_taxi_driver").rotation_degrees.y = 127
	_mission_scene.wilhelm_rig.set_glasses_visible(false)
	_mission_scene.mateo_companion.visible = false
	_mission_scene.wilhelm_rig.add_child(preload("res://scripts/character/duffel.gd").new())
	aircraft = AudioStreamPlayer.new()
	aircraft.bus = "SFX"
	aircraft.stream = load(AIRCRAFT)
	aircraft.volume_db = -7.0
	add_child(aircraft)
	CinematicDirector.beat_changed.connect(_flight_beat)
	CinematicDirector.sequence_finished.connect(_flight_finished)
	var resume_slot := SaveManager.consume_resume_slot()
	if resume_slot.is_empty() and "--resume" in OS.get_cmdline_user_args() and SaveManager.has_save(save_slot):
		resume_slot = save_slot
	if not resume_slot.is_empty() and SaveManager.valid_checkpoint(resume_slot):
		AudioManager.play_ambience(ARRIVALS, -5)
		var saved := SaveManager.load_game(resume_slot)
		saved_chapter = saved
		if saved.has("stage"):
			return
		if saved.get("scene") == "taxi":
			_start_taxi()
			return
		if saved.get("scene") == "walk":
			_begin_walk()
			return
	_show_sequence(ARRIVAL)


func _show_sequence(path: String) -> void:
	if not CinematicDirector.play_sequence_from_file(path):
		push_error("Missing Chapter I sequence " + path)
		get_tree().quit(1)
	world_env.environment.tonemap_exposure = 0.54


func _checkpoint(scene: String) -> void:
	MissionManager.set_checkpoint("CH01_M01/" + scene)
	if not SaveManager.save_game(save_slot, {"scene": scene}):
		push_error("Could not save airport preview")


func _on_cinematic_finished(sequence: String, _skipped: bool) -> void:
	match sequence:
		"airport_preview":
			if _skipped and aircraft:
				aircraft.stop()
			_begin_walk()
		"ch01_taxi":
			AudioManager.play_ambience(ARRIVALS, -5.0)
			_mission_scene.wilhelm_rig.position = Vector3.ZERO
			_mission_scene.player.face_destination(Vector3(3, 0, 1))
			MissionManager.set_objective("End of arrival preview")
			finished = true


func _begin_walk() -> void:
	exit_step = -1
	_mission_scene.player.velocity = Vector3.ZERO
	_mission_scene.wilhelm_rig.field_pose.nod = 0.0
	if _mission_scene.wilhelm_rig._anim_player:
		_mission_scene.wilhelm_rig._anim_player.speed_scale = 1.0
	_mission_scene.wilhelm_rig.play_animation("Idle",0.18,1.0)
	_mission_scene.wilhelm_rig.set_expression("reflective")
	_apply_lighting_preset("afternoon_coast")
	world_env.environment.tonemap_exposure = 0.54
	GameState.set_mode(GameState.PlayerMode.ON_FOOT)
	_mission_scene.wilhelm_rig.position = Vector3.ZERO
	_mission_scene.player.face_destination(PICKUP)
	_mission_scene.arrival_target = PICKUP
	MissionManager.set_objective("Walk to the gold marker beside the taxi  ·  WASD")
	walking = true
	_checkpoint("walk")


func _start_taxi() -> void:
	if aircraft:
		aircraft.stop()
	AudioManager.play_ambience(ARRIVALS, -13.0)
	_mission_scene.arrival_target = Vector3.INF
	_mission_scene.player.restore_view([0.0, -0.12, false])
	walking = false
	_mission_scene.player.velocity = Vector3.ZERO
	_mission_scene.player.global_position = PICKUP
	_checkpoint("taxi")
	_show_sequence(TAXI)


# Deterministic entrance, including replay. Keep the collision body at the handoff.
func _arrival_motion() -> void:
	if CinematicDirector.current_sequence_id != "airport_preview" or not CinematicDirector.is_playing:
		return
	var rig = _mission_scene.wilhelm_rig
	var t := CinematicDirector._beat_elapsed
	var beat_id := str(flight_beat.get("id", ""))
	if beat_id == "terminal_exit":
		var u := clampf(t/3.6,0,1)
		# Short deceleration at the doors. Sample the walking cycle by distance.
		var end := maxf(0,u-0.8)
		var distance := 3.75*(u-2.5*end*end)/0.9
		rig.global_position.z = -3.25+distance
		var animation: AnimationPlayer = rig._anim_player
		if animation and animation.current_animation_length > 0:
			animation.speed_scale = 0
			animation.seek(fposmod(distance/1.5,1.0)*animation.current_animation_length,true)
		var heel := floori(distance/0.75)
		if heel != exit_step and heel < 5:
			exit_step = heel
			AudioManager.play_sfx("res://assets/audio/sfx/footstep_walk.wav",false,-15)
	elif beat_id == "beat_1a_terminal_establishing":
		if rig._anim_player:
			rig._anim_player.speed_scale = 1.0
		rig.rotation.y = PI+deg_to_rad(79.5)*smoothstep(0.65,2.35,t)
		rig.field_pose.nod = 0.14*sin(PI*clampf(t/1.5,0,1))


func _process(delta: float) -> void:
	super(delta)
	if flight_shot != "":
		_animate_flight(CinematicDirector._beat_elapsed)
	_arrival_motion()
	if walking and GameState.player_mode == GameState.PlayerMode.ON_FOOT and _mission_scene.player.global_position.distance_to(PICKUP) < 0.65:
		_start_taxi()


func _stage_reunion() -> void:
	var greeter := preload("res://scripts/character/character_rig.gd").new()
	greeter.character_id = "airport_greeter"
	greeter.model_path = "res://assets/kits/cast/solis_greeter.glb"
	greeter.position = Vector3(-5.0, 0.05, -1.15)
	greeter.rotation_degrees.y = -90
	add_child(greeter)
	greeter.play_animation("Wave")
	var traveler := preload("res://scripts/character/character_rig.gd").new()
	traveler.character_id = "airport_traveler"
	traveler.model_path = "res://assets/kits/cast/solis_traveler.glb"
	traveler.position = Vector3(-3.5, 0.05, -1.15)
	traveler.rotation_degrees.y = 90
	add_child(traveler)
	traveler.play_animation("Walk",0.15,0.65)
	var approach := create_tween()
	approach.tween_property(traveler, "position:x", -4.25, 1.1)
	for person in [greeter, traveler]:
		approach.tween_callback(person.play_animation.bind("Interact"))
	approach.tween_interval(2.1)
	for person in [greeter, traveler]:
		approach.tween_callback(person.play_animation.bind("Converse"))


func _flight_beat(sequence: String, id: String, _beat: Dictionary) -> void:
	if sequence != "airport_preview":
		return
	# Restored chapters never need the airborne city or cabin until replay.
	if not flight:
		flight = Flight.new()
		add_child(flight)
	var rig = _mission_scene.wilhelm_rig
	flight_beat = _beat
	flight.credits.hide()
	flight.city.visible = id in ["over_solis","final_approach"]
	flight.strip.visible = id == "touchdown"
	flight.jet.visible = id != "cabin_wake"
	match id:
		"cabin_wake":
			flight.show()
			rig.set_seated(true)
			rig.get_node("CanvasDuffel").hide()
			AudioManager.play_ambience(CABIN,-2)
			aircraft.stream = preload("res://assets/audio/sfx/aircraft_pass.wav")
			aircraft.volume_db = -24
			aircraft.play()
		"over_solis","final_approach":
			flight.cabin.hide()
			rig.hide()
			if id == "over_solis":
				aircraft.volume_db = -13
		"touchdown":
			AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav",-23)
			aircraft.stream = preload(AIRCRAFT)
			aircraft.volume_db = -6
			aircraft.play()
		"terminal_exit":
			exit_step = -1
			_clear_flight()
		_:
			flight_shot = ""
			return
	flight_shot = id
	_animate_flight(0)


func _animate_flight(t: float) -> void:
	var rig = _mission_scene.wilhelm_rig
	flight.credit(flight_beat.get("credit",[]),t,flight_beat.duration)
	match flight_shot:
		"cabin_wake":
			rig._facial_ctrl.closed_lids = 1.0 - smoothstep(0.68,0.87,t)
			rig.field_pose.nod = 0.37 - 0.46*smoothstep(0.65,1.02,t) + 0.13*smoothstep(1.02,1.8,t)
		"over_solis","final_approach":
			flight.fly(t + (7.8 if flight_shot == "final_approach" else 0.0))
		"touchdown":
			flight.land(t)
		"terminal_exit":
			pass


func _clear_flight() -> void:
	var rig = _mission_scene.wilhelm_rig
	flight.credits.hide()
	flight.hide()
	flight.cabin.show()
	aircraft.stop()
	rig.field_pose.nod = 0
	rig._facial_ctrl.closed_lids = 0
	rig.set_seated(false)
	rig.get_node("CanvasDuffel").show()
	AudioManager.play_ambience(ARRIVALS,-5)


func _flight_finished(sequence: String, _skipped: bool) -> void:
	if sequence == "airport_preview" and flight_shot != "":
		_clear_flight()
		flight_shot = ""
