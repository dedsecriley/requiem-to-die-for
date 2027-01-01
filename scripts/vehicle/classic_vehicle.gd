extends VehicleBody3D
## Physically grounded 1974 Mateo's Classic Coastal Sedan using VehicleBody3D + 4x VehicleWheel3D.
## Features progressive engine torque, speed-sensitive steering, 8 road surfaces, staged damage,
## 5 switchable cameras (including 1970s analog cockpit), headlights, wipers, and obstacle-checked exit.

enum CameraMode { CHASE, COCKPIT, HOOD, REAR, PASSENGER }

## Godot's VehicleBody3D pushes along local +Z for positive engine_force, but this sedan's
## model, steered wheels, headlights and cameras all treat local -Z as the front.
const Water := preload("res://scripts/world/water_volume.gd")
const Displacement := preload("res://scripts/world/displacement.gd")
const KEEL: Array[Vector3] = [Vector3(-.73,.12,-1.38),Vector3(.73,.12,-1.38),Vector3(-.73,.12,1.38),Vector3(.73,.12,1.38)]
var immersion := 0.0
var flooded := 0.0
var _escape_time := 0.0
var _escape_offset := Vector3.ZERO
const DRIVE_SIGN := -1.0

signal vehicle_entered
signal vehicle_exited
signal camera_mode_changed(mode_name: String, is_cockpit: bool)
signal damage_changed(damage_pct: float)

@export var max_engine_force: float = 2850.0
@export var max_brake_force: float = 55.0
@export var max_steer_angle: float = 0.48
@export var max_speed_kmh: float = 115.0

var vehicle_name := "Mateo’s 1974 Sedan"
var is_fleet := false
var base_grip := 3.2
var model_root: Node3D
const DRIVER_SEAT := Vector3(-.39,-.065,.08)
const DRIVER_DROP := .49
var _cabin: Node3D
var _driver_rig: Node3D
var _rig_home: Transform3D
var _applied_engine := 0.0
var _driver_layer := 2
var _driver_mask := 31
var is_occupied: bool = false
var radio_on: bool = false
var _automatic_lights := false
var headlights_on: bool = false
var wipers_on: bool = false
var camera_mode: int = CameraMode.CHASE
var damage_pct: float = 0.0 # 0 = pristine, 100 = heavily damaged (staged, repairable)
var fuel_level: float = 0.78
var current_gear: String = "N"
var current_surface: String = "dry_asphalt"

var driver_player: CharacterBody3D = null
var companion_mateo: Node3D = null

var _cameras: Dictionary = {}
var _wheels: Array[VehicleWheel3D] = []
var _steering_wheel: Node3D = null
var _speedo_needle: Node3D = null
var _fuel_needle: Node3D = null
var _wiper_l: Node3D = null
var _wiper_r: Node3D = null
var _headlight_l: SpotLight3D = null
var _headlight_r: SpotLight3D = null
var _front_bumper: Node3D = null
var _smoke_particles: GPUParticles3D = null

var _wiper_phase: float = 0.0
var _last_speed_mps: float = 0.0
var _impact_cooldown: float = 0.0


func _ready() -> void:
	mass = 1380.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.32, 0.0)
	continuous_cd = true
	contact_monitor = true
	body_entered.connect(_impact_body)
	max_contacts_reported = 4
	collision_layer = 4 # Layer 3: Vehicles
	collision_mask = 1 | 2 | 4 | 8 | 16
	_build_wheels()
	_build_cameras()
	_build_lights_and_smoke()
	var core := get_node_or_null("/root/EnginePhysicsCore")
	if core:
		core.register_dynamic_body(self, true)
	TimeWeatherManager.weather_changed.connect(_on_weather_changed)


func _impact_body(body: Node) -> void:
	if is_occupied and body.has_method("vehicle_impact"):
		body.vehicle_impact(_last_speed_mps)


func _charge_damage(damage: float) -> int:
	if not is_occupied or GameState.player_mode != GameState.PlayerMode.IN_VEHICLE or damage <= 0:
		return 0
	var balance := maxi(0,int(GameState.business_state.get("cash",0)))
	var fee := mini(balance,ceili(damage/3.0))
	if fee > 0:
		GameState.business_state.cash = balance - fee
		GameState.set_flag("last_collision_fee",fee)
		DialogueManager.subtitle_shown.emit("", "Bodywork  −$%d" % fee, 2.0)
	return fee


