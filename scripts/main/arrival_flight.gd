extends Node3D
## Isolated above the city so the runway and cabin share the coastal light.
const IVORY := Color("f5e7c9")
const TEAL := Color("16615e")
const GOLD := Color("db882e")
const RUBBER := Color("20242a")
var city := Node3D.new()
var credits := CanvasLayer.new()
var heading := Label.new()
var caption := Label.new()
var jet := Node3D.new()
var strip := Node3D.new()
var cabin := Node3D.new()


func _part(parent: Node3D, at: Vector3, size: Vector3, tint: Color, rounded := false) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	if rounded:
		var oval := SphereMesh.new()
		oval.height = 1
		oval.radius = 0.5
		piece.mesh = oval
		piece.scale = size
	else:
		var box := BoxMesh.new()
		box.size = size
		piece.mesh = box
	piece.material_override = material
	parent.add_child(piece)
	piece.position = at
	return piece


func _ready() -> void:
	hide()
	position.y = 100
	add_child(cabin)
	add_child(jet)
	add_child(strip)
	add_child(city)
	_build_city()
	_build_credits()
	for row in 5:
		for x in [0,0.62,1.24]:
			var base := Vector3(x,0,row*0.98)
			_part(cabin,base+Vector3(0,0.92,0.26),Vector3(0.59,1.12,0.16),TEAL)
			_part(cabin,base+Vector3(0,1.35,0.16),Vector3(0.43,0.26,0.05),IVORY)
			_part(cabin,base+Vector3(0,0.46,0),Vector3(0.56,0.12,0.54),TEAL)
			_part(cabin,base+Vector3(0.3,0.71,0),Vector3(0.07,0.07,0.51),RUBBER)
	_part(cabin,Vector3(-0.51,1.1,1),Vector3(0.12,2.2,6),IVORY)
	_part(cabin,Vector3(-0.448,0.8,1),Vector3(0.01,0.065,6),GOLD)
	for i in range(-2,5):
		var center := Vector3(-0.45,1.22,i*0.76-0.3)
		_part(cabin,center,Vector3(0.072,0.54,0.4),Color("847769"),true)
		_part(cabin,center+Vector3(0.02,0,0),Vector3(0.063,0.49,0.35),Color("95cee6"),true)
	_part(cabin,Vector3(0,2.1,1),Vector3(5,0.12,6),IVORY)
	var light := OmniLight3D.new()
	cabin.add_child(light)
	light.position = Vector3(-0.28,1.6,-0.6)
	light.light_color = Color("ffe6c6")
	light.light_energy = 1.7
	jet.add_child(preload("res://assets/kits/vehicles/solis_jet.glb").instantiate())
	_airfield()
	_part(strip,Vector3(0,-0.1,0),Vector3(550,0.2,36),Color("454349"))
	_part(strip,Vector3(0,-0.22,0),Vector3(550,0.3,280),Color("969256"))
	for i in range(-12,13):
		_part(strip,Vector3(i*20,0.015,0),Vector3(9,0.03,0.46),IVORY)
		_part(strip,Vector3(i*20,0.18,-17),Vector3(0.22,0.36,0.22),GOLD)
		_part(strip,Vector3(i*20,1,-127),Vector3(70,35+21*cos(i),45),Color("677759"),true)


func land(t: float) -> void:
	jet.rotation.x = 0
	var roll := maxf(0,t-3.1)
	strip.position.x = 95 - 34*t + 1.35*roll*roll
	jet.rotation.z = 0.078 * (1-smoothstep(0,1.25,roll))
	jet.position = Vector3(-4+t,3.27+sin(jet.rotation.z)+0.66*pow(maxf(0,3.1-t),1.6),0)


func _prop(parent: Node3D, scene: PackedScene, at: Vector3, size: float, yaw: float) -> void:
	var prop := scene.instantiate() as Node3D
	parent.add_child(prop)
	prop.position = at
	prop.scale = Vector3.ONE * size
	prop.rotation.y = yaw


