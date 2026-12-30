extends RefCounted
## Metres in world XZ. The map and the physical partitions use the same endpoints.
const WALLS := [
	[Vector2(41.5,-4.2),Vector2(41.5,0.55),false,0.22],
	[Vector2(41.5,2.05),Vector2(41.5,4.15),false,0.22],
	[Vector2(41.5,-0.6),Vector2(45,-0.6),false,0.2],
	[Vector2(45,-0.6),Vector2(45,4.15),false,0.2],
	[Vector2(41.5,4.15),Vector2(45,4.15),false,0.2],
	[Vector2(65.5,4),Vector2(69.2,4),false,0.2],
	[Vector2(70.8,4),Vector2(74.5,4),false,0.2],
	[Vector2(65.5,1.5),Vector2(68,1.5),true,0.16],
	[Vector2(72,1.5),Vector2(74.5,1.5),true,0.16],
]
const MATEO := [
	[Vector2(7.1,112.5),Vector2(11.2,112.5),false,0.2],
	[Vector2(12.8,112.5),Vector2(16.9,112.5),false,0.2],
	[Vector2(13.6,112.5),Vector2(13.6,115.8),true,0.16],
	[Vector2(13.6,115.8),Vector2(14.4,115.8),true,0.16],
	[Vector2(15.9,115.8),Vector2(16.9,115.8),true,0.16],
	[Vector2(12,117.5),Vector2(12,121.4),true,0.16],
	[Vector2(12,117.5),Vector2(12.35,117.5),true,0.16],
	[Vector2(13.95,117.5),Vector2(16.9,117.5),true,0.16],
]
const RECEPTIONIST := Vector3(66.09,0.1,2.76)
const CHECK_IN := Vector3(68,0.1,2.78)
const DESK := Rect2(66.55,1.88,0.78,1.74)
const SOLID_FIXTURES := [
	Rect2(38, -4, 2.9,0.7), Rect2(43.9,0,0.9,1.6),Rect2(42,3,2.7,0.9),
	Rect2(68.54,0.14,0.92,0.92),Rect2(70.94,-1.06,0.92,0.92),
	Rect2(66,-3.4,2.3,0.9),Rect2(73.4,-3.5,0.8,1.8),DESK,
	Rect2(72.1,2.7,1.9,0.8)
]
# Existing bungalow furniture already has physics bodies.
const FIXTURES := SOLID_FIXTURES + [
	Rect2(29.55,0.75,1.3,0.9),
	Rect2(34.21,-1.17,1.18,0.52),Rect2(36.975,1.5,0.45,1.4)
]
const MATEO_FIXTURES := [
	Rect2(7.5,112.8,3,0.8), Rect2(13.45,117.95,1.3,2.1),
	Rect2(9.38,117.38,1.24,1.24), Rect2(15.8,113,0.9,1.6),
	Rect2(13.9,112.7,1.7,0.85),Rect2(8.5,120.35,2.35,0.8),
	Rect2(8.7,117.7,0.6,0.6),Rect2(10.7,117.7,0.6,0.6),
	Rect2(7.35,120.5,1.05,0.6)
]
const HOME := "res://assets/kits/home/"
var world
var root: Node3D
var cream: Material
var oak: Material
var jade: Material
var brass: Material
var shutters := {}

func box(p: Vector3, size: Vector3, mat: Material, solid := false) -> MeshInstance3D:
	return world._add_static_box(root,p,size,mat,solid)

