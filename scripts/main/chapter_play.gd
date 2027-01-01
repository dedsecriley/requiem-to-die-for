extends "res://scripts/main/airport_preview.gd"
const Sets := preload("res://scripts/world/chapter_sets.gd")
const W := "char_wilhelm"
const M := "char_mateo"
const E := "char_elena"
const A := "char_antagonist"
const C := "char_graviera_customer"
const STEPS := [
	"ride","street","enter","bag","rooms","hall","photo","radio","bedroom","rest","nightmare",
	"clinic","therapy","choice","exit","shop","reunion","beach","drive","offer","spare","overnight","commute",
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
	"clinic": [Vector3(70,0.1,5), "Enter Dr. Ruiz’s clinic",Vector3(38,0.12,-1.2)],
	"exit": [Vector3(70,0.1,5), "Leave the clinic",Vector3(69,0.1,1.7)],
	"shop": [Vector3(-10.05,0.1,72.7), "Buy groceries at Colmado Navarro"],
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
const N := "char_ward_nurse"
const Motion := preload("res://scripts/character/mission_motion.gd")
const SWITCH := Vector3(38.66,1.08,-2.02)
var performance := ""
var lamp := OmniLight3D.new()
var dream_will: Node3D
var dream_mateo: Node3D
var cap: Node3D
var bench_tool: Node3D
var papers: Node3D
var corridor := Node3D.new()
var blade: Node3D
var photo_rest: Transform3D
var prescription: Node3D
var lifted_car: Node3D
var drops: Array[Dictionary] = []
var pills: Array[Node3D] = []
var cash_notes: Array[Node3D] = []
var palm_velocity := Vector3.ZERO
var previous_palm := Vector3.INF
var last_palm_time := -1.0
var trace: Array[Node3D] = []
var leads: Array[Node3D] = []
var ward_time := 0.0
var impact := AudioStreamPlayer.new()
var debris := {}
var resting_tool := Transform3D.IDENTITY
var creeper: Node3D
var workers: Array[Node3D] = []
var held_photo := false
var pending: Array = []
var wait_voice := 0.0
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
const OFFICE := Vector3(70,0.1,0.45)
var visit: Dictionary = {}
var booking := false
var palmas: Node3D
var city_incidents: Node3D
var city_citizens: Node
var choice_panel: VBoxContainer
var chapter_finished := false
var last_cut := ""
var replay_state := {}
var coast: Node3D
var consequences: Node3D
const REPLAYABLE := ["airport_preview","ch01_taxi","ride","photo","radio","nightmare","therapy","reunion","drive","offer","overnight","commute","garage","visitor","truth","day","memory","customer","incident","returning","hospital","ending"]
const CHAPTER_PERSONAL_PAY := 500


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
	for node_name in ["LivingRoomSofaAnchor","CafeBenchAnchor","ViewpointBenchAnchor","npc_dona_rosa","npc_tomas","DonaRosaProduceCrate","DonaRosaFruitBasketPickup","WilhelmDoorstepGift","CafeRefreshmentPickup","TerminalCoachStop","ViewpointCoachStop"]:
		if _mission_scene.has_node(node_name):
			player.register_interactable(_mission_scene.get_node(node_name))
	if is_instance_valid(_mission_scene.community_delivery):
		for endpoint in [_mission_scene.community_delivery.pickup,_mission_scene.community_delivery.drop]:
			player.register_interactable(endpoint)
	for node: Node in get_tree().get_nodes_in_group("fleet_vehicle")+get_tree().get_nodes_in_group("combat_targets"):
		if _mission_scene.is_ancestor_of(node): player.register_interactable(node)
	# Register Puerto Solís parity & inter-island transit interactables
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
	coast = preload("res://scripts/world/chapter_coast.gd").new()
	add_child(coast)
	sedan.can_sleep = false
	ride_car = _mission_scene.street_car(sets,Sets.Cars.SEDAN,Vector3.ZERO,0)
	ride_car.hide()
	actors = {W: _mission_scene.wilhelm_rig, M: sets.mateo, E: _mission_scene.get_node(E),
		A: sets.visitor, C: sets.customer}
	actors[N] = sets._actor(N,"solis_assistant")
	actors[N].hide()
	actors["char_taxi_driver"] = _mission_scene.get_node("char_taxi_driver")
	photo_rest = sets.photo.transform
	prescription = sets._box(Vector3.ZERO,Vector3(0.045,0.085,0.045),Color("8c4b20"))
	cap = sets._box(Vector3.UP*0.046,Vector3(0.049,0.014,0.049),Color.WHITE)
	cap.reparent(prescription)
	papers = sets._box(Vector3.ZERO,Vector3(0.22,0.008,0.29),Color("e5dbc3"))
	papers.hide()
	actors[N].field_pose.modification_processed.connect(_papers)
	bench_tool = preload("res://assets/props/shop_spanner.glb").instantiate()
	sets.add_child(bench_tool)
	bench_tool.position = Vector3(17.87,0.934,145.02)
	bench_tool.rotation = Vector3(PI/2,0,-PI/2)
	sets._box(Vector3(17.87,0.865,145.18),Vector3(1.05,0.07,0.43),Color("684936"))
	for x in [17.43,18.31]:
		sets._box(Vector3(x,0.47,145.29),Vector3(0.07,0.74,0.07),Color("373834"))
	prescription.hide()
	impact.stream = preload("res://assets/audio/sfx/metal_drop.wav")
	impact.bus = "SFX"
	add_child(impact)
	for i in 5:
		var pill := MeshInstance3D.new()
		var tablet := CylinderMesh.new()
		tablet.height = 0.006
		tablet.top_radius = 0.009
		tablet.bottom_radius = 0.009
		tablet.radial_segments = 10
		pill.mesh = tablet
		sets.add_child(pill)
		pill.hide()
		pills.append(pill)
	for i in 3:
		var note: Node3D = sets._box(Vector3.ZERO,Vector3(0.15,0.001,0.067),Color("899477"))
		note.hide()
		cash_notes.append(note)
	lifted_car = _mission_scene.street_car(sets,Sets.Cars.SEDAN,Vector3(17.5,1.45,142.8),90)
	creeper = sets._box(Vector3(17.5,0.22,143.45),Vector3(0.55,0.12,1.95),Color("6f3e31"))
	for i in 2:
		var mechanic: Node3D = sets._actor("bay_mechanic_%d"%i,["solis_hector","solis_resident"][i])
		mechanic.position = Vector3(15.6+i*2.5,0.12,148.4)
		mechanic.play_animation("Interact")
		mechanic.rotation.y = -0.4+i*0.95
		workers.append(mechanic)
	_bay(false)
	# A small tube monitor on its own stand, outside the mattress footprint.
	sets._box(Vector3(44.55,0.87,163.45),Vector3(0.07,1.58,0.07),Color("899392"))
	sets._box(Vector3(44.55,1.56,163.45),Vector3(0.52,0.4,0.34),Color("cec7ad"))
	sets._box(Vector3(44.55,1.56,163.27),Vector3(0.38,0.26,0.025),Color("17342b"))
	for i in 18:
		var height := 0.13 if i == 9 else (0.048 if i in [7,10] else 0.009)
		trace.append(sets._box(Vector3(44.39+i*0.018,1.56,163.25),Vector3(0.018,height,0.01),Color("83ca90")))
	for i in 24:
		var wire: Node3D = sets._box(Vector3.ZERO,Vector3(0.006,0.006,1),Color("4f5954"))
		wire.hide()
		leads.append(wire)
	blade = preload("res://assets/weapons/kabar.glb").instantiate()
	sets.add_child(blade)
	blade.hide()
	sets.add_child(lamp)
	sets._box(SWITCH+Vector3(0,0,-0.09),Vector3(0.08,0.045,0.18),Color("614634"))
	sets._box(SWITCH,Vector3(0.042,0.025,0.035),Color("d2af72"))
	lamp.position = Vector3(38.6,1.2,-2.3)
	lamp.light_color = Color("ffbf77")
	lamp.omni_range = 3.5
	lamp.hide()
	# This chapter uses a camera-only dream. Remove the legacy physical set.
	_mission_scene.get_node("MemoryRealm").queue_free()
	for name_id in ["char_memory_01","char_wilhelm_memory"]:
		_mission_scene.get_node(name_id).hide()
	sets.add_child(corridor)
	dream_will = sets._actor("corridor_will","wilhelm")
	dream_mateo = sets._actor("corridor_mateo",actors[M].model_path.get_file().get_basename())
	for echo in [dream_will,dream_mateo]:
		echo.reparent(corridor)
		echo.play_animation("Idle")
		echo.hide()
		echo.process_mode = Node.PROCESS_MODE_DISABLED
	corridor.hide()
	for i in 9:
		var z := -300.0-i*3
		for side in [-1,1]:
			var wall: Node3D = sets._box(Vector3(1.35*side,1.5,z),Vector3(0.1,3,3),Color("465153"))
			wall.reparent(corridor)
			var door: Node3D = sets._box(Vector3(1.27*side,1.1,z),Vector3(0.09,2.2,1.1),Color("282627"))
			door.reparent(corridor)
			var strip: Node3D = sets._box(Vector3(1.218*side,1.46,z-0.21),Vector3(0.012,0.032,0.58),Color("937555"))
			strip.reparent(corridor)
			var number := Label3D.new()
			door.add_child(number)
			number.text = "17"
			number.position = Vector3(-0.052*side,0.57,0)
			number.rotation.y = -side*PI/2
			number.modulate = Color("c6b688")
		for height in [0,3]:
			var slab: Node3D = sets._box(Vector3(0,height,z),Vector3(2.7,0.08,3),Color("697778"))
			slab.reparent(corridor)
	var glow := OmniLight3D.new()
	corridor.add_child(glow)
	glow.position = Vector3(0,2,-310)
	glow.omni_range = 12
	glow.light_color = Color("abbfce")
	add_child(interiors)
	interiors.install(self)
	chapter = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/chapter_one.json"))
	CinematicDirector.beat_changed.connect(_stage_shot)
	actors[W].field_pose.modification_processed.connect(_follow_hand)
	actors[C].field_pose.modification_processed.connect(_courier_props)
	if saved_chapter.has("stage") and STEPS.has(saved_chapter.stage):
		_enter(saved_chapter.stage, true)


func _on_cinematic_finished(sequence: String, skipped: bool) -> void:
	if not replay_state.is_empty():
		_end_replay()
		return
	if sequence == "ch01_taxi" and trip and trip.is_valid():
		trip.kill()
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
	if stage in ["drive","commute"]:
		ride_car.hide()
		sedan.show()
	if stage == "incident":
		GameState.set_flag("courier_escaped", true)
		GameState.set_flag("wilhelm_wounded", true)
		GameState.set_flag("garage_incident", true)
	if stage == "returning":
		GameState.set_flag("mateo_involved", true)
		if is_instance_valid(_mission_scene.response):
			_mission_scene.response.queue_free()
	if stage == "ending":
		GameState.set_flag("wilhelm_wounded", false)
		GameState.set_flag("discharged", true)
		GameState.set_flag("graviera_investigating", true)
	_next()


func is_free_roam_active() -> bool:
	return stage == "complete" and not CinematicDirector.is_playing and GameState.player_mode in [GameState.PlayerMode.ON_FOOT, GameState.PlayerMode.IN_VEHICLE]


func _install_city_voices() -> void:
	var bus: Vector3 = inter_island_transit._platform("bus", 0)
	var rail: Vector3 = inter_island_transit._platform("train", 0)
	var posts := {
		"hawker": ["tomas", Vector3(21.5,0.16,31)],
		"female_npc1": ["greeter", Vector3(5,0.1,1.3)],
		"female_npc2": ["neighbor", Vector3(28,0.16,20.4)],
		"male_npc1": ["fisherman", Vector3(-12,0,143)],
		"male_npc2": ["resident", Vector3(34,0.16,31)],
		"garage_mechanic": ["resident", Vector3(11.5,0.1,142)],
		"train_driver": ["hector", rail + Vector3(0,0,-3.5)],
		"bus_driver": ["customer", bus + Vector3(0,0,-3.5)],
		"bus_conductor_female": ["assistant", bus + Vector3(0,0,3.5)],
		"hospital_doctor_male": ["customer", Vector3(43,0.1,157.3)],
		"hospital_doctor_female": ["assistant", Vector3(49,0.1,157.3)],
		"police_officer_female": ["carmen", Vector3(40,0.16,20.5)],
		"police_officer_male": ["security", Vector3(8,0.16,20.5)]
	}
	for pool in DialogueManager._ambient_pools.values():
		if not pool.pool_id.begins_with("city_"):
			continue
		var role: String = pool.pool_id.trim_prefix("city_")
		if role == "receptionist":
			# The clinic already has a staffed desk and a collision body.
			var desk := preload("res://scripts/npc/ambient_npc.gd").new()
			desk.name = "city_receptionist"
			desk.npc_id = desk.name
			desk.ambient_pool_id = pool.pool_id
			desk.display_name = pool.display_name
			desk.rig = _mission_scene.get_node("char_receptionist")
			# Leave the north end of the counter available for reading clinic hours.
			desk.position = CHECK_IN + Vector3(0, 0, 0.65)
			desk.is_essential_mission_npc = true
			_mission_scene.add_child(desk)
			desk.body.collision_layer = 0
			player.register_interactable(desk)
			continue
		var post: Array = posts[role]
		_mission_scene._spawn_ambient_npc(pool.character_id, pool.display_name, pool.pool_id,
			"Talk to", Sets.CAST + "solis_" + post[0] + ".glb", post[1], 0.0)


func _bay(enabled: bool) -> void:
	bench_tool.visible = enabled and stage in ["memory","customer"]
	lifted_car.visible = enabled
	creeper.visible = enabled
	for worker in workers:
		worker.visible = enabled


func _reset_performances() -> void:
	performance = ""
	drops.clear()
	ward_time = 0
	for wire in leads:
		wire.hide()
	impact.stop()
	papers.hide()
	if cap.get_parent()!=prescription:
		cap.reparent(prescription,false)
	cap.position = Vector3.UP*0.046
	cap.rotation = Vector3.ZERO
	_sheen(0)
	for echo in [dream_will,dream_mateo]:
		echo.hide()
		echo.process_mode = Node.PROCESS_MODE_DISABLED
	creeper.position.z = 143.45
	for prop in pills+cash_notes:
		prop.hide()
	lamp.light_energy = 1.0
	actors[W]._facial_ctrl.closed_lids = 0
	held_photo = false
	prescription.hide()
	_bay(false)
	corridor.hide()
	lamp.hide()
	blade.hide()
	actors[N].hide()
	sets.photo.transform = photo_rest
	for tween in gestures:
		if tween.is_valid():
			tween.kill()
	gestures.clear()
	_mission_scene.get_node("char_wilhelm_memory").field_pose.reset()
	for rig in actors.values():
		rig.field_pose.reset()
		if rig == actors[W]:
			rig.set_glasses_visible(interiors.state.get("glasses",false))
		rig.set_gaze_target(null)
		rig.set_expression("neutral")
		if rig == actors[W] or rig == actors[M] or rig == actors[E]:
			rig.set_seated(false)


func _next() -> void:
	_enter(STEPS[STEPS.find(stage) + 1])


func _enter(id: String, restoring := false) -> void:
	var previous_stage := stage
	stage = id
	sets.wrench.hide()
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
	sets.visitor.hide()
	sets.customer.hide()
	sets.visitor_car.hide()
	sets.customer_car.visible = stage in ["customer","incident","returning"]
	sets.shutter.visible = index >= STEPS.find("ending")
	sets.storm.emitting = index >= STEPS.find("memory") and index < STEPS.find("hospital")
	TimeWeatherManager.set_weather(TimeWeatherManager.Weather.RAIN if sets.storm.emitting else TimeWeatherManager.Weather.CLEAR)
	if restoring:
		last_cut = str(saved_chapter.get("last_cut", last_cut))
		if last_cut not in REPLAYABLE:
			last_cut = ""
		TimeWeatherManager.time_of_day_hours = float(saved_chapter.get("hour",14.5))
		sedan.global_position = _vector(saved_chapter.car)
		sedan.rotation.y = float(saved_chapter.get("yaw",0.0))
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
		var resting := Transform3D(Basis.IDENTITY, Vector3(33.4,-0.66,2.5))
		if restoring:
			sets.bag.transform = resting
		else:
			sets.bag.global_transform = actors[W].global_transform
			create_tween().tween_property(sets.bag,"transform",resting,0.65).set_trans(Tween.TRANS_SINE)
	if restoring:
		sets.door.locked = interiors.state.get("home_locked",false)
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
		var newly_finished := previous_stage == "ending" and bool(GameState.get_flag("discharged")) and not bool(GameState.get_flag("CH01_COMPLETE")) and not restoring
		chapter_finished = true
		# Arrival removes legacy interactions; restore the actual player sedan
		# once exploration begins, without allowing early story detours.
		player.register_interactable(sedan)
		if not is_instance_valid(palmas):
			palmas = preload("res://scripts/world/palmas_traffic.gd").new()
			palmas.install(self)
			city_incidents = preload("res://scripts/world/city_incidents.gd").new()
			city_incidents.install(self, palmas)
			city_citizens = preload("res://scripts/world/city_citizens.gd").new()
			city_citizens.install(self)
			_install_city_voices()
		if not is_instance_valid(consequences):
			consequences = preload("res://scripts/world/chapter_consequences.gd").new()
			consequences.install(self)
		else:
			consequences.sync()
		GameState.set_flag("CH01_COMPLETE", true)
		GameState.unlock_isla_libre()
		MissionManager.current_phase = MissionManager.Phase.COMPLETE
		MissionManager.set_objective("")
		GameState.set_mode(GameState.PlayerMode.ON_FOOT)
		var resume_walk := restoring and bool(saved_chapter.get("exploring",false))
		player.global_position = _vector(saved_chapter.position) if resume_walk else Vector3(46,0.15,155.5)
		player.velocity = Vector3.ZERO
		GameState.active_region = SaveManager.connected_region(player.global_position)
		player.show()
		actors[W].transform = Transform3D.IDENTITY
		player.face_destination(player.global_position+Vector3.FORWARD)
		var saved_view: Variant = saved_chapter.get("view")
		if restoring and saved_view is Array and saved_view.size() == 3 and (saved_view[0] is float or saved_view[0] is int) and (saved_view[1] is float or saved_view[1] is int) and saved_view[2] is bool and is_finite(float(saved_view[0])) and is_finite(float(saved_view[1])):
			player.restore_view(saved_view)
		player.reset_physics_interpolation()
		player.activate_camera()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_apply_lighting_preset("afternoon_coast")
		AudioManager.stop_music()
		AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav",-15)
		if newly_finished:
			var earned := GameState.credit_once("ch01_personal_pay", CHAPTER_PERSONAL_PAY)
			var reward := " · +$%.2f personal earnings" % (CHAPTER_PERSONAL_PAY / 100.0) if earned else ""
			hud.show_title_card("MISSION COMPLETE", str(chapter[mission].title) + reward, 4.5)
			if earned:
				AudioManager.play_receipt_cue()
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
	if restoring:
		var weather: Variant = saved_chapter.get("weather", {})
		if weather is Dictionary and not weather.is_empty():
			TimeWeatherManager.restore_snapshot(weather)
		var view: Variant = saved_chapter.get("view", [])
		if GameState.player_mode == GameState.PlayerMode.ON_FOOT and view is Array and view.size() == 3:
			player.restore_view(view)
	if not (restoring and stage == "complete"):
		_save_stage()


# Optional community actions use the chapter's actual resume schema.
func _save_community_checkpoint() -> void:
	if stage=="" or not is_instance_valid(player) or GameState.player_mode!=GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing or CinematicDirector.is_previewing() or player.swimming or player._active_anchor or is_instance_valid(player.climbing_route) or player.impact_reaction.active():
		return
	if is_instance_valid(solis_neighborhood_doors) and solis_neighborhood_doors.inside:
		return
	_save_stage()


# Stable free-roam records always restore Wilhelm on foot, even if the
# checkpoint was taken from a parked/driven vehicle or a paid ride.
func _save_stage(checkpoint_position := Vector3.INF) -> bool:
	# A cinematic preview cannot become an authoritative checkpoint.
	if not replay_state.is_empty() or CinematicDirector.is_previewing():
		return false
	var pos: Vector3 = checkpoint_position
	if not pos.is_finite():
		pos = player._before_anchor if player._active_anchor else player.global_position
		if stage == "complete":
			if is_instance_valid(inter_island_transit) and inter_island_transit.selected != "":
				pos = inter_island_transit._platform(inter_island_transit.selected, inter_island_transit.segment if inter_island_transit.riding else inter_island_transit.origin)
			elif is_instance_valid(palmas) and palmas.aboard:
				pos = palmas.BIKE_STANDS[palmas.requested] if palmas.service == 3 else palmas.STANDS[palmas.requested]
			elif is_instance_valid(player.active_vehicle):
				pos = player.active_vehicle._find_safe_exit_position()
				if not pos.is_finite():
					return false
			elif GameState.player_mode != GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing or CinematicDirector.is_previewing():
				return false
	GameState.active_region = SaveManager.connected_region(pos) if stage == "complete" else "puerto_solis"
	var car := sedan.global_position
	var payload := {"visit":visit,"region":"puerto_solis","location_region":GameState.active_region,"exploring":stage=="complete","interiors":interiors.state,"stage":stage, "position":[pos.x,pos.y,pos.z], "car":[car.x,car.y,car.z],
		"view":player._anchor_view if player._active_anchor else player.view_state(), "yaw":sedan.rotation.y, "damage":sedan.damage_pct, "fuel":sedan.fuel_level, "walk_line":walk_line, "hour":TimeWeatherManager.time_of_day_hours, "weather":TimeWeatherManager.snapshot(), "last_cut":last_cut}
	if not SaveManager.save_game(save_slot, payload):
		push_error("Chapter checkpoint could not be saved")
		return false
	return true


func _save_checkpoint() -> void:
	if not stage.is_empty() and is_instance_valid(player):
		_save_stage()
	else:
		super()


func save_coast_checkpoint() -> bool:
	if stage != "complete" or CinematicDirector.is_previewing() or not replay_state.is_empty():
		return SaveManager.valid_checkpoint(save_slot)
	return _save_stage()


func _sync_connected_region() -> void:
	if stage != "complete" or not is_free_roam_active() or CinematicDirector.is_previewing():
		return
	var actor: Node3D = player.active_vehicle if is_instance_valid(player.active_vehicle) else player
	GameState.active_region = SaveManager.connected_region(actor.global_position)


func can_travel_to_region(region: String) -> bool:
	if region != "isla_libre" or not GameState.is_isla_libre_unlocked():
		return false
	if CinematicDirector.is_playing or CinematicDirector.is_previewing() or GameState.combat_authorized or player.impact_reaction.active():
		return false
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT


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
			"visit": visit,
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
		if not GameState.get_flag("medicine_collected"):
			MissionManager.set_objective("Leave or buy medicine at reception · $1.25 [E]")
		actors[W].set_seated(false)
		actors[E].set_seated(false)
		_place(E,Vector3(67.1,0.1,-1.95),0)
	if stage == "rest":
		lamp.show()
	if stage == "clinic":
		morning_remaining = 0
		# Existing clinic saves have already left the house.
		morning_step = clampi(int(interiors.state.get("morning_step",MORNING.size())),0,MORNING.size()) if restoring else 0
		interiors.state.morning_step = float(morning_step)
		visit = saved_chapter.get("visit",{}).duplicate(true) if restoring else {}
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
	if stage == "clinic":
		_update_clinic_goal()
	if stage == "shop":
		shop_time = 0
		market_ambience = false
		shop_step = str(GameState.get_flag("navarro_step","produce"))
		if shop_step not in ["followup","produce","avocados","checkout"]:
			shop_step = "produce"
		_shop_goal()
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
		AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav", -15)
	elif stage in ["clean","inspect","repair","oil","parts","payment"]:
		_place(M, Vector3(12,0.1,142), 75)
	elif stage == "test":
		sedan.repair_vehicle()


func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])


