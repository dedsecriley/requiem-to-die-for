extends Node3D
## Temporary canvas carry prop attached to the same rig during shots and play.

func _ready() -> void:
	name = "CanvasDuffel"
	position = Vector3(-0.26, 0.94, 0.19)
	rotation_degrees.z = -12
	var canvas := CapsuleMesh.new()
	canvas.radius = 0.19
	canvas.height = 0.72
	_piece(canvas, Vector3.ZERO, 90, Color("545539"))
	for z in [-0.17, 0.17]:
		var band := CylinderMesh.new()
		band.top_radius = 0.195
		band.bottom_radius = 0.195
		band.height = 0.045
		_piece(band, Vector3(0, 0, z), 90, Color("333726"))
		var strap := BoxMesh.new()
		strap.size = Vector3(0.055, 0.47, 0.025)
		_piece(strap, Vector3(0, 0.35, z * 0.54 - 0.09), -15 - z * 128, Color("46422a"))


func _piece(mesh: Mesh, offset: Vector3, angle: float, tint: Color) -> void:
	var part := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.98
	part.mesh = mesh
	part.material_override = material
	part.position = offset
	part.rotation_degrees.x = angle
	add_child(part)
