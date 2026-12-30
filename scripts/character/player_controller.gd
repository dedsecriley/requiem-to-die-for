extends CharacterBody3D
## Physically grounded third-person & optional first-person locomotion controller for Wilhelm.
## - Normalized -Z forward alignment (zero moonwalking or sideways gliding)
## - Velocity-synchronized gait animations (Walk, FastWalk, Jog, Sprint, Crouch, Jump/Air/Land)
## - Physically aligned seating/sleeping via InteractionAnchor (zero air-sitting or chair clipping)
## - Fixed-timestep 9.81 m/s^2 gravity, slope/stair handling, stamina, and camera collision avoidance.

enum LocomotionState { IDLE, CROUCH, WALK, JOG, SPRINT, JUMP_TAKEOFF, AIRBORNE, LAND_RECOVER, SWIM, SEATED, SLEEPING }

signal interaction_prompt_changed(text: String)
signal camera_mode_changed(is_first_person: bool)

@export var crouch_speed: float = 0.9
@export var walk_speed: float = 1.5
@export var jog_speed: float = 3.0
@export var sprint_speed: float = 5.8
@export var acceleration: float = 8.5
@export var deceleration: float = 10.5
@export var air_acceleration: float = 2.4
@export var jump_velocity: float = 4.45
@export var rotation_speed: float = 9.5
@export var mouse_sensitivity: float = 0.0026

var rig: Node3D = null
var camera_pivot: Node3D = null
var spring_arm: SpringArm3D = null
var player_camera: Camera3D = null
var fp_camera: Camera3D = null

var community_carrying := false
var locomotion_state: int = LocomotionState.IDLE
var current_surface: String = "dry_asphalt"
var is_crouching: bool = false
var is_walk_toggled: bool = false
var is_first_person: bool = false
var shoulder_side: float = 1.0
var collision_history: Array[String] = []

var _yaw: float = 0.0
var _pitch: float = -0.22
var _interactables: Array[Node] = []
var _nearest_interactable: Node = null
var _active_anchor: Node3D = null
var _gravity: float = 9.81
var boarding := false
var _stride := 0.0
var _shoe := 0
@onready var _footfalls := AudioStreamPlayer.new()
var _fall_peak_y: float = 0.0
var _was_on_floor: bool = true
var _still_time := 0.0
var _observer: Node
var _practice_partner: Node3D
var _beat := 0
var _window := 0.0
var _impact_left := 0.0
var _jump_buffer := 0.0
var _jump_takeoff_timer: float = 0.0
var _land_recover_timer: float = 0.0
var _col_shape: CollisionShape3D = null
var _pending_mouse_capture: bool = false


func _ready() -> void:
	GameState.state_restored.connect(_reset_impact)
	GameState.mode_changed.connect(_reset_impact)
	GameState.state_restored.connect(_end_wait)
	GameState.mode_changed.connect(_end_wait)
	GameState.state_restored.connect(_clear_jump)
	GameState.state_restored.connect(_stop_practice)
	GameState.mode_changed.connect(_stop_practice)
	GameState.mode_changed.connect(_clear_jump)
	_footfalls.max_polyphony = 2
	add_child(_footfalls)
	floor_max_angle = deg_to_rad(42.0)
	floor_snap_length = 0.25
	collision_layer = 2
	collision_mask = 1 | 2 | 3 | 4 | 5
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
	spring_arm.spring_length = 3.35
	spring_arm.margin = 0.25
	spring_arm.collision_mask = 1 | 5
	spring_arm.position = Vector3(0.42, 0.0, 0.0)
	camera_pivot.add_child(spring_arm)

	player_camera = Camera3D.new()
	player_camera.fov = 55.0
	spring_arm.add_child(player_camera)

	fp_camera = Camera3D.new()
	fp_camera.position = Vector3(0.0, 0.08, -0.14)
	fp_camera.fov = 68.0
	camera_pivot.add_child(fp_camera)


func attach_rig(character_rig: Node3D) -> void:
	rig = character_rig
	add_child(rig)


func face_destination(target: Vector3) -> void:
	var direction := target - global_position
	restore_view([atan2(-direction.x, -direction.z), -0.12, false])


func view_state() -> Array:
	return [_yaw, _pitch, is_first_person]


func restore_view(view: Array) -> void:
	_yaw = float(view[0])
	_pitch = float(view[1])
	is_first_person = bool(view[2])
	camera_pivot.rotation = Vector3(_pitch, _yaw, 0)
	if rig:
		rig.rotation.y = _yaw
		rig.visible = not is_first_person
	activate_camera()


