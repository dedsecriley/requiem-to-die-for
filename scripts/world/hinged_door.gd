extends Node3D
## Physically believable hinged door with smooth angular swing, obstacle blocking, and door SFX.

@export var open_angle_deg: float = 95.0
@export var swing_speed: float = 4.2

var is_open: bool = false
var _pivot: Node3D = null
var _target_angle: float = 0.0


func _ready() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)

	var body := StaticBody3D.new()
	body.collision_layer = 16 # Layer 5: DoorsAndHinges
	body.collision_mask = 1 | 2 | 3 | 4
	body.position = Vector3(0.45, 1.05, 0.0)
	_pivot.add_child(body)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.92, 2.1, 0.08)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.28, 0.16)
	mat.roughness = 0.72
	mi.material_override = mat
	body.add_child(mi)

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.92, 2.1, 0.08)
	cs.shape = shape
	body.add_child(cs)


func can_interact() -> bool:
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT


func get_interaction_prompt() -> String:
	return "[E] Close Door" if is_open else "[E] Open Door"


func interact(_player: Node3D) -> void:
	is_open = not is_open
	_target_angle = deg_to_rad(open_angle_deg) if is_open else 0.0
	var cue := "wood_door_open" if is_open else "wood_door_close"
	AudioManager.play_sfx("res://assets/audio/sfx/" + cue + ".wav", false, -4.0)


func _physics_process(delta: float) -> void:
	if _pivot:
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, _target_angle, swing_speed * delta)