func build(parent: Node3D, chapter: bool, plaster: Material = null) -> void:
	world = parent
	root = Node3D.new()
	root.name = "MateoInterior" if chapter else "StoryInteriors"
	world.add_child(root)
	cream = world._make_mat(Color("efe1c3"))
	oak = world._make_mat(Color("77412a"))
	jade = world._make_mat(Color("528983"))
	brass = world._make_mat(Color("c39950"),0.45,0.45)
	for seg in (MATEO if chapter else WALLS):
		var c: Vector2 = (seg[0]+seg[1])*0.5
		var span: Vector2 = (seg[1]-seg[0]).abs()
		var h := 3.2 if chapter else 3.45
		var w := maxf(span.x,seg[3])
		var depth := maxf(span.y,seg[3])
		if w > 3 and (c.y == 4 or c.y == 112.5 or c.x == 43.25 and c.y > 4):
			window(Vector3(c.x,0,c.y),w,h,depth)
		else:
			box(Vector3(c.x,h/2,c.y),Vector3(w,h,depth),plaster if c.x == 41.5 else cream,true)
			box(Vector3(c.x,0.2,c.y),Vector3(w+0.02,0.2,depth+0.02),oak)
	for rect in (MATEO_FIXTURES if chapter else SOLID_FIXTURES):
		var center: Vector2 = rect.get_center()
		var height := 0.72
		if rect.position.x == 38 or rect.position.x == 73.4:
			height = 2.1
		box(Vector3(center.x,0.1+height/2,center.y),Vector3(rect.size.x,height,rect.size.y),oak,true).hide()
	if chapter:
		ramp(Vector3(12,0,111.75),-0.068)
		lintel(Vector3(12,2.75,112.5),1.6)
		bath(Vector3(16.25,0,113.8),Vector3(14.75,0,113.12),1.7)
		counter(Vector3(9,0,113.2),3)
		world._add_prop(root,"res://assets/props/solis_sofa.glb",Vector3(9.7,0.1,120.75),180,1.0)
		stove(Vector3(8.5,1.02,113.2))
		lamp(Vector3(9,2.65,114))
		lamp(Vector3(15,2.65,114))
		lamp(Vector3(14,2.65,119))
		return
	box(Vector3(43.25,0.05,1.77),Vector3(3.5,0.1,4.75),jade,true)
	box(Vector3(43.25,3.6,1.77),Vector3(3.9,0.3,5.05),oak,true)
	box(Vector3(41.5,2.9,1.3),Vector3(0.22,1.2,1.5),plaster,true)
	lamp(Vector3(43,2.8,1.8))
	bath(Vector3(44.25,0,0.38),Vector3(43.35,0,3.45),2.7)
	box(Vector3(42.65,1.37,3.88),Vector3(0.035,1.48,0.035),brass)
	box(Vector3(42.65,2.1,3.64),Vector3(0.035,0.035,0.51),brass)
	box(Vector3(42.65,2.07,3.4),Vector3(0.15,0.05,0.15),brass)
	cabinet(Vector3(39.45,0,-3.65),2.9,2,oak)
	ramp(Vector3(70,0,4.75),0.068)
	lintel(Vector3(70,2.75,4),1.6)
	counter(Vector3(67.15,0,-2.95),2.3)
	# Face the entrance aisle, with a clear strip between desk and west wall.
	box(Vector3(66.94,0.52,2.75),Vector3(0.65,0.84,1.68),oak)
	box(Vector3(66.94,0.97,2.75),Vector3(0.78,0.08,1.74),cream)
	box(Vector3(67.27,0.54,2.75),Vector3(0.035,0.66,1.54),jade)
	cabinet(Vector3(73.8,0,-2.6),0.8,5,jade)
	world._add_prop(root,"res://assets/props/solis_phone.glb",Vector3(66.94,1.01,3.23),90)
	world._add_prop(root,"res://assets/props/solis_sofa.glb",Vector3(73.05,0.1,3.1),180,0.87)
	world._add_prop(root,HOME+"Houseplant_1.glb",Vector3(73.7,0.1,0.8))
	lamp(Vector3(70,2.95,0))
	lamp(Vector3(67,2.85,2.7))
	var sign := Label3D.new()
	root.add_child(sign)
	sign.text = "DRA. ELENA RUIZ"
	sign.position = Vector3(70,2.72,4.13)
	sign.pixel_size = 0.005
	sign.modulate = Color("143d3c")