func activate_camera() -> void:
	if is_first_person and fp_camera:
		fp_camera.current = true
	elif player_camera:
		player_camera.current = true
	if not OS.has_feature("web"):
		if DisplayServer.window_is_focused():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_pending_mouse_capture = false
		else:
			_pending_mouse_capture = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_stop_practice()
		_clear_jump()
	if what != NOTIFICATION_APPLICATION_FOCUS_IN and what != NOTIFICATION_WM_WINDOW_FOCUS_IN:
		return
	if not _pending_mouse_capture or OS.has_feature("web"):
		return
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing:
		return
	if DisplayServer.window_is_focused():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_pending_mouse_capture = false


func register_interactable(node: Node) -> void:
	if not _interactables.has(node):
		_interactables.append(node)


func enter_interaction_anchor(anchor: Node3D) -> void:
	_active_anchor = anchor
	velocity = Vector3.ZERO
	var seat_xf: Transform3D = anchor.call("get_seat_world_transform")
	global_position = seat_xf.origin
	if rig:
		# Align Wilhelm's forward -Z cleanly with anchor's forward facing
		var fwd := -seat_xf.basis.z
		rig.rotation.y = atan2(fwd.x, fwd.z) + PI
		rig.rotation.z = 0.0
	if int(anchor.get("anchor_kind")) == 3: # BED
		locomotion_state = LocomotionState.SLEEPING
		if rig:
			rig.call("play_animation", "Sleep", 0.25, 1.0)
		if bool(anchor.get("heals_on_rest")):
			HealthSystem.rest_and_recover()
		interaction_prompt_changed.emit("[E] Stand Up from Bed")
	else:
		locomotion_state = LocomotionState.SEATED
		if rig:
			rig.call("play_animation", "Sit", 0.22, 1.0)
			if rig.has_method("set_seated"):
				rig.set_seated(true)
		interaction_prompt_changed.emit("[E] Stand Up")


func exit_interaction_anchor() -> void:
	if not _active_anchor:
		return
	var exit_pos: Vector3 = _active_anchor.call("get_exit_world_position")
	_active_anchor.call("release", self)
	_active_anchor = null
	global_position = exit_pos
	locomotion_state = LocomotionState.IDLE
	if rig:
		rig.call("play_animation", "SitExit", 0.15, 1.1)
		if rig.has_method("set_seated"):
			rig.set_seated(false)
	interaction_prompt_changed.emit("")


func _stop_practice(_mode: int = -1) -> void:
	if _window > 0.0:
		_window = 0.0
		_practice_partner = null
		_beat = 0
		interaction_prompt_changed.emit("")


func _practice_step(key: int) -> void:
	var partner = _nearest_interactable
	if not is_instance_valid(partner) or not partner.has_method("offers_practice") or not partner.offers_practice() or community_carrying or _active_anchor:
		return
	if global_position.distance_to(partner.global_position) > 3.2:
		return
	if _window <= 0.0:
		if key != KEY_B:
			return
		_practice_partner = partner
	elif partner == _practice_partner:
		if key != (KEY_T if _beat == 1 else KEY_B) or HealthSystem.stamina < 4.0:
			_finish_practice("Rest and retry")
			return
		HealthSystem.consume_stamina(4.0)
		_beat += 1
		if _beat > int(GameState.get_flag("practice_best", 0)):
			GameState.set_flag("practice_best", _beat)
		if _beat == 3:
			_finish_practice("Clean round")
			return
	else:
		return
	_window = 2.0
	interaction_prompt_changed.emit("%d/3   %s" % [_beat + 1, "[T] Counter" if _beat == 1 else "[B] Guard"])


func _finish_practice(result: String) -> void:
	_stop_practice()
	interaction_prompt_changed.emit("%s · Best %d/3   [B] Retry   [E] Greet" % [result, GameState.get_flag("practice_best", 0)])


