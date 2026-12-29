extends Node3D
## Sample motion from the cutscene clock, including the first ground strike and bounce.
var fragments: Array[MeshInstance3D] = []
var velocities: Array[Vector3] = []
var clouds: Array[MeshInstance3D] = []
var fuel := false


func build(crash: bool, seed_value: int) -> void:
	fuel = crash
	hide()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color("493423")
	earth.roughness = 1.0
	var chunk := PrismMesh.new()
	chunk.material = earth
	for i in (48 if fuel else 28):
		var piece := MeshInstance3D.new()
		piece.mesh = chunk
		var size := rng.randf_range(0.035,0.21)
		piece.scale = Vector3(size,size*0.57,size*rng.randf_range(0.5,1.6))
		add_child(piece)
		fragments.append(piece)
		var speed := rng.randf_range(1.2,4.2)
		velocities.append(Vector3(speed,rng.randf_range(2.0,9.8),0).rotated(Vector3.UP,rng.randf_range(0,TAU)))
	var shader := preload("res://cinematics/opening/vfx/blast_cloud.gdshader")
	var quad := QuadMesh.new()
	for i in 14:
		var puff := MeshInstance3D.new()
		puff.mesh = quad
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("offset",float(i)*3.7)
		mat.set_shader_parameter("fuel",fuel)
		puff.material_override = mat
		add_child(puff)
		clouds.append(puff)


func sample_at(age: float, intensity: float) -> void:
	visible = age >= 0 and age < 4.5
	if not visible:
		return
	for i in fragments.size():
		var part := fragments[i]
		var v := velocities[i]
		var hit := 2.0*v.y/9.81
		var bounce := clampf(age-hit,0,hit*0.19)
		var flight := minf(age,hit)
		part.position = Vector3(v.x,0,v.z)*(flight+0.35*bounce)
		part.position.y = part.scale.y*0.5 + flight*(v.y-4.905*flight)+bounce*(0.19*v.y-4.905*bounce)
		part.rotation = Vector3(1.4,0.7,0.4)*(flight+bounce)*(6+i%8)
		part.scale.y = part.scale.x * 0.57 * (1.0-smoothstep(3.0,4.5,age))
		if age >= hit:
			part.rotation.x = 0
			part.rotation.z = 0
	for i in clouds.size():
		var puff := clouds[i]
		var t := maxf(0,age-i*0.025)
		var spread := (1.0-exp(-4*t))*(2.9 if fuel else 1.65)
		puff.position = Vector3(cos(i*2.4)*spread,0.4+t*(1.15+i%4*0.58),sin(i*2.4)*spread)
		puff.scale = Vector3.ONE * (0.05+spread*(1.3+0.1*(i%5))+t*0.9)
		puff.material_override.set_shader_parameter("age",t)
		puff.material_override.set_shader_parameter("strength",intensity)