func _build_wheels() -> void:
	var wheel_specs := [
		{"name": "Wheel_FL", "pos": Vector3(-0.88, 0.38, -1.36), "steer": true, "drive": false},
		{"name": "Wheel_FR", "pos": Vector3(0.88, 0.38, -1.36), "steer": true, "drive": false},
		{"name": "Wheel_RL", "pos": Vector3(-0.88, 0.38, 1.36), "steer": false, "drive": true},
		{"name": "Wheel_RR", "pos": Vector3(0.88, 0.38, 1.36), "steer": false, "drive": true},
	]
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.08, 0.08, 0.09)
	tire_mat.roughness = 0.85

	for spec in wheel_specs:
		var w := VehicleWheel3D.new()
		w.name = spec["name"]
		w.position = spec["pos"]
		w.use_as_steering = spec["steer"]
		w.use_as_traction = spec["drive"]
		w.wheel_radius = 0.36
		w.wheel_rest_length = 0.22
		w.suspension_travel = 0.28
		w.suspension_stiffness = 42.0
		w.damping_compression = 2.15
		w.damping_relaxation = 2.65
		w.wheel_friction_slip = 3.2
		w.wheel_roll_influence = 0.12

		var mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.35
		cyl.bottom_radius = 0.35
		cyl.height = 0.22
		mesh.mesh = cyl
		mesh.rotation_degrees.z = 90.0
		mesh.material_override = tire_mat
		w.add_child(mesh)

		add_child(w)
		_wheels.append(w)


func _build_cameras() -> void:
	var specs := {
		CameraMode.CHASE: {"pos": Vector3(0.0, 2.55, 5.8), "rot": Vector3(-13.0, 0.0, 0.0), "fov": 60.0},
		CameraMode.COCKPIT: {"pos": Vector3(0.40, 1.30, 0.08), "rot": Vector3(-8.0, 0.0, 0.0), "fov": 68.0},
		CameraMode.HOOD: {"pos": Vector3(0.0, 1.35, -1.05), "rot": Vector3(-5.0, 0.0, 0.0), "fov": 64.0},
		CameraMode.REAR: {"pos": Vector3(0.0, 2.2, -5.4), "rot": Vector3(-10.0, 180.0, 0.0), "fov": 60.0},
		CameraMode.PASSENGER: {"pos": Vector3(0.40, 1.24, 0.02), "rot": Vector3(-4.0, 8.0, 0.0), "fov": 68.0},
	}
	for mode in specs.keys():
		var c := Camera3D.new()
		c.position = specs[mode]["pos"]
		c.rotation_degrees = specs[mode]["rot"]
		c.fov = specs[mode]["fov"]
		add_child(c)
		_cameras[mode] = c


func _build_lights_and_smoke() -> void:
	for sx in [-0.66, 0.66]:
		var sl := SpotLight3D.new()
		sl.position = Vector3(sx, 0.78, -2.35)
		sl.light_color = Color(1.0, 0.94, 0.78)
		sl.light_energy = 4.5
		sl.spot_range = 32.0
		sl.spot_angle = 32.0
		sl.visible = false
		add_child(sl)
		if sx < 0:
			_headlight_l = sl
		else:
			_headlight_r = sl

	_smoke_particles = GPUParticles3D.new()
	_smoke_particles.position = Vector3(0.0, 1.05, -1.75)
	_smoke_particles.emitting = false
	_smoke_particles.amount = 16
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, 0.4, 0)
	_smoke_particles.process_material = pm
	add_child(_smoke_particles)


func _fit_period_wheel(wheel: VehicleWheel3D, radius: float) -> void:
	var visual := wheel.get_node_or_null("PeriodWheel") as Node3D
	if not visual:
		var original := wheel.get_child(0)
		wheel.remove_child(original)
		original.queue_free()
		visual = preload("res://scripts/vehicle/period_car.gd").make_wheel(1 if wheel.position.x>0 else -1)
		visual.name = "PeriodWheel"
		wheel.add_child(visual)
	visual.scale = Vector3.ONE*radius/.36


func attach_model(model_path: String) -> void:
	if not ResourceLoader.exists(model_path):
		return
	var shell := "res://assets/vehicles/coachwork/" + model_path.get_file()
	var upgraded := model_path.begins_with("res://assets/kits/vehicles/") and ResourceLoader.exists(shell)
	var resolved := shell if upgraded else model_path
	var packed: PackedScene = load(resolved)
	if not packed:
		return
	if is_instance_valid(model_root):
		if model_root.scene_file_path == resolved or model_root.scene_file_path == model_path: return
		remove_child(model_root)
		model_root.queue_free()
		_steering_wheel = null
		_speedo_needle = null
		_fuel_needle = null
		_wiper_l = null
		_wiper_r = null
		_front_bumper = null
	var inst: Node3D = packed.instantiate()
	inst.rotation_degrees.y = 180.0
	add_child(inst)
	model_root = inst
	if model_path.begins_with("res://assets/kits/vehicles/"):
		_cabin = preload("res://assets/vehicles/solis_cabin.glb").instantiate()
		add_child(_cabin)
		_index_cockpit_nodes(_cabin)
		_glaze(inst)
		(_cameras[CameraMode.COCKPIT] as Camera3D).position = Vector3(-.39,1.15,.14)
	if model_path.ends_with("NormalCar1.glb"):
		inst.position.y = -0.10
		for wheel in _wheels:
			_fit_period_wheel(wheel,wheel.wheel_radius)
	else:
		_index_cockpit_nodes(inst)