func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if booking:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause_menu"):
			_cancel_booking()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_1,KEY_2,KEY_3]:
			_book(event.keycode - KEY_1)
			get_viewport().set_input_as_handled()
		return
	if stage == "exit" and GameState.player_mode == GameState.PlayerMode.ON_FOOT and event.is_action_pressed("interact") and player.global_position.distance_to(CHECK_IN) < 1.25 and not GameState.get_flag("medicine_collected"):
		get_viewport().set_input_as_handled()
		if GameState.pay_once("m1_medicine",125):
			GameState.set_flag("medicine_collected",true)
			MissionManager.set_objective("Medicine collected · Leave the clinic")
			_save_stage()
		else:
			MissionManager.set_objective("Insufficient cash · Leave the clinic")
		return
	if CinematicDirector.is_playing:
		if event.is_action_pressed("cinematic_skip"):
			get_viewport().set_input_as_handled()
			CinematicDirector.skip_sequence()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		# Chapter input runs before the player's reload handler. Even a full
		# magazine must not let an attempted reload start a cinematic.
		if player.weapons.is_ranged() or player.swimming or is_instance_valid(player.climbing_route):
			return
		if not player._active_anchor and not player.impact_reaction.active() and last_cut in REPLAYABLE and not CinematicDirector.is_playing and GameState.player_mode == GameState.PlayerMode.ON_FOOT:
			_replay_cut()
			get_viewport().set_input_as_handled()
			return
	if stage in ["road","return"] and not sedan.is_occupied and event.is_action_pressed("interact") and sedan.can_interact() and not player.swimming and not is_instance_valid(player.climbing_route):
		if player.global_position.distance_to(sedan.global_position) < 3.5:
			sedan.interact(player)
			get_viewport().set_input_as_handled()
	if stage == "choice" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			_choose(event.keycode - KEY_1)
			get_viewport().set_input_as_handled()
	if player._active_anchor or player.swimming or player.impact_reaction.active() or is_instance_valid(player.climbing_route) or not TASKS.has(stage) or GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return
	if stage == "clinic" and target == TASKS.clinic[0]:
		return
	if event.is_action_pressed("interact") and _near(2.1) and stage not in ["street","rooms","hall","bedroom","exit","beach"]:
		get_viewport().set_input_as_handled()
		_interact()


