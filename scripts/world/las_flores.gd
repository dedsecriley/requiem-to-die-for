extends RefCounted
## Local XZ metres, front porches face south toward Calle Flores.
const LOTS := [26, 46, 66, 86]
const STREET := Rect2(5.5, 87, 91, 8)
const WALK := Rect2(5.5, 85, 91, 2)
const PAINT := ["e5ad85", "8fc7bc", "ebce81", "a8bdce"]
const ROOMS := {"Bed": Vector2(-4,-2), "Bath": Vector2(0,-2), "Kitchen": Vector2(4,-2), "Living": Vector2(-3,2), "Dining": Vector2(3,2)}
# A fifth value marks a window bay with a continuous sill.
const PLAN := [
	[-6,-5,6,-5], [-6,-5,-6,5], [6,-5,6,5],
	[-6,5,-4.8,5], [-4.8,5,-2.2,5,true], [-2.2,5,-0.9,5],
	[0.9,5,2.2,5], [2.2,5,4.8,5,true], [4.8,5,6,5],
	[-2,-5,-2,0], [2,-5,2,0],
	[-6,0,-4.5,0], [-2.8,0,-0.8,0], [0.8,0,2.8,0], [4.5,0,6,0]
]
const FURNITURE := [
	Rect2(-5.6,-4.6,1.7,2.3), Rect2(-1.8,-4.8,2.2,0.85),
	Rect2(2.2,-4.85,3.6,0.8), Rect2(-5.7,1,1,2.5), Rect2(3,1.7,1.6,1.1),
	Rect2(4.88,-3.95,0.92,0.92), Rect2(1.1,-4.2,0.7,1), Rect2(-1.9,-2.7,0.83,0.72), Rect2(-2.9,-4.8,0.8,0.8)
]

static func layout() -> Dictionary:
	var data := {"walls":[], "floors":[], "labels":[], "fixtures":[], "doors":[]}
	for x in LOTS:
		var origin := Vector2(x,78)
		data.floors.append({"rect":Rect2(origin-Vector2(6,5),Vector2(12,10)), "kind":"house"})
		for s in PLAN:
			data.walls.append([origin+Vector2(s[0],s[1]), origin+Vector2(s[2],s[3]), s[1] == 0 or abs(s[0]) == 2, 0.18])
		for room in ROOMS:
			data.labels.append({"at":origin+ROOMS[room], "text":room, "min_zoom":7.0})
		for rect in FURNITURE:
			data.fixtures.append({"rect":Rect2(origin+rect.position,rect.size),"kind":"furniture"})
		data.doors.append({"id":"flores_%d"%x,"point":origin+Vector2(0,5),"normal":Vector2.DOWN,"width":1.8,"label":"Porch"})
	return data

var world
var house: Node3D
var trim: Material
var wood: Material
var tile: Material

func build(parent: Node3D) -> void:
	world = parent
	trim = world._make_mat(Color("fff1ce"))
	wood = world._make_mat(Color("80482d"))
	tile = world._make_mat(Color("59928b"))
	world._add_static_box(world, Vector3(51,0.02,91), Vector3(91,0.06,8), world._make_mat(Color("686865"),0.9,0,"coastal_asphalt"),true,"dry_asphalt")
	world._add_static_box(world, Vector3(51,0.04,86), Vector3(91,0.08,2), trim)
	for x in range(10,95,6):
		world._add_static_box(world,Vector3(x,0.055,91),Vector3(2.8,0.008,0.1),trim,false)
	for i in LOTS.size():
		house = Node3D.new()
		house.name = "Flores%d" % (101+i*2)
		world.add_child(house)
		house.position = Vector3(LOTS[i],0,78)
		_build_home(world._make_mat(Color(PAINT[i]),0.9,0,"painted_concrete"), i)

func box(pos: Vector3, size: Vector3, mat: Material, solid := true) -> void:
	world._add_static_box(house,pos,size,mat,solid)

func prop(item: String, pos: Vector3, yaw := 0.0, factor := 1.0) -> void:
	world._add_prop(house,"res://assets/kits/home/"+item+".glb",pos,yaw,factor)