func _unhandled_input(event: InputEvent) -> void:
	if boarding: return
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_B, KEY_T]:
		_practice_step(event.keycode)
	elif event is InputEventMouseMotion:
		var can_orbit := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if OS.has_feature("web") and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
			can_orbit = true
		if can_orbit:
			_yaw -= event.relative.x * mouse_sensitivity
			_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -0.82, 0.55)
			camera_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	elif event.is_action_pressed("interact"):
		if _window > 0.0:
			_stop_practice()
			refresh_interaction_prompt()
		if _active_anchor:
			exit_interaction_anchor()
		elif _nearest_interactable and _nearest_interactable.has_method("board"):
			_nearest_interactable.board(self)
			get_viewport().set_input_as_handled()
		elif _nearest_interactable and _nearest_interactable.has_method("interact"):
			_nearest_interactable.call("interact", self)
	elif event.is_action_pressed("crouch") and _active_anchor == null:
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


func _reset_impact(_mode: int = -1) -> void:
	_impact_left = 0.0
	player_camera.v_offset = 0.0
	fp_camera.v_offset = 0.0


func _step_impact(delta: float) -> void:
	_impact_left = maxf(0.0, _impact_left - delta)
	var offset := -0.06 * sin(PI * _impact_left / 0.18) * AccessibilityManager.get_effective_camera_shake()
	player_camera.v_offset = offset
	fp_camera.v_offset = offset * 0.5


func _clear_jump(_mode: int = -1) -> void:
	_jump_buffer = 0.0


func _jump_ready(delta: float, pressed: bool, grounded: bool, blocked: bool) -> bool:
	if blocked:
		_clear_jump()
		return false
	_jump_buffer = 0.12 if pressed else maxf(0.0, _jump_buffer - delta)
	if grounded and _jump_buffer > 0.0:
		_clear_jump()
		return true
	return false


func _end_wait(_mode: int = -1) -> void:
	_still_time = 0.0
	if is_instance_valid(_observer):
		_observer._wait_time = 0.0
	_observer = null


func _observe_idle(delta: float) -> void:
	if is_instance_valid(_observer) and (_observer != _nearest_interactable or velocity.length() > 0.1 or _window > 0.0 or _active_anchor):
		_end_wait()
	if velocity.length() > 0.1 or _window > 0.0 or _active_anchor:
		_still_time = 0.0
	elif _still_time < 24.0:
		_still_time += delta
		if _still_time >= 24.0:
			AudioManager.try_quiet(randf())

	if velocity.length() <= 0.1 and _window <= 0.0 and not _active_anchor and is_instance_valid(_nearest_interactable) and _nearest_interactable.has_method("observe_wait"):
		_observer = _nearest_interactable
		_observer.observe_wait(delta)


var wear := 0.0
var street_step := Vector3.ZERO
var exerting := false
var street_lock := 0.0