func _replay_cut() -> void:
	if last_cut not in REPLAYABLE or CinematicDirector.is_playing or CinematicDirector.is_previewing() or not player.can_use_combat() or GameState.combat_authorized or player.weapons.is_ranged() or player.melee.state != 0:
		return
	CinematicDirector.begin_preview()
	replay_state = {"stage":stage,"nodes":{},"view":player.view_state(),"velocity":player.velocity,"poses":{},"pending":pending.duplicate(),"wait":wait_voice,"speech":speech_time,"title":[hud._title_card_overlay.visible,hud._title_card_timer,hud._title_card_main.text,hud._title_card_sub.text]}
	var nodes: Array = [player,_mission_scene.mateo_companion,sets.taxi,ride_car,sedan,sets.wrench,sets.visitor_car,sets.night_light,sets.supper,lamp,sets.clock_hands[0],sets.clock_hands[1],sets.photo,cap,prescription,blade,bench_tool,lifted_car,creeper,corridor,dream_will,dream_mateo,papers,_mission_scene.get_node("char_taxi_driver")]
	nodes.append_array(actors.values())
	nodes.append_array(workers)
	nodes.append_array(pills)
	nodes.append_array(cash_notes)
	nodes.append_array(leads)
	for node in nodes:
		if is_instance_valid(node):
			replay_state.nodes[node] = [node.get_parent(),node.transform,node.visible,node.process_mode]
			if node.has_method("capture_pose"):
				replay_state.poses[node] = node.capture_pose()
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
	_reset_performances()
	stage = replay_state.stage
	for node in replay_state.nodes:
		if not is_instance_valid(node):
			continue
		var saved: Array = replay_state.nodes[node]
		if is_instance_valid(saved[0]) and node.get_parent() != saved[0]:
			node.reparent(saved[0], false)
		node.transform = saved[1]
		node.visible = saved[2]
		node.process_mode = saved[3]
	player.restore_view(replay_state.view)
	player.velocity = replay_state.velocity
	# restore_view sets rig rotation and visibility; the captured pose wins.
	actors[W].transform = replay_state.nodes[actors[W]][1]
	actors[W].visible = replay_state.nodes[actors[W]][2]
	for node in replay_state.poses:
		if is_instance_valid(node):
			node.restore_pose(replay_state.poses[node])
	pending = replay_state.pending
	wait_voice = replay_state.wait
	speech_time = replay_state.speech
	var title: Array = replay_state.title
	hud._title_card_overlay.visible = title[0]
	hud._title_card_timer = title[1]
	hud._title_card_main.text = title[2]
	hud._title_card_sub.text = title[3]
	replay_state.clear()
	hud.set_nightmare_overlay(false)
	player.refresh_interaction_prompt()