func _build_city() -> void:
	# A separate coastal district moves relative to the tracking camera.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1976
	var palm := preload("res://assets/kits/coast/PalmTree_4.glb")
	var blocks := [preload("res://assets/kits/downtown/Building_Small_1.glb"),
		preload("res://assets/kits/downtown/Building_Medium_2_001.glb")]
	_part(city,Vector3(0,-2,-90),Vector3(1700,1,1300),Color("167f8c"))
	_part(city,Vector3(0,-1,86),Vector3(960,1.6,300),Color("edcc92"))
	_part(city,Vector3(0,-0.35,90),Vector3(960,0.6,280),Color("8a9967"))
	for row in 6:
		_part(city,Vector3(0,0,-44+row*36),Vector3(910,0.07,8),Color("555659"))
	for i in range(-10,11):
		var x := i*44
		_part(city,Vector3(x,-0.01,43),Vector3(9,0.07,180),Color("555659"))
		for row in 4:
			var road := -44+row*36
			_part(city,Vector3(x+22,0.05,road),Vector3(34,0.03,0.15),GOLD)
			if (i+row)%2 == 0:
				_prop(city,preload("res://assets/vehicles/mateo_sedan_1974.glb"),Vector3(x+12,0.07,road+2),1,PI/2)
			_prop(city,palm,Vector3(x+6,0,road+6),rng.randf_range(1.25,2.0),row)
		for j in 3:
			_prop(city,palm,Vector3(x+j*14,0,-49),rng.randf_range(1.6,2.6),i+j)
			_part(city,Vector3(x+j*14,-1.44,-67+sin(i+j)),Vector3(14,0.12,0.8),Color("b7e0cf"),true)
		for row in 4:
			var z := -26+row*36
			_part(city,Vector3(x+22,0,z),Vector3(33,0.2,26),Color("c6b590"))
			for lane in [13,30]:
				var height := rng.randf_range(4.0,14.0)
				if rng.randf() < 0.45:
					_prop(city,blocks[rng.randi_range(0,1)],Vector3(x+lane,0,z+6),rng.randf_range(0.72,1.15),0)
				else:
					var paint := [IVORY,Color("bc795a"),Color("dbbb7d"),Color("97afa0")][rng.randi_range(0,3)] as Color
					_part(city,Vector3(x+lane,height/2,z),Vector3(13,height,18),paint)
					_part(city,Vector3(x+lane,height,z),Vector3(13.5,0.45,18.5),IVORY)
					_part(city,Vector3(x+lane+3,height+0.9,z+3),Vector3(4,1.8,5),paint)
					_part(city,Vector3(x+lane,height-1.7,z),Vector3(13.1,1.2,18.1),Color("47555b"))
		if i%3 == 0:
			_part(city,Vector3(x,-0.45,-93),Vector3(5,0.8,59),Color("976f4e"))
			_part(city,Vector3(x+6,-1,-111),Vector3(6,3,16),IVORY,true)
			_part(city,Vector3(x+6,0.7,-110),Vector3(3,2,7),TEAL)
		_part(city,Vector3(x,0,-328),Vector3(161,54+33*sin(i),94),Color("587863"),true)


func fly(t: float) -> void:
	city.position = Vector3(175-27*t,-73+2.66*t,-82+66*smoothstep(1.0,13.2,t))
	jet.position = Vector3(0,0,0)
	jet.rotation = Vector3(0.13*sin(PI*t/13.2),0,0.028)


func _airfield() -> void:
	var glass := Color("355864")
	for side in [-1,1]:
		_part(strip,Vector3(0,0.015,16*side),Vector3(540,0.03,0.26),IVORY)
		for x in [-66,-40]:
			_part(strip,Vector3(x,0.025,side*7),Vector3(15,0.05,2.5),IVORY)
	_part(strip,Vector3(0,-0.055,-61),Vector3(490,0.09,60),Color("827e72"))
	for x in [-162,-110,84,136,188]:
		_part(strip,Vector3(x,5,-83),Vector3(46,10,26),IVORY)
		_part(strip,Vector3(x,4,-69.95),Vector3(39,8,0.2),glass)
		_part(strip,Vector3(x,10,-83),Vector3(48,0.65,28),TEAL)
		for offset in range(-18,20,4):
			_part(strip,Vector3(x+offset,4,-69.8),Vector3(0.23,8,0.3),Color.GRAY)
	_part(strip,Vector3(-12,4,-82),Vector3(119,8,24),IVORY)
	_part(strip,Vector3(-12,5,-69.9),Vector3(119,3.7,0.3),glass)
	_part(strip,Vector3(-12,8,-81),Vector3(122,0.7,30),TEAL)
	for x in range(-70,49,4):
		_part(strip,Vector3(x,4,-69.6),Vector3(0.35,8,0.6),IVORY)
	for x in [-48,31]:
		_prop(strip,preload("res://assets/kits/vehicles/solis_jet.glb"),Vector3(x,3.27,-49),1,0.52)
	_part(strip,Vector3(6,11,-76),Vector3(5,22,5),IVORY)
	for band in [[20,1,10,TEAL],[22,3,9,glass],[24,0.7,11,IVORY],[25,1.5,5,TEAL],[28,6,0.2,RUBBER]]:
		_part(strip,Vector3(6,band[0],-76),Vector3(band[2],band[1],band[2]),band[3])
	for x in [-68,58,129]:
		_part(strip,Vector3(x,7,-61),Vector3(0.22,14,0.22),RUBBER)
		_part(strip,Vector3(x,14,-61),Vector3(3,1,0.6),IVORY)


func _build_credits() -> void:
	add_child(credits)
	credits.layer = 20
	var group := VBoxContainer.new()
	credits.add_child(group)
	group.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	group.offset_left = 62
	group.offset_right = 685
	group.offset_top = -145
	group.offset_bottom = -42
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for label in [heading,caption]:
		group.add_child(label)
		label.add_theme_color_override("font_shadow_color",Color(0,0,0,0.88))
		label.add_theme_constant_override("shadow_outline_size",5)
		label.add_theme_font_size_override("font_size",17 if label == heading else 36)
		label.modulate = Color("ffd494") if label == heading else IVORY
	credits.hide()


func credit(lines: Array, elapsed: float, duration: float) -> void:
	credits.visible = lines.size() == 2
	if credits.visible:
		heading.text = lines[0]
		caption.text = lines[1]
		heading.get_parent().modulate.a = smoothstep(0.25,1.2,elapsed)*(1-smoothstep(duration-1.1,duration-0.1,elapsed))
