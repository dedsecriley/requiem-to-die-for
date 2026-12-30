extends Node3D
## Local geometry follows the rider's facing. +Y up, front wheel toward -Z.
func bar(a: Vector3,b: Vector3,thickness: float,color: Color) -> void:
	var part := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = thickness
	rod.bottom_radius = thickness
	rod.height = a.distance_to(b)
	rod.radial_segments = 8
	part.mesh = rod
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	part.material_override = mat
	part.position = (a+b)/2
	part.quaternion = Quaternion(Vector3.UP,a.direction_to(b))
	add_child(part)

func _ready() -> void:
	var paint := Color("#378581")
	var metal := Color("#a19988")
	var rear := Vector3(0,0.32,0.55)
	var front := Vector3(0,0.32,-0.61)
	var crank := Vector3(0,0.34,-0.12)
	var seat := Vector3(0,0.88,0.06)
	var neck := Vector3(0,0.77,-0.45)
	for hub in [rear,front]:
		var tire := MeshInstance3D.new()
		var rim := TorusMesh.new()
		rim.inner_radius = 0.275
		rim.outer_radius = 0.32
		rim.rings = 24
		rim.ring_segments = 8
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#282521")
		rim.material = mat
		tire.mesh = rim
		tire.position = hub
		tire.rotation.z = PI/2
		add_child(tire)
		for i in 8:
			bar(hub,hub+Vector3(0,0.29,0).rotated(Vector3.RIGHT,TAU*i/8),0.005,metal)
	for pair in [[rear,seat],[rear,crank],[crank,seat],[seat,neck],[crank,neck],[front,neck]]:
		bar(pair[0],pair[1],0.023,paint)
	bar(neck,Vector3(0,1.1,-0.47),0.02,metal)
	bar(Vector3(-0.3,1.1,-0.47),Vector3(0.3,1.1,-0.47),0.018,metal)
	bar(seat-Vector3.BACK*0.1,seat+Vector3.BACK*0.1,0.06,Color("#593725"))
