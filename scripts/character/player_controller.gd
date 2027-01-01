extends CharacterBody3D
## Physically grounded third-person & optional first-person locomotion controller for Wilhelm.
## - Normalized -Z forward alignment (zero moonwalking or sideways gliding)
## - Velocity-synchronized gait animations (Walk, FastWalk, Jog, Sprint, Crouch, Jump/Air/Land)
## - Physically aligned seating/sleeping via InteractionAnchor (zero air-sitting or chair clipping)
## - Fixed-timestep 9.81 m/s^2 gravity, slope/stair handling, stamina, and camera collision avoidance.

enum LocomotionState { IDLE, CROUCH, WALK, JOG, SPRINT, JUMP_TAKEOFF, AIRBORNE, LAND_RECOVER, SWIM, SEATED, SLEEPING, CLIMB, ZIPLINE }

const PhysicsCharacterBridge := preload("res://scripts/engine/physics_character_bridge.gd")
const PhysicalReaction := preload("res://scripts/combat/impact_reaction.gd")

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

var active_vehicle: VehicleBody3D
var melee: RefCounted
var impact_reaction:RefCounted=PhysicalReaction.new()
var weapons: RefCounted
var _combat_commands: Array[String] = []
var _queue_limit := 4
var _combat_suspended := false
var _yaw: float = 0.0
var _pitch: float = -0.22
var story_priority := Callable()
var _anchor_view := []
var _before_anchor := Vector3.ZERO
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
var _ledge_grace := 0.0
var _jump_buffer := 0.0
var _jump_takeoff_timer: float = 0.0
var _land_recover_timer: float = 0.0
var _landing_blend := 0.0
var _col_shape: CollisionShape3D = null
var _pending_mouse_capture: bool = false
const WaterVolume := preload("res://scripts/world/water_volume.gd")
var climbing_route: Node3D
var climb_progress := 0.0
var _climb_approach := false
var _climb_blocked_time := 0.0
var _climb_prompt := ""
var swimming := false
var _water_pad := false
var _release_jump := false
var _winded := false
var _water_input_locked := false
var breath_remaining := 12.0
var _breath_damage_timer := 0.0
var _water_prompt := ""


func _ready() -> void:
	add_to_group("physics_player")
	GameState.state_restored.connect(_reset_impact)
	GameState.state_restored.connect(_clear_physical_reaction)
	GameState.mode_changed.connect(_on_reaction_mode)
	HealthSystem.damage_taken.connect(_on_physical_damage)
	HealthSystem.recovered_full.connect(_clear_physical_reaction)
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
	collision_mask = 1 | 2 | 4 | 8 | 16
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.81))
	_build_camera_rig()
	melee = preload("res://scripts/combat/melee_combat_controller.gd").new(self)
	weapons = preload("res://scripts/combat/weapon_manager.gd").new(self)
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
	spring_arm.collision_mask = EnginePhysicsCore.COVER_MASK
	spring_arm.shape = SphereShape3D.new()
	spring_arm.shape.radius = 0.12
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
		_water_input_locked = swimming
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
	_clear_jump()
	_anchor_view = view_state()
	if anchor.has_meta("indoor"):
		var sleeping: bool = anchor.anchor_kind == 3
		restore_view([-PI/2 if sleeping else PI, -0.42 if sleeping else -0.16, false])
		camera_pivot.position.y = 0.35 if sleeping else 1.04
		spring_arm.position.x = 0
	_before_anchor = global_position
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
			rig.rotation.x = PI/2
			if rig.get("field_pose"):
				rig.set_seated(false)
				rig.field_pose.reset()
				rig.field_pose.sleeping = true
				rig.set_glasses_visible(false)
				rig.set_expression("asleep")
			rig.call("play_animation", "Idle" if rig.get("field_pose") else "Sleep", 0.25, 1.0)
		if bool(anchor.get("heals_on_rest")):
			HealthSystem.rest_and_recover()
		interaction_prompt_changed.emit("[E] Stand Up from Bed")
	else:
		locomotion_state = LocomotionState.SEATED
		if rig:
			rig.call("play_animation", "Sit", 0.22, 1.0)
			if rig.has_method("set_seated"):
				if anchor.has_meta("indoor"):
					rig.set_seated(true,0.35,0.36,rig.to_local(_before_anchor))
				else:
					rig.set_seated(true)
		interaction_prompt_changed.emit("[E] Stand Up")


