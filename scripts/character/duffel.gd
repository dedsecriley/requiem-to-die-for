extends Node3D
## Shoulder carry. The strap and bag follow the chest relative to its rest pose.

var _rig: Node3D


func _ready() -> void:
	name = "CanvasDuffel"
	_rig = get_parent()
	var bag := Node3D.new()
	bag.position = Vector3(-0.27, 0.92, 0.14)
	bag.rotation_degrees.z = -9
	add_child(bag)
	var canvas := CapsuleMesh.new()
	canvas.radius = 0.145
	canvas.height = 0.66
	_piece(bag, canvas, Vector3.ZERO, 90, Color("67633e"))
	for z in [-0.18, 0.18]:
		var band := CylinderMesh.new()
		band.top_radius = 0.149
		band.bottom_radius = 0.149
		band.height = 0.037
		_piece(bag, band, Vector3(0, 0, z), 90, Color("373822"))
		var loop := BoxMesh.new()
		loop.size = Vector3(0.058, 0.035, 0.02)
		_piece(bag, loop, Vector3(0, 0.15, z), 0, Color("a18a52"))
	var path := PackedVector3Array([
		Vector3(-0.27, 1.07, -0.04), Vector3(-0.21, 1.32, -0.066),
		Vector3(-0.16, 1.47, -0.018), Vector3(-0.16, 1.49, 0.064),
		Vector3(-0.17, 1.44, 0.16), Vector3(-0.21, 1.28, 0.22),
		Vector3(-0.27, 1.07, 0.32)])
	for i in range(1, path.size()):
		var segment := BoxMesh.new()
		segment.size = Vector3(0.049, path[i].distance_to(path[i - 1]) + 0.01, 0.014)
		var strap := _piece(self, segment, path[i].lerp(path[i - 1], 0.5), 0, Color("454329"))
		strap.basis = Basis(Quaternion(Vector3.UP, (path[i] - path[i - 1]).normalized()))


func _process(_delta: float) -> void:
	var skeleton: Skeleton3D = _rig.get("_skeleton")
	if not skeleton:
		return
	var chest := skeleton.find_bone("Chest")
	if chest >= 0:
		var motion := skeleton.get_bone_global_pose(chest) * skeleton.get_bone_global_rest(chest).affine_inverse()
		var frame := _rig.get("_model_root") as Node3D
		transform = frame.transform * motion * frame.transform.affine_inverse()


func _piece(parent: Node3D, mesh: Mesh, offset: Vector3, angle: float, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.98
	part.mesh = mesh
	part.material_override = material
	part.position = offset
	part.rotation_degrees.x = angle
	parent.add_child(part)
	return part
