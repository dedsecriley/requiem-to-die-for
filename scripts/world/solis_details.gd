extends Node3D
## All coordinates are in world metres. Props share the existing terrain and road colliders.

const CITY := "res://assets/kits/downtown/"
const GARAGE := "res://assets/kits/garage/"
var chest: AnimationPlayer


var prop_scene: Callable


func _ready() -> void:
	var landscape := preload("res://scripts/world/coastal_landscape.gd").new()
	landscape.name = "Coast"
	add_child(landscape)
	_build_street()
	_build_workshop()


func _place(folder: String, model: String, pos: Vector3, yaw: float, extent := Vector3.ZERO) -> Node3D:
	var scene: PackedScene = prop_scene.call(folder + model + ".glb")
	var prop := scene.instantiate() as Node3D
	prop.name = model
	prop.position = pos
	prop.rotation_degrees.y = yaw
	add_child(prop, true)
	for mesh in prop.find_children("*", "MeshInstance3D"):
		mesh.visibility_range_end = 160.0 if model.begins_with("Building") else 52.0
		mesh.visibility_range_end_margin = 4.0
	if extent != Vector3.ZERO:
		_solid(prop, Vector3.ZERO, extent)
	return prop


func _solid(parent: Node3D, base: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	body.position = base + Vector3.UP * size.y * 0.5
	body.add_child(collider)
	parent.add_child(body)


func _build_street() -> void:
	# The kit pivots sit near the front wall. Keep shallow steps outside the wall collider.
	var corner := _place(CITY, "Building_Small_1", Vector3(53, 0, 25), -90)
	_solid(corner, Vector3(-1, 0, -6), Vector3(12, 16.9, 12))
	var apartments := _place(CITY, "Building_Medium_2_001", Vector3(31, 0, 51), 180)
	_solid(apartments, Vector3(0, 0, -6), Vector3(15, 25, 12))
	for x in [13, 39]:
		_place(CITY, "Prop_ManholeCover", Vector3(x, 0.047, 27.6), 0)
		for z in [21.95, 30.62]:
			_place(CITY, "Prop_Drain", Vector3(x, 0.021, z), 0)
	for z in [20, 32]:
		var planter := _place(CITY, "Prop_Planter_Single", Vector3(43, 0.16, z), 0, Vector3(2, 0.6, 2))
		var palm := preload("res://assets/architecture/prop_palm_realistic.glb").instantiate()
		palm.position.y = 0.48
		palm.scale = Vector3.ONE * 0.66
		planter.add_child(palm)


func _build_workshop() -> void:
	var tools := _place(GARAGE, "Rolling_Tool_Chest", Vector3(15.3, 0.12, 144.1), -90, Vector3(1.1, 1.45, 0.52))
	chest = tools.find_child("AnimationPlayer", true, false)
	_place(GARAGE, "Floor_Jack_Stands_Creeper", Vector3(16.5, 0.12, 149.1), 180, Vector3(1.32, 0.32, 1.18))
	var lot := _place(GARAGE, "Exterior_Lot_Props_Set", Vector3(17.8, 0.044, 152.9), 0)
	_solid(lot, Vector3(2.28, 0, 0), Vector3(1.66, 1.32, 1.08))
	_solid(lot, Vector3(0.46, 0, 0), Vector3(1.34, 0.94, 0.86))
	_solid(lot, Vector3(-0.74, 0, 0), Vector3(0.68, 1, 0.65))
	_solid(lot, Vector3(-1.5, 0, 0), Vector3(0.2, 1, 0.8))
	_solid(lot, Vector3(-2.52, 0, 0), Vector3(1.3, 0.18, 0.34))
	var board := Label3D.new()
	board.text = "TALLER\n•\nABIERTO"
	board.position = Vector3(-0.74, 0.58, 0.30)
	board.font_size = 36
	board.pixel_size = 0.0022
	board.modulate = Color("543222")
	board.visibility_range_end = 22
	lot.add_child(board)
	var pump := _place(GARAGE, "Fuel_Pump_Dispenser", Vector3(8.4, 0.044, 137.8), -90, Vector3(1.8, 2.16, 0.92))
	for side in [-1, 1]:
		_place(CITY, "Prop_Bollard", Vector3(8.4, 0.044, 137.8 + side * 1.35), 0, Vector3(0.22, 0.9, 0.22))
		_meter(pump, side)


func _meter(pump: Node3D, side: int) -> void:
	# Cover the electronic panel and buttons with a painted mechanical register.
	var plate := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.51, 0.68, 0.04)
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color("eee1ba")
	box.material = enamel
	plate.mesh = box
	plate.position = Vector3(0, 1.11, side * 0.35)
	plate.rotation_degrees.y = 180 if side < 0 else 0
	pump.add_child(plate)
	var label := Label3D.new()
	label.text = "SOLÍS\n──────\n0 0 0 . 0\nGALONES\n──────\nREGULAR"
	label.font_size = 40
	label.pixel_size = 0.0019
	label.modulate = Color("243c39")
	label.position.z = 0.023
	label.visibility_range_end = 18
	plate.add_child(label)


func set_tools_open(open: bool, animate := false) -> void:
	if animate:
		if open:
			chest.play("Lid_Open")
		else:
			chest.play_backwards("Lid_Open")
		return
	chest.play("Lid_Open")
	chest.seek(chest.current_animation_length if open else 0.0, true)
	chest.pause()
