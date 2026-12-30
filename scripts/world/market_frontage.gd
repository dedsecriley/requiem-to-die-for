extends RefCounted
## Instance-local changes to Calle de las Palmas. Imported scenes stay shared.

static func sign_text(parent: Node3D, at: Vector3, wording: String, scale_m: float) -> void:
	var label := Label3D.new()
	label.text = wording
	label.font_size = 96
	label.pixel_size = scale_m
	label.outline_size = 3
	label.modulate = Color("ffe8b8")
	label.outline_modulate = Color("553723")
	label.position = at
	label.rotation.y = PI
	label.visibility_range_end = 75.0
	parent.add_child(label)


static func market(world, pavilion: Node3D) -> void:
	var teal = world._make_mat(Color("245854"))
	world._add_static_box(pavilion, Vector3(0,2.74,-3.4), Vector3(5.1,0.62,0.11), teal, false)
	sign_text(pavilion, Vector3(0,2.74,-3.47), "MERCADO  •  DOÑA ROSA", 0.0039)
	dress_stalls(world,pavilion)
	# Use the existing slab as a level continuation of the sidewalk.
	proxy(world,pavilion,Vector3(0,0.08,0),Vector3(8.4,0.16,5.4))
	for x in [-3.8,0.0,3.8]:
		for z in [-2.3,2.3]:
			proxy(world,pavilion,Vector3(x,1.7,z),Vector3(0.22,3.2,0.22))


static func proxy(world, parent: Node3D, at: Vector3, size: Vector3) -> void:
	world._add_static_box(parent,at,size,null,true).hide()


static func cafe(world, shop: Node3D) -> void:
	# The stock mesh is a solid shell. Keep its roof, windows and veranda.
	for piece in ["MainWall","Plinth","DoorFrame","DoorGlass"]:
		shop.find_child(piece,true,false).hide()
	var plaster = world._make_mat(Color("e5ae72"),0.88)
	var wood = world._make_mat(Color("77452b"),0.82)
	var trim = world._make_mat(Color("29625e"))
	var floor_mat = world._make_mat(Color("ae9680"))
	# Match the 16 cm pavement through the veranda and threshold.
	shop.get_node("VerandaDeck").position.y -= 0.08
	world._add_static_box(shop,Vector3(0,0.08,0),Vector3(10,0.16,7),floor_mat)
	proxy(world,shop,Vector3(0,0.08,-4.65),Vector3(10.2,0.16,2.3))
	world._add_static_box(shop,Vector3(0,2.15,3.4),Vector3(10,4,0.2),plaster)
	for side in [-1,1]:
		world._add_static_box(shop,Vector3(side*4.9,2.15,0),Vector3(0.2,4,6.6),plaster)
		world._add_static_box(shop,Vector3(side*3,2.15,-3.4),Vector3(4,4,0.2),plaster)
		world._add_static_box(shop,Vector3(side*1.04,1.5,-3.5),Vector3(0.14,2.7,0.22),wood)
		for x in [1.6,4.6]:
			proxy(world,shop,Vector3(side*x,1.8,-5.5),Vector3(0.2,3.2,0.2))
	world._add_static_box(shop,Vector3(0,3.47,-3.4),Vector3(2,1.36,0.2),plaster)
	world._add_static_box(shop,Vector3(0,2.8,-3.5),Vector3(2.2,0.16,0.22),wood)
	world._add_static_box(shop,Vector3(0,0.68,1.2),Vector3(5.4,1.04,0.72),trim)
	world._add_static_box(shop,Vector3(0,1.24,1.2),Vector3(5.6,0.09,0.86),wood)
	dress_windows(world,shop,trim,wood)
	shop.get_node("SignFascia").position = Vector3(0,3.89,-5.91)
	sign_text(shop,Vector3(0,3.89,-6.0),"CAFÉ  SOLÍS",0.0056)
	sign_text(shop,Vector3(0,2.1,3.26),"Café   •   Pan dulce   •   Jugos",0.0028)


# Keep repeated boards, shutters and fruit in one batch per finish.
static func batch(parent: Node3D, mesh: Mesh, transforms: Array, distance: float) -> void:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = transforms.size()
	for i in transforms.size():
		instances.set_instance_transform(i,transforms[i])
	var display := MultiMeshInstance3D.new()
	display.multimesh = instances
	display.visibility_range_end = distance
	display.visibility_range_end_margin = 3.0
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(display)


static func boards(parent: Node3D, finish: Material, pieces: Array, distance := 60.0) -> void:
	var box := BoxMesh.new()
	box.material = finish
	var transforms := []
	for piece in pieces:
		transforms.append(Transform3D(Basis.from_scale(piece[1]),piece[0]))
	batch(parent,box,transforms,distance)