func _glaze(node: Node) -> void:
	if node is MeshInstance3D and node.mesh:
		for i in node.mesh.get_surface_count():
			var mat = node.get_active_material(i)
			if mat is StandardMaterial3D and mat.resource_name.begins_with("Windows"):
				var glass := StandardMaterial3D.new()
				glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				glass.albedo_color = Color(.20,.32,.34,.24)
				glass.roughness = .16
				node.set_surface_override_material(i,glass)
	for child in node.get_children():
		_glaze(child)


func _index_cockpit_nodes(node: Node) -> void:
	if node is Node3D:
		match node.name:
			"SteeringWheel": _steering_wheel = node
			"SpeedometerNeedle": _speedo_needle = node
			"FuelNeedle": _fuel_needle = node
			"Wiper_L": _wiper_l = node
			"Wiper_R": _wiper_r = node
			"FrontBumper": _front_bumper = node
	for child in node.get_children():
		_index_cockpit_nodes(child)


const OPEN_ANGLE := 1.12

func _door(side: float) -> Node3D:
	if not model_root: return null
	return model_root.find_child("DoorLeft" if side < 0 else "DoorRight",true,false) as Node3D


func _door_clear(side: float, actor: CharacterBody3D) -> bool:
	var hinge := _door(side)
	if not hinge: return true
	var grip := hinge.find_child("Grip*",true,false) as Node3D
	var length := (absf(hinge.to_local(grip.global_position).z) * hinge.global_basis.z.length() + .16) if grip else 1.05
	var shape := BoxShape3D.new()
	shape.size = Vector3(.26,.85,length)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.exclude = [get_rid(),actor.get_rid()]
	query.collision_mask = 1|2|4|8|16
	for i in range(1,7):
		var axes := global_basis * Basis(Vector3.UP,side*OPEN_ANGLE*i/6.0)
		query.transform = Transform3D(axes,hinge.global_position + axes*Vector3(0,.47,length*.5))
		if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): return false
	return true


