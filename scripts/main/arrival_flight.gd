extends Node3D
## Isolated above the city so the runway and cabin share the coastal light.
const IVORY := Color("f5e7c9")
const TEAL := Color("16615e")
const GOLD := Color("db882e")
const RUBBER := Color("20242a")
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
	_part(strip,Vector3(0,-0.1,0),Vector3(550,0.2,36),Color("454349"))
	_part(strip,Vector3(0,-0.22,0),Vector3(550,0.3,220),Color("969256"))
	for i in range(-12,13):
		_part(strip,Vector3(i*20,0.015,0),Vector3(9,0.03,0.46),IVORY)
		_part(strip,Vector3(i*20,0.18,-17),Vector3(0.22,0.36,0.22),GOLD)
		_part(strip,Vector3(i*20,1,-73),Vector3(46,12+8*cos(i),34),Color("677759"),true)


func land(t: float) -> void:
	var roll := maxf(0,t-3.1)
	strip.position.x = 95 - 34*t + 1.35*roll*roll
	jet.rotation.z = 0.078 * (1-smoothstep(0,1.25,roll))
	jet.position = Vector3(-4+t,3.27+sin(jet.rotation.z)+0.66*pow(maxf(0,3.1-t),1.6),0)