func exit_interaction_anchor() -> void:
	if not _active_anchor:
		return
	var exit_pos: Vector3 = _active_anchor.safe_exit(self,_col_shape,_before_anchor)
	if not exit_pos.is_finite():
		interaction_prompt_changed.emit("[E] Exit blocked · Try again")
		return
	var seated_at := global_position
	var rise: bool = _active_anchor.has_meta("indoor") and _active_anchor.anchor_kind != 3
	_active_anchor.call("release", self)
	_active_anchor = null
	global_position = exit_pos
	restore_view(_anchor_view)
	_apply_crouch_collider()
	locomotion_state = LocomotionState.IDLE
	if rig:
		rig.rotation.x = 0
		if rig.get("field_pose"):
			rig.field_pose.sleeping = false
			rig.set_glasses_visible(GameState.get_flag("wilhelm_glasses_equipped"))
			rig.set_expression("neutral")
		rig.call("play_animation", "SitExit", 0.15, 1.1)
		if rig.has_method("set_seated"):
			rig.set_seated(false,0.35,0.28 if rise else 0.0,rig.to_local(seated_at))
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
	if boarding:
		_clear_jump()
		return
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return
	if impact_reaction.blocks_action() and not event is InputEventMouseMotion:
		return
	if swimming:
		if event is InputEventJoypadButton or event is InputEventJoypadMotion:
			_water_pad = true
		elif event is InputEventKey:
			_water_pad = false
		if event.is_action("swim_ascend") or event.is_action("swim_descend"):
			get_viewport().set_input_as_handled()
			return
	if not swimming and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_B, KEY_T]:
		_practice_step(event.keycode)
		return
	if is_instance_valid(climbing_route) and event.is_action_pressed("interact"):
		finish_climb(true)
		get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(climbing_route) and not swimming and _active_anchor == null and not CinematicDirector.is_playing and _handle_combat_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		var can_orbit := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if OS.has_feature("web") and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
			can_orbit = true
		if can_orbit:
			_yaw -= event.relative.x * mouse_sensitivity
			_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -0.82, 0.55)
			camera_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	elif event.is_action_pressed("interact") and not swimming:
		if _window > 0.0:
			_stop_practice()
			refresh_interaction_prompt()
		if _active_anchor:
			exit_interaction_anchor()
		else:
			_update_nearest_interactable()
			if _nearest_interactable and _nearest_interactable.has_method("board"):
				_nearest_interactable.board(self)
				get_viewport().set_input_as_handled()
			elif _nearest_interactable and _nearest_interactable.has_method("interact"):
				_nearest_interactable.call("interact", self)
				refresh_interaction_prompt()
	elif event.is_action_pressed("crouch") and _active_anchor == null and not swimming and not is_instance_valid(climbing_route):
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


func can_use_combat()->bool:
	return GameState.player_mode==GameState.PlayerMode.ON_FOOT and not CinematicDirector.is_playing and not CinematicDirector.is_previewing() and not get_tree().paused and not boarding and not swimming and not community_carrying and _active_anchor==null and not is_instance_valid(climbing_route) and not impact_reaction.blocks_action()

func _aim_held() -> bool:
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_action_pressed("pad_aim")


func _handle_combat_input(event: InputEvent) -> bool:
	if not rig or not melee or not weapons or not can_use_combat(): return false
	if event.is_action_pressed("pad_next") and melee.state == 0:
		weapons.select(weapons.index + 1)
		return true
	if (event.is_action_pressed("pad_reload") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R)) and weapons.is_ranged():
		weapons.reload()
		return true
	if is_crouching: return false
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_queue_combat("fire" if weapons.is_ranged() else ("heavy" if event.shift_pressed else "light"))
				return true
			MOUSE_BUTTON_MIDDLE:
				if is_instance_valid(melee.lock_target): melee.lock_target = null
				else:
					var nearest := 6.0
					for node: Node3D in get_tree().get_nodes_in_group("combat_targets"):
						var distance := global_position.distance_to(node.global_position)
						if distance<nearest and melee.can_lock(node):
							nearest = distance
							melee.lock_target = node
				return true
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if melee.state == 0: weapons.select(weapons.index+(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1))
				return true
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_K: _queue_combat("kick"); return true
			KEY_G: _queue_combat("grapple"); return true
			KEY_Z: _queue_combat("slip_left" if Input.is_action_pressed("move_left") else ("slip_right" if Input.is_action_pressed("move_right") else "backstep")); return true
			KEY_X: _combat_commands.clear(); melee.cancel(); weapons.select(0); return true
		if event.keycode>=KEY_1 and event.keycode<=KEY_6 and melee.state==0:
			weapons.select_slot(event.keycode-KEY_1+1)
			return true
	return false


func _queue_combat(command: String) -> void:
	if _combat_commands.size() < _queue_limit:
		_combat_commands.append(command)


func _process_combat_commands() -> void:
	if not can_use_combat():
		_combat_commands.clear()
		return
	if _combat_commands.is_empty(): return
	var command: String = _combat_commands.pop_front()
	if command == "fire": weapons.fire()
	elif command in ["backstep","slip_left","slip_right"]: melee.start(command)
	elif not weapons.is_ranged(): melee.request(command,weapons.equipped())


func _on_reaction_mode(mode:int)->void:
	# Menus pause, not heal. A story cutscene or boarding owns its own pose.
	if mode in [GameState.PlayerMode.CINEMATIC,GameState.PlayerMode.IN_VEHICLE]:
		_clear_physical_reaction()

