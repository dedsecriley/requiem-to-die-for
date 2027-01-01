extends Node3D
## Local scenery samples the same climate as the car, clock and pedestrians.
var world
var leaves: Array[Node3D] = []
var wire: Array[Node3D] = []
var rain := CPUParticles3D.new()
var pools: Array[MeshInstance3D] = []
var moths: Array[Node3D] = []
var last_light := -1.0
var windows: Array[StandardMaterial3D] = []
var line: Array[Node3D] = []
var elapsed := 0.0
var ripple := MeshInstance3D.new()
var wave := 1.0
var shelter := Vector2(6,94)

static func part(parent: Node3D, pos: Vector3, size: Vector3, color: Color, round_shape := false) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if color.a < 1: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	obj.mesh = SphereMesh.new() if round_shape else BoxMesh.new()
	if round_shape:
		obj.mesh.radial_segments = 10
		obj.mesh.rings = 5
		size.y *= 0.5
	obj.material_override = mat
	obj.position = pos
	obj.scale = size
	parent.add_child(obj)
	return obj

func _ready() -> void:
	world = get_parent()
	var base: Vector3 = world._ground(shelter)
	world._box(self,base+Vector3(0,2.7,0),Vector3(6,0.18,3.6),Color("#ac573f"))
	for x in [-2.8,2.8]:
		world._box(self,base+Vector3(x,1.3,1.5),Vector3(0.12,2.6,0.12),Color("#805638"))
	world._box(self,base+Vector3(0,0.5,1.2),Vector3(4,1,0.58),Color("#995633"))
	part(self,base+Vector3(0,2.33,1.5),Vector3(5.6,0.02,0.02),Color("#302c28"))
	for i in 5:
		line.append(part(self,base+Vector3(i-2,2.1,1.5),Vector3(0.7,0.48,0.03),Color("#dfba88") if i%2 else Color("#ba5642")))
		part(self,base+Vector3(i*0.65-1.3,1.1,1.2),Vector3(0.22,0.21,0.22),Color("#ffad49"),true)
	for i in 14:
		leaves.append(part(self,base,Vector3(0.14,0.012,0.07),Color("#c8a04c") if i%2 else Color("#597335"),true))
	for i in 10:
		wire.append(part(self,base,Vector3(1.04,0.023,0.023),Color("#312a2a")))
	for glass in get_tree().get_nodes_in_group("island_windows"):
		windows.append(glass.material_override)
	for building in world.get_children():
		if building.has_meta("shop"):
			var window = part(building,Vector3(4,1.55,1.51),Vector3(2,0.9,0.03),Color("#414046"))
			windows.append(window.material_override)
	for lamp in world.lamps:
		for i in 4:
			moths.append(part(lamp,Vector3.ZERO,Vector3.ONE*0.028,Color("#ffe2a0")))
	for p in [Vector2(9,88),Vector2(4,87),Vector2(12,90)]:
		var pool = part(self,world._ground(p,0.065),Vector3(2,0.025,1.4),Color("#55738eaa"),true)
		pool.material_override.roughness = 0.05
		pools.append(pool)
	ripple.mesh = TorusMesh.new()
	ripple.mesh.inner_radius = 0.43
	ripple.mesh.outer_radius = 0.46
	add_child(ripple)
	rain.emitting = false
	rain.amount = 850
	rain.lifetime = 1.2
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(10,0.2,10)
	rain.direction = Vector3.DOWN
	rain.spread = 3
	rain.initial_velocity_min = 10
	rain.initial_velocity_max = 13
	rain.mesh = BoxMesh.new()
	rain.mesh.size = Vector3(0.012,0.22,0.012)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	rain.mesh.material = mat
	add_child(rain)
	for i in 5:
		var animal = preload("res://scripts/world/station_animal.gd").new()
		animal.kind = ["dog","cat","crow","crow","crow"][i]
		animal.spot = Vector2(5+i*1.2,91-i%2)
		animal.roost = shelter+Vector2(i-2,0.35)
		world.add_child(animal)
		animal.build(part)

func _process(delta: float) -> void:
	elapsed += delta
	var c := TimeWeatherManager.climate
	var p: Vector3 = world.mateo_car.position if world.mateo_car.is_occupied else world.player.position
	rain.position = p+Vector3.UP*9
	rain.emitting = c.y > 0.05 and not world.under_cover(p)
	rain.color = Color(0.8,0.91,1,c.y*0.72)
	rain.gravity = Vector3(c.z*5,-9,0)
	if world.terrain.get("_tree_canopy") and world.terrain._tree_canopy.material:
		world.terrain._tree_canopy.material.set_shader_parameter("wind",c.z)
	world.terrain._road_material.roughness = 0.85-TimeWeatherManager.wetness*0.72
	var gust := c.z*(0.22 if AccessibilityManager.reduced_motion else 1.0)
	for i in line.size(): line[i].rotation.x = sin(elapsed*3+i)*0.6*gust
	for i in leaves.size():
		var leaf := leaves[i]
		leaf.visible = gust>0.16
		if not leaf.visible: continue
		var u := fposmod(elapsed*0.16+i*0.37,1)
		leaf.position = Vector3(1+u*15,world.lamps[0].position.y-3.12+(1-u)*1.9,84+i%10+sin(u*8+i))
		leaf.rotation = Vector3(elapsed*3+i,elapsed,elapsed*5)
	for i in wire.size():
		var a: Vector3 = world.lamps[0].position
		var b: Vector3 = world.lamps[1].position
		var start := cable(a,b,i*0.1,gust)
		var end := cable(a,b,(i+1)*0.1,gust)
		wire[i].position = (start+end)*0.5
		wire[i].quaternion = Quaternion(Vector3.RIGHT,start.direction_to(end))
		wire[i].scale.x = start.distance_to(end)
	var light := TimeWeatherManager.daylight()
	if absf(light-last_light)>0.005:
		last_light = light
		for i in windows.size():
			windows[i].emission_enabled = light < 0.3+0.1*(i%5)
			windows[i].emission = Color("#ffc279")
	for i in moths.size():
		var t := elapsed*3+i*2
		moths[i].visible = moths[i].get_parent().light_energy > 0.4
		moths[i].position = Vector3(cos(t),sin(t*1.7)*0.5,sin(t))*0.39
	wave += delta*1.8
	for pool in pools:
		pool.visible = TimeWeatherManager.wetness > 0.08
		pool.scale.x = 2*maxf(0.02,TimeWeatherManager.wetness)
		if pool.visible and wave >= 1 and p.distance_to(pool.position) < pool.scale.x*0.42 and world.player.velocity.length() > 0.4:
			wave = 0
			ripple.position = Vector3(p.x,pool.position.y+0.025,p.z)
	ripple.visible = wave < 1
	ripple.scale = Vector3(maxf(wave,0.01),0.18,maxf(wave,0.01))

func cable(a: Vector3,b: Vector3,t: float,gust: float) -> Vector3:
	return a.lerp(b,t)+Vector3(0,-0.55,0.3*gust*sin(elapsed*2))*sin(t*PI)