func _physics_process(delta: float) -> void:
	if boarding: return
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return

	if _window > 0.0:
		if not is_instance_valid(_practice_partner) or _practice_partner != _nearest_interactable or community_carrying or _active_anchor:
			_stop_practice()
			refresh_interaction_prompt()
		elif delta >= _window:
			_finish_practice("Time up")
		else:
			_window -= delta

	# Smooth seated / sleeping state (press movement or E to stand cleanly)
	if _active_anchor != null:
		_clear_jump()
		HealthSystem.recover_stamina(22.0, delta)
		var exit_input := Input.get_action_strength("move_forward") + Input.get_action_strength("move_backward") + Input.get_action_strength("move_left") + Input.get_action_strength("move_right")
		if exit_input > 0.35 or Input.is_action_just_pressed("jump"):
			exit_interaction_anchor()
		return

	if _jump_takeoff_timer > 0.0:
		_jump_takeoff_timer = maxf(0.0, _jump_takeoff_timer - delta)
	if _land_recover_timer > 0.0:
		_land_recover_timer = maxf(0.0, _land_recover_timer - delta)

	if spring_arm:
		spring_arm.position.x = lerpf(spring_arm.position.x, 0.42 * shoulder_side, 8.0 * delta)
	if player_camera:
		var target_fov := 61.0 if locomotion_state == LocomotionState.SPRINT else 55.0
		player_camera.fov = lerpf(player_camera.fov, target_fov, 5.0 * delta)

	var island := MissionManager.active_mission_id=="island_exploration"
	var in_water := (island or global_position.x < -58.0) and global_position.y < -0.35
	if rig and rig.get("field_pose"): rig.field_pose.swimming = in_water
	var input_vec := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")
	)
	var cam_basis := Basis(Vector3.UP, _yaw)
	var move_dir := (cam_basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

	var surf := SurfaceRegistry.get_surface(current_surface)
	var friction_mult := float(surf.get("friction", 1.0))
	var mobility_mult := HealthSystem.get_mobility_multiplier()

	# Physically plausible gravity (9.81 m/s^2), takeoff, falling & height-based landing
	if in_water:
		var depth := (-0.95 if island else -0.35) - global_position.y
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
				if HealthSystem.apply_damage(dmg, "fall", Vector3.DOWN):
					_impact_left = 0.18
					AudioManager.play_sfx("res://assets/audio/sfx/footstep_walk.wav", true, -6.0)
				_land_recover_timer = 0.50
				_record_collision("Hard landing (%.1fm fall, %.0f dmg)" % [fall_dist, dmg])
			elif fall_dist > 0.65:
				_land_recover_timer = 0.22
		velocity.y = 0.0

	var blocked := in_water or is_crouching or community_carrying or _land_recover_timer > 0.0 or HealthSystem.stamina < 10.0
	if _jump_ready(delta, Input.is_action_just_pressed("jump"), is_on_floor(), blocked):
		velocity.y = jump_velocity
		_jump_takeoff_timer = 0.14
		HealthSystem.consume_stamina(10.0)

	if _impact_left > 0.0:
		_step_impact(delta)
	_was_on_floor = is_on_floor()

	var wants_sprint := Input.is_action_pressed("sprint") and move_dir.length() > 0.1 and not is_crouching and not community_carrying and HealthSystem.can_sprint()
	var target_speed := 0.0
	if move_dir.length() > 0.1 and _land_recover_timer <= 0.18:
		if in_water:
			target_speed = 2.0
		elif is_crouching:
			target_speed = crouch_speed
		elif wants_sprint:
			target_speed = sprint_speed
			HealthSystem.consume_stamina(5.25 * delta)
		elif is_walk_toggled:
			target_speed = walk_speed
		else:
			target_speed = jog_speed
		if community_carrying:
			target_speed = minf(target_speed,walk_speed)
		target_speed *= mobility_mult
	elif not exerting and not in_water:
		HealthSystem.recover_stamina(16.0 if velocity.length() < 0.3 else 9.0, delta)

	if not wants_sprint and not in_water and not exerting and move_dir.length() > 0.1:
		HealthSystem.recover_stamina(6.0, delta)

	var desired_vel := move_dir * target_speed * (1.0-wear*0.25)
	street_lock = maxf(0,street_lock-delta)
	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	var rate := (acceleration if move_dir.length() > 0.1 else deceleration) * friction_mult
	if not is_on_floor() and not in_water:
		rate = air_acceleration
	horiz_vel = horiz_vel.move_toward(desired_vel, rate * delta)
	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z
	if street_lock>0 or street_step!=Vector3.ZERO:
		velocity.x = street_step.x if street_lock<=0 else 0.0
		velocity.z = street_step.z if street_lock<=0 else 0.0

	move_and_slide()
	_inspect_floor_and_collisions()
	if rig and rig.has_method("set_air_pose"):
		if is_on_floor() and not _was_on_floor and _fall_peak_y - global_position.y > 0.35:
			_land_recover_timer = maxf(_land_recover_timer,0.18)
		var tuck := 0.0 if is_on_floor() else clampf(1.0-absf(velocity.y)/jump_velocity,0.0,1.0)
		rig.set_air_pose(tuck,clampf(_land_recover_timer/0.18,0.0,1.0))
	_update_locomotion_state_and_rig(delta, horiz_vel, in_water)
	_update_nearest_interactable()
	_observe_idle(delta)


func _inspect_floor_and_collisions() -> void:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if col.get_normal().y > 0.65:
			current_surface = SurfaceRegistry.detect_surface_from_node(collider)
		elif collider is RigidBody3D:
			var rb: RigidBody3D = collider
			var push_dir := -col.get_normal()
			push_dir.y = 0.0
			rb.apply_central_impulse(push_dir.normalized() * minf(velocity.length() * 1.4, 8.0))
			_record_collision("Pushed %s" % rb.name)


func _update_locomotion_state_and_rig(delta: float, horiz_vel: Vector3, in_water: bool) -> void:
	var spd := horiz_vel.length()
	if _land_recover_timer > 0.0:
		locomotion_state = LocomotionState.LAND_RECOVER
	elif _jump_takeoff_timer > 0.0:
		locomotion_state = LocomotionState.JUMP_TAKEOFF
	elif in_water:
		locomotion_state = LocomotionState.SWIM
	elif not is_on_floor():
		locomotion_state = LocomotionState.AIRBORNE
	elif spd < 0.15:
		locomotion_state = LocomotionState.CROUCH if is_crouching else LocomotionState.IDLE
	elif is_crouching:
		locomotion_state = LocomotionState.CROUCH
	elif spd < 2.1:
		locomotion_state = LocomotionState.WALK
	elif spd < 4.5:
		locomotion_state = LocomotionState.JOG
	else:
		locomotion_state = LocomotionState.SPRINT

	if rig:
		# Rotate normalized -Z character smoothly toward actual ground velocity (never sideways-gliding!)
		if spd > 0.16:
			var target_angle := atan2(horiz_vel.x, horiz_vel.z) + PI
			var angle_diff := wrapf(target_angle - rig.rotation.y, -PI, PI)
			rig.rotation.y = lerp_angle(rig.rotation.y, target_angle, rotation_speed * delta)
			# Natural body lean into turns & acceleration
			rig.rotation.z = lerpf(rig.rotation.z, clampf(angle_diff * 0.14, -0.15, 0.15), 7.5 * delta)
		else:
			rig.rotation.z = lerpf(rig.rotation.z, 0.0, 8.0 * delta)

		# Velocity-synchronized animation selection
		match locomotion_state:
			LocomotionState.JUMP_TAKEOFF:
				rig.call("play_animation", "JumpTakeoff", 0.08, 1.1)
			LocomotionState.AIRBORNE:
				rig.call("play_animation", "JumpAir", 0.16, 1.0)
			LocomotionState.LAND_RECOVER:
				rig.call("play_animation", "Land", 0.08, 1.1)
			LocomotionState.CROUCH:
				if spd > 0.16:
					rig.call("play_animation", "CrouchWalk", 0.18, clampf(spd / 0.9, 0.6, 1.4))
				else:
					rig.call("play_animation", "CrouchIdle", 0.20, 1.0)
			LocomotionState.SWIM:
				rig.call("play_animation","Walk",0.25,0.6)
			LocomotionState.WALK:
				rig.call("play_animation", "Walk", 0.18, clampf(spd / 1.5, 0.65, 1.35))
			LocomotionState.JOG:
				rig.call("play_animation", "Jog", 0.18, clampf(spd / 3.0, 0.75, 1.35))
			LocomotionState.SPRINT:
				rig.call("play_animation", "Sprint", 0.15, clampf(spd / 5.6, 0.85, 1.35))
			_:
				rig.call("play_animation", "Idle", 0.22, 1.0)

	# Surface-aware footsteps synced to stride speed
	if not is_on_floor() or in_water or spd<0.35:
		_stride = 0
		return
	var travel := get_position_delta()
	_stride += Vector2(travel.x,travel.z).length()
	var step := clampf(0.52+spd*0.17,0.56,1.55)
	if _stride>=step:
		_stride = fmod(_stride,step)
		_shoe = (_shoe+1)%4
		var soft := current_surface in ["sand","grass","mud"]
		_footfalls.stream = load("res://assets/audio/sfx/field_%s_%d.wav" % ["run" if spd>2.7 else "walk",_shoe])
		_footfalls.volume_db = float(SurfaceRegistry.get_surface(current_surface).footstep_db)-5.0-(6 if is_crouching else 0)
		_footfalls.pitch_scale = (0.89 if soft else 1.03)+[0.01,-0.04,0.04,-0.01][_shoe]
		_footfalls.play()


func _record_collision(msg: String) -> void:
	collision_history.append(msg)
	if collision_history.size() > 6:
		collision_history.pop_front()


func get_locomotion_state_name() -> String:
	return LocomotionState.keys()[locomotion_state]


func refresh_interaction_prompt() -> void:
	if _active_anchor:
		if not is_instance_valid(_active_anchor):
			_active_anchor = null
		else:
			var bed := int(_active_anchor.get("anchor_kind")) == 3
			interaction_prompt_changed.emit("[E] Stand Up from Bed" if bed else "[E] Stand Up")
			return
	_update_nearest_interactable(true)


func _update_nearest_interactable(force_emit: bool = false) -> void:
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

	if force_emit or best != _nearest_interactable:
		_nearest_interactable = best
		if best and best.has_method("get_interaction_prompt"):
			interaction_prompt_changed.emit(str(best.call("get_interaction_prompt")))
		else:
			interaction_prompt_changed.emit("")