# Approach points are on walkable floor, separate from the fixture being used.
const MORNING := [
	[Vector3(39.35,0.1,0.05), "Make the bed", "work", 1.6, Vector3(39.4,0,-1.6)],
	[Vector3(43.35,0.1,0.8), "Wash your face", "wipe", 1.6, Vector3(44.47,0,0.38)],
	[Vector3(43.35,0.1,0.8), "Brush your teeth", "brush", 2.4, Vector3(44.47,0,0.38)],
	[Vector3(42.75,0.1,2.45), "Take a shower", "wipe", 3.0, Vector3(42.65,0,3.4)],
	[Vector3(38.1,0.1,-2.72), "Change into clean clothes", "collar", 1.8, Vector3(38.85,0,-3.12)],
	[Vector3(35,0.1,5.05), "Step outside and lock the front door", "reach", 1.0, Vector3(35,0,4.15)]
]
var morning_step := MORNING.size()
var morning_remaining := 0.0


func _at_fixture() -> bool:
	var p := player.global_position
	if morning_step == MORNING.size()-1 and p.z < 4.65:
		return false
	var point: Vector3 = MORNING[morning_step][0]
	return Vector2(p.x,p.z).distance_to(Vector2(point.x,point.z)) < 0.85 and absf(p.y-point.y)<0.65


func _start_morning_action() -> void:
	if morning_remaining > 0 or not _at_fixture():
		return
	var step: Array = MORNING[morning_step]
	player.face_destination(step[4])
	morning_remaining = step[3]
	_gesture(actors[W],step[2],morning_remaining-0.75)
	match morning_step:
		1,2: interiors._spray(Vector3(44.47,1.16,0.38),1.3)
		3: interiors._spray(Vector3(42.65,2.05,3.4),3.0)
		5:
			if sets.door.is_open:
				sets.door.interact(player)


func _morning_tick(delta: float) -> void:
	if morning_remaining > 0 and GameState.player_mode == GameState.PlayerMode.ON_FOOT and not get_tree().paused:
		if not _at_fixture() or player._active_anchor:
			morning_remaining = 0
		else:
			morning_remaining = maxf(0,morning_remaining-delta)
			if morning_remaining == 0:
				if morning_step == 4:
					interiors.state.clean_shirt = interiors.change_shirt() > 0
				if morning_step == 5:
					if sets.door.is_open or not sets.door.is_shut():
						return
					sets.door.locked = true
					interiors.state.home = false
					interiors.state.home_locked = true
					AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-6)
				morning_step += 1
				interiors.state.morning_step = float(morning_step)
				_save_stage()
				if morning_step == MORNING.size():
					_update_clinic_goal()
					return
	var step: Array = MORNING[morning_step]
	var label: String = step[1] + (" …" if morning_remaining > 0 else " [E]")
	if _mission_scene.chapter_goal.get("label","") != label:
		target = step[0]
		_mission_scene.chapter_goal = {"point":target,"label":label}
		MissionManager.set_objective(label)


func _cancel_booking() -> void:
	if not booking:
		return
	booking = false
	if is_instance_valid(choice_panel):
		choice_panel.queue_free()
	GameState.set_mode(GameState.PlayerMode.ON_FOOT)
	player.activate_camera()
	_update_clinic_goal()


func _book(slot: int) -> void:
	if not booking or stage != "clinic" or slot < 0 or slot > 2 or get_tree().paused:
		return
	booking = false
	choice_panel.queue_free()
	GameState.set_mode(GameState.PlayerMode.ON_FOOT)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var now := TimeWeatherManager.time_of_day_hours
	var delay := 0.0
	if slot == 1:
		delay = 1.0
	elif slot == 2:
		delay = 33.0 - now
	visit = {"hours":delay, "clock":now, "seconds":60.0, "checked":slot==0, "slot":slot}
	_update_clinic_goal()
	_save_stage()


func _update_clinic_goal(delta := 0.0) -> void:
	if morning_step < MORNING.size():
		_morning_tick(delta)
		return
	var at := Vector2(player.global_position.x,player.global_position.z)
	var inside := Rect2(65.5,-4,9,8).has_point(at)
	var point: Vector3 = CHECK_IN if inside else TASKS.clinic[0]
	var label: String = "Carmen · Book consultation ($4.00) [E]" if inside else TASKS.clinic[1]
	var checkpoint := false
	if not visit.is_empty():
		var now := TimeWeatherManager.time_of_day_hours
		var elapsed := fposmod(now - float(visit.clock),24.0)
		visit.clock = now
		if visit.hours > 0:
			visit.hours = maxf(0,visit.hours - elapsed)
			checkpoint = visit.hours == 0
		if visit.hours > 0:
			label = "Return in %d game min · Hold N to advance time" % ceili(visit.hours * 60)
		elif not visit.checked:
			label = "Check in with Carmen [E]" if inside else "Return to reception"
		else:
			if visit.seconds > 0 and inside and at.y >= 1.5 and not get_tree().paused and GameState.player_mode == GameState.PlayerMode.ON_FOOT and player.velocity.slide(Vector3.UP).length() < 0.25:
				var before := ceili(visit.seconds / 15.0)
				visit.seconds = maxf(0,visit.seconds - delta)
				checkpoint = before != ceili(visit.seconds / 15.0)
			if visit.seconds > 0:
				label = "Wait in reception · %ds" % ceili(visit.seconds)
			else:
				if inside:
					point = OFFICE
				label = "Carmen: Will? Dr. Ruiz is ready. · Enter office [E]"
	if target != point or _mission_scene.chapter_goal.get("label","") != label:
		target = point
		_mission_scene.chapter_goal = {"point":point,"label":label}
		MissionManager.set_objective(label)
	if checkpoint:
		_save_stage()


func _clinic_action() -> void:
	if morning_step < MORNING.size():
		_start_morning_action()
		return
	if target == OFFICE and player.global_position.z < 1.45 and visit.get("seconds",60) == 0:
		_next()
	elif target == CHECK_IN and player.global_position.z < 4:
		if visit.is_empty():
			booking = true
			_show_choices()
		elif visit.hours == 0 and not visit.checked:
			visit.checked = true
			_update_clinic_goal()
			_save_stage()


# Stable keys survive JSON checkpoints and do not change chapter stage IDs.
const AFTERCARE := [
	["dream",Vector3(32.65,0.1,2.55),"Go home · Write down the dream beside your bag","I wrote down the sound of the door. Tomorrow I’ll try to write whose voice it was.","work"],
	["company",Vector3(31,0.16,29.85),"Stop at Café Solís · Wave to Tomás","I almost crossed the street to avoid Tomás. Then we waved at each other.","wave"],
	["phone",Vector3(34.8,0.1,-2.15),"Go home · Leave Dr. Ruiz’s number by the phone","Her number is beside the phone. If the ringing starts at work, put the tools down and ask for help.","work"],
	["quiet",Vector3(24.5,0.16,31.45),"Take a quiet moment by the café bench","She let the silence stand. At the café I counted the spoons striking the cups.","watch"]
]
const BEACH_NOTES := {
	"dream":"I still don’t know who was behind that door. I know who I could tell about it now.",
	"company":"All those years rehearsing how to say hello. He wanted to know if I got his letters.",
	"phone":"I kept thinking about who I’d ask to make that call. Then I heard him say my name.",
	"quiet":"At the water’s edge we ran out of things to say. He stayed."
}
const COUNTER := Vector3(-9.75,0.1,68.95)
const PRODUCE := Vector3(-10.05,0.1,72.7)
const GROCERY_COST := 75
var shop_step := ""
var shop_time := 0.0
var market_ambience := false


func _plan() -> Array:
	return AFTERCARE[clampi(int(GameState.get_flag("clinic_response",3)),0,3)]


func _shop_goal() -> void:
	var label: String
	match shop_step:
		"followup":
			target = _plan()[1]
			label = _plan()[2]
		"produce":
			target = PRODUCE
			label = "Colmado Navarro · Pick out bananas"
		"avocados":
			target = Vector3(-10.05,0.1,70.6)
			label = "Choose avocados at the next crate"
		"checkout":
			target = COUNTER
			label = "Pay the shopkeeper · $%.2f" % (GROCERY_COST/100.0) if GameState.wallet_cents() >= GROCERY_COST else "Ask the shopkeeper for credit"
	if shop_time > 0:
		label += " …"
	_mission_scene.chapter_goal = {"point":target,"label":label}
	MissionManager.set_objective(label + ("  [E]" if shop_time <= 0 else ""))


func _shop_action() -> void:
	if shop_time > 0 or not _near(1.0):
		return
	var gesture := "work"
	if shop_step == "followup":
		gesture = _plan()[4]
		match _plan()[0]:
			"company":
				var tomas := _mission_scene.get_node("npc_tomas") as Node3D
				player.face_destination(tomas.global_position)
				if tomas.rig.field_pose:
					_gesture(tomas.rig,"wave",0.6)
			"phone": player.face_destination(Vector3(34.8,0.85,-3.15))
			"dream": player.face_destination(Vector3(33.4,0.1,2.5))
			"quiet": player.face_destination(Vector3(24.5,0.16,32.6))
	else:
		player.face_destination(target + Vector3.LEFT)
	shop_time = 3.5 if shop_step == "followup" and _plan()[0] == "quiet" else 1.4
	_gesture(actors[W],gesture,shop_time-0.75)
	_shop_goal()


func _shop_tick(delta: float) -> void:
	var nearby := player.global_position.distance_squared_to(COUNTER) < 144.0
	if nearby != market_ambience:
		market_ambience = nearby
		AudioManager.play_ambience("res://assets/audio/ambience/market_square.wav" if nearby else "res://assets/audio/ambience/coastal_waves.wav",-14)
	if shop_time <= 0 or get_tree().paused or GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return
	if not _near(1.0):
		shop_time = 0
		_shop_goal()
		return
	shop_time = maxf(0,shop_time-delta)
	if shop_time > 0:
		return
	match shop_step:
		"followup":
			GameState.set_flag("ruiz_followup",_plan()[0])
			GameState.set_flag("ruiz_note",_plan()[3])
			interiors.message.text = _plan()[3]
			interiors.message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			interiors.message_time = 5.0
			shop_step = "produce"
		"produce":
			shop_step = "avocados"
		"avocados":
			shop_step = "checkout"
		"checkout":
			GameState.set_flag("navarro_due_cents", 0 if GameState.pay_once("m1_groceries", GROCERY_COST) else GROCERY_COST)
			GameState.set_flag("navarro_bag",["Bananas","Avocados"])
			_next()
			return
	GameState.set_flag("navarro_step",shop_step)
	_shop_goal()
	_save_stage()


