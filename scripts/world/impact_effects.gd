extends Node3D
## Short lived effects in scene coordinates. No imported resources or global timescale changes.
static func burst(world: Node3D, point: Vector3, blood: bool) -> void:
	if blood and not AccessibilityManager.blood_effects:
		return
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.amount = 19 if blood else 34
	particles.explosiveness = 1.0
	particles.lifetime = 0.58 if blood else 1.35
	particles.direction = Vector3.UP
	particles.spread = 78
	particles.gravity = Vector3.DOWN * (9.0 if blood else 1.2)
	particles.initial_velocity_min = 0.6
	particles.initial_velocity_max = 1.8 if blood else 3.6
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.radius = 0.032 if blood else 0.32
	mesh.height = mesh.radius*2
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("#782626") if blood else Color(0.36,0.31,0.26,0.6)
	mesh.material = material
	particles.mesh = mesh
	world.add_child(particles)
	particles.global_position = point
	particles.emitting = true
	var fade := particles.create_tween()
	fade.tween_property(material,"albedo_color:a",0.0,particles.lifetime)
	fade.tween_callback(particles.queue_free)
	if not blood and not AccessibilityManager.reduced_motion:
		var light := OmniLight3D.new()
		light.light_color = Color("#ffae57")
		light.omni_range = 8
		light.light_energy = 4
		particles.add_child(light)
		light.create_tween().tween_property(light,"light_energy",0.0,0.23)

static func blast(world: Node3D, center: Vector3, radius: float) -> void:
	if not GameState.combat_authorized or radius <= 0 or CinematicDirector.is_playing:
		return
	burst(world,center,false)
	AudioManager.play_sfx("res://assets/audio/sfx/distant_blast.wav",true,-8)
	for obj in world.get_children():
		if not obj is Node3D:
			continue
		if obj.has_method("hear_danger"):
			obj.hear_danger(center,24)
		var target: Vector3 = obj.global_position
		if obj.has_method("take_impact") or obj is CharacterBody3D or obj.has_method("trigger_collapse"):
			target += Vector3.UP
		var diff := target-center
		var power := clampf(1.0-diff.length()/radius,0,1)
		if power <= 0:
			continue
		if obj.has_method("trigger_collapse"):
			obj.trigger_collapse(diff.normalized()+Vector3.UP*0.4,85*power)
			continue
		var query := PhysicsRayQueryParameters3D.create(center,target,1|4|16)
		var hit := world.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit.collider != obj:
			continue
		if obj.has_method("take_impact"):
			obj.take_impact(center,power*105)
		elif obj == world.get("player"):
			if HealthSystem.apply_damage(power*42,"blast",diff.normalized()):
				obj._impact_left = 0.18
				burst(world,target,true)
		elif obj is RigidBody3D:
			obj.apply_central_impulse((diff.normalized()+Vector3.UP*0.5)*minf(obj.mass,40)*power*4)
			if obj.has_method("apply_vehicle_damage"):
				obj.apply_vehicle_damage(48*power)
