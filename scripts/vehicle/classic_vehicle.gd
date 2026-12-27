extends CharacterBody3D
## 1974 Mateo's Classic Coastal Sedan — smooth coastal driving physics, enter/exit seats,
## follow camera, and toggleable 1970s AM radio.

signal vehicle_entered
signal vehicle_exited

@export var max_speed: float = 24.0
@export var accel: float = 12.0
@export var brake_decel: float = 22.0
@export var steer_speed: float = 1.85

var is_occupied: bool = false
var radio_on: bool = false
var driver_player: CharacterBody3D = null
var companion_mateo: Node3D = null
var chase_camera: Camera3D = null
var _current_speed: float = 0.0
var _wheels: Array[Node3D] = []


func _ready() -> void:
	chase_camera = Camera3D.new()
	chase_camera.position = Vector3(0.0, 2.8, 6.2)
	chase_camera.rotation_degrees = Vector3(-14.0, 0.0, 0.0)
	chase_camera.fov = 62.0
	add_child(chase_camera)


func attach_model(model_path: String) -> void:
	if not ResourceLoader.exists(model_path):
		return
	var packed: PackedScene = load(model_path)
	if not packed:
		return
	var inst: Node3D = packed.instantiate()
	add_child(inst)
	_wheels.clear()
	_find_wheels(inst)


func _find_wheels(node: Node) -> void:
	if node is Node3D and node.name.begins_with("Wheel_") and not node.name.ends_with("_Hub"):
		_wheels.append(node)
	for child in node.get_children():
		_find_wheels(child)


func can_interact() -> bool:
	return not is_occupied and GameState.player_mode == GameState.PlayerMode.ON_FOOT


func get_interaction_prompt() -> String:
	return "[E] Enter Mateo's 1974 Sedan"


func interact(player: Node3D) -> void:
	if is_occupied:
		return
	driver_player = player as CharacterBody3D
	is_occupied = true
	if driver_player:
		driver_player.visible = false
	if companion_mateo and is_instance_valid(companion_mateo):
		companion_mateo.visible = false
	GameState.set_mode(GameState.PlayerMode.IN_VEHICLE)
	chase_camera.current = true
	MissionManager.set_objective("Drive along the Scenic Coastal Road to the Viewpoint ([R] Radio, [F] Exit)")
	MissionManager.set_checkpoint("gameplay_driving")
	AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav", false, -6.0)
	AudioManager.play_ambience("res://assets/audio/sfx/car_engine_1974.wav", -10.0)
	vehicle_entered.emit()


func exit_vehicle() -> void:
	if not is_occupied:
		return
	is_occupied = false
	_current_speed = 0.0
	var exit_pos := global_position + global_transform.basis.x * -2.2
	exit_pos.y = global_position.y + 0.1
	if driver_player and is_instance_valid(driver_player):
		driver_player.global_position = exit_pos
		driver_player.visible = true
		driver_player.call("activate_camera")
	if companion_mateo and is_instance_valid(companion_mateo):
		companion_mateo.global_position = global_position + global_transform.basis.x * 2.2
		companion_mateo.visible = true
	GameState.set_mode(GameState.PlayerMode.ON_FOOT)
	AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav", false, -6.0)
	AudioManager.play_ambience("res://assets/audio/ambience/coastal_waves.wav", -6.0)
	vehicle_exited.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_occupied or GameState.player_mode != GameState.PlayerMode.IN_VEHICLE:
		return
	if event.is_action_pressed("vehicle_exit") or event.is_action_pressed("interact"):
		exit_vehicle()
	elif event.is_action_pressed("radio_toggle"):
		radio_on = not radio_on
		if radio_on:
			AudioManager.play_music("res://assets/audio/music/puerto_solis_radio_1976.wav", -6.0)
		else:
			AudioManager.stop_music()


func _physics_process(delta: float) -> void:
	if not is_occupied or GameState.player_mode != GameState.PlayerMode.IN_VEHICLE:
		return

	var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward")
	var steer := Input.get_action_strength("move_left") - Input.get_action_strength("move_right")

	if absf(throttle) > 0.05:
		_current_speed = clampf(_current_speed + throttle * accel * delta, -8.0, max_speed)
	else:
		_current_speed = move_toward(_current_speed, 0.0, brake_decel * 0.45 * delta)

	if absf(_current_speed) > 0.3:
		var dir_sign := 1.0 if _current_speed >= 0.0 else -1.0
		rotate_y(steer * steer_speed * dir_sign * delta * clampf(absf(_current_speed) / 6.0, 0.35, 1.0))

	var forward := -global_transform.basis.z
	velocity.x = forward.x * _current_speed
	velocity.z = forward.z * _current_speed
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	# Spin wheels visually
	for w in _wheels:
		if is_instance_valid(w):
			w.rotate_x(-_current_speed * delta * 1.4)