func _swing(tween: Tween, hinge: Node3D, angle: float, seconds: float) -> void:
	tween.tween_property(hinge,"rotation:y",angle,seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


var transitioning := false
var _board_frame := -10

# Interactive entry has a performance. Cinematic restores use interact directly.
func board(actor: CharacterBody3D) -> void:
	if not can_interact(): return
	if not actor.rig or not actor.rig.field_pose:
		interact(actor)
		return
	var local := to_local(actor.global_position)
	var side := -1.0 if local.x<0 else 1.0
	var hinge := _door(side)
	if not _door_clear(side,actor):
		actor.interaction_prompt_changed.emit("Door blocked · Try the other side")
		return
	var grip := hinge.find_child("Grip*",true,false) as Node3D if hinge else null
	var handle_z := to_local(grip.global_position).z if grip else 0.25
	var door := to_global(Vector3(side*1.30,0.12,handle_z + .10))
	door.y = actor.global_position.y
	var start := actor.global_position
	if absf(local.z)>2.5:
		actor.interaction_prompt_changed.emit("Walk around to the front door")
		return
	transitioning = true
	actor.boarding = true
	actor.velocity = Vector3.ZERO
	actor.interaction_prompt_changed.emit("")
	var rig = actor.rig
	var approach := clampf(start.distance_to(door)/1.5,0.18,1.15)
	rig.play_animation("Walk",0.12,clampf(start.distance_to(door)/(approach*1.5),0.5,1.3))
	var pose = rig.field_pose
	var yaw: float = atan2(start.x-door.x,start.z-door.z)
	rig.rotation.y = yaw
	var motion := create_tween()
	motion.tween_property(actor,"global_position",door,approach)
	var inward := global_basis.x*side
	var facing := atan2(inward.x,inward.z)
	motion.tween_property(rig,"rotation:y",lerp_angle(yaw,facing,1),0.18)
	await motion.finished
	if not is_instance_valid(actor): return
	rig.play_animation("Idle")
	pose.gesture = "work"
	if hinge:
		pose.door_handle = hinge.find_child("Grip*",true,false)
		pose.door_hand = ".R" if side < 0 else ".L"
		pose.gesture = "door"
	var dip := create_tween().set_trans(Tween.TRANS_SINE)
	dip.tween_property(pose,"amount",1.0,0.22)
	dip.tween_callback(AudioManager.play_sfx.bind("res://assets/audio/sfx/door_latch.wav",false,-13))
	if hinge:
		_swing(dip,hinge,side*OPEN_ANGLE,.46)
		dip.parallel().tween_property(rig,"global_position",door-global_basis.z*.34+inward*.53,.38)
		dip.parallel().tween_property(pose,"amount",0.0,.25).set_delay(.21)
	dip.tween_property(pose,"crouch",0.82,0.27)
	dip.parallel().tween_property(pose,"stoop",.38,.27)
	dip.parallel().tween_property(rig,"global_position",door-global_basis.z*.42,.27)
	var seat := to_global(DRIVER_SEAT)
	dip.tween_callback(rig.set_seated.bind(true,DRIVER_DROP,.42))
	dip.parallel().tween_property(rig,"rotation:y",lerp_angle(facing,global_rotation.y,1),.42)
	dip.parallel().tween_property(pose,"crouch",0.0,.42)
	dip.parallel().tween_property(pose,"stoop",0.0,.42)
	var near_seat := to_global(Vector3(side*absf(DRIVER_SEAT.x),DRIVER_SEAT.y,DRIVER_SEAT.z))
	dip.parallel().tween_property(rig,"global_position",near_seat,.42)
	if side > 0:
		dip.tween_property(rig,"global_position",seat,.38)
	if hinge:
		_swing(dip,hinge,0.0,.36)
	await dip.finished
	if not is_instance_valid(actor): return
	pose.door_handle = null
	pose.amount = 0
	pose.gesture = ""
	pose.crouch = 0
	rig.position = Vector3.ZERO
	actor.boarding = false
	transitioning = false
	rig.set_seated(false)
	if GameState.player_mode==GameState.PlayerMode.ON_FOOT:
		_board_frame = Engine.get_process_frames()
		interact(actor)

func disembark() -> void:
	if transitioning or not is_occupied or linear_velocity.length()>2.5: return
	var actor = driver_player
	var seated := is_instance_valid(_driver_rig)
	var destination := _find_safe_exit_position()
	if not destination.is_finite(): return
	var exit_side := signf(to_local(destination).x)
	var hinge := _door(exit_side)
	if hinge:
		transitioning = true
		AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-13)
		var opening := create_tween()
		_swing(opening,hinge,exit_side*OPEN_ANGLE,.42)
		await opening.finished
		transitioning = false
		if not is_occupied or not is_instance_valid(actor):
			hinge.rotation.y = 0
			return
	exit_vehicle(exit_side)
	if is_occupied and hinge:
		transitioning = true
		var closing := create_tween()
		_swing(closing,hinge,0.0,.34)
		await closing.finished
		transitioning = false
		return
	if is_occupied or not is_instance_valid(actor) or not actor.rig or not actor.rig.field_pose: return
	transitioning = true
	actor.boarding = true
	actor.velocity = Vector3.ZERO
	var rig = actor.rig
	var pose = rig.field_pose
	var offset: Vector3 = global_position-actor.global_position
	offset.y = 0
	var outward := atan2(offset.x,offset.z)
	rig.rotation.y = global_rotation.y if seated else outward
	var side := signf(to_local(actor.global_position).x)
	var seat := to_global(Vector3(side*0.53,0,-0.22))
	seat.y = actor.global_position.y
	if seated:
		seat = to_global(DRIVER_SEAT)
		rig.set_seated(true,DRIVER_DROP)
	rig.global_position = seat
	pose.crouch = 0.0 if seated else 0.9
	pose.gesture = "work"
	pose.amount = 0.85
	rig.play_animation("Walk")
	var rise := create_tween().set_trans(Tween.TRANS_SINE)
	var threshold := to_global(Vector3(side*1.3,0,.12))
	threshold.y = actor.global_position.y
	if seated:
		if side > 0:
			rise.tween_property(rig,"global_position",to_global(Vector3(-DRIVER_SEAT.x,DRIVER_SEAT.y,DRIVER_SEAT.z)),.38)
		rise.tween_callback(rig.set_seated.bind(false,DRIVER_DROP,.48))
	rise.tween_property(rig,"global_position",threshold,0.48)
	rise.parallel().tween_property(pose,"stoop",.31,.24)
	rise.parallel().tween_property(pose,"stoop",0.0,.24).set_delay(.24)
	rise.parallel().tween_property(rig,"rotation:y",lerp_angle(rig.rotation.y,outward,1),.32)
	rise.parallel().tween_property(pose,"crouch",0.0,0.48)
	rise.parallel().tween_property(pose,"amount",0.0,0.53)
	if hinge:
		var handle := hinge.find_child("Grip*",true,false) as Node3D
		var clear := to_global(Vector3(side*1.88,0,.06))
		if handle:
			clear = handle.global_position + global_basis.x*side*.27 + global_basis.z*.11
		clear.y = threshold.y
		rise.tween_property(rig,"global_position",clear,.34)
		var toward_door := global_basis.x * side
		rise.parallel().tween_property(rig,"rotation:y",lerp_angle(outward,atan2(toward_door.x,toward_door.z),1.0),.34)
		rise.tween_callback(func():
			rig.play_animation("Idle",.12)
			pose.door_handle = hinge.find_child("Grip*",true,false)
			pose.door_hand = ".R" if side < 0 else ".L"
			pose.gesture = "door"
		)
		rise.tween_property(pose,"amount",1.0,.20)
		_swing(rise,hinge,0.0,.39)
		rise.parallel().tween_property(pose,"amount",0.0,.28).set_delay(.11)
		rise.parallel().tween_property(rig,"global_position",clear-global_basis.x*side*.28+global_basis.z*.25,.35)
		rise.tween_callback(AudioManager.play_sfx.bind("res://assets/audio/sfx/sedan_close.wav",false,-5.0))
	rise.tween_property(rig,"position",Vector3.ZERO,0.45)
	await rise.finished
	if not is_instance_valid(actor): return
	pose.door_handle = null
	pose.gesture = ""
	actor.boarding = false
	transitioning = false

