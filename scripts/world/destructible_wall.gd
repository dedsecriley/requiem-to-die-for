extends Node3D
## Controlled Pre-Fractured Destructible Masonry Wall for the Opening Wartime Memory Cinematic.
## Sleeps cleanly at zero physics cost until triggered; activates 12 bounded RigidBody3D masonry
## chunks obeying 9.81 m/s^2 gravity + floor collisions + dust particles (no explosive recipes).

var is_collapsed: bool = false
var _chunks: Array[RigidBody3D] = []
var _dust_particles: CPUParticles3D = null


func _ready() -> void:
	_build_prefractured_wall()


func _build_prefractured_wall() -> void:
	var mat_plaster := StandardMaterial3D.new()
	mat_plaster.albedo_color = Color(0.56, 0.51, 0.44)
	mat_plaster.roughness = 0.92
	var mat_brick := StandardMaterial3D.new()
	mat_brick.albedo_color = Color(0.42, 0.24, 0.18)
	mat_brick.roughness = 0.90

	# 4 columns x 3 rows of pre-fractured masonry blocks (total 12 bounded RigidBody3D chunks)
	for row in range(3):
		for col in range(4):
			var rb := RigidBody3D.new()
			rb.name = "WallChunk_%d_%d" % [row, col]
			rb.mass = randf_range(18.0, 38.0)
			rb.freeze = true
			rb.sleeping = true
			rb.collision_layer = 8 # Layer 4: DynamicProps
			rb.collision_mask = 1 | 2 | 4 | 8 | 16 # StaticEnv, Characters, Vehicles, DynamicProps, DoorsAndHinges
			rb.position = Vector3((float(col) - 1.5) * 0.72, 0.45 + float(row) * 0.72, 0.0)

			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.68, 0.68, 0.36)
			mi.mesh = bm
			mi.material_override = mat_brick if (row + col) % 2 == 0 else mat_plaster
			rb.add_child(mi)

			var cs := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(0.66, 0.66, 0.34)
			cs.shape = shape
			rb.add_child(cs)

			add_child(rb)
			_chunks.append(rb)

	# Bounded dust cloud particle burst
	_dust_particles = CPUParticles3D.new()
	_dust_particles.emitting = false
	_dust_particles.one_shot = true
	_dust_particles.amount = 36
	_dust_particles.lifetime = 2.6
	_dust_particles.explosiveness = 0.85
	_dust_particles.direction = Vector3(0.0, 0.6, 1.0)
	_dust_particles.spread = 55.0
	_dust_particles.initial_velocity_min = 1.4
	_dust_particles.initial_velocity_max = 3.8
	_dust_particles.gravity = Vector3(0.0, -0.6, 0.0)
	var dm := SphereMesh.new()
	dm.radius = 0.38
	dm.height = 0.76
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.54, 0.50, 0.44, 0.45)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.roughness = 1.0
	dm.material = dmat
	_dust_particles.mesh = dm
	_dust_particles.position = Vector3(0.0, 1.2, 0.3)
	add_child(_dust_particles)


func trigger_collapse(impulse_dir: Vector3 = Vector3(0.15, 0.35, 1.0), strength: float = 115.0) -> void:
	if is_collapsed:
		return
	is_collapsed = true
	var dir := impulse_dir.normalized()
	for rb in _chunks:
		if not is_instance_valid(rb):
			continue
		rb.freeze = false
		rb.sleeping = false
		var jitter := Vector3(randf_range(-0.25, 0.25), randf_range(0.05, 0.35), randf_range(0.1, 0.4))
		rb.apply_central_impulse((dir + jitter).normalized() * strength)
		rb.apply_torque_impulse(Vector3(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)))
	if _dust_particles:
		_dust_particles.restart()
		_dust_particles.emitting = true


func reset_wall() -> void:
	is_collapsed = false
	var idx := 0
	for row in range(3):
		for col in range(4):
			if idx < _chunks.size():
				var rb := _chunks[idx]
				rb.freeze = true
				rb.sleeping = true
				rb.linear_velocity = Vector3.ZERO
				rb.angular_velocity = Vector3.ZERO
				rb.position = Vector3((float(col) - 1.5) * 0.72, 0.45 + float(row) * 0.72, 0.0)
				rb.rotation = Vector3.ZERO
			idx += 1


func get_chunk_count() -> int:
	return _chunks.size()