func _near(radius: float) -> bool:
	if stage == "shop":
		radius = minf(radius,0.9)
		if absf(player.global_position.y-target.y)>0.75:
			return false
	if stage == "clinic" and morning_step < MORNING.size():
		return _at_fixture()
	if stage == "clinic" and target == TASKS.clinic[0]:
		return false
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
	if stage == "shop":
		_shop_action()
		return
	if stage == "clinic":
		_clinic_action()
		return
	if stage in ["enter","bag","clean","inspect","repair","oil","parts","test"]:
		remark(stage)
	if stage in ["clean","inspect","repair","oil","parts","bag"]:
		var task_pose := {"clean":"reach","inspect":"work","repair":"tighten","oil":"pour","parts":"tighten","bag":"work"}
		_gesture(actors[W],task_pose[stage],0.9)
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
			sedan.interact(player)
		"payment":
			if not GameState.get_flag("chapter_paid"):
				GameState.business_state["cash"] = int(GameState.business_state.get("cash",0)) + 45
				GameState.business_state.contracts_completed += 1
				GameState.set_flag("chapter_paid", true)
		"clean","repair","oil","parts","work":
			var tool := "workshop_drill" if stage in ["parts","work"] else "workshop_clamp"
			AudioManager.play_sfx("res://assets/audio/sfx/" + tool + ".wav", false, 1.0)
			_mission_scene.details.set_tools_open(stage != "parts",true)
			if stage == "parts":
				sedan.repair_vehicle()
	_next()


func remark(group: String) -> void:
	if CinematicDirector.is_playing or not replay_state.is_empty():
		return
	pending = DialogueManager.mission_groups.get(group,[]).duplicate()
	wait_voice = 0
	_tick_voice(0)


func _tick_voice(delta: float) -> void:
	if CinematicDirector.is_playing:
		pending.clear()
		return
	wait_voice -= delta
	if pending.is_empty() or wait_voice > 0:
		return
	var line: Dictionary = pending.pop_front()
	wait_voice = DialogueManager.play_line(line.dialogue_id,actors[line.character_id])


func _process(delta: float) -> void:
	super(delta)
	_sync_connected_region()
	_tick_voice(delta)
	if CinematicDirector.is_playing:
		_sample_performance(CinematicDirector._beat_elapsed)
		_tick_drops(delta)
		if stage == "hospital":
			ward_time += delta
			_monitor()
	if not replay_state.is_empty() or not TASKS.has(stage) or player.impact_reaction.active() or (player._active_anchor and stage != "clinic"):
		return
	if stage == "clinic":
		_update_clinic_goal(delta)
	elif stage == "shop":
		_shop_tick(delta)
	elif stage in ["street","rooms","hall","bedroom","exit"] and GameState.player_mode == GameState.PlayerMode.ON_FOOT and _near(1.25):
		_next()
	elif stage == "beach" and GameState.player_mode == GameState.PlayerMode.ON_FOOT:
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
		speech_time = DialogueManager.play_line(line.dialogue_id, actors[line.character_id])
		if walk_line == 2:
			speech_time += 1.5
		walk_line += 1
		_save_stage()
	elif _near(3.0):
		DialogueManager.clear_subtitle()
		var route: String = GameState.get_flag("ruiz_followup","")
		if BEACH_NOTES.has(route):
			GameState.set_flag("beach_reflection",BEACH_NOTES[route])
		_next()


func _show_choices() -> void:
	if is_instance_valid(choice_panel) and not choice_panel.is_queued_for_deletion():
		choice_panel.queue_free()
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
	var options := ["1  Nightmares", "2  Isolation", "3  Ask about treatment", "4  Remain silent"]
	if booking:
		options = ["1  Now · $4.00", "2  In one hour · $4.00", "3  Tomorrow at 9 AM · $4.00"]
	for i in options.size():
		var button := Button.new()
		button.text = options[i]
		button.custom_minimum_size = Vector2(320,42)
		button.pressed.connect(_book.bind(i) if booking else _choose.bind(i))
		choice_panel.add_child(button)
	if booking:
		var cancel := Button.new()
		cancel.text = "Return to reception"
		cancel.pressed.connect(_cancel_booking)
		choice_panel.add_child(cancel)
	choice_panel.get_child(0).grab_focus()


func _choose(index: int) -> void:
	if stage != "choice" or index < 0 or index >= AFTERCARE.size() or not is_instance_valid(choice_panel) or get_tree().paused:
		return
	choice_panel.queue_free()
	GameState.set_flag("clinic_balance_due_cents", 0 if GameState.pay_once("m1_therapy", 400) else 400)
	GameState.set_flag("clinic_response", index)
	GameState.set_flag("navarro_step","followup")
	GameState.set_flag("ruiz_note",["I told her about the door. I want to write it down while I remember.","She asked where I could meet a friend and still feel free to leave.","I need to keep her number somewhere I can find it.","I couldn’t answer. She didn’t ask twice."][index])
	GameState.set_flag("treatment_plan", true)
	_next()
	remark("choice%d" % index)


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
	var photo := item == "photo"
	var focus: Vector3 = sets.photo.global_position + Vector3(0,0.096,0.015) if photo else Vector3(35.57,0.96,-3.085)
	var offset := Vector3(0.054,0.029,0.356) if photo else Vector3(-0.064,0.053,0.406)
	var beats := []
	for line in DialogueManager.mission_groups[item]:
		if photo:
			_place(W,Vector3(35.13,0.1,-2.36),0)
			focus = Vector3(35.13,1.36,-2.76)
			offset = Vector3(0.3,0.07,0.49)
		var b := _shot(line.dialogue_id,focus+offset,focus,2.0,focus+offset*0.92)
		b.dialogue_id = line.dialogue_id
		beats.append(b)
	_play_cut(beats)


func _play_cut(beats: Array) -> void:
	CinematicDirector.play_sequence({"sequence_id":"chapter_"+stage,"beats":beats,"end_state":{"player_mode":"ON_FOOT"}})


func _exchange(group: String, beats: Array) -> void:
	for line in DialogueManager.mission_groups[group]:
		var speaker: Node3D = actors[line.character_id]
		var focus := speaker.global_position + Vector3.UP*1.45
		var offset := Vector3(-0.95 if line.character_id in [M,C,A] else 0.95,0.08,1.55)
		if group == "clinic":
			focus.y -= 0.44
		if group in ["morning","ward"]:
			if line.character_id == W:
				focus = Vector3(45.61,1.28,164.3)
			elif line.character_id == M:
				focus.y = 1.23
			offset = Vector3(0.56,0.44,-1.55)
		if group in ["pain","demand"]:
			offset = Vector3(-1.2 if line.character_id == C else 1.2,0.07,1.12)
		if group == "demand" and line.dialogue_id in ["m1_demand_01","m1_demand_02","m1_demand_03","m1_demand_04","m1_demand_11"]:
			focus = Vector3(18.62,1.45,144.5)
			offset = Vector3(-0.24,0.1,2.26)
		if line.dialogue_id == "m1_demand_07":
			focus = Vector3(18.92,1.21,144.48)
			offset = Vector3(-0.42,0.17,0.85)
		if group == "found":
			focus = Vector3(18.3,0.55,144.48)
			offset = Vector3(1.85,1.2,1.05)
		if line.dialogue_id in ["m1_morning_09","m1_morning_10"]:
			focus = Vector3(46.12,1.18,164.04)
			offset = Vector3(0.14,0.47,-0.94)
		elif line.dialogue_id in ["m1_morning_11","m1_morning_12","m1_morning_13"]:
			focus = Vector3(46.14,1.26,164.26)
			offset = Vector3(-0.13,0.48,-1.85)
		var shot := _shot(line.dialogue_id,focus+offset,focus,1.6,focus+offset*0.94)
		shot.dialogue_id = line.dialogue_id
		beats.append(shot)


