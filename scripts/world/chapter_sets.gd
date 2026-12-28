extends Node3D
## Chapter I locations in the Puerto Solís world coordinate system.

const HOME := "res://assets/kits/home/"
const CAST := "res://assets/kits/cast/"
const RIG := preload("res://scripts/character/character_rig.gd")
var world: Node
var mateo: Node3D
var visitor: Node3D
var customer: Node3D
var taxi: Node3D
var bag: Node3D
var wrench: Node3D
var door: Node3D
var photo: Node3D
var shutter: Node3D
var visitor_car: Node3D
var customer_car: Node3D
var storm: GPUParticles3D


func build(level: Node) -> void:
	world = level
	mateo = world.mateo_companion.rig
	visitor = _actor("char_antagonist", "attendant")
	customer = _actor("char_graviera_customer", "driver")
	door = world.get_node("WilhelmDoor")
	taxi = world.get_node("CoastalTerminal/ArrivalTaxi")
	bag = world.wilhelm_rig.get_node("CanvasDuffel")
	photo = _photograph()
	_build_coast()
	_build_hospital()
	visitor_car = world._add_prop(self, "res://assets/vehicles/mateo_sedan_1974.glb", Vector3(2, 0.05, 137), 180)
	customer_car = world._add_prop(self, "res://assets/vehicles/hector_taxi_1974.glb", Vector3(6, 0.05, 146), 90)
	shutter = _box(Vector3(13.4, 2.0, 145), Vector3(0.15, 4, 13), Color("647678"))
	wrench = Node3D.new()
	add_child(wrench)
	var steel := Color("89979c")
	for part in [[Vector3(0,0.19,0), Vector3(0.035,0.38,0.024)],
			[Vector3(0,0.38,0), Vector3(0.11,0.04,0.024)],
			[Vector3(-0.043,0.42,0), Vector3(0.025,0.06,0.024)],
			[Vector3(0.043,0.42,0), Vector3(0.025,0.06,0.024)]]:
		var mesh := _box(part[0],part[1],steel)
		mesh.reparent(wrench, false)
	storm = GPUParticles3D.new()
	storm.amount = 1400
	storm.lifetime = 1.4
	storm.position = Vector3(9, 9, 145)
	var rain := ParticleProcessMaterial.new()
	rain.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(10, 1, 12)
	rain.gravity = Vector3(0, -17, 0)
	storm.process_material = rain
	var drop := BoxMesh.new()
	drop.size = Vector3(0.009, 0.16, 0.009)
	drop.material = world._make_mat(Color("b6cbd9"))
	storm.draw_pass_1 = drop
	add_child(storm)
	storm.emitting = false
	visitor.hide()
	customer.hide()
	visitor_car.hide()
	customer_car.hide()
	shutter.hide()
	wrench.hide()


func _actor(id: String, outfit: String) -> Node3D:
	var actor := RIG.new()
	actor.character_id = id
	actor.model_path = CAST + outfit + ".glb"
	add_child(actor)
	return actor


func _box(pos: Vector3, size: Vector3, shade: Color, solid := false) -> MeshInstance3D:
	return world._add_static_box(self, pos, size, world._make_mat(shade), solid)


func _photograph() -> Node3D:
	var image: Node3D = world._add_prop(self, "res://assets/memory/damaged_photograph_prop.glb", Vector3(35.15, 1.02, -3.14), 0, 1.5)
	image.rotation_degrees.x = 90
	var portrait := Sprite3D.new()
	portrait.texture = load("res://assets/ui/backgrounds/bg_home_screen.png")
	portrait.pixel_size = 0.14 / portrait.texture.get_width()
	portrait.rotation_degrees.x = -90
	portrait.position = Vector3(0,0.014,0)
	portrait.modulate = Color("e0c5a1")
	image.add_child(portrait)
	return image


func _build_coast() -> void:
	# Shop and spare room sit off the coastal road. The beach path follows its western verge.
	world._add_prop(self, "res://assets/architecture/bldg_market_rosa.glb", Vector3(-13,0,71), 90)
	for z in [55, 75, 96, 120]:
		world._add_prop(self,"res://assets/kits/coast/PalmTree_4.glb",Vector3(-18,0,z),z,2.2)
	_box(Vector3(-12,0.02,97), Vector3(8,0.04,60), Color("d9bd8a"))
	_box(Vector3(-25,0.02,97), Vector3(18,0.04,60), Color("3c959c"))
	_box(Vector3(12,0.05,117),Vector3(10,0.1,9),Color("ba986f"),true)
	_box(Vector3(12,1.6,121.4),Vector3(10,3.2,0.2),Color("e1c99e"),true)
	_box(Vector3(16.9,1.6,117),Vector3(0.2,3.2,9),Color("e1c99e"),true)
	_box(Vector3(12,3.25,117),Vector3(10.5,0.2,9.5),Color("ae5737"))
	world._add_prop(self,HOME+"Bed_Single.glb",Vector3(14,0.1,119),90,0.53)
	world._add_prop(self,HOME+"Table_RoundSmall.glb",Vector3(10,0.1,118),0,0.64)
	world._add_prop(self,HOME+"Pot.glb",Vector3(10,0.84,118),0,0.16)
	world._add_prop(self,HOME+"Chair_1.glb",Vector3(9,0.1,118),-90,0.62)
	world._add_prop(self,HOME+"Chair_1.glb",Vector3(11,0.1,118),90,0.62)


func _build_hospital() -> void:
	var white := Color("dce5df")
	_box(Vector3(46,0.05,163),Vector3(10,0.1,9),Color("b4c5c1"),true)
	_box(Vector3(46,1.6,167.4),Vector3(10,3.2,0.2),white,true)
	_box(Vector3(50.9,1.6,163),Vector3(0.2,3.2,9),white,true)
	_box(Vector3(41.1,1.6,163),Vector3(0.2,3.2,9),white,true)
	_box(Vector3(46,3.25,163),Vector3(10,0.2,9),white)
	world._add_prop(self,HOME+"Bed_Single.glb",Vector3(46,0.1,164),0,0.56)
	world._add_prop(self,HOME+"Chair_1.glb",Vector3(47.4,0.1,164),-90,0.62)
	world._add_prop(self,HOME+"Window_Large1.glb",Vector3(46,0.95,167.2),180,1.35)
	world._add_prop(self,HOME+"Desk.glb",Vector3(43,0.1,166),180,0.8)
	world._add_prop(self,"res://assets/kits/clinic/FirstAidKit.glb",Vector3(43,0.84,166),0,0.28)
	var light := OmniLight3D.new()
	light.position = Vector3(46,2.7,162)
	light.omni_range = 9
	light.light_energy = 2.0
	add_child(light)
