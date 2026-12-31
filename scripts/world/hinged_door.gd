extends Node3D
## Physically believable hinged door with smooth angular swing, obstacle blocking, and door SFX.

@export var open_angle_deg: float = 95.0
@export var swing_speed: float = 4.2

var width := 0.92
var panel: StaticBody3D
var changed := Callable()
var locked := false
var is_open: bool = false
var _pivot: Node3D = null
var _target_angle: float = 0.0


func _ready() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)

	var body := StaticBody3D.new()
	body.collision_layer = 16 # Layer 5: DoorsAndHinges
	body.collision_mask = 1 | 2 | 4 | 8 | 16 # StaticEnv, Characters, Vehicles, DynamicProps, DoorsAndHinges
	panel = body
	body.position = Vector3(width/2, 1.05, 0.0)
	_pivot.add_child(body)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 2.1, 0.08)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.28, 0.16)
	mat.roughness = 0.72
	mi.material_override = mat
	body.add_child(mi)

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 2.1, 0.08)
	cs.shape = shape
	body.add_child(cs)


func can_interact() -> bool:
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT


func is_shut() -> bool:
	return not is_open and is_zero_approx(_pivot.rotation.y)


func get_interaction_prompt() -> String:
	if locked:
		return "[E] Unlock and open door"
	return "[E] Close Door" if is_open else "[E] Open Door"


func interact(_player: Node3D) -> void:
	if locked:
		locked = false
		AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-6)
	is_open = not is_open
	_target_angle = deg_to_rad(open_angle_deg) if is_open else 0.0
	var cue := "wood_door_open" if is_open else "wood_door_close"
	AudioManager.play_sfx("res://assets/audio/sfx/" + cue + ".wav", false, -4.0)


func _physics_process(delta: float) -> void:
	if is_equal_approx(_pivot.rotation.y, _target_angle):
		return
	var angle := move_toward(_pivot.rotation.y,_target_angle,minf(0.07,swing_speed*delta))
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = panel.get_child(1).shape
	query.collision_mask = 2 | 4 | 8 # Block swing against characters, vehicles, dynamic props
	query.transform = global_transform * Transform3D(Basis(Vector3.UP,angle),Vector3.ZERO) * panel.transform
	if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
		_pivot.rotation.y = angle
		if is_equal_approx(angle,_target_angle) and changed.is_valid():
			changed.call()


func restore(opened: bool) -> void:
	is_open = opened
	_target_angle = deg_to_rad(open_angle_deg) if opened else 0.0
	_pivot.rotation.y = _target_angle
