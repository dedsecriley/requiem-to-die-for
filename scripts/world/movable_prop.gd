extends RigidBody3D
## Sleep-optimized interactive 1976 movable prop (wooden crate, bin, chair)
## with realistic mass, friction, and impact-velocity-gated audio cooldown.

@export var crate_visual := false
@export var prop_name: String = "Wooden Crate"
@export var prop_mass_kg: float = 14.0
@export var prop_size: Vector3 = Vector3(0.65, 0.55, 0.55)
@export var prop_color: Color = Color(0.56, 0.42, 0.26)

var _sound_cooldown: float = 0.0
var _previous_speed: float = 0.0


func _ready() -> void:
	mass = prop_mass_kg
	can_sleep = true
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	collision_layer = 8 # Layer 4: DynamicProps
	collision_mask = 1 | 2 | 4 | 8 | 16
	linear_damp = 0.6
	angular_damp = 0.8

	var mat := PhysicsMaterial.new()
	mat.friction = 0.78
	mat.bounce = 0.08
	physics_material_override = mat

	if crate_visual:
		var wood := preload("res://assets/props/wooden_crate_01.glb").instantiate()
		add_child(wood)
		var mesh := wood.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var bounds := (global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		wood.scale = prop_size / bounds.size
		wood.position = -bounds.get_center() * wood.scale
	else:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = prop_size
		mi.mesh = bm
		var smat := StandardMaterial3D.new()
		smat.albedo_color = prop_color
		smat.roughness = 0.84
		mi.material_override = smat
		add_child(mi)

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = prop_size
	cs.shape = shape
	add_child(cs)
	var core := get_node_or_null("/root/EnginePhysicsCore")
	if core:
		core.register_dynamic_body(self, true)


func _physics_process(delta: float) -> void:
	var speed := linear_velocity.length()
	if _sound_cooldown > 0.0:
		_sound_cooldown = maxf(0.0, _sound_cooldown - delta)
	elif get_contact_count() > 0 and maxf(speed, _previous_speed) > 1.8:
		# Contact reporting follows the physics solve. A hard landing may
		# already have lost its velocity when the contact becomes visible.
		_sound_cooldown = 0.45
		AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav", false, -12.0)
	_previous_speed = speed