func can_interact() -> bool:
	return not transitioning and linear_velocity.length() <= 1.1 and angular_velocity.length() < 0.5 and immersion < .45 and not is_occupied and GameState.player_mode == GameState.PlayerMode.ON_FOOT


func get_interaction_prompt() -> String:
	return "[E] Enter " + vehicle_name


func interact(player: Node3D) -> void:
	if is_occupied or not can_interact() or (is_fleet and get_speed_kmh()>4):
		return
	driver_player = player as CharacterBody3D
	is_occupied = true
	if driver_player:
		if _cabin and driver_player.get("rig") and driver_player.rig.field_pose:
			_driver_rig = driver_player.rig
			_rig_home = _driver_rig.transform
			_driver_rig.reparent(self,false)
			_driver_rig.transform = Transform3D(Basis.IDENTITY,DRIVER_SEAT)
			_driver_rig.play_animation("Idle")
			_driver_rig.set_seated(true,DRIVER_DROP)
			_driver_rig._seat.wheel = _steering_wheel
		driver_player.visible = false
		driver_player.active_vehicle = self
		_driver_layer = driver_player.collision_layer
		_driver_mask = driver_player.collision_mask
		driver_player.collision_layer = 0
		driver_player.collision_mask = 0
		driver_player.velocity = Vector3.ZERO
	if companion_mateo and is_instance_valid(companion_mateo):
		companion_mateo.visible = false
	GameState.set_mode(GameState.PlayerMode.IN_VEHICLE)
	_activate_camera_mode(camera_mode)
	if not is_fleet and MissionManager.active_mission_id == "mission_01":
		MissionManager.set_objective("Follow the coastal highway south to the scenic viewpoint")
	AudioManager.play_sfx("res://assets/audio/sfx/sedan_close.wav", false, -5.0)
	if MissionManager.active_mission_id == "CH01_M04":
		AudioManager.play_ambience("res://assets/audio/ambience/period_engine.wav", -3.0)
	else:
		AudioManager.play_ambience("res://assets/audio/sfx/car_engine_1974.wav", -10.0)
	vehicle_entered.emit()


func exit_vehicle(required_side := 0.0) -> void:
	if not is_occupied:
		return
	if _escape_time > 0.0: return
	if immersion > .34 and is_instance_valid(driver_player):
		var opening := _water_exit()
		if opening.is_finite():
			_escape_offset = opening-global_position-Vector3.UP*.32
			_escape_time = .45
			driver_player.visible = true
		return
	if is_fleet and get_speed_kmh()>5:
		return
	var exit_pos := _find_safe_exit_position(required_side)
	if not exit_pos.is_finite():
		return
	_release_driver(exit_pos,Vector3.ZERO,required_side)


func _release_driver(exit_pos: Vector3, carry: Vector3, required_side := 0.0) -> void:
	is_occupied = false
	engine_force = 0.0
	brake = max_brake_force * 0.6

	if driver_player and is_instance_valid(driver_player):
		if is_instance_valid(_driver_rig):
			_driver_rig._seat.wheel = null
			_driver_rig.set_seated(false)
			_driver_rig.reparent(driver_player,false)
			_driver_rig.transform = _rig_home
			_driver_rig.visible = not driver_player.is_first_person
			_driver_rig = null
		driver_player.global_position = exit_pos
		driver_player.visible = true
		driver_player.active_vehicle = null
		driver_player.collision_layer = _driver_layer
		driver_player.collision_mask = _driver_mask
		driver_player.velocity = carry
		driver_player.call("activate_camera")
	if companion_mateo and is_instance_valid(companion_mateo):
		companion_mateo.global_position = global_position + global_transform.basis.x * 2.2 + Vector3(0, 0.1, 0)
		companion_mateo.visible = true
	GameState.set_mode(GameState.PlayerMode.ON_FOOT)
	if not is_fleet and MissionManager.active_mission_id == "mission_01" and MissionManager.current_phase == MissionManager.Phase.GAMEPLAY:
		MissionManager.set_objective("Return to Mateo’s sedan  ·  [E] Enter")
	camera_mode_changed.emit("ON_FOOT", false)
	if required_side == 0 or not _door(required_side): AudioManager.play_sfx("res://assets/audio/sfx/sedan_close.wav", false, -5.0)
	AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav", -6.0)
	vehicle_exited.emit()