func _scene() -> void:
	var beats := []
	var garage := Vector3(11,0.08,144)
	if stage in ["incident","returning"]:
		cap.reparent(sets)
		var items: Array = [prescription,cap]+pills+cash_notes
		for i in items.size():
			var item: Node3D = items[i]
			item.show()
			item.global_transform = debris.get(item,Transform3D(Basis(Vector3.UP,2.4*i),Vector3(18.48+cos(i*2.4)*0.37,0.162 if i==0 else 0.126,144.18+sin(i*2.4)*0.36)))
	if stage in ["memory","customer","incident","returning"]:
		garage = Vector3(18,0.12,144.48)
		_bay(true)
	_apply_lighting_preset("afternoon_coast")
	AudioManager.play_ambience("res://assets/audio/ambience/interior_quiet.wav", -12)
	match stage:
		"ride":
			_travel(sets.taxi,[Vector3(3.45,0.05,1),Vector3(2.4,0.05,23.8),Vector3(31,0.05,23.8),Vector3(40,0.05,23.8)],beats)
		"nightmare":
			beats.append(_shot("sleep",Vector3(38.2,2.05,0.3),Vector3(39.4,0.89,-1.62),7.4,Vector3(38.31,1.95,0.09)))
			beats[0].dialogue_id = "m1_rest_01"
			var z := -299.0
			for line in DialogueManager.mission_groups.dream:
				var fragment := _shot(line.dialogue_id,Vector3(0,1.57,z),Vector3(0,1.44,z-9),2.5,Vector3(0,1.43,z-3))
				fragment.dialogue_id = line.dialogue_id
				fragment.ambience_cue = "res://assets/audio/ambience/valley_rain.wav"
				fragment.lighting_preset = "nightmare_monsoon"
				beats.append(fragment)
				z -= 3
			beats.append(_shot("inhale",Vector3(38.86,1.21,-1.9),Vector3(39.4,0.83,-2.26),0.66))
			for line in DialogueManager.mission_groups.wake:
				var waking := _shot(line.dialogue_id,Vector3(37.95,1.55,-0.65),Vector3(39,1.52,-1.6),3.0)
				if line.dialogue_id == "m1_wake_01":
					waking.duration = 5.1
				waking.lighting_preset = "predawn_bedroom"
				waking.ambience_cue = "res://assets/audio/ambience/interior_quiet.wav"
				waking.dialogue_id = line.dialogue_id
				beats.append(waking)
		"therapy":
			_seat_clinic()
			_lines(2,1,2,beats)
			_exchange("clinic",beats)
			_lines(2,3,9,beats)
		"reunion":
			AudioManager.play_ambience("res://assets/audio/ambience/market_square.wav",-12)
			_place(W,Vector3(-9.05,0.05,68.95),70)
			_place(M,Vector3(-10.32,0.05,68.95),-70)
			actors[M].set_gaze_target(actors[W])
			actors[W].set_gaze_target(actors[M])
			_lines(3,1,5,beats)
			_exchange("reunion",beats)
			beats[0].actors[0].animation = "Wave"
			beats[2].actors[0].animation = "Interact"
			beats.insert(2,_shot("reunion",Vector3(-9.65,1.6,71.95),Vector3(-9.65,1.3,68.95),2))
		"drive":
			_travel(ride_car,[Vector3(1.5,0.05,103),Vector3(1.5,0.05,112),Vector3(4,0.05,114)],beats)
		"commute":
			_travel(ride_car,[Vector3(4,0.05,114),Vector3(1.5,0.05,116),Vector3(1.5,0.05,144)],beats)
		"offer","overnight":
			_place(W,Vector3(10,0.1,116),-90)
			_place(M,Vector3(11.5,0.1,116),90)
			if stage == "offer":
				_apply_lighting_preset("dusk_home")
				_lines(3,17,19,beats)
				_exchange("offer",beats)
				beats.append(_shot("dinner",Vector3(9.8,1.52,115.55),Vector3(10,1.04,118),5,Vector3(9.3,1.65,115.95)))
			else:
				_apply_lighting_preset("predawn_bedroom")
				_place(M,Vector3(11.63,0.1,118),90)
				beats.append(_shot("clear_table",Vector3(9.5,1.7,115.5),Vector3(11,1.15,118),3))
				beats[-1].dialogue_id = "m1_spare_01"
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
			_exchange("payment",beats)
			beats.append(_shot("visitor",Vector3(5,2.3,140),Vector3(10,1,144),2.5))
			_exchange("visitor",beats)
		"truth":
			_lines(4,11,17,beats)
			beats[-1].duration = 4.5
		"day":
			_lines(5,1,2,beats)
		"memory":
			_mission_scene.mateo_companion.hide()
			AudioManager.play_ambience("res://assets/audio/ambience/workshop_room.wav",-3)
			beats.append(_shot("metal",Vector3(18.45,0.8,144.61),Vector3(17.5,0.62,143.3),2.5))
			beats[-1].dialogue_id = "m1_work_01"
			_exchange("pain",beats)
			beats[-1].duration = 2.8
			var pain := _shot("m1_pain_01",Vector3(19.6,1.35,147.6),Vector3(17.5,0.85,144.6),4.45,Vector3(19.2,1.55,147.4))
			pain.dialogue_id = "m1_pain_01"
			beats[-2] = pain
		"customer","incident":
			_mission_scene.mateo_companion.hide()
			_place(C,origin + Vector3(1.25,0.04,0),90)
			AudioManager.play_ambience("res://assets/audio/ambience/workshop_room.wav",-2)
			if stage == "customer":
				_exchange("demand",beats)
			else:
				beats.append(_shot("strike",origin+Vector3(-1,1.46,1.17),origin+Vector3(0.82,1.13,0),2.22,origin+Vector3(-0.85,1.01,1.1)))
				beats[-1].camera.end_look_at = [19.15,0.73,144.48]
				beats.append(_shot("wrench",origin+Vector3(0.45,0.82,1.21),origin+Vector3(0.98,0.04,0.54),2.0))
				beats.append(_shot("knife",origin+Vector3(-0.18,1.31,1.09),origin+Vector3(0.74,1.1,0),2.4))
				beats[-1].dialogue_id = "m1_knife_01"
				beats.append(_shot("shock",origin+Vector3(1.65,1.42,1.2),origin+Vector3(0.35,1.2,0),3.5,origin+Vector3(1.9,0.75,1.12)))
				beats[-1].camera.end_look_at = [18.15,0.45,144.45]
		"returning":
			sets.wrench.show()
			sets.wrench.global_transform = resting_tool if resting_tool != Transform3D.IDENTITY else Transform3D(Basis.from_euler(Vector3(PI/2,0.28,-PI/2)),Vector3(18.98,0.14,145.02))
			_place(M,origin+Vector3.LEFT*0.75,-70)
			actors[C].hide()
			_place(W,origin+Vector3.RIGHT*0.38,-90)
			actors[W].field_pose.faint = true
			actors[W].field_pose.collapse = 1.0
			_exchange("found",beats)
			trip = create_tween()
			trip.tween_property(actors[M].field_pose,"crouch",1.0,0.78)
			_gesture(actors[M],"reach",1.3)
			beats.append(_shot("outside",Vector3(8,2,151),Vector3(3.8,1,142),7.5))
		"hospital":
			_lie_down(Vector3(45.61,1.12,162.88))
			actors[W].rotation_degrees = Vector3(90,0,0)
			_place(M,Vector3(46.60,0.1,164.12),65)
			_place(N,Vector3(46.7,0.1,165.2),155)
			actors[W]._facial_ctrl.closed_lids = 1.0
			actors[M].set_gaze_target(actors[N])
			_apply_lighting_preset("clinic_midday")
			_exchange("ward",beats)
			beats.append(_shot("hours",Vector3(49.96,1.72,165.05),Vector3(50.8,1.72,165.05),3.5))
			beats.append(_shot("pulse",Vector3(46.17,1.63,163.35),Vector3(45.71,1.26,164.37),1.85))
			_exchange("morning",beats)
		"ending":
			_place(N,Vector3(46.8,0.1,166),150)
			actors[A].hide()
			_place(M,Vector3(47.5,0.1,165),180)
			_place(W,Vector3(46,0.1,165.8),180)
			_exchange("discharge",beats)
			beats[0].title_card = {"title":"The next day","subtitle":"Puerto Solís · Discharge"}
			beats.append(_shot("window",Vector3(44,1.7,163),Vector3(46,1.5,166),4))


func _travel(vehicle: Node3D, points: Array, beats: Array) -> void:
	vehicle.show()
	if vehicle == ride_car:
		sedan.hide()
		if stage == "drive":
			_lines(3,12,16,beats)
	_exchange(stage,beats)
	AudioManager.play_ambience("res://assets/audio/ambience/period_engine.wav",-3)
	var path := Curve3D.new()
	for i in points.size():
		var p: Vector3 = points[i]
		if i == 0 or i == points.size()-1:
			path.add_point(p)
		else:
			var incoming: Vector3 = p-points[i-1]
			var outgoing: Vector3 = points[i+1]-p
			var r := minf(2.8,minf(incoming.length(),outgoing.length())*0.42)
			path.add_point(p-incoming.normalized()*r,Vector3.ZERO,incoming.normalized()*r*0.55)
			path.add_point(p+outgoing.normalized()*r,-outgoing.normalized()*r*0.55)
	var step := path.get_baked_length()/beats.size()
	for i in beats.size():
		var a := path.sample_baked(i*step)
		var b := path.sample_baked((i+1)*step)
		var offset := Vector3(4,2.1,-5) if i%2 == 0 else Vector3(-4,1.8,5)
		var shot := _shot("route",a+offset,a+Vector3.UP,3,b+offset)
		beats[i].camera = shot.camera
		beats[i].camera.end_look_at = [b.x,b.y+1,b.z]
		beats[i].route = [path,i*step,(i+1)*step]


func _drive_segment(distance: float, car: Node3D, path: Curve3D) -> void:
	var tangent := path.sample_baked(minf(distance+0.25,path.get_baked_length()))-path.sample_baked(maxf(distance-0.25,0))
	car.global_position = path.sample_baked(distance)
	car.rotation.y = atan2(tangent.x,tangent.z)
	car.roll(distance)


func _follow_hand() -> void:
	if held_photo or (prescription.visible and stage in ["memory","customer"] and performance != "m1_demand_11") or (performance == "metal" and sets.wrench.visible):
		var skel: Skeleton3D = actors[W]._skeleton
		var palm := skel.get_bone_global_pose(skel.find_bone("Wrist.R"))
		var point := skel.to_global(palm.origin)
		if held_photo:
			sets.photo.global_position = point + Vector3(-0.09,-0.05,0)
		elif prescription.visible:
			prescription.global_position = point
			_measure_hand(point)
		else:
			sets.wrench.global_position = point
			_measure_hand(point)
	if not sets.wrench.visible or actors[W].field_pose.gesture != "strike":
		return
	var skeleton: Skeleton3D = actors[W]._skeleton
	var wrist := skeleton.get_bone_global_pose(skeleton.find_bone("Wrist.R"))
	sets.wrench.global_position = skeleton.to_global(wrist.origin + wrist.basis.y.normalized()*0.065)
	_measure_hand(sets.wrench.global_position)
	sets.wrench.rotation.z = lerpf(0.42,-1.36,actors[W].field_pose.swing)


