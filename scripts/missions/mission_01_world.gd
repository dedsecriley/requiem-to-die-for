extends "res://scripts/world/puerto_solis.gd"
## Constructs the complete 1976 Puerto Solís vertical slice for Mission 01:
## Coastal Terminal, Wilhelm's House, Memory Realm, Dr. Elena Ruiz's Clinic,
## Residential Neighborhood, Market, Café, Coastal Highway, Warsaw Motor Works, and Scenic Viewpoint.

const CharacterRigScript := preload("res://scripts/character/character_rig.gd")
const PlayerControllerScript := preload("res://scripts/character/player_controller.gd")
const CompanionAIScript := preload("res://scripts/character/companion_ai.gd")
const AmbientNPCScript := preload("res://scripts/npc/ambient_npc.gd")
const ClassicVehicleScript := preload("res://scripts/vehicle/classic_vehicle.gd")
const WorkshopInteractableScript := preload("res://scripts/missions/workshop_interactable.gd")
const HingedDoorScript := preload("res://scripts/world/hinged_door.gd")
const MovablePropScript := preload("res://scripts/world/movable_prop.gd")
const RestStationScript := preload("res://scripts/world/rest_station.gd")
const InteractionAnchorScript := preload("res://scripts/world/interaction_anchor.gd")
const CommunityFavorScript := preload("res://scripts/world/community_favor_interactable.gd")
const RegionalCoachStopScript := preload("res://scripts/world/regional_coach_stop.gd")
const CommunityDeliveryScript := preload("res://scripts/world/community_delivery.gd")

var player: CharacterBody3D = null
var wilhelm_rig: Node3D = null
var mateo_companion: Node3D = null
var mateo_car: VehicleBody3D = null
var hud_ref: Node = null
var hud: Node = null
var _epilogue_triggered: bool = false
var _ocean_time: float = 0.0
var climb_tower: Node3D = null
var solis_animals: Array[Node3D] = []
var _truck_station: Node3D = null
var _parts_station: Node3D = null
var dona_rosa_crate: Node3D = null
var dona_rosa_basket: Node3D = null
var doorstep_gift: Node3D = null
var community_delivery: Node3D
var cafe_reward: Node3D
signal community_progressed
signal checkpoint_reached
signal epilogue_requested
const VIEWPOINT := Vector3(0.0, 0.0, 222.0)
var arrival_target := Vector3.INF
var chapter_goal := {}
var _apc_rolling: bool = false


func _ready() -> void:
	_build_terrain_and_ocean()
	_build_coastal_terminal()
	_build_wilhelm_house()
	_build_memory_realm()
	_build_therapist_clinic()
	_build_neighborhood_and_shops()
	_build_coastal_highway_and_warsaw()
	_build_scenic_viewpoint()
	_spawn_cast_and_vehicles()
	_spawn_training_fleet()
	_build_coastal_zipline_and_wildlife()
	_spawn_bloodshot_studio_props()
	if not OS.get_cmdline_user_args().has("--legacy-forecourt"):
		var pump := preload("res://scripts/world/solis_pump.gd").new()
		pump.name = "RegularPump"
		pump.position = Vector3(7.83,0.9,137.8)
		pump.sedan = mateo_car
		pump.driver = player
		add_child(pump)
		player.register_interactable(pump)
	preload("res://scripts/world/district_visibility.gd").apply(self)
	CinematicDirector.cinematic_event_triggered.connect(_on_cinematic_event)


func _on_cinematic_event(event_name: String) -> void:
	if event_name == "trigger_wall_collapse" and _memory_wall and _memory_wall.has_method("trigger_collapse"):
		_memory_wall.call("trigger_collapse", Vector3(0.15, 0.35, 1.0), 115.0)
	elif event_name == "reset_memory_wall":
		if _memory_wall and _memory_wall.has_method("reset_wall"):
			_memory_wall.call("reset_wall")
		if _memory_apc:
			_memory_apc.position = Vector3(31.5, 0.05, -51.5)
		_apc_rolling = false
	elif event_name == "apc_roll_forward":
		_apc_rolling = true


func bind_hud(hud_node: Node) -> void:
	hud_ref = hud_node
	hud = hud_node
	if hud_node.has_method("bind_navigation"):
		hud_node.bind_navigation(self)
	if player and hud_ref and hud_ref.has_method("show_interaction_prompt"):
		player.interaction_prompt_changed.connect(func(txt: String) -> void:
			hud_ref.call("show_interaction_prompt", txt)
		)


