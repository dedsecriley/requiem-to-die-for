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
var animator: AnimationPlayer
var friendly := 0.0

func pet() -> void:
	if panic>0: return
	friendly = 4
	world.hud.show_morality_notification("A wet nose nudges your hand.")
	world.player.rig.set_expression("smile_warm")
	world.player.rig.field_pose.gesture = "work"
	world.player.rig.field_pose.amount = 1.0
	var bow: Tween = world.player.rig.create_tween()
	bow.tween_property(world.player.rig.field_pose,"amount",0.0,0.9)
	bow.tween_callback(world.player.rig.set_expression.bind("neutral"))

func build(make: Callable) -> void:
	world = get_parent()
	position = world._ground(spot)
	phase = spot.x
	if kind not in ["dog","cat","crow"]:
		var factor: float = {"Horse":0.39,"Cow":0.31,"Deer":0.32,"Donkey":0.36,"Husky":0.225,"ShibaInu":0.17}[kind]
		var model: Node3D = load("res://assets/village/"+kind+".glb").instantiate()
		model.scale = Vector3.ONE*factor
		model.rotation.y = PI
		add_child(model)
		animator = model.find_children("*","AnimationPlayer",true,false)[0]
		for clip in ["Idle","Walk","Eating","Gallop"]: animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		animator.play("Idle")
		return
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
	if not world: return
	var focus: Node3D = world.mateo_car if world.mateo_car.is_occupied else world.player
	var nearby := focus.position.distance_squared_to(position)<6400
	if animator and animator.active!=nearby: animator.active = nearby
	if not nearby: return
	if world.mateo_car.is_occupied and world.mateo_car.linear_velocity.length()>2:
		hear_danger(focus.position,6.5)
	phase += delta
	panic = maxf(0,panic-delta)
	if world.player.velocity.length()>3.5 and panic <= 0: hear_danger(world.player.position,3.4)
	if animator:
		herd(delta)
		return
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

func herd(delta: float) -> void:
	friendly = maxf(0,friendly-delta)
	var target := spot+Vector2(sin(phase*0.28),cos(phase*0.31))*1.45
	state = "forage"
	if panic>0:
		state = "scatter"
		target = spot+(escape-spot).limit_length(2.5)
	elif TimeWeatherManager.climate.y>0.6:
		state = "shelter"
		target = roost
	elif friendly>0 or TimeWeatherManager.daylight()<0.15:
		state = "rest"
		target = world._xz(position)
	elif sin(phase*0.68)>0:
		target = world._xz(position)
	var dest: Vector3 = world._ground(target)
	var moving := position.distance_to(dest)>0.15
	var clip := "Idle"
	if moving:
		clip = "Gallop" if panic>0 else "Walk"
		rotation.y = lerp_angle(rotation.y,atan2(position.x-dest.x,position.z-dest.z),minf(1,delta*8))
		position = position.move_toward(dest,delta*(4 if panic>0 else 1))
	elif state=="forage":
		clip = "Eating"
	if animator.current_animation!=clip: animator.play(clip,0.18)