func _clear_physical_reaction(_reason:Variant=null)->void:
	impact_reaction.clear()
	_update_impact_pose()

func _on_physical_damage(amount:float,cause:String,direction:Vector3)->void:
	if not is_inside_tree() or not visible or GameState.player_mode!=GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing or CinematicDirector.is_previewing():
		return
	if cause in ["nightmare","psychological","water_exhaustion","water_impact","kitchen_heat"] or swimming or _active_anchor or is_instance_valid(climbing_route):
		return
	if rig:
		HealthSystem.impact_side=PhysicalReaction.side_label(rig.global_basis.inverse()*direction.slide(Vector3.UP))
	var scene:=get_tree().current_scene
	var free_roam:bool=is_instance_valid(scene) and scene.has_method("is_free_roam_active") and scene.is_free_roam_active()
	var island:bool=is_instance_valid(scene) and scene.has_method("atlas_profile") and scene.atlas_profile()=="island"
	var allow_down:bool=GameState.combat_authorized or free_roam or island
	# Scripted story staging remains playable even after an accidental fall.
	_begin_impact_response(amount,direction,HealthSystem.health<22,allow_down)

func apply_training_reaction(amount:float,direction:Vector3)->void:
	if not can_use_combat(): return
	_begin_impact_response(minf(amount,16.0),direction,false,false)

func _begin_impact_response(amount:float,direction:Vector3,force_down:bool,allow_down:bool)->void:
	if not impact_reaction.trigger(amount,direction,force_down,allow_down): return
	_combat_commands.clear()
	_clear_jump()
	if melee: melee.cancel(true)
	if weapons: weapons.cancel_actions()
	if is_on_floor():
		velocity.x=clampf(velocity.x+impact_reaction.drift.x*.45,-5.8,5.8)
		velocity.z=clampf(velocity.z+impact_reaction.drift.z*.45,-5.8,5.8)
	_impact_left=0.18
	_update_impact_pose()

func _update_impact_pose()->void:
	if not is_instance_valid(rig) or not is_instance_valid(rig.field_pose): return
	var pose=rig.field_pose
	pose.impact_collapse=impact_reaction.collapse_weight()
	pose.impact_lean=impact_reaction.lean_weight()
	var sk:Skeleton3D=pose.get_skeleton()
	pose.impact_direction=sk.global_basis.inverse()*impact_reaction.direction if is_instance_valid(sk) and sk.is_inside_tree() else Vector3.ZERO

func combat_status()->String:
	if impact_reaction.active(): return impact_reaction.status()
	if melee: return melee.status()
	return ""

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
	_ledge_grace = 0.0


func _jump_ready(delta: float, pressed: bool, grounded: bool, blocked: bool) -> bool:
	if blocked:
		_clear_jump()
		return false
	_jump_buffer = 0.12 if pressed else maxf(0.0, _jump_buffer - delta)
	_ledge_grace = 0.075 if grounded else maxf(0.0, _ledge_grace - delta)
	if _ledge_grace > 0.0 and _jump_buffer > 0.0:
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

# Require a deliberate pull and release. Sample even during boarding or cutscenes
# so a held trigger cannot turn into a new attack when control returns.
var _trigger_down := false

func _trigger_pressed() -> bool:
	var pressure := Input.get_action_raw_strength("pad_fire")
	if pressure <= 0.15:
		_trigger_down = false
	if _trigger_down or pressure < 0.40:
		return false
	_trigger_down = true
	return Input.is_action_pressed("pad_fire")

