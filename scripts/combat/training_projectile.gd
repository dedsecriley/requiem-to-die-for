extends Node3D
## Fictional gameplay projectile: swept motion and finite lifespan. No external asset.
var velocity := Vector3.ZERO
var shooter: CharacterBody3D
var spec: Dictionary = {}
var life := 2.0
var exploded := false

func _ready() -> void:
	var marker := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = .04
	mesh.height = .08
	marker.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("444c37")
	material.roughness = .78
	marker.material_override = material
	add_child(marker)

func _physics_process(delta: float) -> void:
	if exploded or CinematicDirector.is_playing or not is_instance_valid(shooter):
		queue_free()
		return
	var from := global_position
	velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity",9.81))*delta
	var to := from+velocity*delta
	var q := PhysicsRayQueryParameters3D.create(from,to,EnginePhysicsCore.SHOT_MASK,[shooter.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position = hit.position+hit.normal*.04
		if spec.kind=="throwable" and life>.1:
			velocity = velocity.bounce(hit.normal)*.3
		else:
			_explode()
	else:
		global_position = to
	life -= delta
	if life<=0: _explode()

func _explode() -> void:
	if exploded: return
	exploded = true
	var sphere := SphereShape3D.new()
	sphere.radius = 2.5 # Game balancing radius shared by fictional training effects.
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sphere
	q.transform = global_transform
	q.exclude = [shooter.get_rid()]
	q.collision_mask = 2|16
	var space := get_world_3d().direct_space_state
	var seen := {}
	for result: Dictionary in space.intersect_shape(q,24):
		var target: Node3D = result.collider
		if seen.has(target.get_instance_id()) or not target.has_method("receive_combat_hit"): continue
		if not target.is_sparring_target and not GameState.combat_authorized: continue
		var sight := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.10,target.global_position+Vector3.UP*.8,1|4|8|16,[shooter.get_rid(),target.get_rid()])
		if not space.intersect_ray(sight).is_empty(): continue
		seen[target.get_instance_id()] = true
		var weight := 1.0-clampf(global_position.distance_to(target.global_position+Vector3.UP*.8)/sphere.radius,0,1)
		target.receive_combat_hit(float(spec.projectile_damage)*weight,15.0*weight,(target.global_position-global_position).normalized(),false)
	AudioManager.play_sfx("res://assets/audio/sfx/distant_blast.wav",false,-15)
	queue_free()
