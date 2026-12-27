extends CharacterBody3D
## Third-person player controller for Wilhelm with spring-arm camera collision avoidance,
## smooth turning, interaction queries, and seamless vehicle boarding.

signal interaction_prompt_changed(text: String)

@export var walk_speed: float = 3.4
@export var sprint_speed: float = 6.2
@export var rotation_speed: float = 9.0
@export var mouse_sensitivity: float = 0.0028

var rig: Node3D = null
var camera_pivot: Node3D = null
var spring_arm: SpringArm3D = null
var player_camera: Camera3D = null

var _yaw: float = 0.0
var _pitch: float = -0.25
var _interactables: Array[Node] = []
var _nearest_interactable: Node = null
var _gravity: float = 18.0
var _step_timer: float = 0.0


func _ready() -> void:
	_build_camera_rig()


func _build_camera_rig() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0.0, 1.55, 0.0)
	add_child(camera_pivot)

	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 3.6
	spring_arm.margin = 0.25
	camera_pivot.add_child(spring_arm)

	player_camera = Camera3D.new()
	player_camera.fov = 58.0
	spring_arm.add_child(player_camera)


func attach_rig(character_rig: Node3D) -> void:
	rig = character_rig
	add_child(rig)


func activate_camera() -> void:
	if player_camera:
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
			_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -0.75, 0.45)
			camera_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	elif event.is_action_pressed("interact") and _nearest_interactable:
		if _nearest_interactable.has_method("interact"):
			_nearest_interactable.call("interact", self)


func _physics_process(delta: float) -> void:
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	var input_vec := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")
	)

	var cam_basis := Basis(Vector3.UP, _yaw)
	var move_dir := (cam_basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()
	var sprinting := Input.is_action_pressed("sprint") and move_dir.length() > 0.1
	var target_speed := sprint_speed if sprinting else walk_speed

	if move_dir.length() > 0.1:
		velocity.x = move_dir.x * target_speed
		velocity.z = move_dir.z * target_speed
		if rig:
			var target_angle := atan2(move_dir.x, move_dir.z) + PI
			rig.rotation.y = lerp_angle(rig.rotation.y, target_angle, rotation_speed * delta)
			rig.call("play_animation", "Sprint" if sprinting else "Walk")
		_step_timer -= delta
		if _step_timer <= 0.0 and is_on_floor():
			_step_timer = 0.34 if sprinting else 0.52
			AudioManager.play_sfx("res://assets/audio/sfx/footstep_walk.wav", false, -10.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
		if rig:
			rig.call("play_animation", "Idle")

	move_and_slide()
	_update_nearest_interactable()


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