func lamp(p: Vector3) -> void:
	box(p+Vector3.UP*0.19,Vector3(0.54,0.12,0.54),cream)
	var light := OmniLight3D.new()
	root.add_child(light)
	light.position = p
	light.light_color = Color("ffe3bd")
	light.light_energy = 1.25
	light.omni_range = 4.5
	light.distance_fade_enabled = true
	light.distance_fade_begin = 16
	light.distance_fade_length = 8

func counter(p: Vector3, width: float) -> void:
	box(p+Vector3.UP*0.52,Vector3(width,0.84,0.65),oak)
	box(p+Vector3.UP*0.97,Vector3(width+0.06,0.08,0.77),cream)
	for side in [-1,1]:
		box(p+Vector3(side*width*0.25,0.58,0.33),Vector3(width*0.46,0.62,0.04),jade)
		box(p+Vector3(side*0.16,0.75,0.37),Vector3(0.13,0.04,0.05),brass)

func cabinet(p: Vector3, width: float, count: int, mat: Material) -> void:
	box(p+Vector3.UP*1.15,Vector3(width,2.1,0.7),mat)
	for i in count:
		var y := 0.1+(i+0.5)*2.1/count
		box(p+Vector3(0,y,0.36),Vector3(width-0.09,2.1/count-0.05,0.04),mat)
		box(p+Vector3(0,y,0.41),Vector3(0.24,0.06,0.06),brass)

func bath(sink: Vector3, tub: Vector3, width: float) -> void:
	counter(sink,0.85)
	box(sink+Vector3.UP*1.02,Vector3(0.6,0.04,0.46),jade)
	box(sink+Vector3(0.3,1.15,0),Vector3(0.05,0.27,0.05),brass)
	box(sink+Vector3(0.22,1.28,0),Vector3(0.2,0.05,0.05),brass)
	box(tub+Vector3.UP*0.36,Vector3(width,0.54,0.85),cream)
	box(tub+Vector3.UP*0.63,Vector3(width-0.2,0.02,0.65),jade)
	box(sink+Vector3(0,0.34,0.57),Vector3(0.42,0.48,0.44),cream)
	box(sink+Vector3(0,0.58,0.57),Vector3(0.58,0.08,0.53),cream)

func lintel(p: Vector3, width: float) -> void:
	box(p,Vector3(width,0.95,0.2),cream,true)
	for side in [-1,1]:
		box(p+Vector3(side*(width/2+0.05),-1.56,0),Vector3(0.1,2.36,0.26),oak)

func window(p: Vector3, width: float, height: float, depth: float) -> void:
	box(p+Vector3.UP*0.57,Vector3(width,1.14,depth),cream,true)
	box(p+Vector3.UP*((height+2.4)/2),Vector3(width,height-2.4,depth),cream,true)
	for side in [-1,1]:
		box(p+Vector3(side*(width+1.8)/4,1.77,0),Vector3((width-1.8)/2,1.26,depth),cream,true)
	box(p+Vector3.UP*1.14,Vector3(2,0.1,0.37),oak)
	box(p+Vector3.UP*1.77,Vector3(0.06,1.26,depth),oak,true)
	var slats := Node3D.new()
	root.add_child(slats)
	slats.position = p+Vector3.UP*1.77
	for i in 8:
		world._add_static_box(slats,Vector3(0,(i-3.5)*0.155,0),Vector3(1.8,0.15,0.05),jade,false)
	shutters["slats_%d_%d"%[p.x,p.z]] = slats

func ramp(pos: Vector3, slope: float) -> void:
	var slab := box(pos,Vector3(2.3,0.1,1.6),cream,true)
	slab.rotation.x = slope

func stove(p: Vector3) -> void:
	box(p,Vector3(0.95,0.04,0.63),cream)
	for dx in [-0.22,0.22]:
		var burner := MeshInstance3D.new()
		var ring := CylinderMesh.new()
		ring.top_radius = 0.18
		ring.bottom_radius = 0.18
		ring.height = 0.035
		burner.mesh = ring
		burner.material_override = oak
		root.add_child(burner)
		burner.position = p+Vector3(dx,0.032,0)
	world._add_prop(root,HOME+"Pot.glb",p+Vector3(-0.22,0.05,0),0,0.2)
