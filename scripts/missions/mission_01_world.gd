extends Node3D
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

var player: CharacterBody3D = null
var wilhelm_rig: Node3D = null
var mateo_companion: Node3D = null
var mateo_car: VehicleBody3D = null
var hud_ref: Node = null
var _epilogue_triggered: bool = false
var _truck_station: Node3D = null
var _parts_station: Node3D = null
var _m02_stage: int = 0 # 0=inspect, 1=get_parts, 2=install_parts, 3=done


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


func bind_hud(hud: Node) -> void:
	hud_ref = hud
	if player and hud_ref and hud_ref.has_method("show_interaction_prompt"):
		player.interaction_prompt_changed.connect(func(txt: String) -> void:
			hud_ref.call("show_interaction_prompt", txt)
		)


func begin_interactive_gameplay() -> void:
	_epilogue_triggered = false
	if _truck_station:
		_truck_station.set("active", false)
	if _parts_station:
		_parts_station.set("active", false)
	if player and wilhelm_rig:
		player.global_position = Vector3(9.4, 0.05, 22.0)
		wilhelm_rig.position = Vector3.ZERO
		wilhelm_rig.rotation = Vector3.ZERO
		player.visible = true
		player.call("activate_camera")
	if mateo_companion:
		mateo_companion.global_position = Vector3(11.0, 0.0, 22.5)
		mateo_companion.visible = true
		mateo_companion.set("active_following", true)


func begin_mission_02_gameplay() -> void:
	_m02_stage = 0
	if player and wilhelm_rig:
		player.global_position = Vector3(10.8, 0.05, 144.2)
		wilhelm_rig.position = Vector3.ZERO
		wilhelm_rig.rotation = Vector3.ZERO
		player.visible = true
		player.call("activate_camera")
	if mateo_companion:
		mateo_companion.global_position = Vector3(14.2, 0.0, 146.5)
		mateo_companion.visible = true
		mateo_companion.set("active_following", false)
	if mateo_car:
		mateo_car.global_position = Vector3(5.8, 0.1, 141.0)
		mateo_car.rotation_degrees.y = 0.0
	if _truck_station:
		_truck_station.set("prompt_text", "[E] Inspect 1972 Delivery Truck")
		_truck_station.set("active", true)
	if _parts_station:
		_parts_station.set("active", false)


func _on_workshop_station_interacted(station_id: String) -> void:
	if MissionManager.active_mission_id != "mission_02":
		return
	if station_id == "truck_bay" and _m02_stage == 0:
		_m02_stage = 1
		_truck_station.set("active", false)
		_parts_station.set("active", true)
		MissionManager.set_objective("Drive Mateo's sedan to Puerto Solís Market & collect the Spare Parts Crate [E]")
		if hud_ref and hud_ref.has_method("show_ambient_exchange"):
			hud_ref.call("show_ambient_exchange", "Diagnosis: Frayed alternator belt, split radiator hose, fouled spark plugs.", "I'll drive into town and pick up the parts crate by Doña Rosa's stand.")
	elif station_id == "parts_crate" and _m02_stage == 1:
		_m02_stage = 2
		_parts_station.set("active", false)
		_truck_station.set("prompt_text", "[E] Install Spare Parts & Start 1972 Delivery Truck")
		_truck_station.set("active", true)
		AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav", false, -6.0)
		MissionManager.set_objective("Return to Warsaw Motor Works and install the parts on the 1972 truck [E]")
		if hud_ref and hud_ref.has_method("show_ambient_exchange"):
			hud_ref.call("show_ambient_exchange", "Spare Parts Crate collected (belt, hose, plugs).", "Everything's here. Back to the workshop.")
	elif station_id == "truck_bay" and _m02_stage == 2:
		_m02_stage = 3
		_truck_station.set("active", false)
		MissionManager.set_phase(MissionManager.Phase.EPILOGUE)
		CinematicDirector.play_sequence_from_file("res://data/cinematics/mission_02/epilogue.json")


func activate_gameplay_camera() -> void:
	if player:
		player.call("activate_camera")


func restore_world_state(world_data: Dictionary) -> void:
	if world_data.get("checkpoint", "") == "gameplay_neighborhood":
		begin_interactive_gameplay()


