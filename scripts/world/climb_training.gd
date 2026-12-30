extends RefCounted
## Original timber practice tower: two independently climbable routes, one common
## collision-backed landing. No external resources or teleport pads.
const Route := preload("res://scripts/world/climb_route.gd")

static func build(parent: Node3D, actor: CharacterBody3D, at: Vector3, ground_height: Callable) -> Node3D:
	var tower := Node3D.new()
	tower.name = "ClimbTrainingTower"
	tower.position = at
	parent.add_child(tower)
	var wood := Color("#94724e")
	var dark := Color("#554534")
	var height := 3.2
	_box(tower,Vector3(0,height-0.10,-1.48),Vector3(4.5,0.2,2.96),wood,true)
	for x in [-2.05,2.05]:
		for z in [-0.18,-2.78]:
			var p := tower.to_global(Vector3(x,0,z))
			var bottom: float = ground_height.call(Vector2(p.x,p.z))-at.y
			_box(tower,Vector3(x,(height+bottom)/2,z),Vector3(.22,height-bottom,.22),dark,true)
	# Back and side guardrails leave both front climbing openings unobstructed.
	for side in [-1,1]:
		_box(tower,Vector3(side*1.53,height+0.55,-2.85),Vector3(1.44,.12,.12),dark,true)
	var line := preload("res://scripts/world/zipline.gd").new()
	line.name = "Zipline"
	line.position = Vector3(0,height+.32,-2.4)
	tower.add_child(line)
	var end := line.global_position + Vector3.FORWARD*17.0
	end.y = float(ground_height.call(Vector2(end.x,end.z)))+.45
	line.build(end)
	actor.register_interactable(line)
	for x in [-2.16,2.16]:
		_box(tower,Vector3(x,height+.55,-1.48),Vector3(.12,.12,2.96),dark,true)
	for i in 2:
		var route := Route.new()
		route.name = "LadderRoute" if i == 0 else "RopeRoute"
		route.route_kind = "ladder" if i == 0 else "rope"
		route.route_name = "practice ladder" if i == 0 else "practice rope"
		route.position.x = -1.1 if i == 0 else 1.1
		route.height = height
		tower.add_child(route)
		var foot := route.to_global(Vector3(0,0,route.stand_off))
		route.bottom_y = float(ground_height.call(Vector2(foot.x,foot.z)))-at.y+0.06
		actor.register_interactable(route)
		if i == 0:
			for x in [-.29,.29]:
				_box(route,Vector3(x,(height+route.bottom_y)/2,0),Vector3(.09,height-route.bottom_y+.03,.1),dark,true)
			var y := route.bottom_y+route.rung_spacing
			while y < height:
				_box(route,Vector3(0,y,0),Vector3(.62,.065,.075),wood,true)
				y += route.rung_spacing
		else:
			var rope := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = .028
			cylinder.bottom_radius = .028
			cylinder.height = height-route.bottom_y
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("#ad8957")
			mat.roughness = .95
			cylinder.material = mat
			rope.mesh = cylinder
			rope.position.y = (height+route.bottom_y)/2
			route.add_child(rope)
			var post := StaticBody3D.new()
			var col := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = cylinder.top_radius
			shape.height = cylinder.height
			col.shape = shape
			post.add_child(col)
			rope.add_child(post)
	return tower

static func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color, collides: bool) -> void:
	var mesh := MeshInstance3D.new()
	mesh.position = at
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = .9
	box.material = mat
	mesh.mesh = box
	parent.add_child(mesh)
	if collides:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		mesh.add_child(body)