func begin_interactive_gameplay() -> void:
	_epilogue_triggered = false
	mateo_car.global_position = Vector3(4.5, 0.45, 31.5)
	mateo_car.rotation_degrees = Vector3(0, 180, 0)
	mateo_car.linear_velocity = Vector3.ZERO
	mateo_car.angular_velocity = Vector3.ZERO
	if _truck_station:
		_truck_station.set("active", false)
	if _parts_station:
		_parts_station.set("active", false)
	if player and wilhelm_rig:
		player.global_position = Vector3(9.4, 0.05, 22.0)
		wilhelm_rig.position = Vector3.ZERO
		wilhelm_rig.rotation = Vector3.ZERO
		player.visible = true
		player.face_destination(mateo_car.global_position)
	if mateo_companion:
		mateo_companion.global_position = Vector3(11.0, 0.0, 22.5)
		mateo_companion.visible = true
		mateo_companion.set("active_following", true)


func begin_mission_02_gameplay() -> void:
	_epilogue_triggered = false
	if player and wilhelm_rig:
		player.global_position = Vector3(10.8, 0.05, 144.2)
		wilhelm_rig.position = Vector3.ZERO
		wilhelm_rig.rotation = Vector3.ZERO
		player.visible = true
		player.face_destination(_truck_station.global_position)
	if mateo_companion:
		mateo_companion.global_position = Vector3(14.2, 0.0, 146.5)
		mateo_companion.visible = true
		mateo_companion.set("active_following", false)
	if mateo_car:
		mateo_car.global_position = Vector3(5.8, 0.1, 141.0)
		mateo_car.rotation = Vector3.ZERO
		mateo_car.linear_velocity = Vector3.ZERO
		mateo_car.angular_velocity = Vector3.ZERO
	_sync_workshop()


func _sync_workshop(animate := false) -> void:
	var checkpoint := MissionManager.current_checkpoint
	details.set_tools_open(checkpoint in ["m02_collect_parts", "m02_install_parts"], animate)
	_truck_station.active = checkpoint in ["m02_inspect_truck", "m02_install_parts"]
	_parts_station.active = checkpoint == "m02_collect_parts"
	_truck_station.prompt_text = "[E] Install Spare Parts & Start 1972 Delivery Truck" if checkpoint == "m02_install_parts" else "[E] Inspect 1972 Delivery Truck"


func _on_workshop_station_interacted(station_id: String) -> void:
	if MissionManager.active_mission_id != "mission_02" or MissionManager.current_phase != MissionManager.Phase.GAMEPLAY:
		return
	match [MissionManager.current_checkpoint, station_id]:
		["m02_inspect_truck", "truck_bay"]:
			MissionManager.set_checkpoint("m02_collect_parts")
			MissionManager.set_objective("Take the highway north to the market · [F] Exit · [E] Collect parts")
			if hud_ref:
				hud_ref.call("show_ambient_exchange", "Diagnosis: Frayed alternator belt, split radiator hose, fouled spark plugs.", "I'll drive into town and pick up the parts crate by Doña Rosa's stand.")
		["m02_collect_parts", "parts_crate"]:
			MissionManager.set_checkpoint("m02_install_parts")
			MissionManager.set_objective("Follow the highway south to the garage · [F] Exit · [E] Install parts")
			AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav", false, -6.0)
			if hud_ref:
				hud_ref.call("show_ambient_exchange", "Spare Parts Crate collected (belt, hose, plugs).", "Everything's here. Back to the workshop.")
		["m02_install_parts", "truck_bay"]:
			_truck_station.active = false
			details.set_tools_open(false, true)
			epilogue_requested.emit()
			return
		_:
			return
	_sync_workshop(MissionManager.current_checkpoint == "m02_collect_parts")
	checkpoint_reached.emit()


func checkpoint_state() -> Dictionary:
	var state := {"checkpoint": MissionManager.current_checkpoint, "hour": TimeWeatherManager.time_of_day_hours, "weather": TimeWeatherManager.current_weather}
	for body in [player, mateo_companion, mateo_car]:
		var pos: Vector3 = body.global_position
		state[str(body.name)] = [pos.x, pos.y, pos.z, body.rotation.y]
	state["view"] = player.view_state()
	state["fuel"] = mateo_car.fuel_level
	state["damage"] = mateo_car.damage_pct
	return state


