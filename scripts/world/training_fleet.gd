extends RefCounted
const Vehicle := preload("res://scripts/vehicle/classic_vehicle.gd")
const Target := preload("res://scripts/combat/combat_opponent.gd")

static func car(parent: Node3D, player: CharacterBody3D, id: String, at: Vector3) -> VehicleBody3D:
	var presets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vehicles/vehicle_presets.json"))
	var spec: Dictionary = presets[id]
	var body := VehicleBody3D.new()
	body.name = "Fleet_"+id
	body.set_script(Vehicle)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(float(spec.track)*2+.22, .95, (float(spec.front_axle)+float(spec.rear_axle))+.7)
	col.shape = box
	col.position.y = .54
	body.add_child(col)
	body.position = at
	parent.add_child(body)
	body.attach_model("res://assets/kits/vehicles/"+id+".glb")
	body.apply_vehicle_preset(spec)
	# Keep parking brake on while unattended. Active vehicle selected through player.
	player.register_interactable(body)
	body.add_to_group("fleet_vehicle")
	return body

static func target(parent: Node3D, player: CharacterBody3D, kind: String, label: String, at: Vector3) -> Node3D:
	var body := CharacterBody3D.new()
	body.set_script(Target)
	body.target_kind = kind
	body.title = label
	body.position = at
	parent.add_child(body)
	player.register_interactable(body)
	var sign := Label3D.new()
	sign.text = label
	sign.position.y = 2.05
	sign.font_size = 32
	sign.pixel_size = .003
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	body.add_child(sign)
	return body

static func gazebo(parent: Node3D, at: Vector3) -> void:
	var scene: PackedScene = load("res://assets/props/tropical_gazebo_1976.glb")
	var node := scene.instantiate() as Node3D
	node.position = at
	parent.add_child(node)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	node.add_child(body)
	for x: float in [-1.65,1.65]:
		for z: float in [-1.65,1.65]:
			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(.15,2.9,.15)
			col.shape = box
			col.position = Vector3(x,1.45,z)
			body.add_child(col)
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(3.65,.12,3.52)
	floor_col.shape = floor_box
	floor_col.position.y = .22
	body.add_child(floor_col)