func _water_exit(chosen := Vector3.ZERO) -> Vector3:
	# Sweep an upright character through the opening. Only the occupied
	# hull is ignored en route. The destination must also clear that hull.
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 1.75
	cap.radius = .36
	q.shape = cap
	q.collision_mask = 1|2|4|8|16
	var side := global_basis.x.slide(Vector3.UP).normalized()
	if side.is_zero_approx(): side = Vector3.RIGHT
	var options := [-side,side,Vector3.UP] if chosen.is_zero_approx() else [chosen]
	for dir: Vector3 in options:
		var foot := global_position+dir*2.0+Vector3.UP*.32
		q.exclude = [driver_player.get_rid()]
		q.transform = Transform3D(Basis.IDENTITY,foot+Vector3.UP*.9)
		q.motion = Vector3.ZERO
		if not space.intersect_shape(q,1).is_empty(): continue
		q.exclude = [get_rid(),driver_player.get_rid()]
		q.transform = Transform3D(Basis.IDENTITY,global_position+Vector3.UP*1.22)
		q.motion = dir*2.0
		if space.cast_motion(q)[0] >= 1.0: return foot
	return Vector3.INF


func _water_step(delta: float) -> void:
	if freeze or not get_tree().has_group("water_volumes"): return
	if immersion == 0 and flooded == 0 and _escape_time == 0:
		var nearby := Water.at(get_tree(),global_position)
		if nearby == null or global_position.y-nearby.surface_at(global_position) > 2.5: return
	var old := immersion
	var sealed := lerpf(1.16,.29,flooded)*mass/1000.0
	immersion = Displacement.apply(self,KEEL,1.1,sealed)
	if immersion == 0 and old == 0 and flooded == 0 and _escape_time == 0: return
	if immersion > .35:
		flooded = minf(1.0,flooded+delta*immersion*.21)
	elif immersion < .05:
		flooded = maxf(0.0,flooded-delta*.06)
	if old <= .01 and immersion > .01:
		var impact := maxf(0.0,-linear_velocity.y-7.0)
		if impact > 0:
			apply_vehicle_damage(minf(55,impact*4))
			if is_occupied: HealthSystem.apply_damage(minf(35,impact*2),"water_impact")
	if not is_occupied or not is_instance_valid(driver_player): return
	if old < .55 and immersion >= .55:
		AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav",-9)
	var head := global_position+global_basis.y*1.28
	var water := Water.at(get_tree(),head)
	driver_player.update_breath(delta,water != null and water.surface_at(head)>head.y)
	if _escape_time > 0:
		_escape_time = maxf(0,_escape_time-delta)
		driver_player.global_position = global_position+Vector3.UP*.32+_escape_offset*smoothstep(0,.45,.45-_escape_time)
		if _escape_time <= 0:
			var clear := _water_exit(_escape_offset.normalized())
			if clear.is_finite() and clear.distance_to(driver_player.global_position)<.2:
				_release_driver(clear,linear_velocity)
			else:
				driver_player.visible = false
	else:
		driver_player.global_position = global_position+Vector3.UP*.32


func _find_safe_exit_position(required_side := 0.0) -> Vector3:
	var space := get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = .35
	capsule.height = 1.75
	var exclude: Array[RID] = [get_rid()]
	if is_instance_valid(driver_player): exclude.append(driver_player.get_rid())
	for side: float in [-2.1, 2.1, -3.0, 3.0]:
		if required_side != 0 and required_side != signf(side): continue
		if is_instance_valid(driver_player) and not _door_clear(signf(side),driver_player): continue
		var candidate := global_position + global_basis.x*side
		var floor_ray := PhysicsRayQueryParameters3D.create(candidate+Vector3.UP*1.8,candidate-Vector3.UP*2.3,1,exclude)
		var hit := space.intersect_ray(floor_ray)
		if hit.is_empty() or hit.normal.y < .7 or hit.position.y > global_position.y + 0.4: continue
		var foot: Vector3 = hit.position+Vector3.UP*.04
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = capsule
		q.transform = Transform3D(Basis.IDENTITY,foot+Vector3.UP*.9)
		q.exclude = exclude
		q.collision_mask = 1|2|4|8|16
		if not space.intersect_shape(q,1).is_empty(): continue
		var passage := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.8,foot+Vector3.UP*.8,1|2|4|8|16,exclude)
		if space.intersect_ray(passage).is_empty(): return foot
	return Vector3.INF


func _activate_camera_mode(mode: int) -> void:
	camera_mode = mode
	if is_instance_valid(_driver_rig):
		_driver_rig.visible = mode != CameraMode.COCKPIT
	if _cameras.has(mode):
		(_cameras[mode] as Camera3D).current = true
	camera_mode_changed.emit(CameraMode.keys()[mode], mode == CameraMode.COCKPIT)


func _unhandled_input(event: InputEvent) -> void:
	if transitioning or not is_occupied or GameState.player_mode != GameState.PlayerMode.IN_VEHICLE:
		return
	if event.is_action_pressed("vehicle_exit") or event.is_action_pressed("interact"):
		# Ignore the queued entry press when the same key also means exit.
		if Engine.get_process_frames() <= _board_frame + 1: return
		get_viewport().set_input_as_handled()
		if immersion >= .45:
			exit_vehicle()
		else:
			disembark()
	elif event.is_action_pressed("camera_mode"):
		_activate_camera_mode((camera_mode + 1) % CameraMode.size())
	elif event.is_action_pressed("radio_toggle"):
		var st_name := AudioManager.cycle_radio_station()
		radio_on = AudioManager.current_radio_station != 0
		var scene := get_tree().current_scene
		if scene and scene.get("hud") and scene.hud.has_method("show_morality_notification"):
			scene.hud.show_morality_notification(st_name)
	elif event.is_action_pressed("headlights"):
		headlights_on = not headlights_on
		_update_headlights()
	elif event.is_action_pressed("wipers"):
		wipers_on = not wipers_on


