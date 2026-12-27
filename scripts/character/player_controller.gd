extends CharacterBody3D
## Physically grounded third-person & optional first-person locomotion controller for Wilhelm.
## Decouples input, 9.81 m/s^2 physics simulation, animation state, stamina, and camera behavior.

enum LocomotionState { IDLE, CROUCH, WALK, JOG, SPRINT, AIRBORNE, SWIM, LAND_STAGGER }

signal interaction_prompt_changed(text: String)
signal camera_mode_changed(is_first_person: bool)

@export var crouch_speed: float = 0.9
@export var walk_speed: float = 1.5
@export var jog_speed: float = 3.0
@export var sprint_speed: float = 6.0
@export var acceleration: float = 8.5
@export var deceleration: float = 10.5
@export var air_acceleration: float = 2.4
@export var jump_velocity: float = 4.4
@export var rotation_speed: float = 8.0
@export var mouse_sensitivity: float = 0.0026

var rig: Node3D = null
var camera_pivot: Node3D = null
var spring_arm: SpringArm3D = null
var player_camera: Camera3D = null
var fp_camera: Camera3D = null

var locomotion_state: int = LocomotionState.IDLE
var current_surface: String = "dry_asphalt"
var is_crouching: bool = false
var is_walk_toggled: bool = false
var is_first_person: bool = false
var shoulder_side: float = 1.0 # +1 right, -1 left
var collision_history: Array[String] = []

var _yaw: float = 0.0
var _pitch: float = -0.22
var _interactables: Array[Node] = []
var _nearest_interactable: Node = null
var _gravity: float = 9.81
var _step_timer: float = 0.0
var _fall_peak_y: float = 0.0
var _was_on_floor: bool = true
var _stagger_timer: float = 0.0
var _col_shape: CollisionShape3D = null


func _ready() -> void:
	floor_max_angle = deg_to_rad(42.0)
	floor_snap_length = 0.25
	collision_layer = 2 # Layer 2: Characters
	collision_mask = 1 | 2 | 3 | 4 | 5 # Env, Characters, Vehicles, DynamicProps, Doors
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.81))
	_build_camera_rig()
	for child in get_children():
		if child is CollisionShape3D:
			_col_shape = child
			break


func _build_camera_rig() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0.0, 1.58, 0.0)
	add_child(camera_pivot)

	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 3.4
	spring_arm.margin = 0.25
	spring_arm.collision_mask = 1 | 5 # StaticEnv & Doors
	spring_arm.position = Vector3(0.42, 0.0, 0.0)
	camera_pivot.add_child(spring_arm)

	player_camera = Camera3D.new()
	player_camera.fov = 56.0
	spring_arm.add_child(player_camera)

	fp_camera = Camera3D.new()
	fp_camera.position = Vector3(0.0, 0.08, -0.14)
	fp_camera.fov = 68.0
	camera_pivot.add_child(fp_camera)


func attach_rig(character_rig: Node3D) -> void:
	rig = character_rig
	add_child(rig)


func activate_camera() -> void:
	if is_first_person and fp_camera:
		fp_camera.current = true
	elif player_camera:
		player_camera.current = true
	if not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func register_interactable(node: Node) -> void:
	if not _interactables.has(node):
		_interactables.append(node)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return
	if event is InputEventMouseMotion:
		var can_orbit := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if OS.has_feature("web") and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
			can_orbit = true
		if can_orbit:
			_yaw -= event.relative.x * mouse_sensitivity
			_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -0.82, 0.55)
			camera_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	elif event.is_action_pressed("interact") and _nearest_interactable:
		if _nearest_interactable.has_method("interact"):
			_nearest_interactable.call("interact", self)
	elif event.is_action_pressed("crouch"):
		is_crouching = not is_crouching
		_apply_crouch_collider()
	elif event.is_action_pressed("walk_toggle"):
		is_walk_toggled = not is_walk_toggled
	elif event.is_action_pressed("shoulder_switch"):
		shoulder_side = -shoulder_side
	elif event.is_action_pressed("camera_mode"):
		is_first_person = not is_first_person
		if rig:
			rig.visible = not is_first_person
		activate_camera()
		camera_mode_changed.emit(is_first_person)


