extends "res://scripts/world/climb_route.gd"
## One-way fixed cable. Local origin is the rider's launch position at foot level.
var run := Vector3.ZERO
var speed := 0.0
var trolley := Node3D.new()
const GRIP := 1.88
const CABLE := 2.23

func nearest_end(_point: Vector3) -> float:
	return 0.0

func length() -> float:
	return run.length()

func point_at(distance: float) -> Vector3:
	return to_global(run.normalized()*clampf(distance,0.0,length()))

func get_interaction_prompt() -> String:
	return "[E] Ride zipline"

func can_interact() -> bool:
	return super.can_interact() and trolley.position.is_zero_approx() and run.y < 0.0

func _process(delta: float) -> void:
	if not is_instance_valid(occupant):
		trolley.position = trolley.position.move_toward(Vector3.ZERO,delta*2.8)
		speed = 0.0

func release(actor: CharacterBody3D) -> void:
	super.release(actor)
	speed = 0.0

func build(destination: Vector3) -> void:
	route_kind = "zipline"
	run = to_local(destination)
	add_child(trolley)
	var steel := Color("#535957")
	var wood := Color("#795233")
	for end in [Vector3.ZERO,run]:
		for x in [-0.92,0.92]:
			_bar(self,end+Vector3(x,0.8,0),Vector3(.15,3.4,.15),wood,true)
		_bar(self,end+Vector3.UP*2.42,Vector3(2.14,.17,.2),wood,true)
		_bar(self,end+Vector3.UP*2.29,Vector3(.09,.2,.09),steel)
	var cable := _bar(self,run*.5+Vector3.UP*CABLE,Vector3(.032,.032,length()),steel)
	cable.look_at(to_global(run+Vector3.UP*CABLE))
	_bar(trolley,Vector3.UP*CABLE,Vector3(.14,.13,.25),Color("#b35526"))
	_bar(trolley,Vector3.UP*((GRIP+CABLE)*.5),Vector3(.05,CABLE-GRIP,.05),steel)
	_bar(trolley,Vector3.UP*GRIP,Vector3(.64,.055,.055),steel)

func _bar(parent: Node3D, at: Vector3, size: Vector3, color: Color, solid := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box.material = material
	mesh.mesh = box
	mesh.position = at
	parent.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		mesh.add_child(body)
	return mesh

func ride(actor: CharacterBody3D, delta: float) -> void:
	var direction := global_basis * run.normalized()
	var distance: float = actor.climb_progress
	var remaining := length()-distance
	# Project gravity onto the cable, then brake over the final metres.
	var acceleration: float = -direction.y*actor._gravity - 0.045*speed*speed
	speed = minf(speed+acceleration*delta, sqrt(2.0*3.5*remaining+0.36))
	var next := minf(length(),distance+speed*delta)
	var collision := actor.move_and_collide(point_at(next)-actor.global_position)
	if collision:
		actor.velocity = Vector3.ZERO
		actor.finish_climb(true)
		return
	actor.velocity = direction*speed
	actor.climb_progress = next
	trolley.position = run.normalized()*next
	if actor.rig and actor.rig.field_pose:
		var pose: SkeletonModifier3D = actor.rig.field_pose
		pose.climb_targets = {
			"Wrist.L": trolley.to_global(Vector3(-.21,GRIP,0)),
			"Wrist.R": trolley.to_global(Vector3(.21,GRIP,0))
		}
		pose.climb_weight = move_toward(pose.climb_weight,1.0,delta*6.0)
	if next >= length():
		actor.finish_climb(true)
