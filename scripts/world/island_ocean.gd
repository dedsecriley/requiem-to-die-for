extends "res://scripts/world/water_volume.gd"
## All distances are metres. The two swell vectors store kx, kz, amplitude
## and angular frequency. Both the GPU and physics use these same coefficients.
const River := preload("res://scripts/world/esperanza.gd")
const Geo := preload("res://scripts/world/island_geography.gd")
const SEA := preload("res://scripts/world/island_sea.gdshader")
var swell := _wave(Vector2(.35,-1),24,.115)
var chop := _wave(Vector2(-.74,-1),11,.048)
var seconds := 0.0
var tide := 0.0
var material := ShaderMaterial.new()
var ground: ShaderMaterial
var flotsam: Array[MeshInstance3D] = []

static func _wave(direction: Vector2, wavelength: float, amplitude: float) -> Vector4:
	var k := TAU/wavelength
	var v := direction.normalized()*k
	return Vector4(v.x,v.y,amplitude,sqrt(9.81*k))

static func _sample(w: Vector4, p: Vector2, t: float) -> float:
	return w.z*sin(p.x*w.x+p.y*w.y-w.w*t)

static func exposure(p: Vector2) -> float:
	# Fade the marine swell into the sheltered Río Esperanza estuary.
	return smoothstep(.88,1.03,(p/Vector2(1380,940)).length())*smoothstep(70,190,p.distance_to(Vector2(-720,-787)))

func surface_at(point: Vector3) -> float:
	if not contains_horizontal(point): return -INF
	var local := to_local(point)
	var p := Vector2(local.x,local.z)
	if River.level(p) > 0: return -INF
	return global_position.y+exposure(p)*(tide+_sample(swell,p,seconds)+_sample(chop,p,seconds))

func flow_at(point: Vector3) -> Vector3:
	var local := to_local(point)
	var p := Vector2(local.x,local.z)
	var normal := Vector2(p.x/1380.0,p.y/940.0).normalized()
	var drift := normal.orthogonal()*.18-normal*(.035+.055*sin(seconds*.65))
	return Vector3(drift.x,0,drift.y)*exposure(p)

func _ready() -> void:
	super()
	extent = Vector2(8000,8000)
	var surface := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(512,512)
	mesh.subdivide_width = 255
	mesh.subdivide_depth = 255
	material.shader = SEA
	var channel := Image.create(River.MOUTH+1,1,false,Image.FORMAT_RGF)
	for s in channel.get_width():
		channel.set_pixel(s,0,Color(River.center(s),River.section(s).z,0))
	material.set_shader_parameter("channel",ImageTexture.create_from_image(channel))
	material.set_shader_parameter("swell",swell)
	material.set_shader_parameter("chop",chop)
	mesh.material = material
	surface.mesh = mesh
	surface.custom_aabb = AABB(Vector3(-4000,-1,-4000),Vector3(8000,2,8000))
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	_sync()
	_spawn_debris()

func _sync() -> void:
	# Two tides per game day. Wave time follows physics, including pause.
	tide = .12*sin((float(get_node("/root/TimeWeatherManager").get("time_of_day_hours"))-14.5)*TAU/12)
	material.set_shader_parameter("seconds",seconds)
	material.set_shader_parameter("tide",tide)
	if ground: ground.set_shader_parameter("tide",tide)

func _spawn_debris() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("805535")
	for i in 12:
		var branch := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.height = .8+.17*(i%5)
		mesh.bottom_radius = .08
		mesh.top_radius = .045
		mesh.radial_segments = 7
		mesh.material = wood
		branch.mesh = mesh
		branch.position = Vector3(-75+i*13,0,937+13*sin(i*4.0))
		branch.rotation.z = PI*.5
		branch.visibility_range_end = 140
		add_child(branch)
		flotsam.append(branch)

func _physics_process(delta: float) -> void:
	seconds += delta
	_sync()
	for branch in flotsam:
		var p := branch.position
		var next := p+flow_at(to_global(p))*delta
		var h := surface_at(to_global(next))-global_position.y
		if not is_finite(h) or Geo.base_height(Vector2(next.x,next.z)) > h-.09: continue
		next.y = h+.025
		branch.position = next
		var slope := surface_at(to_global(next+Vector3.RIGHT*.5))-surface_at(to_global(next-Vector3.RIGHT*.5))
		branch.rotation.z = PI*.5+atan(slope)