func _on_weather_changed(_w: int, _name: String) -> void:
	wipers_on = TimeWeatherManager.is_wet_weather()


func _sync_visibility_lights() -> void:
	var hour := TimeWeatherManager.time_of_day_hours
	var dim := hour < 6.0 or hour >= 18.0 or TimeWeatherManager.current_weather in [TimeWeatherManager.Weather.FOG,TimeWeatherManager.Weather.STORM]
	var automatic := dim and (is_occupied or linear_velocity.length_squared() > 1.0)
	if automatic != _automatic_lights:
		_automatic_lights = automatic
		_update_headlights()


func _update_headlights() -> void:
	var enabled := headlights_on or _automatic_lights
	if _headlight_l:
		_headlight_l.visible = enabled and damage_pct < 55.0
	if _headlight_r:
		_headlight_r.visible = enabled and damage_pct < 75.0


func apply_vehicle_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	damage_pct = clampf(damage_pct + amount, 0.0, 100.0)
	if _front_bumper and damage_pct >= 35.0:
		_front_bumper.rotation_degrees.z = clampf((damage_pct - 35.0) * 0.12, 0.0, 7.0)
	if _smoke_particles:
		_smoke_particles.emitting = damage_pct >= 65.0
	_update_headlights()
	damage_changed.emit(damage_pct)


func repair_vehicle() -> void:
	damage_pct = 0.0
	if _front_bumper:
		_front_bumper.rotation_degrees.z = 0.0
	if _smoke_particles:
		_smoke_particles.emitting = false
	_update_headlights()
	damage_changed.emit(damage_pct)


func get_speed_kmh() -> float:
	return linear_velocity.length() * 3.6


func get_grounded_wheel_count() -> int:
	var n := 0
	for w in _wheels:
		if w.is_in_contact():
			n += 1
	return n


func _physics_process(delta: float) -> void:
	_sync_visibility_lights()
	_water_step(delta)
	if _impact_cooldown > 0.0:
		_impact_cooldown = maxf(0.0, _impact_cooldown - delta)

	# Detect road surface from wheel contacts & apply dynamic grip
	var grounded := 0
	for w in _wheels:
		if w.is_in_contact():
			grounded += 1
			var body := w.get_contact_body()
			if body:
				current_surface = SurfaceRegistry.detect_surface_from_node(body)
	var surf := SurfaceRegistry.get_surface(current_surface)
	var grip := float(surf.get("grip", 1.0))
	for w in _wheels:
		w.wheel_friction_slip = base_grip * grip
		# Align the rolling visual hub to the actual physics contact normal.
		# VehicleWheel3D's reported hub can include the raycast solver margin.
		if is_fleet and w.get_child_count()>0:
			var wheel_visual: Node3D = w.get_child(0)
			var correction := Vector3.ZERO
			if w.is_in_contact():
				var desired_hub := w.get_contact_point()+w.get_contact_normal()*w.wheel_radius
				correction = w.to_local(desired_hub).limit_length(.085)
			wheel_visual.position = wheel_visual.position.lerp(correction,1.0-exp(-delta*24))

	# Impact detection (staged damage + occupant injury on severe collisions)
	# Vertical suspension travel and landings are not frontal impacts.
	var ground_speed := linear_velocity.slide(Vector3.UP).length()
	var decel_spike := _last_speed_mps - ground_speed
	if decel_spike > 7.5 and _impact_cooldown <= 0.0 and get_contact_count() > 0:
		_impact_cooldown = 0.8
		var dmg := clampf((decel_spike - 6.0) * 5.0, 6.0, 45.0)
		apply_vehicle_damage(dmg)
		_charge_damage(dmg)
		if is_occupied and decel_spike > 11.0:
			HealthSystem.apply_damage(clampf(dmg * 0.6, 5.0, 30.0), "vehicle_collision")
	_last_speed_mps = ground_speed

	if transitioning or not is_occupied or GameState.player_mode != GameState.PlayerMode.IN_VEHICLE:
		engine_force = 0.0
		brake = 12.0
		steering = move_toward(steering, 0.0, 2.5 * delta)
		return

	var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward")
	var steer_in := Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	var hb := Input.is_action_pressed("handbrake")

	# Speed-sensitive steering curve & staged damage steering degradation
	var speed_kmh := get_speed_kmh()
	var speed_factor := clampf(1.0 - (speed_kmh / 145.0), 0.32, 1.0)
	var target_steer := steer_in * max_steer_angle * speed_factor
	if damage_pct > 50.0:
		target_steer += 0.03 * ((damage_pct - 50.0) / 50.0)
	steering = move_toward(steering, target_steer, 2.4 * delta)

	# Engine force degradation with damage; zero acceleration while airborne
	var health_engine_mult := clampf(1.0 - (damage_pct / 160.0), 0.45, 1.0)
	if grounded == 0:
		engine_force = 0.0
		brake = 0.0
	elif hb:
		engine_force = 0.0
		brake = max_brake_force * 1.25 * float(surf.get("braking_mult", 1.0))
	elif throttle > 0.05 and speed_kmh < max_speed_kmh:
		engine_force = DRIVE_SIGN * throttle * max_engine_force * health_engine_mult
		brake = 0.0
		fuel_level = maxf(0.05, fuel_level - delta * 0.0005)
	elif throttle < -0.05:
		var fwd_dot := linear_velocity.dot(-global_transform.basis.z)
		if fwd_dot > 1.5:
			engine_force = 0.0
			brake = absf(throttle) * max_brake_force * float(surf.get("braking_mult", 1.0))
		else:
			engine_force = DRIVE_SIGN * throttle * max_engine_force * 0.55 * health_engine_mult
			brake = 0.0
	else:
		engine_force = 0.0
		brake = 4.0 + float(surf.get("rolling_resistance", 0.015)) * 120.0

	if is_fleet:
		var forward_speed := linear_velocity.dot(-global_basis.z)
		if throttle > .05 and forward_speed < -1.0:
			engine_force = 0
			brake = max_brake_force
		elif throttle < -.05 and forward_speed < -7.0:
			engine_force = 0
			brake = max_brake_force*.35
		elif throttle > .05:
			engine_force *= clampf(1.0-speed_kmh/max_speed_kmh,.12,1.0)

	if is_fleet:
		_applied_engine = move_toward(_applied_engine,engine_force,max_engine_force*delta*2.8)
		engine_force = 0.0 if brake>8.0 or grounded==0 else _applied_engine

	if immersion >= .55 or flooded > .32 or _escape_time > 0:
		engine_force = 0.0
		_applied_engine = 0.0
	else:
		engine_force *= 1.0-smoothstep(.08,.55,immersion)

	# Automatic 4-speed gear readout
	var fwd_speed := linear_velocity.dot(-global_transform.basis.z) * 3.6
	if absf(fwd_speed) < 1.5:
		current_gear = "N"
	elif fwd_speed < -1.5:
		current_gear = "R"
	elif fwd_speed < 28.0:
		current_gear = "1"
	elif fwd_speed < 55.0:
		current_gear = "2"
	elif fwd_speed < 85.0:
		current_gear = "3"
	else:
		current_gear = "4"

	_sync_cockpit_instruments(delta, speed_kmh)