func restore_world_state(world_data: Dictionary) -> void:
	if hud_ref and hud_ref.has_method("show_interaction_prompt"):
		hud_ref.call("show_interaction_prompt", "")
	if MissionManager.runtime().has("entry"):
		call(MissionManager.runtime().entry)
	for body in [player, mateo_companion, mateo_car]:
		var pose: Variant = world_data.get(str(body.name), [])
		if pose is Array and pose.size() == 4:
			body.global_position = Vector3(pose[0], pose[1], pose[2])
			body.rotation.y = pose[3]
	player.velocity = Vector3.ZERO
	mateo_car.linear_velocity = Vector3.ZERO
	mateo_car.angular_velocity = Vector3.ZERO
	if world_data.get("view") is Array and world_data.view.size() == 3:
		player.restore_view(world_data.view)
	mateo_car.fuel_level = float(world_data.get("fuel", 0.78))
	mateo_car.damage_pct = float(world_data.get("damage", 0))
	TimeWeatherManager.time_of_day_hours = float(world_data.get("hour", 14.5))
	TimeWeatherManager.advance_time(0)
	TimeWeatherManager.set_weather(int(world_data.get("weather", 0)))
	for favor_node in [dona_rosa_crate, dona_rosa_basket, doorstep_gift, cafe_reward, community_delivery]:
		if favor_node and is_instance_valid(favor_node) and favor_node.has_method("sync_visual_state"):
			favor_node.call("sync_visual_state")


