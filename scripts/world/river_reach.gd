extends "res://scripts/world/water_volume.gd"
const River := preload("res://scripts/world/esperanza.gd")
const Geo := preload("res://scripts/world/island_geography.gd")
const WATER := preload("res://scripts/world/river_surface.gdshader")
var drift: Array[MeshInstance3D] = []
var fog := Environment.new()
var marine := Environment.new()
var submerged_camera: Camera3D
var previous: Environment

func _ready() -> void:
	name = "RioEsperanza"
	super()
	_make_water()
	_bridge()
	_spray()
	_sound()
	_driftwood()
	fog.fog_enabled = true
	fog.fog_light_color = Color("307976")
	fog.fog_density = .16
	fog.background_mode = Environment.BG_COLOR
	fog.background_color = Color("225953")
	marine.fog_enabled = true
	marine.fog_light_color = Color("216478")
	marine.background_mode = Environment.BG_COLOR
	marine.background_color = Color("103446")

# Use the same grid and diagonal as the indexed terrain for partial cells.
func bed_at(p: Vector2) -> float:
	var step := Vector2(2 if p.x >= -256 else 4,2)
	var a := (p/step).floor()*step
	var f := (p-a)/step
	var b := Geo.base_height(a+Vector2(step.x,0))
	var c := Geo.base_height(a+Vector2(0,step.y))
	if f.x+f.y > 1:
		return Geo.base_height(a+step)*(f.x+f.y-1)+b*(1-f.y)+c*(1-f.x)
	return Geo.base_height(a)*(1-f.x-f.y)+b*f.x+c*f.y

func contains_horizontal(point: Vector3) -> bool:
	return is_finite(surface_at(point))

func surface_at(point: Vector3) -> float:
	var local := to_local(point)
	var p := Vector2(local.x,local.z)
	var h := River.level(p)
	return global_position.y+h if is_finite(h) and bed_at(p) < h else -INF

func flow_at(point: Vector3) -> Vector3:
	var local := to_local(point)
	return River.current(Vector2(local.x,local.z)) if contains_horizontal(point) else Vector3.ZERO

func _make_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var start := 0
	var travel_time := 0.0
	for s in range(River.SOURCE,River.MOUTH+1):
		var row := River.section(s)
		var falling := s >= River.LIP and s <= River.POOL
		var y := row.y
		if falling:
			# Gravity drop from a horizontal lip. Impact four metres downstream.
			y = 26.0 - .5*9.81*pow((s-River.LIP)/sqrt(8.0*9.81/14.0),2)
		var z := River.center(s)
		var speed := River.current(Vector2(-s,z)).length()
		# Advect a stable phase along the reach. Multiplying time by local
		# speed would stretch the waves unboundedly at speed transitions.
		if s > River.SOURCE:
			travel_time += 1.0/maxf(.38,speed)
		var foam := 1.0-smoothstep(68,81,s) if s >= River.LIP else .0
		for j in 17:
			var side := (j-8)/8.0
			st.set_uv(Vector2(travel_time,side))
			st.set_uv2(Vector2(speed,foam))
			st.add_vertex(Vector3(-s,y,z+side*row.z))
			if s > River.SOURCE and j > 0:
				var k := start+j
				for idx in [k-18,k-17,k-1,k-17,k,k-1]: st.add_index(idx)
		start += 17
	st.generate_normals()
	var surface := MeshInstance3D.new()
	surface.name = "RiverAndFalls"
	surface.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	surface.material_override = mat
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)

func _wood(at: Vector3, size: Vector3, shade: Color) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = shade
	mat.roughness = .91
	box.material = mat
	piece.mesh = box
	piece.visibility_range_end = 340
	piece.position = at
	add_child(piece)
	return piece

func _bridge() -> void:
	var deck := Vector3(-River.BRIDGE,2.06,River.center(River.BRIDGE))
	var body := StaticBody3D.new()
	body.name = "TimberFootbridge"
	body.position = deck
	add_child(body)
	for i in 56:
		_wood(deck+Vector3(0,-.09,i*.5-13.75),Vector3(3,.18,.485),Color("936747").darkened(.035*(i%4)))
	for side in [-1,1]:
		for y in [-.30,1.0]:
			_wood(deck+Vector3(side*1.36,y,0),Vector3(.16,.16,28),Color("593c2a"))
		for i in range(-12,13,4):
			var at := deck+Vector3(side*1.36,0,i)
			var bottom := bed_at(Vector2(at.x,at.z))-.26
			var top := deck.y+1.12
			at.y = (top+bottom)*.5
			_wood(at,Vector3(.2,top-bottom,.2),Color("64412a"))
			var post := CollisionShape3D.new()
			var beam := BoxShape3D.new()
			beam.size = Vector3(.2,top-bottom,.2)
			post.shape = beam
			post.position = at-deck
			body.add_child(post)
	for side in [-1,0,1]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3,.18,28) if side == 0 else Vector3(.18,1.1,28)
		shape.position = Vector3(side*1.36,-.09 if side == 0 else .55,0)
		shape.shape = box
		body.add_child(shape)