static func fruit(world, pavilion: Node3D, kind: String, center: float) -> void:
	var source: Node3D = world._prop_scene("res://assets/kits/market/"+kind+".glb").instantiate()
	var model := source.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var transforms := []
	for row in 3:
		for col in 5:
			var at := Vector3(center+(col-2)*0.205,1.32+(row-1)*0.04,0.34+(row-1)*0.20)
			var rotation := Basis(Vector3.UP,0.73*col+row)
			transforms.append(Transform3D(rotation.scaled(Vector3.ONE*0.245),at))
	batch(pavilion,model.mesh,transforms,46.0)
	source.free()


static func dress_stalls(world, pavilion: Node3D) -> void:
	var timber = world._make_mat(Color("98572d"),0.82)
	var jade = world._make_mat(Color("226457"))
	var cream = world._make_mat(Color("f9d798"))
	var rust = world._make_mat(Color("ac4224"))
	var planks := []
	var rails := []
	var stripes := []
	var pale := []
	for i in 4:
		var x: float = [-2.2,-0.75,0.75,2.2][i]
		pavilion.get_node("Produce_"+str(i)).hide()
		pavilion.get_node("Crate_"+str(i)).material_override = timber
		fruit(world,pavilion,["Orange","Apple","Avocado","Orange"][i],x)
		rails.append([Vector3(x,1.18,-0.1),Vector3(1.16,0.21,0.055)])
		sign_text(pavilion,Vector3(x,1.18,-0.14),["NARANJAS","MANZANAS","AGUACATES","NARANJAS"][i],0.00155)
	for i in 22:
		planks.append([Vector3((i-10.5)*0.29,0.57,-0.22),Vector3(0.28,0.84,0.05)])
	for y in [0.24,0.94]:
		rails.append([Vector3(0,y,-0.265),Vector3(6.5,0.1,0.065)])
	for i in 20:
		var pieces = stripes if i%2 else pale
		var x := (i-9.5)*0.4
		pieces.append([Vector3(x,3.17,-2.81),Vector3(0.4,0.08,1.08)])
		pieces.append([Vector3(x,3.02,-3.32),Vector3(0.4,0.28,0.065)])
	for x in [-3.8,0.0,3.8]:
		rails.append([Vector3(x,0.53,-2.3),Vector3(0.27,0.78,0.27)])
	for post in pavilion.find_children("Post_*","MeshInstance3D",true,false):
		post.material_override = timber
	boards(pavilion,timber,planks)
	boards(pavilion,jade,rails)
	boards(pavilion,rust,stripes)
	boards(pavilion,cream,pale)


static func dress_windows(world, shop: Node3D, trim: Material, timber: Material) -> void:
	var glass = world._make_mat(Color("25474a"),0.23,0.18)
	var slats := []
	var woodwork := []
	var panels := []
	for side in [-1,1]:
		var prefix := "WinL" if side == -1 else "WinR"
		var x: float = side*3.1
		var pane := shop.get_node(prefix+"_Glass") as MeshInstance3D
		pane.position.z = -3.63
		pane.material_override = glass
		shop.get_node(prefix+"_Frame").material_override = timber
		woodwork.append([Vector3(x,2.15,-3.67),Vector3(0.045,1.24,0.04)])
		woodwork.append([Vector3(x,2.32,-3.67),Vector3(1.14,0.045,0.04)])
		for edge in [-1,1]:
			shop.get_node(prefix+"_Shutter_"+str(edge)).material_override = trim
			for i in 10:
				slats.append([Vector3(x+edge*0.86,1.58+i*0.125,-3.63),Vector3(0.36,0.065,0.055)])
		panels.append([Vector3(side*3,0.58,-3.52),Vector3(4,0.84,0.06)])
		woodwork.append([Vector3(side*3,1.02,-3.56),Vector3(4,0.08,0.09)])
		for column in [1.6,4.6]:
			panels.append([Vector3(side*column,0.59,-5.5),Vector3(0.29,0.86,0.29)])
			woodwork.append([Vector3(side*column,1.02,-5.5),Vector3(0.32,0.07,0.32)])
	boards(shop,world._make_mat(Color("457e76")),slats,35.0)
	boards(shop,timber,woodwork)
	boards(shop,trim,panels)
	world._add_prop(shop,"res://assets/props/prop_fruit_basket_1976.glb",Vector3(-1.35,1.29,1.16))
	world._add_prop(shop,"res://assets/props/prop_hibiscus_tea_1976.glb",Vector3(0.6,1.29,1.04))
