extends Node3D
var kind: String
var spot: Vector2
var roost: Vector2
var state := "forage"
var panic := 0.0
var escape: Vector2
var phase := 0.0
var limbs: Array[Node3D] = []
var body: Node3D
var world

func build(make: Callable) -> void:
	world = get_parent()
	position = world._ground(spot)
	phase = spot.x
	var bird := kind == "crow"
	var coat := Color("#232530") if bird else (Color("#cd823f") if kind=="cat" else Color("#876444"))
	body = make.call(self,Vector3(0,0.38,0),Vector3(0.38,0.36,0.74),coat,true)
	make.call(self,Vector3(0,0.55,-0.36),Vector3(0.33,0.32,0.31),coat,true)
	make.call(self,Vector3(0,0.52,-0.54),Vector3(0.13,0.11,0.18),Color("#ba923b") if bird else Color("#282225"))
	for x in [-1,1]:
		make.call(self,Vector3(x*0.1,0.6,-0.48),Vector3.ONE*0.046,Color.WHITE,true)
		if bird:
			limbs.append(make.call(self,Vector3(x*0.22,0.42,0),Vector3(0.42,0.045,0.44),coat,true))
		else:
			make.call(self,Vector3(x*0.11,0.71,-0.32),Vector3(0.09,0.16,0.1),coat)
			for z in [-1,1]:
				limbs.append(make.call(self,Vector3(x*0.1,0.16,z*0.23),Vector3(0.09,0.32,0.09),coat))
	make.call(self,Vector3(0,0.46,0.43),Vector3(0.08,0.09,0.43),coat).rotation.x = -0.45
	scale = Vector3.ONE*(0.45 if bird else (0.67 if kind=="cat" else 1.0))

func hear_danger(origin: Vector3,radius: float) -> void:
	if position.distance_to(origin) > radius: return
	panic = 3.5
	escape = spot+Vector2(position.x-origin.x,position.z-origin.z).normalized()*5

func _physics_process(delta: float) -> void:
	if not world or world.player.position.distance_squared_to(position)>6400: return
	phase += delta
	panic = maxf(0,panic-delta)
	if world.player.velocity.length()>3.5 and panic <= 0: hear_danger(world.player.position,3.4)
	var bird := kind=="crow"
	var goal := spot+Vector2(sin(phase*0.45),cos(phase*0.32))*0.7
	var height := 0.0
	state = "forage"
	if panic > 0:
		state = "scatter"
		goal = escape
		if bird: height = 3.2
	elif TimeWeatherManager.climate.y > (0.2 if bird else 0.65):
		state = "shelter"
		goal = roost
		if bird: height = 1.02
	elif not bird and TimeWeatherManager.daylight()>0.7 and sin(phase*0.15)>0:
		state = "nap"
		goal = spot
	elif not bird:
		goal = roost+Vector2(sin(phase*0.5),-0.5)
	var target: Vector3 = world._ground(goal,height)
	var moving := position.distance_to(target)>0.09
	if moving:
		rotation.y = atan2(position.x-target.x,position.z-target.z)
		position = position.move_toward(target,delta*(4.2 if panic>0 else 0.85))
	body.position.y = 0.39+sin(phase*4)*0.02
	rotation.x = sin(phase*4)*0.2 if bird and state=="forage" else 0.0
	scale.y = scale.x*(0.53 if state=="nap" and not moving else 1.0)
	for i in limbs.size():
		if bird: limbs[i].rotation.z = (1 if i==0 else -1)*(sin(phase*17) if height>0 and moving else -1.1)
		else: limbs[i].rotation.x = sin(phase*10)*(0.48 if i in [0,3] else -0.48) if moving else 0.0