func _spray() -> void:
	var spray := CPUParticles3D.new()
	spray.position = Vector3(-69,12.1,River.center(69))
	spray.visibility_range_end = 240
	spray.amount = 135
	spray.lifetime = 1.25
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(.7,.1,4.5)
	spray.direction = Vector3(-.48,1,0)
	spray.spread = 40
	spray.initial_velocity_min = 2.1
	spray.initial_velocity_max = 5.6
	spray.gravity = Vector3.DOWN*9.81
	var drop := SphereMesh.new()
	drop.radial_segments = 6
	drop.rings = 3
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.78,.94,1,.32)
	drop.material = mat
	spray.mesh = drop
	spray.scale_amount_min = .065
	spray.scale_amount_max = .37
	add_child(spray)
	var mist := CPUParticles3D.new()
	mist.position = spray.position
	mist.visibility_range_end = 240
	mist.amount = 40
	mist.lifetime = 2.4
	mist.emission_shape = spray.emission_shape
	mist.emission_box_extents = spray.emission_box_extents
	mist.direction = Vector3(-.6,1,0)
	mist.initial_velocity_min = .4
	mist.initial_velocity_max = 1.5
	mist.gravity = Vector3(-.15,.12,0)
	var cloud := drop.duplicate() as SphereMesh
	var haze := mat.duplicate() as StandardMaterial3D
	haze.albedo_color = Color(.82,.96,1,.07)
	cloud.material = haze
	mist.mesh = cloud
	mist.scale_amount_min = .8
	mist.scale_amount_max = 2.4
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	haze.vertex_color_use_as_albedo = true
	mist.color_ramp = fade
	add_child(mist)

func _sound() -> void:
	# Original low-pass filtered noise with different playback rates per reach.
	var rng := RandomNumberGenerator.new()
	rng.seed = 561
	var pcm := PackedByteArray()
	pcm.resize(44100*2)
	var low := 0.0
	for i in 44100:
		var noise := rng.randf_range(-1,1)
		low = lerpf(low,noise,.084)
		pcm.encode_s16(i*2,int(clampf(.12*noise+low*1.32,-1,1)*30000))
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = 44100
	stream.data = pcm
	for s in [68,110,298,480,580]:
		var source := AudioStreamPlayer3D.new()
		source.stream = stream
		source.position = Vector3(-s,River.section(s).y+1,River.center(s))
		source.max_distance = 95 if s == 68 else 34
		source.volume_db = -6 if s == 68 else -21
		source.pitch_scale = .81 if s == 68 else 1.15+s*.0003
		add_child(source)
		if DisplayServer.get_name() != "headless": source.play()

func _driftwood() -> void:
	for s in [284,339,415,534]:
		var stick := _wood(Vector3(-s,River.section(s).y,River.center(s)),Vector3(1.15,.11,.13),Color("684127"))
		drift.append(stick)

func _physics_process(delta: float) -> void:
	for stick in drift:
		var p := stick.position
		var velocity := flow_at(to_global(p))
		if velocity.is_zero_approx(): continue
		p += velocity*delta
		p.y = River.section(-p.x).y+.022
		stick.position = p
		stick.rotation.y = atan2(velocity.z,-velocity.x)

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var water: Node3D = at(get_tree(),cam.global_position) if cam else null
	var effect: Environment = null
	if water:
		var depth: float = water.surface_at(cam.global_position)-cam.global_position.y
		if depth > 0:
			effect = fog if water == self else marine
			effect.fog_density = clampf(.09+depth*.015,.09,.36)
			effect.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			effect.ambient_light_color = effect.fog_light_color
			effect.ambient_light_energy = .8*exp(-depth*.12)
	if is_instance_valid(submerged_camera) and (cam != submerged_camera or cam.environment != effect):
		_restore_camera()
	if cam and effect and not is_instance_valid(submerged_camera):
		submerged_camera = cam
		previous = cam.environment
		cam.environment = effect

func _restore_camera() -> void:
	if is_instance_valid(submerged_camera) and submerged_camera.environment in [fog,marine]:
		submerged_camera.environment = previous
	submerged_camera = null

func _exit_tree() -> void:
	_restore_camera()