func _sync_cockpit_instruments(delta: float, speed_kmh: float) -> void:
	if _steering_wheel:
		if _cabin:
			_steering_wheel.rotation.z = steering * 2.0
		else:
			_steering_wheel.rotation.y = steering * 4.2
	if _speedo_needle:
		var frac := clampf(speed_kmh / 140.0, 0.0, 1.0)
		_speedo_needle.rotation_degrees.z = lerpf(125.0, -125.0, frac)
	if _fuel_needle:
		_fuel_needle.rotation_degrees.z = lerpf(65.0, -65.0, fuel_level)
	if wipers_on and _wiper_l and _wiper_r:
		_wiper_phase += delta * 4.2
		var ang := sin(_wiper_phase) * 32.0
		_wiper_l.rotation_degrees.z = ang
		_wiper_r.rotation_degrees.z = ang


func apply_vehicle_preset(spec: Dictionary) -> void:
	is_fleet = true
	vehicle_name = str(spec.name)
	mass = float(spec.mass)
	max_engine_force = float(spec.engine_force)
	max_speed_kmh = float(spec.top_speed)
	base_grip = float(spec.grip)
	var radius := float(spec.radius)
	var rest := float(spec.rest_length)
	for w: VehicleWheel3D in _wheels:
		var front := w.use_as_steering
		w.position = Vector3(signf(w.position.x)*float(spec.track), .32, -float(spec.front_axle) if front else float(spec.rear_axle))
		w.use_as_traction = not front or bool(spec.awd)
		w.wheel_radius = radius
		w.wheel_rest_length = rest
		w.suspension_travel = float(spec.travel)
		w.suspension_stiffness = float(spec.stiffness)
		w.damping_compression = 2.0
		w.damping_relaxation = 2.6
		w.suspension_max_force = mass*9.81*.8
		_fit_period_wheel(w,radius)
	if is_instance_valid(model_root):
		model_root.scale = Vector3.ONE*float(spec.model_scale)
		# Match the body wheel arches to the loaded hub centre (not the
		# unloaded spring length), avoiding overlap with the rolling meshes.
		var loaded_compression := .105 if bool(spec.awd) else .072
		model_root.position.y = .32-loaded_compression-radius
		for child: Node in get_children():
			if child is CollisionShape3D and child.shape is BoxShape3D:
				var shape: BoxShape3D = child.shape
				child.position.y = .15 + shape.size.y*.5