func _physics_process(delta: float) -> void:
	var fire_pressed := _trigger_pressed()
	if boarding:
		_clear_jump()
		return
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing:
		if is_instance_valid(climbing_route): finish_climb(true)
		if not _combat_suspended:
			_clear_jump()
			_combat_suspended = true
			if melee: melee.cancel()
			if weapons: weapons.cancel_actions()
			_combat_commands.clear()
			if rig and is_instance_valid(rig.weapon_mesh):
				rig.weapon_mesh.hide()
				if rig.field_pose and weapons.is_ranged(): rig.field_pose.armed = false
		return
	if _combat_suspended:
		_combat_suspended = false
		if rig and is_instance_valid(rig.weapon_mesh): rig.weapon_mesh.show()

	if _window > 0.0:
		if not is_instance_valid(_practice_partner) or _practice_partner != _nearest_interactable or community_carrying or _active_anchor:
			_stop_practice()
			refresh_interaction_prompt()
		elif delta >= _window:
			_finish_practice("Time up")
		else:
			_window -= delta
	if is_instance_valid(climbing_route):
		_climb_step(delta)
		return

	# Smooth seated / sleeping state (press movement or E to stand cleanly)
	if _active_anchor != null:
		melee.cancel()
		weapons.cancel_actions()
		_combat_commands.clear()
		if rig and rig.field_pose: rig.field_pose.armed = false
		_clear_jump()
		HealthSystem.recover_stamina(22.0, delta)
		var exit_input := Input.get_action_strength("move_forward") + Input.get_action_strength("move_backward") + Input.get_action_strength("move_left") + Input.get_action_strength("move_right")
		if exit_input > 0.35 or Input.is_action_just_pressed("jump"):
			exit_interaction_anchor()
		return

	var look := Input.get_vector("look_left","look_right","look_up","look_down")
	if not look.is_zero_approx():
		# Radial dead zone, fine correction near center and a bounded turn rate.
		look *= lerpf(0.35, 1.0, look.length()) * (0.5 if _aim_held() else 1.0)
		_yaw -= look.x * 2.9 * delta
		_pitch = clampf(_pitch - look.y * 2.0 * delta, -0.82, 0.55)
		camera_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	if _jump_takeoff_timer > 0.0:
		_jump_takeoff_timer = maxf(0.0, _jump_takeoff_timer - delta)
	if _land_recover_timer > 0.0:
		_land_recover_timer = maxf(0.0, _land_recover_timer - delta)

	if spring_arm:
		var focus:bool=melee.state!=0 or is_instance_valid(melee.lock_target) or (weapons.is_ranged() and _aim_held())
		var side := (0.52 if focus else 0.42) * shoulder_side
		spring_arm.spring_length=lerpf(spring_arm.spring_length,3.05 if focus else 3.35,minf(1,delta*5))
		var pivot := camera_pivot.global_position
		var ray := PhysicsRayQueryParameters3D.create(pivot,pivot+camera_pivot.global_basis.x*side*1.45,EnginePhysicsCore.COVER_MASK)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			side = 0.0
		spring_arm.position.x = side
	if player_camera:
		var target_fov := 61.0 if locomotion_state == LocomotionState.SPRINT else (57.0 if is_instance_valid(melee.lock_target) else 55.0)
		player_camera.fov = lerpf(player_camera.fov, target_fov, 5.0 * delta)

	var water: Node3D = WaterVolume.at(get_tree(), global_position)
	var surface: float = water.surface_at(global_position) if water != null else -INF
	var in_water := surface - global_position.y > (0.48 if swimming else 0.78)
	var input_vec := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")
	)
	var cam_basis := Basis(Vector3.UP, _yaw)
	var move_dir := cam_basis * Vector3(input_vec.x, 0.0, input_vec.y).limit_length(1.0)

	# Water owns movement and combat arbitration until the body reaches shallows.
	if in_water:
		if impact_reaction.active(): _clear_physical_reaction()
		var stick := Input.get_vector("swim_stick_left","swim_stick_right","swim_stick_forward","swim_stick_back")
		if stick.length_squared() > input_vec.length_squared():
			_water_pad = true
			move_dir = cam_basis * Vector3(stick.x,0,stick.y)
		_swim_step(delta, surface, water.flow_at(global_position), move_dir)
		return
	if swimming:
		swimming = false
		_winded = false
		_water_input_locked = false
		_release_jump = Input.is_action_pressed("jump")
		_clear_jump()
		breath_remaining = 12.0
		_water_prompt = ""
		_was_on_floor = is_on_floor()
		_fall_peak_y = global_position.y
		if rig and rig.field_pose:
			rig.field_pose.swim_weight = 0.0
			rig.field_pose.swimming = false
			rig.field_pose.swim_effort = 0.0
			rig.field_pose.dive_blend = 0.0
		if rig and is_instance_valid(rig.weapon_mesh): rig.weapon_mesh.show()
		refresh_interaction_prompt()

	var surf := SurfaceRegistry.get_surface(current_surface)
	var friction_mult := float(surf.get("friction", 1.0))
	impact_reaction.step(delta)
	var mobility_mult := HealthSystem.get_mobility_multiplier()*float(impact_reaction.movement_scale())

	# Physically plausible gravity (9.81 m/s^2), takeoff, falling & height-based landing
	if not is_on_floor():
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

	if not Input.is_action_pressed("jump"):
		_release_jump = false
	var blocked:bool = _release_jump or in_water or is_crouching or community_carrying or _land_recover_timer > 0.0 or HealthSystem.stamina < 10.0 or impact_reaction.blocks_action() or melee.state!=0
	if _jump_ready(delta, Input.is_action_just_pressed("jump"), is_on_floor(), blocked) and not test_move(global_transform, Vector3.UP * 0.12):
		velocity.y = jump_velocity
		_jump_takeoff_timer = 0.14
		HealthSystem.consume_stamina(10.0)

	if _impact_left > 0.0:
		_step_impact(delta)
	_was_on_floor = is_on_floor()

	var aim := _aim_held() and can_use_combat()
	if fire_pressed and can_use_combat() and not is_crouching:
		_queue_combat("fire" if weapons.is_ranged() else "light")
	_process_combat_commands()
	if not can_use_combat():
		weapons.cancel_actions()
		melee.cancel(impact_reaction.active())
	else:
		melee.validate_lock(delta)
		if weapons.is_ranged(): melee.cancel(true)
		else: melee.update(delta,aim,weapons.equipped())
	weapons.update(delta,aim)
	var wants_sprint: bool = Input.is_action_pressed("sprint") and move_dir.length() > 0.1 and not is_crouching and not community_carrying and HealthSystem.can_sprint() and melee.state == 0 and not aim and not impact_reaction.blocks_action()
	var target_speed := 0.0
	if move_dir.length() > 0.1 and _land_recover_timer <= 0.18:
		if is_crouching:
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
		if water != null and surface > global_position.y:
			var depth := smoothstep(.05,.8,surface-global_position.y)
			target_speed *= 1.0-.48*depth
	# Work against gravity depends on direction. Traversing a contour costs
	# no extra stamina. Charge for actual ascent, never pushing into a wall.
	var effort := 0.0
	if is_on_floor() and target_speed > 0.0:
		var normal := get_floor_normal()
		var grade := -move_dir.dot(normal) / maxf(normal.y, .01)
		var climb := smoothstep(.12, .91, grade)
		target_speed *= 1.0 - .48 * climb
		if grade < -.12:
			friction_mult *= 1.0 - .25 * smoothstep(.12, .91, -grade)
		effort = maxf(0.0, get_real_velocity().y) * 3.5 * climb
	if not wants_sprint and not exerting and melee.state == 0:
		var recovery := 12.0 if move_dir.length() < 0.1 else 6.0
		HealthSystem.recover_stamina(maxf(0.0,recovery-effort), delta)
		effort = maxf(0.0,effort-recovery)
	if effort > 0.0:
		HealthSystem.consume_stamina(effort * delta)

	var desired_vel := move_dir * target_speed * (1.0-wear*0.25) * float(melee.mobility())
	if water != null and surface > global_position.y and is_on_floor():
		desired_vel += Vector3(water.flow_at(global_position))*smoothstep(.12,.85,surface-global_position.y)*.38
	if melee.state == 1: desired_vel = Vector3.ZERO
	if aim and weapons.is_ranged(): desired_vel *= .55
	var dodge: Vector3 = melee.dodge_velocity()
	if not dodge.is_zero_approx(): desired_vel = dodge
	if impact_reaction.active(): desired_vel+=impact_reaction.drift
	street_lock = maxf(0,street_lock-delta)
	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	var braking := desired_vel.length() < horiz_vel.length() or horiz_vel.dot(desired_vel) < 0
	var rate := (deceleration if braking else acceleration) * friction_mult
	if not is_on_floor():
		rate = air_acceleration
	horiz_vel = horiz_vel.move_toward(desired_vel, rate * delta)
	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z
	if street_lock>0 or street_step!=Vector3.ZERO:
		velocity.x = street_step.x if street_lock<=0 else 0.0
		velocity.z = street_step.z if street_lock<=0 else 0.0

	preload("res://scripts/character/ground_motion.gd").step(self,delta)
	var _pre_move_vel := velocity
	move_and_slide()
	if PhysicsCharacterBridge.apply_rigid_body_pushes(self, _pre_move_vel) > 0:
		_record_collision("Pushed movable prop")
	_inspect_floor_and_collisions()
	if rig and rig.has_method("set_air_pose"):
		if is_on_floor() and not _was_on_floor and _fall_peak_y - global_position.y > 0.35:
			_land_recover_timer = maxf(_land_recover_timer,0.18)
		# Keep the knees flexed on descent, then compress on contact.
		var tuck := 0.0 if is_on_floor() else clampf(1.0-absf(velocity.y)/jump_velocity,0.0,1.0)
		if not is_on_floor():
			if velocity.y > 0.0:
				# Carry the lead knee forward while the takeoff clip blends out.
				tuck = 0.52 + 0.48 * tuck
			else:
				tuck = maxf(tuck, 0.42)
		var impact := clampf(_land_recover_timer / 0.14, 0.0, 1.0) if is_on_floor() else 0.0
		_landing_blend = move_toward(_landing_blend, impact, delta * 15.0)
		rig.set_air_pose(smoothstep(0.0, 1.0, tuck), _landing_blend)
	_update_locomotion_state_and_rig(delta, get_real_velocity().slide(Vector3.UP), false)
	_update_impact_pose()
	if rig and rig.get("field_pose") and is_on_floor():
		rig.field_pose.sample_ground(self,delta)
	_update_nearest_interactable()
	_observe_idle(delta)


