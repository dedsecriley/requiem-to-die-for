extends Node3D
## The source bodies face +Z. The rolling assemblies are shared by the
## cinematic cars and the VehicleWheel3D nodes on the playable sedan.
const TAXI := "res://assets/kits/vehicles/Taxi.glb"
const SEDAN := "res://assets/kits/vehicles/NormalCar1.glb"
const RADIUS := 0.36
const TRACK := 0.83
const AXLE := 1.36
var wheels: Array[Node3D] = []
var _body_scene: PackedScene


func build(body_path: String) -> void:
	_body_scene = load(body_path)
	var body := _body_scene.instantiate()
	add_child(body)
	for side in [-1,1]:
		for axle in [-1,1]:
			var wheel := make_wheel(side)
			wheel.position = Vector3(side * TRACK,RADIUS,axle * AXLE)
			add_child(wheel)
			wheels.append(wheel)


func roll(distance: float) -> void:
	for wheel in wheels:
		wheel.rotation.x = distance / RADIUS


static func make_wheel(side: int) -> Node3D:
	var wheel := Node3D.new()
	for ring in [
		[0.36,0.22,0.0,Color("191919")],
		[0.285,0.224,0.0,Color("e7dfc6")],
		[0.244,0.23,0.0,Color("3b4143")],
		[0.203,0.04,0.11,Color("a8b1b2")],
		[0.144,0.06,0.115,Color("495354")],
		[0.09,0.065,0.12,Color("d1d4d0")]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = ring[0]
		mesh.bottom_radius = ring[0]
		mesh.height = ring[1]
		mesh.radial_segments = 32
		var material := StandardMaterial3D.new()
		material.albedo_color = ring[3]
		material.roughness = 0.3 if ring[2] > 0 else 0.8
		material.metallic = 0.52 if ring[2] > 0 else 0.0
		mesh.material = material
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.rotation.z = PI/2
		part.position.x = ring[2] * side
		wheel.add_child(part)
	return wheel