func _stage_shot(sequence: String, id: String, beat: Dictionary) -> void:
	if sequence == "ch01_taxi" and id == "taxi_1":
		trip = create_tween()
		trip.tween_property(actors[W],"rotation:y",lerp_angle(actors[W].rotation.y,deg_to_rad(-73),1),0.75).set_trans(Tween.TRANS_SINE)
	if sequence != "chapter_" + stage:
		return
	performance = id
	previous_palm = Vector3.INF
	last_palm_time = -1.0
	if beat.has("route"):
		var car: Node3D = sets.taxi if stage == "ride" else ride_car
		player.hide()
		_mission_scene.mateo_companion.hide()
		if stage == "ride":
			_mission_scene.get_node("char_taxi_driver").hide()
		car.show()
		_drive_segment(beat.route[1],car,beat.route[0])
		trip = create_tween()
		trip.tween_method(_drive_segment.bind(car,beat.route[0]),beat.route[1],beat.route[2],CinematicDirector._beat_duration)
	match id:
		# Enter the pose only once the director owns movement and the camera.
		"sleep":
			_apply_lighting_preset("predawn_bedroom")
			_place(W,Vector3(39,0.11,-1.6),90)
			actors[W].set_seated(true,0.44,0.68)
			actors[W].set_glasses_visible(false)
			lamp.show()
		"m1_photo_01":
			held_photo = true
			_gesture(actors[W],"photo",9)
		"m1_dream_02","m1_dream_04":
			dream_mateo.hide()
			dream_will.show()
			dream_will.process_mode = Node.PROCESS_MODE_INHERIT
			dream_will.position = Vector3(0.39,0.04,-303 if id=="m1_dream_02" else -309)
			dream_will.rotation.y = -1.12
			if id == "m1_dream_02":
				return
			AudioManager.play_sfx("res://assets/audio/sfx/metal_drop.wav",true,-9)
		"m1_dream_03":
			dream_will.hide()
			dream_mateo.process_mode = Node.PROCESS_MODE_INHERIT
			dream_mateo.position = Vector3(-1.03,0.04,-309)
			dream_mateo.rotation.y = -2.1
		"m1_dream_01":
			_lie_down(Vector3(39.4,0.69,-0.72))
			lamp.hide()
			corridor.show()
			hud.set_nightmare_overlay(true)
			AudioManager.play_music("res://assets/audio/music/nightmare_pad_soft.wav",-10)
		"m1_wake_02":
			_sample_bed(5.1)
			_gesture(actors[W],"temples",0.65)
			actors[W].set_expression("recovery_breath")
		"inhale":
			corridor.hide()
			_apply_lighting_preset("predawn_bedroom")
			_sheen(1)
			AudioManager.stop_music()
			hud.set_nightmare_overlay(false)
			TimeWeatherManager.time_of_day_hours = 3.0
			actors[W]._facial_ctrl.closed_lids = 1
			actors[W].set_expression("distressed")
			AudioManager.play_sfx("res://assets/audio/sfx/startled_gasp.wav",true,-4)
		"reunion":
			actors[M].set_expression("smile_genuine")
			actors[W].set_expression("relief")
			trip = create_tween()
			for person in [actors[W],actors[M]]:
				_gesture(person,"embrace",0.85)
			trip.tween_property(actors[M],"global_position",Vector3(-9.57,0.05,69.08),0.52)
			trip.parallel().tween_property(actors[M],"rotation:y",-PI/2,0.52)
			trip.parallel().tween_property(actors[W],"rotation:y",PI/2,0.52)
			trip.tween_interval(0.8)
			trip.tween_property(actors[M],"global_position",Vector3(-10.32,0.05,68.95),0.52)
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
			trip.tween_callback(_mission_scene.mateo_companion.hide)
		"metal":
			_place(W,Vector3(17.5,0.4,144.32),180)
			actors[W].rotation.x = PI/2
			sets.wrench.show()
			_gesture(actors[W],"work",1.6)
			AudioManager.play_sfx("res://assets/audio/sfx/workshop_clamp.wav",false,-3)
		"m1_pain_01":
			_release(sets.wrench,palm_velocity,0.14,true)
			actors[W].set_seated(true,0.32)
			actors[W]._seat.influence = 0
			hud.set_nightmare_overlay(true)
		"m1_pain_02":
			actors[W].set_seated(false)
			_place(W,Vector3(18,0.12,144.48),-90)
			prescription.show()
			hud.set_nightmare_overlay(false)
			_gesture(actors[W],"reach",1.0)
		"m1_demand_01":
			cap.position = Vector3.UP*0.09
			prescription.show()
			_gesture(actors[W],"work",4.0)
			AudioManager.play_ambience("res://assets/audio/ambience/workshop_room.wav",-2)
		"m1_demand_05","m1_demand_07":
			_gesture(actors[C],"work",2.1)
			for i in cash_notes.size():
				cash_notes[i].visible = i==0 or id=="m1_demand_07"
		"m1_demand_10":
			actors[W].set_gaze_target(actors[C])
		"m1_demand_11":
			if replay_state.is_empty():
				debris.clear()
			cap.reparent(sets)
			_release(cap,palm_velocity+Vector3(0.81,0.18,-0.73),0.129,false)
			for i in cash_notes.size():
				_release(cash_notes[i],Vector3(-0.32*i,0.15,0.38),0.125,false)
			_release(prescription,palm_velocity,0.152,false)
			for i in pills.size():
				pills[i].global_position = prescription.global_position
				pills[i].show()
				_release(pills[i],palm_velocity+Vector3(0.81*cos(i*2.4),0.23*i,0.75*sin(i*2.4)),0.124,false)
			_gesture(actors[W],"shock",0.8)
			_gesture(actors[C],"reach",0.7)
		"knife":
			blade.show()
			_gesture(actors[C],"reach",0.7)
			_gesture(actors[W],"shock",1.0)
			trip = create_tween().set_trans(Tween.TRANS_SINE)
			trip.tween_property(actors[C],"global_position:x",19.06,0.36)
			trip.tween_property(actors[W].field_pose,"crouch",0.35,0.24)
			trip.parallel().tween_property(actors[C],"global_position:x",19.25,0.52)
		"m1_found_02":
			AudioManager.play_ambience("res://assets/audio/ambience/workshop_room.wav",-20)
		"m1_found_03":
			actors[W].field_pose.squeeze = 0.35
		"outside":
			_mission_scene.dispatch_aid(Vector3(18,0.12,145))
		"m1_ward_01":
			TimeWeatherManager.time_of_day_hours = 10
			sets.clock_hands[0].rotation.x = -PI/3
			sets.clock_hands[1].rotation.x = 0
		"m1_ward_04":
			actors[M].set_gaze_target(actors[W])
			actors[N].play_animation("Walk")
			trip = create_tween()
			trip.tween_property(actors[N],"global_position",Vector3(48.65,0.1,165.2),1.7)
			trip.tween_callback(actors[N].play_animation.bind("Idle"))
		"m1_ward_05":
			actors[M].set_seated(true,0.44,0.86)
			actors[M].set_expression("slight_wry_smile")
		"hours":
			actors[N].hide()
		"pulse":
			_clock(3.5)
			TimeWeatherManager.time_of_day_hours = 13
			actors[W].set_expression("recovery_breath")
		"m1_morning_01":
			_awaken(1.85)
		"m1_discharge_01":
			papers.show()
			_clock(0,true)
			TimeWeatherManager.time_of_day_hours = 9
			_gesture(actors[N],"photo",1.4)
		"ch01_m03_01","ch01_m03_03","ch01_m03_05":
			actors[M].set_expression("smile_genuine")
		"ch01_m03_02":
			actors[W].set_expression("slight_wry_smile")
		"ch01_m03_04":
			actors[W].set_expression("reflective")
		"strike":
			if replay_state.is_empty():
				resting_tool = Transform3D.IDENTITY
			palm_velocity = Vector3.ZERO
			sets.wrench.show()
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
			trip.parallel().tween_property(actors[W],"global_position:x",18.38,0.26)
			trip.tween_property(actors[C].field_pose,"collapse",0.72,1.28)
			trip.parallel().tween_property(pose,"amount",0.12,0.65)
		"wrench":
			var rise := create_tween()
			gestures.append(rise)
			rise.tween_property(actors[C].field_pose,"collapse",0.0,1.3)
			actors[W].field_pose.gesture = ""
			actors[W].field_pose.amount = 0
			_release(sets.wrench,palm_velocity,0.14,true)
		"shock":
			blade.hide()
			actors[C].play_animation("Walk")
			var leave := create_tween()
			gestures.append(leave)
			actors[C].rotation.y = 2.25
			leave.tween_property(actors[C],"global_position",Vector3(18.15,0.16,145.81),1.05)
			leave.tween_property(actors[C],"rotation:y",PI/2,0.18)
			leave.tween_property(actors[C],"global_position",Vector3(14,0.16,145.81),2.19)
			leave.tween_callback(actors[C].hide)
			actors[W].set_expression("distressed")
			actors[W].play_animation("Idle")
			_gesture(actors[W],"shock",1.8)
			trip = create_tween()
			actors[W].field_pose.faint = true
			trip.tween_property(actors[W],"rotation:y",-PI/2,0.8)
			trip.tween_interval(0.48)
			trip.tween_property(actors[W].field_pose,"collapse",0.28,0.91).set_trans(Tween.TRANS_SINE)
			trip.tween_property(actors[W].field_pose,"collapse",0.86,0.57).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			trip.tween_property(actors[W].field_pose,"collapse",1.0,0.34).set_trans(Tween.TRANS_SINE)
			AudioManager.play_sfx("res://assets/audio/sfx/field_breathing.wav",false,-3)