func begin_climb(route: Node3D) -> bool:
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing or swimming or _active_anchor != null or is_instance_valid(climbing_route) or impact_reaction.blocks_action():
		return false
	if not is_on_floor() or not route.claim(self):
		return false
	_clear_jump()
	climbing_route = route
	if route.route_kind == "zipline": _climb_prompt = "[E] Release zipline"
	climb_progress = route.nearest_end(global_position)
	_climb_approach = true
	_climb_blocked_time = 0.0
	if route.route_kind != "zipline": _climb_prompt = "[W] Up · [S] Down · [E] Release"
	_nearest_interactable = null
	is_crouching = false
	_apply_crouch_collider()
	velocity = Vector3.ZERO
	melee.cancel()
	weapons.cancel_actions()
	_combat_commands.clear()
	if rig and is_instance_valid(rig.weapon_mesh): rig.weapon_mesh.hide()
	interaction_prompt_changed.emit(_climb_prompt)
	return true


func finish_climb(release_in_air: bool = false) -> void:
	var carry := velocity if release_in_air and is_instance_valid(climbing_route) and climbing_route.route_kind == "zipline" else Vector3.ZERO
	if is_instance_valid(climbing_route): climbing_route.release(self)
	climbing_route = null
	_climb_approach = false
	_climb_prompt = ""
	if rig:
		if rig.field_pose:
			rig.field_pose.climb_weight = 0.0
			rig.field_pose.climb_targets.clear()
		if is_instance_valid(rig.weapon_mesh): rig.weapon_mesh.show()
	_fall_peak_y = global_position.y
	_was_on_floor = false
	locomotion_state = LocomotionState.AIRBORNE if release_in_air else LocomotionState.IDLE
	velocity = carry
	refresh_interaction_prompt()