func _ground(xz: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(xz.x, height, xz.y)


func _xz(pos: Vector3) -> Vector2:
	return Vector2(pos.x, pos.z)


class SolisPetAction extends Node3D:
	var animal: Node3D
	var actor: CharacterBody3D
	var label: String
	func can_interact() -> bool:
		if not is_instance_valid(animal) or not is_instance_valid(actor):
			return false
		if GameState.player_mode != GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing:
			return false
		return global_position.distance_squared_to(actor.global_position) <= 4.5
	func get_interaction_prompt() -> String:
		return "[E] " + label
	func interact(_player) -> void:
		if can_interact() and animal.has_method("pet"):
			animal.call("pet")


func _build_coastal_zipline_and_wildlife() -> void:
	if not is_instance_valid(player):
		return
	# Coastal ClimbTrainingTower (ladder, rope, split rear rail, rideable zipline)
	climb_tower = preload("res://scripts/world/climb_training.gd").build(
		self, player, Vector3(-30.0, 0.0, 118.0), func(_xz: Vector2) -> float: return 0.0
	)
	# Pettable neighborhood dogs + coastal crows
	var animal_script := preload("res://scripts/world/station_animal.gd")
	var decor := preload("res://scripts/world/station_outdoors.gd")
	var make_part := func(parent: Node3D, pos: Vector3, sz: Vector3, col: Color, no_col := false) -> MeshInstance3D:
		return decor.part(parent, pos, sz, col, no_col)
	var specs := [
		["ShibaInu", Vector2(17.5, 58.0), Vector2(19.0, 56.0), "Pet neighborhood dog"],
		["Husky", Vector2(9.5, 150.0), Vector2(11.0, 148.0), "Pet workshop dog"],
		["crow", Vector2(-24.0, 96.0), Vector2(-28.0, 92.0), ""],
		["crow", Vector2(-26.0, 130.0), Vector2(-30.0, 126.0), ""],
		["crow", Vector2(-22.0, 168.0), Vector2(-27.0, 162.0), ""],
		["crow", Vector2(-18.0, 204.0), Vector2(-24.0, 200.0), ""],
	]
	for spec in specs:
		var a: Node3D = animal_script.new()
		a.kind = spec[0]
		a.spot = spec[1]
		a.roost = spec[2]
		a.name = "SolisAnimal_%s_%d" % [spec[0], solis_animals.size()]
		add_child(a)
		a.build(make_part)
		solis_animals.append(a)
		if not String(spec[3]).is_empty():
			var act := SolisPetAction.new()
			act.animal = a
			act.actor = player
			act.label = spec[3]
			a.add_child(act)
			player.register_interactable(act)


func _process(delta: float) -> void:
	_ocean_time += delta
	if _ocean_mat:
		_ocean_mat.set_shader_parameter("seconds", _ocean_time)
		_ocean_mat.set_shader_parameter("wind_strength", TimeWeatherManager.climate.z)
	if _apc_rolling and _memory_apc:
		_memory_apc.position.x = minf(_memory_apc.position.x + 1.45 * delta, 38.5)
		_memory_apc.position.y = 0.05 + absf(sin(Time.get_ticks_msec() * 0.008)) * 0.04
	if hud_ref and mateo_car and hud_ref.has_method("set_vehicle_camera_hud"):
		var active_car: VehicleBody3D = player.active_vehicle if is_instance_valid(player.active_vehicle) else mateo_car
		hud_ref.call(
			"set_vehicle_camera_hud",
			int(active_car.get("camera_mode")) == 1,
			active_car.call("get_speed_kmh"),
			str(active_car.get("current_gear")),
			float(active_car.get("damage_pct"))
		)

	if MissionManager.active_mission_id != "mission_01" or MissionManager.current_phase != MissionManager.Phase.GAMEPLAY or _epilogue_triggered:
		return
	var active_pos := Vector3.ZERO
	if GameState.player_mode == GameState.PlayerMode.IN_VEHICLE and mateo_car:
		active_pos = mateo_car.global_position
	elif player:
		active_pos = player.global_position

	# Trigger Epilogue upon reaching Scenic Viewpoint (z >= 216)
	if active_pos.distance_to(VIEWPOINT) < 14.0:
		_epilogue_triggered = true
		if mateo_car and mateo_car.get("is_occupied"):
			mateo_car.call("exit_vehicle")
		if mateo_companion:
			mateo_companion.set("active_following", false)
		epilogue_requested.emit()


func _spawn_cast_and_vehicles() -> void:
	# 1. Wilhelm (PlayerController + Canonical Rig)
	player = CharacterBody3D.new()
	player.name = "WilhelmPlayer"
	player.set_script(PlayerControllerScript)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	col.shape = cap
	col.position = Vector3(0.0, 0.88, 0.0)
	player.add_child(col)
	player.position = Vector3(9.4, 0.05, 22.0)
	add_child(player)

	wilhelm_rig = Node3D.new()
	wilhelm_rig.name = "WilhelmRig"
	wilhelm_rig.set_script(CharacterRigScript)
	wilhelm_rig.set("character_id", "char_wilhelm")
	wilhelm_rig.set("model_path", "res://assets/kits/cast/wilhelm.glb" if use_modular_cast else "res://assets/characters/char_wilhelm.glb")
	player.call("attach_rig", wilhelm_rig)

	# 2. Mateo Navarro (Companion AI + Rig)
	mateo_companion = CharacterBody3D.new()
	mateo_companion.name = "MateoCompanion"
	mateo_companion.set_script(CompanionAIScript)
	mateo_companion.position = Vector3(11.0, 0.0, 22.5)
	add_child(mateo_companion)

	var mateo_rig := Node3D.new()
	mateo_rig.set_script(CharacterRigScript)
	mateo_rig.set("character_id", "char_mateo")
	mateo_rig.set("model_path", "res://assets/kits/cast/solis_mateo.glb" if use_modular_cast else "res://assets/characters/char_mateo.glb")
	mateo_companion.add_child(mateo_rig)
	mateo_companion.set("rig", mateo_rig)
	mateo_companion.set("follow_target", player)

	# 3. Mateo's 1974 Classic Coastal Sedan (VehicleBody3D + 4x VehicleWheel3D + 1970s Cockpit)
	mateo_car = VehicleBody3D.new()
	mateo_car.name = "MateoSedan1974"
	mateo_car.set_script(ClassicVehicleScript)
	var car_col := CollisionShape3D.new()
	var car_box := BoxShape3D.new()
	car_box.size = Vector3(1.86, 1.12, 4.55)
	car_col.shape = car_box
	car_col.position = Vector3(0.0, 0.88, 0.0)
	mateo_car.add_child(car_col)
	mateo_car.position = Vector3(4.5, 0.45, 31.5)
	mateo_car.rotation_degrees.y = 180.0
	add_child(mateo_car)
	mateo_car.call("attach_model", PeriodCar.SEDAN if use_modular_cast else "res://assets/vehicles/mateo_sedan_1974.glb")
	mateo_car.set("companion_mateo", mateo_companion)
	player.call("register_interactable", mateo_car)

	# 4. Story Cast Actors (Dr. Elena Ruiz, Héctor, Carmen, Memory Figure, Wartime Wilhelm)
	_spawn_story_actor("char_elena", "res://assets/characters/char_elena.glb", Vector3(67.1, 0.1, -1.95) if use_modular_cast else Vector3(71.4, 0.0, -0.6), 45.0)
	_spawn_story_actor("char_taxi_driver", "res://assets/characters/char_taxi_driver.glb", Vector3(1.8, 0.0, 0.2), -45.0)
	_spawn_story_actor("char_receptionist", "res://assets/kits/cast/solis_carmen.glb", preload("res://scripts/world/story_rooms.gd").RECEPTIONIST, -90.0)
	var receptionist := get_node("char_receptionist")
	receptionist.set_gaze_target(player)
	var body := StaticBody3D.new()
	body.collision_layer = 2
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.26
	capsule.height = 1.58
	shape.shape = capsule
	shape.position.y = 0.80
	body.add_child(shape)
	receptionist.add_child(body)
	_spawn_story_actor("char_memory_01", "res://assets/characters/char_memory_01.glb", Vector3(36.5, 0.0, -47.0), 15.0)
	_spawn_story_actor("char_wilhelm_memory", "res://assets/characters/char_wilhelm_memory.glb", Vector3(34.2, 0.0, -43.0), 170.0)
	_spawn_story_actor("char_security_01", "res://assets/characters/char_security_01.glb", Vector3(-4.5, 0.0, -1.5), 20.0)

	# 5. Interactive Ambient NPCs (Doña Rosa, Tomás, Neighbors, Mission 02 Fisherman)
	_spawn_ambient_npc("npc_dona_rosa", "Doña Rosa", "market_dona_rosa", "Talk to", "res://assets/kits/cast/solis_rosa.glb", Vector3(18.0, 0.16, 31.0), 180.0)
	_spawn_ambient_npc("npc_tomas", "Tomás", "cafe_tomas", "Talk to", "res://assets/kits/cast/solis_tomas.glb", Vector3(31.0, 0.16, 31.0), 180.0)
	_spawn_ambient_npc("npc_neighbor_01", "Neighbor", "civilian_greetings", "Greet", "res://assets/kits/cast/solis_neighbor.glb", Vector3(13.0, 0.16, 20.5), 0.0)
	_spawn_ambient_npc("npc_neighbor_02", "Puerto Solís Resident", "civilian_greetings", "Greet", "res://assets/kits/cast/solis_resident.glb", Vector3(25.5, 0.16, 21.0), 15.0)
	_spawn_ambient_npc("npc_fisherman", "Harbor Fisherman", "civilian_greetings", "Talk to", "res://assets/kits/cast/solis_fisherman.glb", Vector3(-12.0, 0.0, 148.5), -65.0)

	# 5b. The War Within — Doña Rosa Produce Assistance & Physical Fruit Basket Vertical Slice
	dona_rosa_crate = Node3D.new()
	dona_rosa_crate.name = "DonaRosaProduceCrate"
	dona_rosa_crate.set_script(CommunityFavorScript)
	dona_rosa_crate.set("kind", "produce_favor")
	dona_rosa_crate.set("event_id", "favor_dona_rosa_produce_01")
	dona_rosa_crate.set("action_type", "help_dona_rosa_produce")
	dona_rosa_crate.set("npc_id", "npc_dona_rosa")
	dona_rosa_crate.set("reward_id", "reward_wicker_fruit_basket")
	dona_rosa_crate.set("prompt_text", "[E] Help Doña Rosa Unload Produce Crate")
	dona_rosa_crate.set("unloaded_position", Vector3(17.7, 0.86, 30.5))
	dona_rosa_crate.position = Vector3(16.6, 0.05, 31.2)
	add_child(dona_rosa_crate)
	dona_rosa_crate.call("attach_prop", "res://assets/props/prop_produce_crate_1976.glb")
	dona_rosa_crate.call("sync_visual_state")
	player.call("register_interactable", dona_rosa_crate)

	dona_rosa_basket = Node3D.new()
	dona_rosa_basket.name = "DonaRosaFruitBasketPickup"
	dona_rosa_basket.set_script(CommunityFavorScript)
	dona_rosa_basket.set("kind", "reward_pickup")
	dona_rosa_basket.set("reward_id", "reward_wicker_fruit_basket")
	dona_rosa_basket.set("prompt_text", "[E] Accept Doña Rosa's Wicker Fruit Basket")
	dona_rosa_basket.position = Vector3(18.3, 0.86, 30.5)
	add_child(dona_rosa_basket)
	dona_rosa_basket.call("attach_prop", "res://assets/props/prop_fruit_basket_1976.glb")
	dona_rosa_basket.call("sync_visual_state")
	player.call("register_interactable", dona_rosa_basket)

	doorstep_gift = Node3D.new()
	doorstep_gift.name = "WilhelmDoorstepGift"
	doorstep_gift.set_script(CommunityFavorScript)
	doorstep_gift.set("kind", "reward_pickup")
	doorstep_gift.set("reward_id", "reward_homemade_meal")
	doorstep_gift.set("prompt_text", "[E] Pick Up Doorstep Gift")
	doorstep_gift.position = Vector3(34.1, 0.12, 4.35)
	add_child(doorstep_gift)
	doorstep_gift.call("attach_prop", "res://assets/props/prop_homemade_meal_1976.glb")
	doorstep_gift.call("sync_visual_state")
	player.call("register_interactable", doorstep_gift)

	# 5c. A complete optional delivery with a choice, carried prop and handover reward.
	community_delivery = CommunityDeliveryScript.new()
	community_delivery.name = "CommunityDelivery"
	community_delivery.configure(self,player)
	add_child(community_delivery)
	get_node("npc_tomas").community_delivery = community_delivery
	community_delivery.progressed.connect(func(): community_progressed.emit())
	for endpoint in [community_delivery.pickup,community_delivery.drop]:
		player.register_interactable(endpoint)

	cafe_reward = CommunityFavorScript.new()
	cafe_reward.name = "CafeRefreshmentPickup"
	cafe_reward.kind = "reward_pickup"
	cafe_reward.reward_id = "reward_hibiscus_tea_juice"
	cafe_reward.prompt_text = "[E] Accept Tomás's hibiscus tea and fruit juice"
	cafe_reward.position = Vector3(33.0,0.88,30.4)
	add_child(cafe_reward)
	cafe_reward.attach_prop("res://assets/props/prop_hibiscus_tea_1976.glb")
	player.register_interactable(cafe_reward)
	for favor in [dona_rosa_crate,dona_rosa_basket,doorstep_gift,cafe_reward]:
		favor.favor_completed.connect(func(_id: String): community_progressed.emit())
		favor.reward_picked_up.connect(func(_id: String): community_progressed.emit())

	# 6. Mission 02 Interactive Workshop & Parts Stations
	_truck_station = Node3D.new()
	_truck_station.set_script(WorkshopInteractableScript)
	_truck_station.set("station_id", "truck_bay")
	_truck_station.set("prompt_text", "[E] Inspect 1972 Delivery Truck")
	_truck_station.position = Vector3(14.6, 0.5, 146.8)
	add_child(_truck_station)
	_truck_station.interacted.connect(_on_workshop_station_interacted)
	player.call("register_interactable", _truck_station)

	_parts_station = Node3D.new()
	_parts_station.set_script(WorkshopInteractableScript)
	_parts_station.set("station_id", "parts_crate")
	_parts_station.set("prompt_text", "[E] Collect Spare Parts Crate")
	_parts_station.position = Vector3(19.6, 0.4, 31.8)
	add_child(_parts_station)
	_parts_station.interacted.connect(_on_workshop_station_interacted)
	player.call("register_interactable", _parts_station)

	# 7. Interactive Hinged Doors, Movable RigidBody3D Props & Canonical Rest Station
	var house_door := Node3D.new()
	house_door.name = "WilhelmDoor"
	house_door.set_script(HingedDoorScript)
	house_door.position = Vector3(34.5, 0.05, 3.7)
	add_child(house_door)
	player.call("register_interactable", house_door)

	var rest_bed := Node3D.new()
	rest_bed.set_script(InteractionAnchorScript)
	rest_bed.set("anchor_kind", 3) # BED
	rest_bed.set("prompt_label", "Wilhelm's Bed")
	rest_bed.set("heals_on_rest", true)
	rest_bed.position = Vector3(39.4, 0.10, -1.6)
	rest_bed.rotation_degrees.y = 90.0
	add_child(rest_bed)
	player.call("register_interactable", rest_bed)

	# Physically aligned InteractionAnchors for sitting (Sofa, Cafe Bench, Viewpoint Bench)
	var seat_defs := [
		{"name": "LivingRoomSofaAnchor", "label": "Living Room Sofa", "pos": Vector3(34.8, 0.10, 1.2), "rot": 0.0, "kind": 2},
		{"name": "CafeBenchAnchor", "label": "Café Solís Bench", "pos": Vector3(24.5, 0.16, 32.6), "rot": 180.0, "kind": 1},
		{"name": "ViewpointBenchAnchor", "label": "Coastal Overlook Bench", "pos": Vector3(-3.6, 0.10, 229.6), "rot": 180.0, "kind": 1},
	]
	for sd in seat_defs:
		var anc := Node3D.new()
		anc.name = sd["name"]
		anc.set_script(InteractionAnchorScript)
		anc.set("anchor_kind", sd["kind"])
		if sd.kind == 2:
			anc.sit_offset = Vector3(0,0,-0.19)
			anc.exit_offset = Vector3(0,0,-1.18)
		anc.set("prompt_label", sd["label"])
		anc.position = sd["pos"]
		anc.rotation_degrees.y = sd["rot"]
		add_child(anc)
		player.call("register_interactable", anc)

	for p_pos in [Vector3(14.8, 0.35, 32.0), Vector3(12.6, 0.35, 142.0), Vector3(12.6, 0.35, 148.0)]:
		var crate := RigidBody3D.new()
		crate.set_script(MovablePropScript)
		crate.position = p_pos
		add_child(crate)

	# 8. 1976 Regional Coach Stops (Puerto Solís <-> Isla Libre seamless campaign transit)
	var coach_defs := [
		{"name": "TerminalCoachStop", "pos": Vector3(-4.5, 0.0, 4.5), "stop": "island_station", "label": "Puerto Solís · Bus tickets"},
		{"name": "ViewpointCoachStop", "pos": Vector3(-4.5, 0.0, 219.0), "stop": "island_harbor", "label": "Mirador · Bus tickets"},
	]
	for cd in coach_defs:
		var stop := Node3D.new()
		stop.name = cd["name"]
		stop.set_script(RegionalCoachStopScript)
		stop.set("destination_region", "isla_libre")
		stop.set("destination_stop", cd["stop"])
		stop.set("prompt_label", cd["label"])
		stop.position = cd["pos"]
		add_child(stop)
		_add_static_box(stop, Vector3(0, 1.35, 0), Vector3(0.16, 2.7, 0.16), _make_mat(Color("#e2d2ab"), 0.85))
		_add_static_box(stop, Vector3(0, 2.45, 0), Vector3(2.2, 0.58, 0.12), _make_mat(Color("#376e7a"), 0.8))
		var sign_lbl := Label3D.new()
		sign_lbl.text = "COASTAL COACH · ISLA LIBRE"
		sign_lbl.position = Vector3(0, 2.45, 0.08)
		sign_lbl.font_size = 28
		sign_lbl.pixel_size = 0.006
		sign_lbl.modulate = Color("#f6eedb")
		sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		stop.add_child(sign_lbl)
		player.call("register_interactable", stop)


func _spawn_story_actor(actor_id: String, glb: String, pos: Vector3, rot_y: float) -> void:
	if use_modular_cast:
		match actor_id:
			"char_taxi_driver": glb = "res://assets/kits/cast/solis_hector.glb"
			"char_security_01": glb = "res://assets/kits/cast/solis_security.glb"
			"char_elena": glb = "res://assets/kits/cast/solis_elena.glb"
			"char_wilhelm_memory": glb = "res://assets/kits/cast/wilhelm_field.glb"
			"char_memory_01": glb = "res://assets/kits/cast/solis_memory_field.glb"
	var rig := Node3D.new()
	rig.name = actor_id
	rig.set_script(CharacterRigScript)
	rig.set("character_id", actor_id)
	rig.set("model_path", glb)
	rig.position = pos
	rig.rotation_degrees.y = rot_y
	add_child(rig)


func _spawn_ambient_npc(npc_id: String, dname: String, pool_id: String, verb: String, glb: String, pos: Vector3, rot_y: float) -> void:
	if GameState.get_flag("lost_"+npc_id):
		return
	var npc := Node3D.new()
	npc.name = npc_id
	npc.set_script(AmbientNPCScript)
	npc.set("npc_id", npc_id)
	npc.set("is_essential_mission_npc",npc_id in ["npc_dona_rosa","npc_tomas"])
	npc.set("display_name", dname)
	npc.set("ambient_pool_id", pool_id)
	npc.set("interaction_verb", verb)
	npc.position = pos
	add_child(npc)

	var rig := Node3D.new()
	rig.set_script(CharacterRigScript)
	rig.set("character_id", npc_id)
	rig.set("model_path", glb)
	rig.rotation_degrees.y = rot_y
	npc.add_child(rig)
	npc.set("rig", rig)
	var routes := {"npc_neighbor_01": Vector3(0,0,3.5), "npc_fisherman": Vector3(0,0,-4.0), "npc_tomas": Vector3(0.7,0,0), "npc_dona_rosa": Vector3(-0.6,0,0)}
	npc.start_day(player,routes.get(npc_id,Vector3(0.6,0,0)))
	player.call("register_interactable", npc)


func navigation_goal() -> Dictionary:
	if not chapter_goal.is_empty():
		return chapter_goal
	if arrival_target.is_finite():
		return {"point": arrival_target, "label": "Taxi pickup"}
	if MissionManager.current_phase != MissionManager.Phase.GAMEPLAY:
		return {}
	match MissionManager.current_checkpoint:
		"gameplay_neighborhood":
			if mateo_car.is_occupied:
				return {"point": VIEWPOINT, "label": "Scenic viewpoint"}
			return {"point": mateo_car.global_position, "label": "Mateo’s sedan"}
		"m02_inspect_truck", "m02_install_parts":
			return {"point": _truck_station.global_position, "label": "Truck bay"}
		"m02_collect_parts":
			return {"point": _parts_station.global_position, "label": "Market crate"}
	return {}

func _spawn_training_fleet() -> void:
	var fleet := preload("res://scripts/world/training_fleet.gd")
	var ids := ["Cop","SportsCar","SUV","NormalCar2","Taxi"]
	for i in ids.size():
		fleet.car(self,player,ids[i],Vector3(26+i*3.4,.40,159))
	fleet.target(self,player,"bag","Heavy Bag",Vector3(27,.04,145))
	fleet.target(self,player,"partner","Sparring Partner Carlos",Vector3(31,.04,145))
	fleet.gazebo(self,Vector3(20,0,188))


func _spawn_bloodshot_studio_props() -> void:
	var vessel_path := "res://assets/bloodshot_generated/solis_ceramic_vessel.glb"
	if ResourceLoader.exists(vessel_path):
		var vessel_res := load(vessel_path) as PackedScene
		if vessel_res:
			for v_pos in [Vector3(10.5, 0.06, 51.0), Vector3(10.5, 0.06, 58.0)]:
				var holder := StaticBody3D.new()
				holder.name = "BloodshotCeramicVessel"
				holder.position = v_pos
				holder.collision_layer = 1
				holder.collision_mask = 1 | 2 | 4 | 8
				var cs := CollisionShape3D.new()
				var cyl := CylinderShape3D.new()
				cyl.radius = 0.24
				cyl.height = 0.62
				cs.shape = cyl
				cs.position = Vector3(0.0, 0.31, 0.0)
				holder.add_child(cs)
				var vis := vessel_res.instantiate()
				holder.add_child(vis)
				add_child(holder)

	var bollard_path := "res://assets/bloodshot_generated/solis_harbor_bollard.glb"
	if ResourceLoader.exists(bollard_path):
		var bollard_res := load(bollard_path) as PackedScene
		if bollard_res:
			for b_z in [40.0, 75.0, 110.0, 145.0]:
				var bollard := StaticBody3D.new()
				bollard.name = "BloodshotHarborBollard_%d" % int(b_z)
				bollard.position = Vector3(-19.5, 0.02, b_z)
				bollard.collision_layer = 1
				bollard.collision_mask = 1 | 2 | 4 | 8
				var cs := CollisionShape3D.new()
				var cyl := CylinderShape3D.new()
				cyl.radius = 0.22
				cyl.height = 0.82
				cs.shape = cyl
				cs.position = Vector3(0.0, 0.41, 0.0)
				bollard.add_child(cs)
				var vis := bollard_res.instantiate()
				bollard.add_child(vis)
				add_child(bollard)

	# Physically pushable 1976 wooden crates near Wilhelm's driveway for Newtonian contact
	for i in 2:
		var crate := RigidBody3D.new()
		crate.name = "DrivewayCrate_%d" % (i + 1)
		crate.set_script(MovablePropScript)
		crate.set("prop_name", "1976 Supply Crate")
		crate.set("crate_visual", true)
		crate.set("prop_mass_kg", 14.0)
		crate.position = Vector3(12.6 + i * 0.82, 0.32, 22.8)
		add_child(crate)


## Only visible, nearby civilians with a clear line to the incident witness it.
## Direct participants are recorded separately by MoralityManager.
func community_witnesses(at: Vector3, target_id: String) -> Dictionary:
	var witnesses: Array = []
	if not is_inside_tree():
		return {"witnesses":witnesses,"allow_rumour":false}
	var origin := at + Vector3.UP * 1.35
	for npc in get_children():
		if not npc.has_method("attempt_offensive_combat") or not npc.is_visible_in_tree():
			continue
		var id := str(npc.npc_id)
		if id == target_id or npc.global_position.distance_to(at) > 10.0:
			continue
		var query := PhysicsRayQueryParameters3D.create(origin,npc.global_position + Vector3.UP * 1.35,1 | 4 | 16)
		if is_instance_valid(player):
			query.exclude = [player.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			witnesses.append(id)
	return {"witnesses":witnesses,"allow_rumour":false}


# Two road approaches in the authored town. These are presentation vehicles,
# kept separate from the player's fleet and never registered as drivable.
var response: Node3D

func dispatch_aid(site: Vector3) -> void:
	if is_instance_valid(response) or CinematicDirector.is_previewing():
		return
	response = Node3D.new()
	response.name = "RoadsideAid"
	add_child(response)
	var along := Vector3.RIGHT if site.z < 60 else Vector3.BACK
	var stop := Vector3(site.x,0.05,25.5) if site.z < 60 else Vector3(3.8,0.05,site.z)
	for i in 2:
		var end := stop - along*6*i
		var start := end-along*23
		var model := "Cop" if i else "SUV"
		var unit := street_car(response,"res://assets/kits/vehicles/"+model+".glb",start,90 if along == Vector3.RIGHT else 0)
		unit.name = "Patrol" if i else "MedicalTransport"
		if i == 0:
			_add_static_box(unit,Vector3(0,1.84,0),Vector3(0.68,0.12,0.18),_make_mat(Color("a31a13")),false)
			for side in [-1,1]:
				var mark := Label3D.new()
				mark.text = "AMBULANCIA"
				mark.font_size = 50
				mark.pixel_size = 0.004
				mark.rotation.y = side*PI/2
				mark.position = Vector3(side*1.02,0.86,0)
				unit.add_child(mark)
		unit.hide()
		var t := unit.create_tween()
		t.tween_interval(0.1+3.5*i)
		t.tween_callback(unit.show)
		t.tween_method(_approach.bind(unit,start,along),0.0,23.0,3.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	response.create_tween().tween_interval(35).finished.connect(response.queue_free)


func _approach(distance: float, unit: Node3D, start: Vector3, along: Vector3) -> void:
	unit.global_position = start+along*distance
	unit.roll(distance)
