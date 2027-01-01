extends Node
## EnginePhysicsCore — Unified SI-unit physics & momentum framework for Requiem to Die For.
## Enforces 1 unit = 1 meter, 9.81 m/s² gravity, 60 Hz fixed step, Continuous Collision Detection (CCD)
## on fast-moving bodies, event-based impact impulses with cooldowns, and distance-based prop sleeping.

# Exclude sensors and interaction volumes from physical shot queries.
const COVER_MASK := 1 | 4 | 8 | 16
const SHOT_MASK := COVER_MASK | 2
const GRAVITY_MPS2: float = 9.81
const FIXED_PHYSICS_HZ: int = 60
const ACTIVE_PROP_RADIUS_SQ: float = 35.0 * 35.0
const IMPACT_COOLDOWN_SEC: float = 0.28

signal impact_resolved(body_a: Node, body_b: Node, impulse_ns: float, contact_point: Vector3)

var _dynamic_bodies: Array[RigidBody3D] = []
var _impact_cooldowns: Dictionary = {}
var _simulation_time := 0.0
var _sleep_tick: float = 0.0
var total_impulses_resolved: int = 0


func _ready() -> void:
	ProjectSettings.set_setting("physics/3d/default_gravity", GRAVITY_MPS2)
	Engine.physics_ticks_per_second = FIXED_PHYSICS_HZ


func register_dynamic_body(body: RigidBody3D, enable_ccd: bool = true) -> void:
	if not is_instance_valid(body):
		return
	if enable_ccd:
		body.continuous_cd = true
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	if not _dynamic_bodies.has(body):
		_dynamic_bodies.append(body)
		if not body.tree_exiting.is_connected(_on_body_exiting):
			body.tree_exiting.connect(_on_body_exiting.bind(body), CONNECT_ONE_SHOT)


func _on_body_exiting(body: RigidBody3D) -> void:
	_dynamic_bodies.erase(body)


func _exit_tree() -> void:
	_dynamic_bodies.clear()
	_impact_cooldowns.clear()


func compute_impact_impulse(rel_vel: Vector3, mass_a: float, mass_b: float, restitution: float = 0.22) -> float:
	var speed := rel_vel.length()
	if speed <= 0.001:
		return 0.0
	var inv_a := 0.0 if mass_a <= 0.0 else (1.0 / maxf(mass_a, 0.05))
	var inv_b := 0.0 if mass_b <= 0.0 else (1.0 / maxf(mass_b, 0.05))
	var reduced_mass := 1.0 / maxf(inv_a + inv_b, 0.0001)
	return (1.0 + clampf(restitution, 0.0, 0.95)) * reduced_mass * speed


func try_resolve_impact(body_a: Node, body_b: Node, rel_vel: Vector3, mass_a: float, mass_b: float, contact_point: Vector3, restitution: float = 0.22) -> float:
	if not is_instance_valid(body_a) or not is_instance_valid(body_b):
		return 0.0
	var id_a := body_a.get_instance_id()
	var id_b := body_b.get_instance_id()
	var pair_key := "%d:%d" % [mini(id_a, id_b), maxi(id_a, id_b)]
	var now := _simulation_time
	if float(_impact_cooldowns.get(pair_key, -10.0)) + IMPACT_COOLDOWN_SEC > now:
		return 0.0
	_impact_cooldowns[pair_key] = now
	var impulse := compute_impact_impulse(rel_vel, mass_a, mass_b, restitution)
	total_impulses_resolved += 1
	impact_resolved.emit(body_a, body_b, impulse, contact_point)
	return impulse


func _physics_process(delta: float) -> void:
	_simulation_time += delta
	_sleep_tick -= delta
	if _sleep_tick > 0.0:
		return
	_sleep_tick = 0.75
	# Prune stale cooldown entries and manage rigid-body sleep radius around active camera
	var now := _simulation_time
	for k in _impact_cooldowns.keys():
		if float(_impact_cooldowns[k]) + 2.0 < now:
			_impact_cooldowns.erase(k)
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp else null
	if not is_instance_valid(cam):
		return
	var cam_pos := cam.global_position
	var player := get_tree().get_first_node_in_group("physics_player") as Node3D
	for i in range(_dynamic_bodies.size() - 1, -1, -1):
		var b := _dynamic_bodies[i]
		if not is_instance_valid(b):
			_dynamic_bodies.remove_at(i)
			continue
		if b is VehicleBody3D:
			continue
		var dist_sq := b.global_position.distance_squared_to(cam_pos)
		if player and player.global_position.distance_squared_to(b.global_position) <= ACTIVE_PROP_RADIUS_SQ:
			continue
		if dist_sq > ACTIVE_PROP_RADIUS_SQ and not b.sleeping and b.linear_velocity.length_squared() < 0.04 and b.angular_velocity.length_squared() < 0.01:
			b.sleeping = true