func _climb_step(delta: float) -> void:
	var route := climbing_route
	melee.cancel()
	weapons.cancel_actions()
	_combat_commands.clear()
	locomotion_state = LocomotionState.CLIMB
	if route.route_kind == "zipline":
		locomotion_state = LocomotionState.ZIPLINE
		if not _climb_approach:
			route.ride(self,delta)
			return
	var before := global_position
	var input_amount := Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward")
	var full: float = route.length()
	var proposed := climb_progress
	if not _climb_approach:
		var speed := 0.82 if route.route_kind == "ladder" else 0.58
		if HealthSystem.stamina <= 0.5 and input_amount > 0: input_amount = 0.0
		proposed = clampf(climb_progress + input_amount * speed * delta, 0.0, full)
	var target: Vector3 = route.point_at(proposed)
	var displacement := global_position.direction_to(target) * minf(global_position.distance_to(target), (1.45 if _climb_approach else 1.15)*delta)
	if displacement.length() > 0.0001:
		# Sweep the actual full capsule; blocked steps cannot advance the route.
		move_and_collide(displacement)
	velocity = Vector3.ZERO
	var remaining := global_position.distance_to(target)
	if remaining <= 0.025:
		if _climb_approach:
			_climb_approach = false
		else:
			var advanced := absf(proposed-climb_progress)
			climb_progress = proposed
			if advanced > 0.0:
				HealthSystem.consume_stamina(advanced*(2.4 if route.route_kind == "ladder" else 4.5))
				if climb_progress <= 0.0001 or climb_progress >= full-0.0001:
					finish_climb()
					return
		_climb_blocked_time = 0.0
	elif global_position.distance_to(before) < 0.0005:
		_climb_blocked_time += delta
		if _climb_approach and _climb_blocked_time > 0.7:
			finish_climb(true)
			return
	if rig:
		var facing: Vector3 = -route.global_transform.basis.z
		rig.rotation.y = lerp_angle(rig.rotation.y,atan2(-facing.x,-facing.z),1.0-exp(-delta*10.0))
		rig.rotation.z = move_toward(rig.rotation.z,0.0,delta)
		rig.play_animation("Idle",0.2)
		if rig.field_pose:
			rig.field_pose.armed = false
			rig.set_air_pose(0.0,0.0)
			var vertical: float = route.climb_length()
			var weight := 0.0 if _climb_approach else 1.0-smoothstep(vertical-0.48,vertical+0.12,climb_progress)
			rig.field_pose.climb_weight = move_toward(rig.field_pose.climb_weight,weight,delta*7.0)
			rig.field_pose.climb_phase = clampf(climb_progress,0.0,vertical)/route.rung_spacing
			rig.field_pose.climb_rope = route.route_kind == "rope"
			rig.field_pose.climb_targets = route.ik_targets(clampf(climb_progress,0.0,vertical))
	if route.route_kind == "zipline": return
	var prompt := "[W] Up · [S] Down · [E] Release"
	if _climb_blocked_time > 0.35:
		prompt = "Climb blocked · reverse or [E] Release"
	elif HealthSystem.stamina <= 0.5:
		prompt = "Exhausted · [S] Descend"
	if prompt != _climb_prompt:
		_climb_prompt = prompt
		interaction_prompt_changed.emit(prompt)


func update_breath(delta: float, submerged: bool) -> void:
	if submerged:
		breath_remaining = maxf(0,breath_remaining-delta)
		if breath_remaining <= 0:
			_breath_damage_timer -= delta
			if _breath_damage_timer <= 0:
				HealthSystem.apply_damage(4.0,"water_exhaustion",Vector3.UP)
				_breath_damage_timer = 1.0
	else:
		_breath_damage_timer = 0.0
		breath_remaining = minf(12,breath_remaining+4*delta)