func _sample_performance(t: float) -> void:
	if stage in ["memory","customer","incident","returning"]:
		for i in workers.size():
			workers[i].field_pose.gesture = "tighten" if i==0 else "work"
			workers[i].field_pose.amount = 0.76+0.21*sin(workers[i].field_pose.breath_time*(2.1+0.83*i)+i)
	match performance:
		"m1_dream_02","m1_dream_04":
			var reach := smoothstep(0.12,0.79,t) if performance=="m1_dream_02" else 1.0-smoothstep(0.63,1.62,t)
			dream_will.field_pose.contact_weight = reach
			dream_will.field_pose.contact_point = dream_will.global_position+Vector3(0.65,1.27,-0.23)
			if is_instance_valid(CinematicDirector._cinematic_camera):
				dream_will.position.z = CinematicDirector._cinematic_camera.global_position.z-1.33
		"m1_dream_03":
			dream_mateo.visible = t>0.38 and t<1.52
		"m1_pain_02":
			var turn := smoothstep(0.72,1.56,t)
			cap.rotation.y = turn*PI
			cap.position.y = 0.046+0.044*smoothstep(1.47,1.9,t)
			actors[W].field_pose.contact_side = ".L"
			actors[W].field_pose.contact_point = cap.global_position
			actors[W].field_pose.contact_weight = smoothstep(0.2,0.68,t)-smoothstep(1.78,2.33,t)
		"hours":
			_clock(t)
			actors[M].field_pose.nod = 0.13*smoothstep(0,3.5,t)
		"pulse":
			_awaken(t)
		"m1_morning_01","m1_morning_02","m1_morning_03","m1_morning_04":
			_awaken(1.85+t if performance == "m1_morning_01" else 5.0)
		"m1_morning_09","m1_morning_10":
			_hands(1.0,0.16+0.63*(smoothstep(0.18,0.61,t)-smoothstep(0.85,1.54,t)))
		"m1_morning_11":
			_hands(1.0-smoothstep(0.2,1.46,t),0.12)
		"m1_pain_01":
			var sample := Motion.cart(t)
			var will: Node3D = actors[W]
			var sit: float = sample.sit
			var stand: float = sample.stand
			creeper.position.z = 143.45+1.58*sample.roll
			will.global_basis = Basis.from_euler(Vector3(PI/2,PI,0)).slerp(Basis(Vector3.UP,-PI/2),sit)
			will._seat.influence = sit*(1.0-stand)
			will._model_root.position.y = -0.32*will._seat.influence
			var hip := Vector3(17.5,0.4,creeper.position.z+0.04).lerp(Vector3(18,0.95,144.48),stand)
			will.global_position = hip-will.global_basis.y*(0.83+will._model_root.position.y)
			will.field_pose.gesture = "temples"
			will.field_pose.amount = smoothstep(1.9,2.7,t)-smoothstep(3.6,4.1,t)
		"m1_demand_11":
			var push := smoothstep(0,0.38,t)-smoothstep(0.64,1.44,t)
			actors[C].global_position.x = 19.25-0.46*push
			actors[W].global_position.x = 18-0.14*(smoothstep(0.3,0.54,t)-smoothstep(0.71,1.5,t))
		"sleep":
			var pose = actors[W].field_pose
			if t < 1.8:
				pose.contact_point = SWITCH
				pose.contact_weight = smoothstep(0.55,1.12,t)-smoothstep(1.22,1.75,t)
				pose.amount = pose.contact_weight
				if t >= 1.12 and lamp.visible:
					lamp.hide()
					AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-12)
			elif t < 3.55:
				_sample_bed(maxf(0.56,2.15-(t-1.8)))
			elif not pose.sleeping:
				_lie_down(Vector3(39.4,0.69,-0.72))
		"m1_wake_01":
			_sample_bed(t)
		"m1_wake_02":
			_sheen(1.0-smoothstep(0,3,t))
			actors[W].field_pose.nod = -0.12*sin(minf(t,2.8)*2.24)


func _sample_bed(t: float) -> void:
	var reduced := AccessibilityManager.reduced_motion or not AccessibilityManager.screen_distortion_enabled
	var sample := Motion.wake(t,reduced)
	var will: Node3D = actors[W]
	var pose = will.field_pose
	var rise: float = stepify_rise(sample.upright,reduced)
	will._facial_ctrl.closed_lids = 1.0-sample.eyes
	if rise > 0 and pose.sleeping:
		pose.sleeping = false
		will.set_seated(true)
	if rise > 0:
		will._seat.influence = sample.feet if not reduced else 1.0
		will._model_root.position.y = -0.44*will._seat.influence
	var lying := Basis.from_euler(Vector3(PI/2,PI,0))
	will.global_basis = lying.slerp(Basis(Vector3.UP,PI/2),rise)
	var hip := Vector3(39.4,0.69,-1.55).lerp(Vector3(39,0.50,-1.6),rise)
	will.global_position = hip-will.global_basis.y*(0.83+will._model_root.position.y)
	pose.nod = 0.09*sample.inhale
	pose.brace = sample.brace
	pose.contact_point = SWITCH+Vector3(0,sample.miss_m,0)
	pose.contact_weight = sample.reach
	pose.gesture = "temples"
	pose.amount = maxf(sample.temples,0.011*sample.reach)
	if sample.lit and not lamp.visible:
		lamp.show()
		AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-15)
	lamp.light_energy = smoothstep(3.19,3.32,t)


func stepify_rise(value: float, reduced: bool) -> float:
	return float(value >= 0.5) if reduced else value

func _courier_props() -> void:
	if not blade.visible and (not cash_notes[0].visible or performance == "m1_demand_11" or stage!="customer"):
		return
	var rig: Skeleton3D = actors[C]._skeleton
	var grip := rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Wrist.R"))
	if blade.visible:
		blade.global_transform = grip
	for i in cash_notes.size():
		cash_notes[i].global_transform = grip.rotated_local(Vector3.UP,0.16*i).translated_local(Vector3(0,0.003*i,0.038))


func _measure_hand(point: Vector3) -> void:
	var now: float = CinematicDirector._beat_elapsed
	if previous_palm.is_finite() and now > last_palm_time:
		var v := (point-previous_palm)/(now-last_palm_time)
		palm_velocity = palm_velocity.lerp(v.limit_length(3.0),0.55)
	previous_palm = point
	last_palm_time = now


func _release(prop: Node3D, velocity: Vector3, floor_y: float, metal: bool) -> void:
	var hit: float = Motion.drop(prop.global_position,velocity,floor_y,0).hit
	drops.append({"prop":prop,"start":prop.global_transform,"velocity":velocity,"floor":floor_y,
		"metal":metal,"t":0.0,"hit":hit,"sounded":false})


func _tick_drops(delta: float) -> void:
	for d in drops:
		d.t += delta
		var sample := Motion.drop(d.start.origin,d.velocity,d.floor,d.t)
		d.prop.global_position = sample.position
		if d.prop in cash_notes:
			d.prop.rotation = Vector3(0,0.44*cash_notes.find(d.prop),0)
		if sample.settled and stage=="customer" and replay_state.is_empty():
			debris[d.prop] = d.prop.global_transform
		if d.metal:
			d.prop.global_basis = d.start.basis.orthonormalized().slerp(Basis.from_euler(Vector3(PI/2,0.28,-PI/2)),smoothstep(0,maxf(0.01,d.hit),d.t))
			if d.t >= d.hit and not d.sounded:
				d.sounded = true
				var gain := AccessibilityManager.get_effective_sudden_noise()
				if gain > 0.01:
					impact.volume_db = linear_to_db(0.53*gain)
					impact.play()
			if sample.settled and stage == "incident" and replay_state.is_empty():
				resting_tool = d.prop.global_transform

func _clock(t: float, next_day := false) -> void:
	var angles := Motion.ward_clock(t,next_day)
	sets.clock_hands[0].rotation.x = angles.x
	sets.clock_hands[1].rotation.x = angles.y


func _awaken(t: float) -> void:
	var sample := Motion.ward_wake(t)
	var will: Node3D = actors[W]
	will._facial_ctrl.closed_lids = 1.0-sample.eyes
	will.field_pose.alertness = sample.gaze
	if t > 1.05:
		will.set_gaze_target(actors[M])
	actors[M].field_pose.nod = 0.13*(1.0-sample.gaze)
	_hands(smoothstep(0,1.5,t),0.12+0.29*sample.finger+0.54*sample.squeeze)


func _hands(weight: float, curl: float) -> void:
	for person in [W,M]:
		var pose = actors[person].field_pose
		pose.contact_side = ".R" if person==W else ".L"
		pose.contact_point = Vector3(46.08 if person==W else 46.19,1.184,164.04)
		pose.contact_weight = weight
		pose.squeeze = curl
		if person==M:
			pose.amount = weight


func _monitor() -> void:
	var phase := fmod(ward_time*1.12,1.0)
	for i in trace.size():
		var x := wrapf(phase-i/18.0,0,1)
		trace[i].scale.y = (0.008+0.112*exp(-pow((x-0.18)*26,2))+0.025*exp(-pow((x-0.38)*12,2)))/(0.13 if i==9 else (0.048 if i in [7,10] else 0.009))
	for lead in 2:
		var start := Vector3(44.81,1.51+lead*0.05,163.46)
		var end := Vector3(45.46+0.12*lead,1.28+0.006*sin(actors[W].field_pose.breath_time*2.2),164.14+lead*0.1)
		var prev := start
		for i in 12:
			var u := (i+1)/12.0
			var point := start.lerp(end,u)-Vector3.UP*0.23*sin(PI*u)
			var wire := leads[12*lead+i]
			wire.show()
			wire.global_transform = Transform3D(Basis.looking_at(point-prev).scaled_local(Vector3(1,1,prev.distance_to(point))),prev.lerp(point,0.5))
			prev = point

func _papers() -> void:
	if papers.visible:
		var rig: Skeleton3D = actors[N]._skeleton
		var palm := rig.get_bone_global_pose(rig.find_bone("Wrist.R"))
		papers.global_transform = rig.global_transform*palm.translated_local(Vector3(0,0.1,0))


func _sheen(amount: float) -> void:
	var skin: ShaderMaterial = actors[W]._facial_ctrl._skin
	if skin and skin.shader == preload("res://scripts/character/portrait_skin.gdshader"):
		skin.set_shader_parameter("perspiration",amount)