func _process(_delta: float) -> void:
	if hud_ref and mateo_car and hud_ref.has_method("set_vehicle_camera_hud"):
		hud_ref.call(
			"set_vehicle_camera_hud",
			int(mateo_car.get("camera_mode")) == 1,
			mateo_car.call("get_speed_kmh"),
			str(mateo_car.get("current_gear")),
			float(mateo_car.get("damage_pct"))
		)

	if MissionManager.active_mission_id != "mission_01" or MissionManager.current_phase != MissionManager.Phase.GAMEPLAY or _epilogue_triggered:
		return
	var active_pos := Vector3.ZERO
	if GameState.player_mode == GameState.PlayerMode.IN_VEHICLE and mateo_car:
		active_pos = mateo_car.global_position
	elif player:
		active_pos = player.global_position

	# Trigger Epilogue upon reaching Scenic Viewpoint (z >= 216)
	if active_pos.distance_to(Vector3(0.0, 0.0, 222.0)) < 14.0:
		_epilogue_triggered = true
		if mateo_car and mateo_car.get("is_occupied"):
			mateo_car.call("exit_vehicle")
		if mateo_companion:
			mateo_companion.set("active_following", false)
		MissionManager.set_phase(MissionManager.Phase.EPILOGUE)
		CinematicDirector.play_sequence_from_file("res://data/cinematics/mission_01/epilogue.json")


func _make_mat(color: Color, roughness: float = 0.8, metallic: float = 0.0, pbr_slot: String = "", uv_scale: float = 0.35) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if not pbr_slot.is_empty():
		var base := "res://assets/textures/pbr/%s/" % pbr_slot
		if ResourceLoader.exists(base + "albedo.jpg"):
			m.albedo_texture = load(base + "albedo.jpg")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
		if ResourceLoader.exists(base + "normal.jpg"):
			m.normal_enabled = true
			m.normal_texture = load(base + "normal.jpg")
			m.normal_scale = 0.65
		if ResourceLoader.exists(base + "roughness.jpg"):
			m.roughness_texture = load(base + "roughness.jpg")
	return m