func _apply_crouch_collider() -> void:
	if _col_shape and _col_shape.shape is CapsuleShape3D:
		var cap: CapsuleShape3D = _col_shape.shape
		cap.height = 1.25 if is_crouching else 1.75
		_col_shape.position.y = 0.63 if is_crouching else 0.88
	if camera_pivot:
		camera_pivot.position.y = 1.15 if is_crouching else 1.58


func _physics_process(delta: float) -> void:
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return

	if _stagger_timer > 0.0:
		_stagger_timer = maxf(0.0, _stagger_timer - delta)

	# Smooth camera shoulder & sprint FOV adjustment
	if spring_arm:
		spring_arm.position.x = lerpf(spring_arm.position.x, 0.42 * shoulder_side, 8.0 * delta)
	if player_camera:
		var target_fov := 62.0 if locomotion_state == LocomotionState.SPRINT else 56.0
		player_camera.fov = lerpf(player_camera.fov, target_fov, 5.0 * delta)

	var in_water := global_position.x < -58.0 and global_position.y < -0.35
	var input_vec := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")
	)
	var cam_basis := Basis(Vector3.UP, _yaw)
	var move_dir := (cam_basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

	var surf := SurfaceRegistry.get_surface(current_surface)
	var friction_mult := float(surf.get("friction", 1.0))
	var mobility_mult := HealthSystem.get_mobility_multiplier()

	# Vertical physics (gravity 9.81 m/s^2 or ocean buoyancy)
	if in_water:
		var depth := -0.35 - global_position.y
		velocity.y += (depth * 14.0 - velocity.y * 3.5) * delta
		HealthSystem.consume_stamina(4.5 * delta)
	elif not is_on_floor():
		if _was_on_floor:
			_fall_peak_y = global_position.y
		else:
			_fall_peak_y = maxf(_fall_peak_y, global_position.y)
		velocity.y -= _gravity * delta
	else:
		if not _was_on_floor:
			var fall_dist := _fall_peak_y - global_position.y
			if fall_dist > 3.5:
				var dmg := clampf((fall_dist - 3.0) * 14.0, 8.0, 55.0)
				HealthSystem.apply_damage(dmg, "fall", Vector3.DOWN)
				_stagger_timer = 0.45
				_record_collision("Hard landing (%.1fm fall, %.0f dmg)" % [fall_dist, dmg])
		velocity.y = 0.0
		if Input.is_action_just_pressed("jump") and not is_crouching and _stagger_timer <= 0.0 and HealthSystem.stamina >= 10.0:
			velocity.y = jump_velocity
			HealthSystem.consume_stamina(10.0)

	_was_on_floor = is_on_floor()

	# Horizontal speed tier selection (no instantaneous max-speed snapping)
	var wants_sprint := Input.is_action_pressed("sprint") and move_dir.length() > 0.1 and not is_crouching and HealthSystem.can_sprint()
	var target_speed := 0.0
	if move_dir.length() > 0.1 and _stagger_timer <= 0.0:
		if in_water:
			target_speed = 2.0
		elif is_crouching:
			target_speed = crouch_speed
		elif wants_sprint:
			target_speed = sprint_speed
			HealthSystem.consume_stamina(14.0 * delta)
		elif is_walk_toggled:
			target_speed = walk_speed
		else:
			target_speed = jog_speed
		target_speed *= mobility_mult
	else:
		HealthSystem.recover_stamina(16.0 if velocity.length() < 0.3 else 9.0, delta)

	if not wants_sprint and not in_water:
		HealthSystem.recover_stamina(12.0 if move_dir.length() < 0.1 else 6.0, delta)

	var desired_vel := move_dir * target_speed
	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	var rate := (acceleration if move_dir.length() > 0.1 else deceleration) * friction_mult
	if not is_on_floor() and not in_water:
		rate = air_acceleration
	horiz_vel = horiz_vel.move_toward(desired_vel, rate * delta)
	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	move_and_slide()
	_inspect_floor_and_collisions()
	_update_locomotion_state_and_rig(delta, horiz_vel, in_water)
	_update_nearest_interactable()


func _inspect_floor_and_collisions() -> void:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if col.get_normal().y > 0.65:
			current_surface = SurfaceRegistry.detect_surface_from_node(collider)
		elif collider is RigidBody3D:
			# Apply realistic push impulse to movable RigidBody3D props without teleporting
			var rb: RigidBody3D = collider
			var push_dir := -col.get_normal()
			push_dir.y = 0.0
			rb.apply_central_impulse(push_dir.normalized() * minf(velocity.length() * 1.4, 8.0))
			_record_collision("Pushed %s" % rb.name)


func _update_locomotion_state_and_rig(delta: float, horiz_vel: Vector3, in_water: bool) -> void:
	var spd := horiz_vel.length()
	if _stagger_timer > 0.0:
		locomotion_state = LocomotionState.LAND_STAGGER
	elif in_water:
		locomotion_state = LocomotionState.SWIM
	elif not is_on_floor():
		locomotion_state = LocomotionState.AIRBORNE
	elif spd < 0.15:
		locomotion_state = LocomotionState.IDLE
	elif is_crouching:
		locomotion_state = LocomotionState.CROUCH
	elif spd < 2.1:
		locomotion_state = LocomotionState.WALK
	elif spd < 4.5:
		locomotion_state = LocomotionState.JOG
	else:
		locomotion_state = LocomotionState.SPRINT

	if rig:
		if spd > 0.18:
			var target_angle := atan2(horiz_vel.x, horiz_vel.z) + PI
			var angle_diff := wrapf(target_angle - rig.rotation.y, -PI, PI)
			rig.rotation.y = lerp_angle(rig.rotation.y, target_angle, rotation_speed * delta)
			# Subtle weight-shift body lean during turns
			rig.rotation.z = lerpf(rig.rotation.z, clampf(angle_diff * 0.12, -0.14, 0.14), 7.0 * delta)
			var anim := "Sprint" if locomotion_state == LocomotionState.SPRINT else "Walk"
			rig.call("play_animation", anim)
		else:
			rig.rotation.z = lerpf(rig.rotation.z, 0.0, 8.0 * delta)
			rig.call("play_animation", "Idle")

	# Surface-aware footsteps synced to speed
	if is_on_floor() and spd > 0.35:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = clampf(0.85 / maxf(spd * 0.45, 0.5), 0.28, 0.65)
			var surf := SurfaceRegistry.get_surface(current_surface)
			AudioManager.play_sfx(str(surf.get("footstep_sfx", "res://assets/audio/sfx/footstep_walk.wav")), false, float(surf.get("footstep_db", -10.0)))


func _record_collision(msg: String) -> void:
	collision_history.append(msg)
	if collision_history.size() > 6:
		collision_history.pop_front()


func get_locomotion_state_name() -> String:
	return LocomotionState.keys()[locomotion_state]


func _update_nearest_interactable() -> void:
	var best: Node = null
	var best_dist := 3.2
	for obj in _interactables:
		if not is_instance_valid(obj) or not (obj is Node3D):
			continue
		if obj.has_method("can_interact") and not obj.call("can_interact"):
			continue
		var d := global_position.distance_to(obj.global_position)
		if d < best_dist:
			best_dist = d
			best = obj

	if best != _nearest_interactable:
		_nearest_interactable = best
		if best and best.has_method("get_interaction_prompt"):
			interaction_prompt_changed.emit(str(best.call("get_interaction_prompt")))
		else:
			interaction_prompt_changed.emit("")