func _build_home(stucco: Material, index: int) -> void:
	box(Vector3(0,0.04,0),Vector3(12,0.08,10),trim)
	box(Vector3(0,3.26,0),Vector3(12.8,0.22,10.8),trim)
	box(Vector3(0,3.44,0),Vector3(12.6,0.15,10.6),tile,false)
	for s in PLAN:
		var p := Vector3((s[0]+s[2])*0.5,1.6,(s[1]+s[3])*0.5)
		var size := Vector3(maxf(0.18,s[2]-s[0]),3.2,maxf(0.18,s[3]-s[1]))
		if s.size() == 4:
			box(p,size,stucco)
		else:
			box(Vector3(p.x,0.54,5),Vector3(size.x,1.08,0.18),stucco)
			box(Vector3(p.x,2.89,5),Vector3(size.x,0.62,0.18),stucco)
			box(Vector3(p.x,1.09,5),Vector3(2.85,0.09,0.42),trim,false)
			for dx in [-1.28,0,1.28]:
				box(Vector3(p.x+dx,1.83,5),Vector3(0.08,1.5,0.15),wood,false)
			for y in [1.4,1.75,2.1,2.45]:
				box(Vector3(p.x,y,5),Vector3(2.6,0.045,0.14),tile,false)
	box(Vector3(0,2.8,5),Vector3(1.8,0.8,0.18),stucco)
	box(Vector3(0,0.04,6),Vector3(5,0.08,2),trim)
	box(Vector3(0,2.87,6),Vector3(5.4,0.16,2.4),tile)
	for side in [-1,1]:
		box(Vector3(side*2.25,1.45,6.8),Vector3(0.17,2.9,0.17),trim)
		box(Vector3(side*0.94,1.24,5.1),Vector3(0.1,2.35,0.16),wood,false)
		world._plant(house,"Bush_Common",Vector3(side*4,0,6.3),0.7,side*32)
	var number := Label3D.new()
	number.text = str(101+index*2)
	number.position = Vector3(1.54,1.85,5.11)
	number.pixel_size = 0.009
	number.modulate = Color("26393a")
	house.add_child(number)
	prop("Bed_Single",Vector3(-4.75,0.08,-3.45),0,0.56)
	prop("Bookcase_Books",Vector3(-2.5,0.08,-4.4),0,0.52)
	world._add_prop(house,"res://assets/props/solis_sofa.glb",Vector3(-5.2,0.08,2.25),90)
	prop("Carpet_1",Vector3(-3.3,0.09,2.4),90,0.76)
	prop("Houseplant_1",Vector3(5.4,0.08,4.3))
	for i in [0,3]:
		var rect: Rect2 = FURNITURE[i]
		var c := rect.get_center()
		world._add_static_box(house,Vector3(c.x,0.36,c.y),Vector3(rect.size.x,0.55,rect.size.y),wood).hide()
	# Enamel tub with inset basin, washstand and tiled floor.
	box(Vector3(0,0.085,-2.5),Vector3(3.8,0.015,4.8),tile,false)
	box(Vector3(-0.7,0.37,-4.375),Vector3(2.2,0.58,0.85),trim)
	box(Vector3(-0.7,0.665,-4.375),Vector3(1.94,0.02,0.65),tile,false)
	box(Vector3(1.45,0.5,-3.7),Vector3(0.7,0.84,1),trim)
	box(Vector3(1.45,0.93,-3.7),Vector3(0.5,0.04,0.72),tile,false)
	box(Vector3(4,0.5,-4.45),Vector3(3.6,0.84,0.8),wood)
	box(Vector3(4,0.95,-4.45),Vector3(3.7,0.08,0.88),trim,false)
	box(Vector3(3,1,-4.45),Vector3(0.83,0.04,0.6),tile,false)
	prop("Pot",Vector3(5,1,-4.45),0,0.18)
	box(Vector3(3.8,0.8,2.25),Vector3(1.6,0.1,1.1),wood)
	for dx in [-0.68,0.68]:
		for dz in [-0.43,0.43]:
			box(Vector3(3.8+dx,0.42,2.25+dz),Vector3(0.1,0.68,0.1),wood,false)
	for side in [-1,1]:
		world._add_prop(house,"res://assets/props/solis_dining_chair.glb",Vector3(3.8,0.08,2.25+side*0.94),90+side*90)
	world._add_prop(house,"res://assets/props/"+("solis_phone" if index%2 else "solis_radio")+".glb",Vector3(3.8,0.86,2.25))

	# Louvered houses sit behind small planted front gardens.
	world._add_prop(house,"res://assets/architecture/prop_palm_realistic.glb",Vector3(-7,0,5.7),index*47)
	world._add_prop(house,"res://assets/architecture/prop_streetlamp_1976.glb",Vector3(7,0,6.6),90)
	for side in [-1,1]:
		box(Vector3(side*5.5,0.015,6.3),Vector3(5.6,0.025,2.5),world._make_mat(Color("829157")),false)
		world._plant(house,"Fern_1",Vector3(side*5.7,0,6.7),0.52,side*18)
	# Cistern, pedestal and seat.
	box(Vector3(-1.75,0.68,-2.34),Vector3(0.25,0.85,0.66),trim)
	box(Vector3(-1.42,0.29,-2.34),Vector3(0.48,0.42,0.4),trim)
	box(Vector3(-1.42,0.52,-2.34),Vector3(0.67,0.1,0.58),trim)
	# Freestanding icebox and tiled backsplash.
	box(Vector3(5.34,1.01,-3.49),Vector3(0.92,1.86,0.92),trim)
	box(Vector3(5.34,1.42,-3.02),Vector3(0.92,0.035,0.035),wood,false)
	box(Vector3(5.03,1.12,-2.99),Vector3(0.06,0.36,0.09),wood,false)
	box(Vector3(4,1.32,-4.87),Vector3(3.68,0.68,0.07),tile,false)
	for x in [3.9,4.27]:
		for z in [-4.61,-4.25]:
			box(Vector3(x,1,z),Vector3(0.29,0.04,0.28),wood,false)
	for pos in [Vector3(0,2.86,2.3),Vector3(-4,2.86,-2.1),Vector3(0,2.86,-2.1),Vector3(4,2.86,-2.1)]:
		box(pos+Vector3.UP*0.2,Vector3(0.48,0.16,0.48),trim,false)
		var light := OmniLight3D.new()
		light.position = pos
		light.light_color = Color("ffe1ae")
		light.omni_range = 4.8
		light.light_energy = 1.45
		light.distance_fade_enabled = true
		light.distance_fade_begin = 16
		light.distance_fade_length = 8
		house.add_child(light)