func _swim_step(delta: float, surface: float, current: Vector3, direction: Vector3) -> void:
	if not swimming:
		var impact_speed := Vector2(maxf(0.0,-velocity.y),.42*velocity.slide(Vector3.UP).length()).length()
		if impact_speed > 9.0:
			HealthSystem.apply_damage(minf(45.0, (impact_speed - 9.0) * 4.0), "water_impact", Vector3.DOWN)
		swimming = true
		_clear_jump()
		_nearest_interactable = null
		is_crouching = false
		_apply_crouch_collider()
		_jump_takeoff_timer = 0.0
		_land_recover_timer = 0.0
	melee.cancel()
	weapons.cancel_actions()
	_combat_commands.clear()
	if rig and is_instance_valid(rig.weapon_mesh): rig.weapon_mesh.hide()
	if rig and rig.field_pose: rig.field_pose.armed = false
	# A held confirm or cancel when closing a menu must not become a dive.
	if _water_input_locked and not Input.is_action_pressed("swim_descend") and not Input.is_action_pressed("swim_ascend"):
		_water_input_locked = false
	var ascending := not _water_input_locked and Input.is_action_pressed("swim_ascend")
	var descend := not _water_input_locked and Input.is_action_pressed("swim_descend")
	if breath_remaining <= 0.5 or HealthSystem.stamina <= 1.0:
		_winded = true
	elif not descend and breath_remaining >= 3.0 and HealthSystem.stamina >= 5.0:
		_winded = false
	var diving := descend and not ascending and not _winded
	var target_vertical := -1.25 if diving else clampf((surface - 1.12 - global_position.y) * 3.0, -1.35, 3.0)
	if ascending or _winded: target_vertical = clampf((surface - 0.92 - global_position.y) * 4.0, -0.6, 3.0)
	# Damped velocity convergence. Move through collision solver rather than setting position.
	# Quadratic resistance dissipates high entry speeds over distance.
	# Integrate the drag term directly to avoid reversing direction on long ticks.
	var excess := velocity.y-target_vertical
	if absf(excess) > 3.0:
		velocity.y = target_vertical+excess/(1.0+.65*absf(excess)*delta)
	velocity.y = move_toward(velocity.y, target_vertical, 9.0 * delta)
	var effort := direction.length() > 0.1 or diving
	var speed := lerpf(.65,1.7,smoothstep(1,24,HealthSystem.stamina))*HealthSystem.get_mobility_multiplier()
	var fast := Input.is_action_pressed("sprint") and effort and not _winded and HealthSystem.can_sprint()
	if fast:
		speed *= 1.25
	var target := direction * speed + current.slide(Vector3.UP)
	var slip := Vector3(velocity.x,0,velocity.z)-target
	if slip.length() > 4.0:
		slip /= 1.0+.42*slip.length()*delta
	var horizontal := target+slip.move_toward(Vector3.ZERO,3.3*delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if effort and not _winded:
		var upstream := maxf(0.0,-direction.dot(current))
		HealthSystem.consume_stamina(((4.0 if diving else 2.0)+upstream*1.6+(3.0 if fast else 0.0)) * delta)
	else: HealthSystem.recover_stamina(3.0, delta)
	update_breath(delta,global_position.y+1.58 < surface)
	floor_snap_length = 0.0
	move_and_slide()
	floor_snap_length = 0.25
	_fall_peak_y = global_position.y
	_was_on_floor = is_on_floor()
	locomotion_state = LocomotionState.SWIM
	if rig:
		if direction.length() > 0.1:
			rig.rotation.y = lerp_angle(rig.rotation.y, atan2(direction.x, direction.z) + PI, 1.0-exp(-delta*6.0))
		rig.rotation.z = move_toward(rig.rotation.z, 0.0, delta)
		rig.play_animation("Idle", 0.2)
		if rig.field_pose:
			rig.set_air_pose(0.0, 0.0)
			rig.field_pose.swim_weight = 1.0
			rig.field_pose.swimming = true
			var pace := clampf((horizontal-current.slide(Vector3.UP)).length()/1.7,0,1)
			rig.field_pose.swim_effort = move_toward(rig.field_pose.swim_effort,pace,delta*2.4)
			rig.field_pose.dive_blend = move_toward(rig.field_pose.dive_blend,1.0 if diving else 0.0,delta*3.5)
	var up := "[A]" if _water_pad else "[Space]"
	var down := "[B]" if _water_pad else "[C]"
	var prompt := up+" Surface  ·  "+down+" Dive"
	if breath_remaining < 4.0:
		prompt = "Low breath · "+up+" Surface"
	if _winded:
		prompt = "Recovering · Release "+down
	if prompt != _water_prompt:
		_water_prompt = prompt
		interaction_prompt_changed.emit(prompt)


func _inspect_floor_and_collisions() -> void:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if col.get_normal().y > 0.65:
			current_surface = SurfaceRegistry.detect_surface_from_node(collider)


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
	elif spd < (2.0 if locomotion_state == LocomotionState.JOG else 2.25):
		locomotion_state = LocomotionState.WALK
	elif spd < (4.25 if locomotion_state == LocomotionState.SPRINT else 4.65):
		locomotion_state = LocomotionState.JOG
	else:
		locomotion_state = LocomotionState.SPRINT

	if rig:
		# Rotate normalized -Z character smoothly toward actual ground velocity (never sideways-gliding!)
		if melee.state == 0 and weapons.is_ranged() and _aim_held() and can_use_combat():
			rig.rotation.y = lerp_angle(rig.rotation.y,_yaw,1.0-exp(-delta*10))
		elif is_instance_valid(melee.lock_target) and global_position.distance_to(melee.lock_target.global_position)<7 and melee.state != 1 and not impact_reaction.active():
			var direction: Vector3 = melee.lock_target.global_position-global_position
			rig.rotation.y = lerp_angle(rig.rotation.y,atan2(-direction.x,-direction.z),1.0-exp(-delta*7))
		elif spd > 0.16 and melee.state == 0 and not impact_reaction.active():
			var target_angle := atan2(horiz_vel.x, horiz_vel.z) + PI
			var angle_diff := wrapf(target_angle - rig.rotation.y, -PI, PI)
			rig.rotation.y = lerp_angle(rig.rotation.y, target_angle, 1.0-exp(-rotation_speed * delta))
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
				rig.call("play_animation", "Walk", 0.18, clampf(spd / walk_speed, 0.35, 1.5))
			LocomotionState.JOG:
				rig.call("play_animation", "Jog", 0.18, clampf(spd / jog_speed, 0.65, 1.55))
			LocomotionState.SPRINT:
				rig.call("play_animation", "Sprint", 0.15, clampf(spd / sprint_speed, 0.75, 1.35))
			_:
				rig.call("play_animation", "Idle", 0.22, 1.0)

	# Surface-aware footsteps synced to stride speed
	if not is_on_floor() or in_water or spd<0.35:
		_stride = 0
		return
	var travel := get_position_delta()
	_stride += Vector2(travel.x,travel.z).length()
	var step := clampf(0.52+spd*0.17,0.56,1.55)
	# Use new heel contacts when available, with a distance fallback on moving floors.
	var strike := false
	if rig and rig.get("field_pose"):
		for hit: Dictionary in rig.field_pose.contacts.values():
			if hit.get("strike", false):
				strike = true
				break
	if (strike and _stride >= step * 0.65) or _stride >= step:
		_stride = maxf(0.0, _stride - step)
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
	if is_instance_valid(climbing_route):
		interaction_prompt_changed.emit(_climb_prompt)
		return
	if swimming:
		interaction_prompt_changed.emit(_water_prompt)
		return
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
	var best_score := INF
	var objective := false
	var reserved := story_priority.is_valid() and bool(story_priority.call())
	for obj in _interactables:
		if reserved:
			break
		if not is_instance_valid(obj) or not (obj is Node3D):
			continue
		if obj.has_method("can_interact") and not obj.call("can_interact"):
			continue
		var reach := obj.get_node_or_null("ReachPoint") as Node3D
		var point: Vector3 = reach.global_position if reach else obj.global_position
		var d := global_position.distance_to(point)
		if obj.has_method("interaction_distance"):
			d = float(obj.interaction_distance(self))
		if obj.has_meta("indoor"):
			var end := point
			if obj.has_method("restore") and obj.get("panel"):
				end = obj.panel.global_position
			if not reach:
				end.y = obj.global_position.y + 1.15
			var start := global_position+Vector3.UP*1.25
			if start.distance_to(end)>1.85:
				continue
			var ray := PhysicsRayQueryParameters3D.create(start,end,17)
			if obj.has_method("restore") and obj.get("panel"):
				ray.exclude = [obj.panel.get_rid()]
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				continue
			d = start.distance_to(end)
		if d >= 3.2:
			continue
		var priority := obj.has_meta("objective_station")
		var camera := fp_camera if is_first_person else player_camera
		if is_instance_valid(camera):
			var facing := -camera.global_basis.z.slide(Vector3.UP).normalized()
			d += 0.18 * (1.0 - facing.dot((point-global_position).slide(Vector3.UP).normalized()))
		if obj == _nearest_interactable:
			d -= 0.09
		if (priority and not objective) or (priority == objective and d < best_score):
			objective = priority
			best_score = d
			best = obj

	if force_emit or best != _nearest_interactable:
		_nearest_interactable = best
		if best and best.has_method("get_interaction_prompt"):
			interaction_prompt_changed.emit(str(best.call("get_interaction_prompt")))
		else:
			interaction_prompt_changed.emit("")