func _add_static_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, with_collision: bool = true, surface_type: String = "concrete") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if with_collision:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1 # Layer 1: StaticEnvironment
		sb.set_meta("surface_type", surface_type)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = sz
		cs.shape = shape
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _add_prop(parent: Node3D, glb_path: String, pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> void:
	if not ResourceLoader.exists(glb_path):
		return
	var packed: PackedScene = load(glb_path)
	if not packed:
		return
	var inst: Node3D = packed.instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = Vector3.ONE * scale_f
	parent.add_child(inst)


func _build_terrain_and_ocean() -> void:
	var mat_sand := _make_mat(Color(0.88, 0.84, 0.72), 0.92, 0.0, "coastal_sand", 0.12)
	var mat_asphalt := _make_mat(Color(0.42, 0.43, 0.45), 0.88, 0.0, "coastal_asphalt", 0.16)
	var mat_ocean := _make_mat(Color(0.08, 0.44, 0.58), 0.16, 0.1)

	# Main coastal ground plane (sand surface)
	_add_static_box(self, Vector3(25.0, -0.5, 100.0), Vector3(170.0, 1.0, 320.0), mat_sand, true, "sand")
	# Turquoise ocean along western coastline
	_add_static_box(self, Vector3(-130.0, -1.2, 110.0), Vector3(180.0, 0.8, 420.0), mat_ocean, false, "puddle")
	# Main Avenue & Scenic Coastal Highway asphalt
	_add_static_box(self, Vector3(0.0, 0.02, 115.0), Vector3(11.0, 0.06, 240.0), mat_asphalt, true, "dry_asphalt")
	# Cross street (Calle de las Palmas)
	_add_static_box(self, Vector3(22.0, 0.02, 26.0), Vector3(54.0, 0.06, 10.0), mat_asphalt, true, "dry_asphalt")


func _build_coastal_terminal() -> void:
	var root := Node3D.new()
	root.name = "CoastalTerminal"
	add_child(root)
	var mat_stucco := _make_mat(Color(0.92, 0.87, 0.76), 0.85)
	var mat_wood := _make_mat(Color(0.45, 0.29, 0.16), 0.75)

	# Slatted arrival pavilion roof & pillars
	_add_static_box(root, Vector3(0.0, 3.6, -2.5), Vector3(14.0, 0.35, 6.0), mat_wood)
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_add_static_box(root, Vector3(x, 1.8, -4.8), Vector3(0.45, 3.6, 0.45), mat_stucco)
	_add_prop(root, "res://assets/props/palm_tree.glb", Vector3(-8.5, 0.0, 2.0), 25.0)
	_add_prop(root, "res://assets/props/palm_tree.glb", Vector3(8.5, 0.0, -3.0), 140.0)
	_add_prop(root, "res://assets/vehicles/hector_taxi_1974.glb", Vector3(4.5, 0.0, 1.0), -110.0)


func _build_wilhelm_house() -> void:
	var root := Node3D.new()
	root.name = "WilhelmHouse"
	add_child(root)
	var mat_wall := _make_mat(Color(0.92, 0.85, 0.74), 0.85, 0.0, "stucco_wall", 0.35)
	var mat_floor := _make_mat(Color(0.68, 0.48, 0.34), 0.72, 0.0, "wood_planks", 0.45)
	var mat_roof := _make_mat(Color(0.66, 0.30, 0.20), 0.82)
	var mat_wood := _make_mat(Color(0.38, 0.24, 0.14), 0.65)
	var mat_sofa := _make_mat(Color(0.32, 0.44, 0.38), 0.85)
	var mat_counter := _make_mat(Color(0.84, 0.80, 0.72), 0.55)

	# Expanded 3-room 1976 coastal bungalow: Bedroom (East) + Living Room (Center) + Kitchen (West)
	_add_static_box(root, Vector3(35.0, 0.05, 0.0), Vector3(13.0, 0.1, 8.5), mat_floor, true, "concrete")
	_add_static_box(root, Vector3(35.0, 1.75, -4.2), Vector3(13.0, 3.5, 0.25), mat_wall) # Back wall
	_add_static_box(root, Vector3(28.5, 1.75, 0.0), Vector3(0.25, 3.5, 8.5), mat_wall) # West wall
	_add_static_box(root, Vector3(41.5, 1.75, 0.0), Vector3(0.25, 3.5, 8.5), mat_wall) # East wall
	_add_static_box(root, Vector3(35.0, 3.6, 0.0), Vector3(13.8, 0.3, 9.2), mat_roof)

	# Interior room dividers (with wide walkable doorways)
	_add_static_box(root, Vector3(37.6, 1.75, -2.2), Vector3(0.18, 3.4, 4.0), mat_wall) # Bedroom divider
	_add_static_box(root, Vector3(32.0, 1.75, -2.2), Vector3(0.18, 3.4, 4.0), mat_wall) # Kitchen divider

	# BEDROOM: Iron bed, desk, rotary phone, transistor radio
	_add_prop(root, "res://assets/props/bed_iron_1976.glb", Vector3(39.4, 0.1, -1.6), 90.0)
	_add_static_box(root, Vector3(35.2, 0.45, -3.2), Vector3(1.5, 0.8, 0.75), mat_wood)
	_add_prop(root, "res://assets/props/rotary_phone.glb", Vector3(34.8, 0.85, -3.2), 15.0)
	_add_prop(root, "res://assets/props/transistor_radio.glb", Vector3(35.6, 0.85, -3.2), -10.0)

	# LIVING ROOM: 1970s sofa, coffee table, bookshelf, warm interior lamp
	_add_static_box(root, Vector3(34.8, 0.42, 1.2), Vector3(2.2, 0.55, 0.88), mat_sofa)
	_add_static_box(root, Vector3(34.8, 0.82, 1.56), Vector3(2.2, 0.55, 0.22), mat_sofa)
	_add_static_box(root, Vector3(34.8, 0.28, -0.1), Vector3(1.3, 0.45, 0.65), mat_wood)
	_add_static_box(root, Vector3(37.2, 1.1, 2.2), Vector3(0.45, 2.0, 1.4), mat_wood)

	# KITCHEN: Countertop, sink, dining table & glass of water
	_add_static_box(root, Vector3(29.8, 0.48, -2.8), Vector3(2.2, 0.9, 0.75), mat_counter)
	_add_static_box(root, Vector3(30.2, 0.42, 1.2), Vector3(1.3, 0.78, 0.9), mat_wood)

	var warm_lamp := OmniLight3D.new()
	warm_lamp.position = Vector3(35.0, 2.9, 0.0)
	warm_lamp.light_color = Color(1.0, 0.86, 0.68)
	warm_lamp.light_energy = 1.1
	warm_lamp.omni_range = 10.0
	root.add_child(warm_lamp)


func _build_memory_realm() -> void:
	var root := Node3D.new()
	root.name = "MemoryRealm"
	add_child(root)
	var mat_ground := _make_mat(Color(0.14, 0.18, 0.15), 0.95)
	var mat_canvas := _make_mat(Color(0.22, 0.26, 0.20), 0.9)
	_add_static_box(root, Vector3(35.0, 0.0, -45.0), Vector3(24.0, 0.1, 24.0), mat_ground)
	_add_static_box(root, Vector3(38.0, 1.4, -49.5), Vector3(4.2, 2.8, 3.2), mat_canvas)


func _build_therapist_clinic() -> void:
	var root := Node3D.new()
	root.name = "TherapistClinic"
	add_child(root)
	var mat_wall := _make_mat(Color(0.88, 0.85, 0.78), 0.8)
	var mat_wood := _make_mat(Color(0.46, 0.32, 0.20), 0.65)
	_add_static_box(root, Vector3(70.0, 0.05, 0.0), Vector3(9.0, 0.1, 8.0), mat_wood)
	_add_static_box(root, Vector3(70.0, 1.7, -4.0), Vector3(9.0, 3.4, 0.25), mat_wall)
	_add_static_box(root, Vector3(65.5, 1.7, 0.0), Vector3(0.25, 3.4, 8.0), mat_wall)
	_add_static_box(root, Vector3(74.5, 1.7, 0.0), Vector3(0.25, 3.4, 8.0), mat_wall)
	_add_static_box(root, Vector3(70.0, 3.5, 0.0), Vector3(9.4, 0.25, 8.4), mat_wall)

	_add_prop(root, "res://assets/props/therapy_armchair.glb", Vector3(69.0, 0.1, 0.6), -135.0)
	_add_prop(root, "res://assets/props/therapy_armchair.glb", Vector3(71.4, 0.1, -0.6), 45.0)


func _build_neighborhood_and_shops() -> void:
	var root := Node3D.new()
	root.name = "Neighborhood"
	add_child(root)
	var mat_pastel_peach := _make_mat(Color(0.92, 0.76, 0.62), 0.84)
	var mat_pastel_mint := _make_mat(Color(0.72, 0.84, 0.78), 0.84)
	var mat_pastel_ochre := _make_mat(Color(0.90, 0.82, 0.56), 0.84)
	var mat_awning := _make_mat(Color(0.76, 0.26, 0.20), 0.85)

	# Neighborhood Market (Doña Rosa)
	_add_static_box(root, Vector3(18.0, 2.2, 36.0), Vector3(9.0, 4.4, 7.0), mat_pastel_ochre)
	_add_static_box(root, Vector3(18.0, 3.0, 31.5), Vector3(8.5, 0.18, 2.4), mat_awning, false)
	_add_prop(root, "res://assets/props/market_crate_mangoes.glb", Vector3(16.0, 0.0, 31.8), 10.0)
	_add_prop(root, "res://assets/props/market_crate_mangoes.glb", Vector3(17.5, 0.0, 31.8), -8.0)

	# Corner Café (Tomás)
	_add_static_box(root, Vector3(31.0, 2.2, 36.0), Vector3(9.0, 4.4, 7.0), mat_pastel_mint)
	_add_prop(root, "res://assets/props/cafe_table_set.glb", Vector3(29.0, 0.0, 31.4), 0.0)
	_add_prop(root, "res://assets/props/cafe_table_set.glb", Vector3(32.5, 0.0, 31.4), 35.0)

	# Residential pastel bungalows
	_add_static_box(root, Vector3(16.0, 2.0, 15.0), Vector3(8.5, 4.0, 7.0), mat_pastel_peach)
	_add_static_box(root, Vector3(30.0, 2.0, 15.0), Vector3(8.5, 4.0, 7.0), mat_pastel_ochre)

	# Palms & 1976 street lamps along Calle de las Palmas
	for px in [8.0, 22.0, 36.0]:
		_add_prop(root, "res://assets/props/palm_tree.glb", Vector3(px, 0.0, 19.5), px * 11.0)
		_add_prop(root, "res://assets/props/street_lamp_1976.glb", Vector3(px + 2.5, 0.0, 31.0), 180.0)


func _build_coastal_highway_and_warsaw() -> void:
	var root := Node3D.new()
	root.name = "CoastalHighway"
	add_child(root)
	var mat_stone := _make_mat(Color(0.82, 0.79, 0.72), 0.9, 0.0, "stucco_wall", 0.3)
	var mat_cinder := _make_mat(Color(0.76, 0.78, 0.76), 0.92, 0.0, "workshop_concrete", 0.28)
	var mat_floor := _make_mat(Color(0.55, 0.57, 0.56), 0.88, 0.0, "workshop_concrete", 0.25)
	var mat_rust := _make_mat(Color(0.54, 0.30, 0.20), 0.85)

	# Low coastal stone guardrail along west edge of highway
	for z in range(42, 220, 14):
		_add_static_box(root, Vector3(-6.2, 0.55, float(z)), Vector3(0.6, 1.1, 12.0), mat_stone)
		if z % 28 == 0:
			_add_prop(root, "res://assets/props/palm_tree.glb", Vector3(8.0, 0.0, float(z)), float(z))

	# Enterable, furnished Warsaw Motor Works Garage (open front bays facing coastal highway)
	_add_static_box(root, Vector3(18.0, 0.06, 145.0), Vector3(13.0, 0.12, 10.0), mat_floor)
	_add_static_box(root, Vector3(24.4, 2.6, 145.0), Vector3(0.3, 5.2, 10.0), mat_cinder) # back wall
	_add_static_box(root, Vector3(18.0, 2.6, 140.1), Vector3(13.0, 5.2, 0.3), mat_cinder) # north wall
	_add_static_box(root, Vector3(18.0, 2.6, 149.9), Vector3(13.0, 5.2, 0.3), mat_cinder) # south wall
	_add_static_box(root, Vector3(18.0, 5.3, 145.0), Vector3(14.0, 0.35, 11.0), mat_rust) # roof

	# Workshop interior equipment: hydraulic lift, workbench + toolbox, 1972 delivery truck
	_add_prop(root, "res://assets/props/hydraulic_lift.glb", Vector3(17.5, 0.12, 142.8), 90.0)
	_add_prop(root, "res://assets/props/mechanic_workbench.glb", Vector3(23.0, 0.12, 145.0), -90.0)
	_add_prop(root, "res://assets/vehicles/delivery_truck_1972.glb", Vector3(16.8, 0.12, 146.8), -90.0)
	_add_prop(root, "res://assets/props/spare_parts_crate.glb", Vector3(19.6, 0.0, 31.8), 15.0)

	# 3D Signboard: WARSAW MOTOR WORKS
	var sign_lbl := Label3D.new()
	sign_lbl.text = "WARSAW MOTOR WORKS"
	sign_lbl.font_size = 72
	sign_lbl.modulate = Color(0.95, 0.88, 0.72)
	sign_lbl.position = Vector3(11.3, 4.5, 145.0)
	sign_lbl.rotation_degrees.y = -90.0
	root.add_child(sign_lbl)


func _build_scenic_viewpoint() -> void:
	var root := Node3D.new()
	root.name = "ScenicViewpoint"
	add_child(root)
	var mat_stone := _make_mat(Color(0.78, 0.75, 0.68), 0.88)
	var mat_pave := _make_mat(Color(0.58, 0.56, 0.52), 0.85)

	_add_static_box(root, Vector3(0.0, 0.04, 224.0), Vector3(18.0, 0.12, 16.0), mat_pave)
	_add_static_box(root, Vector3(0.0, 0.6, 231.5), Vector3(18.0, 1.1, 0.7), mat_stone)
	_add_prop(root, "res://assets/props/palm_tree.glb", Vector3(-7.5, 0.0, 228.0), 40.0)
	_add_prop(root, "res://assets/props/palm_tree.glb", Vector3(7.5, 0.0, 228.0), -60.0)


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
	wilhelm_rig.set("model_path", "res://assets/characters/char_wilhelm.glb")
	player.call("attach_rig", wilhelm_rig)

	# 2. Mateo Navarro (Companion AI + Rig)
	mateo_companion = Node3D.new()
	mateo_companion.name = "MateoCompanion"
	mateo_companion.set_script(CompanionAIScript)
	mateo_companion.position = Vector3(11.0, 0.0, 22.5)
	add_child(mateo_companion)

	var mateo_rig := Node3D.new()
	mateo_rig.set_script(CharacterRigScript)
	mateo_rig.set("character_id", "char_mateo")
	mateo_rig.set("model_path", "res://assets/characters/char_mateo.glb")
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
	mateo_car.call("attach_model", "res://assets/vehicles/mateo_sedan_1974.glb")
	mateo_car.set("companion_mateo", mateo_companion)
	player.call("register_interactable", mateo_car)

	# 4. Story Cast Actors (Dr. Elena Ruiz, Héctor, Carmen, Memory Figure)
	_spawn_story_actor("char_elena", "res://assets/characters/char_elena.glb", Vector3(71.4, 0.0, -0.6), 45.0)
	_spawn_story_actor("char_taxi_driver", "res://assets/characters/char_taxi_driver.glb", Vector3(1.8, 0.0, 0.2), -45.0)
	_spawn_story_actor("char_receptionist", "res://assets/characters/char_receptionist.glb", Vector3(67.2, 0.0, 2.2), 0.0)
	_spawn_story_actor("char_memory_01", "res://assets/characters/char_memory_01.glb", Vector3(36.5, 0.0, -47.0), 15.0)
	_spawn_story_actor("char_security_01", "res://assets/characters/char_security_01.glb", Vector3(-4.5, 0.0, -1.5), 20.0)

	# 5. Interactive Ambient NPCs (Doña Rosa, Tomás, Neighbors, Mission 02 Fisherman)
	_spawn_ambient_npc("npc_dona_rosa", "Doña Rosa", "market_dona_rosa", "Talk to", "res://assets/characters/char_shopkeeper_market.glb", Vector3(18.0, 0.0, 31.0), 180.0)
	_spawn_ambient_npc("npc_tomas", "Tomás", "cafe_tomas", "Talk to", "res://assets/characters/char_shopkeeper_cafe.glb", Vector3(31.0, 0.0, 31.0), 180.0)
	_spawn_ambient_npc("npc_neighbor_01", "Neighbor", "civilian_greetings", "Greet", "res://assets/characters/char_civilian_01.glb", Vector3(13.0, 0.0, 20.5), 0.0)
	_spawn_ambient_npc("npc_neighbor_02", "Puerto Solís Resident", "civilian_greetings", "Greet", "res://assets/characters/char_civilian_02.glb", Vector3(25.5, 0.0, 21.0), 15.0)
	_spawn_ambient_npc("npc_fisherman", "Harbor Fisherman", "civilian_greetings", "Talk to", "res://assets/characters/char_fisherman.glb", Vector3(11.0, 0.0, 148.5), -65.0)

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
	house_door.set_script(HingedDoorScript)
	house_door.position = Vector3(34.5, 0.05, 3.7)
	add_child(house_door)
	player.call("register_interactable", house_door)

	var rest_bed := Node3D.new()
	rest_bed.set_script(RestStationScript)
	rest_bed.set("recovery_label", "Rest at Home (Restore Health & Stamina)")
	rest_bed.position = Vector3(36.2, 0.5, -0.4)
	add_child(rest_bed)
	player.call("register_interactable", rest_bed)

	for p_pos in [Vector3(14.8, 0.35, 32.0), Vector3(12.6, 0.35, 142.0), Vector3(12.6, 0.35, 148.0)]:
		var crate := RigidBody3D.new()
		crate.set_script(MovablePropScript)
		crate.position = p_pos
		add_child(crate)


func _spawn_story_actor(actor_id: String, glb: String, pos: Vector3, rot_y: float) -> void:
	var rig := Node3D.new()
	rig.name = actor_id
	rig.set_script(CharacterRigScript)
	rig.set("character_id", actor_id)
	rig.set("model_path", glb)
	rig.position = pos
	rig.rotation_degrees.y = rot_y
	add_child(rig)


func _spawn_ambient_npc(npc_id: String, dname: String, pool_id: String, verb: String, glb: String, pos: Vector3, rot_y: float) -> void:
	var npc := Node3D.new()
	npc.name = npc_id
	npc.set_script(AmbientNPCScript)
	npc.set("npc_id", npc_id)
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
	player.call("register_interactable", npc)
