extends Node3D
const Decor = preload("res://scripts/world/station_outdoors.gd")
var district
var world
var kind: String
var state: Dictionary
var cook := false
var cooling := false
var running := false
var fridge := false
var heat := 22.0
var room := 26.0
var chill := 4.0
var volume := 0.0
var flame: OmniLight3D
var drops: CPUParticles3D
var burner: CPUParticles3D
var steam: CPUParticles3D
var basin: MeshInstance3D
var status: Label3D
var fan: Node3D
var lamp: OmniLight3D

func build(v,type: String,record: Dictionary) -> void:
	district = v
	world = v.world
	kind = type
	state = record
	var wood := Color("#996744")
	var walls := Color("#ded3aa") if kind!="supper club" else Color("#8e3827")
	world._box(self,Vector3(0,-0.12,0),Vector3(14,0.24,10),wood)
	world._box(self,Vector3(0,3.35,0),Vector3(14,0.2,10),Color("#fff6d8"))
	for side in [-1,1]:
		world._box(self,Vector3(7*side,1.62,0),Vector3(0.2,3.26,10),walls)
		world._box(self,Vector3(0,1.62,5*side),Vector3(14,3.26,0.2),walls)
		for z in [-2.5,2.5]:
			var light := OmniLight3D.new()
			light.position = Vector3(3.6*side,2.78,z)
			light.omni_range = 7.7
			light.light_color = Color("#ffdfaf")
			light.light_energy = 1.85
			add_child(light)
	Decor.part(self,Vector3(0,1.15,4.86),Vector3(1.35,2.3,0.08),Color("#603f2a"))
	Decor.part(self,Vector3(0.45,1,4.77),Vector3.ONE*0.1,Color.GOLD,true)
	v.action(self,Vector3(0,0,4.46),"Leave "+type,v.leave)
	if type=="barn":
		for i in 4:
			furnish("Fence",Vector3(-4+i*2.55,0,-2),0.4,Vector3(2.3,0.55,0.1))
			for j in 3: item("Pumpkin",Vector3(-4+i*2.55,0,-2.7-j*0.61),0.36)
		furnish("Table2",Vector3(-5,0,1),1,Vector3(1.42,0.82,2.78))
		item("Carrot",Vector3(-5,1,1),0.12)
		v.action(self,Vector3(-4,0,1),"Collect farm produce",collect)
		return
	kitchen()
	if type=="supper club": restaurant()
	elif type in ["home","lodge"]: dwelling(walls)
	else: business()

func item(id: String,p: Vector3,s: float,yaw:=0.0) -> Node3D:
	return district.model(self,id,p,s,yaw)

func furnish(id: String,p: Vector3,s: float,size: Vector3,yaw:=0.0) -> Node3D:
	var prop := item(id,p,s,yaw)
	var body := StaticBody3D.new()
	body.position = p
	body.rotation.y = yaw
	add_child(body)
	var shape := BoxShape3D.new()
	shape.size = size
	world._collision(body,shape,Vector3.UP*size.y*0.5)
	return prop

func dwelling(walls: Color) -> void:
	# Two wide openings from living space into bedroom and washroom.
	for segment in [[-4.2,1.6],[0,3.4],[4.2,1.6]]:
		world._box(self,Vector3(1.6,1.6,segment[0]),Vector3(0.16,3.2,segment[1]),walls)
	world._box(self,Vector3(4.3,1.6,0),Vector3(5.4,3.2,0.16),walls)
	var double := int(absf(global_position.x))%2==0
	furnish("Bed_King" if double else "Bed_Single",Vector3(4.7,0,-3.55),0.56,Vector3(1.75 if double else 1.1,0.57,2.2))
	furnish("NightStand_1",Vector3(3.27,0,-4.19),0.7,Vector3(0.65,0.58,0.65))
	furnish("Closet",Vector3(5.2,0,-0.55),0.82,Vector3(1.28,2.4,0.74),PI)
	district.action(self,Vector3(4.7,0,-2.12),"Rest for two hours",rest)
	furnish("Bathroom_Shower1",Vector3(6.13,0,3.95),0.64,Vector3(1.18,2.18,1.22),PI)
	furnish("Bathroom_Toilet",Vector3(6,0,0.79),0.5,Vector3(0.59,0.9,0.83))
	furnish("Bathroom_Sink",Vector3(3.6,0,0.56),0.6,Vector3(0.84,0.9,0.51))
	item("Bathroom_Mirror1",Vector3(3.6,1.6,0.15),0.85)
	district.action(self,Vector3(5.33,0,3.6),"Wash up",wash)
	furnish("Couch_Medium1",Vector3(-5.9,0,2.8),0.49,Vector3(2.29,0.86,1.02),PI/2)
	item("Carpet_1",Vector3(-3.9,0.01,2.75),1.05)
	item("Light_Stand1",Vector3(-6,0,0.8),0.54)
	furnish("Bookcase_Books",Vector3(-2.8,0,4.55),0.65,Vector3(1.22,2.14,0.49),PI)
	furnish("Table_RoundSmall",Vector3(-3.8,0,-1.3),0.68,Vector3(1.25,0.78,1.25))
	furnish("Chair_2",Vector3(-4.8,0,-1.3),0.57,Vector3(0.44,0.94,0.47),PI/2)
	item("Plate",Vector3(-3.8,0.79,-1.3),0.22)
	item("Bread",Vector3(-3.8,0.85,-1.3),0.18)
	district.action(self,Vector3(-3,0,-1.3),"Take bread",collect)

func collect() -> void:
	if state.get("taken",false):
		world.hud.show_morality_notification("The basket is empty.")
		return
	state.taken = true
	world.supplies.bite += 1
	world.hud.show_morality_notification("Packed a serving for the road.")

func rest() -> void:
	TimeWeatherManager.advance_time(2)
	HealthSystem.rest_and_recover()
	HealthSystem.fever = maxf(0,HealthSystem.fever-0.6)
	world.hud.show_morality_notification("Two hours later")

func wash() -> void:
	HealthSystem.fatigue = maxf(0,HealthSystem.fatigue-12)
	world.hud.show_morality_notification("Fresh clothes and a little less road dust.")

func jet(pos: Vector3,gravity: Vector3,color: Color,life: float) -> CPUParticles3D:
	var stream := CPUParticles3D.new()
	stream.emitting = false
	stream.amount = 24
	stream.lifetime = life
	stream.position = pos
	stream.gravity = gravity
	stream.direction = gravity.normalized()
	stream.spread = 10
	stream.initial_velocity_min = 0.1
	stream.initial_velocity_max = 0.32
	stream.mesh = SphereMesh.new()
	stream.mesh.radius = 0.024
	stream.mesh.height = 0.056
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = gravity.y>0
	mat.emission = color
	stream.mesh.material = mat
	add_child(stream)
	return stream

func kitchen() -> void:
	var x := -5.9
	furnish("Kitchen_Fridge",Vector3(x,0,-4.3),0.59,Vector3(0.78,1.94,0.78))
	furnish("Kitchen_Oven",Vector3(-4.4,0,-4.35),0.56,Vector3(0.6,0.9,0.65))
	furnish("Kitchen_Sink",Vector3(-2.7,0,-4.35),0.56,Vector3(0.58,0.9,0.65))
	for i in [-5.16,-3.55,-1.92,-1.18]:
		furnish("Kitchen_3Drawers",Vector3(i,0,-4.35),0.56,Vector3(0.57,0.9,0.62))
		item("Kitchen_Cabinet1",Vector3(i,1.85,-4.53),0.54)
	item("Apple",Vector3(-1.94,1,-4.29),0.16)
	item("Orange",Vector3(-1.71,1,-4.38),0.18)
	item("Banana",Vector3(-1.3,1.04,-4.3),0.17)
	item("CookingPot_Soup",Vector3(-4.4,1.07,-4.34),0.17)
	item("Houseplant_1",Vector3(-6.1,0,-2.4),1.3)
	flame = OmniLight3D.new()
	flame.position = Vector3(-4.4,1.22,-4.08)
	flame.light_color = Color("#ff7e31")
	flame.omni_range = 2.5
	add_child(flame)
	burner = jet(Vector3(-4.4,0.94,-4.18),Vector3.UP*4,Color("#ff7d28"),0.23)
	steam = jet(Vector3(-4.4,1.16,-4.34),Vector3.UP*0.65,Color.WHITE,0.84)
	steam.mesh.material.emission_enabled = false
	steam.mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam.mesh.material.albedo_color = Color(1,1,1,0.24)
	steam.spread = 33
	drops = jet(Vector3(-2.7,1.12,-4.35),Vector3.DOWN*9.81,Color("#82e3ff"),0.21)
	basin = Decor.part(self,Vector3(-2.7,0.84,-4.32),Vector3(0.39,0.015,0.34),Color("#61c7d4b5"))
	Decor.part(self,Vector3(0.43,2.43,-4.7),Vector3(1.48,0.48,0.34),Color("#c7c3b2"))
	fan = Decor.part(self,Vector3(0.43,2.31,-4.49),Vector3(1.31,0.05,0.17),Color("#37433d"))
	lamp = OmniLight3D.new()
	lamp.position = Vector3(x,1.5,-3.83)
	lamp.omni_range = 1.7
	lamp.light_color = Color("#cbeaff")
	add_child(lamp)
	district.action(self,Vector3(x,0,-3.64),"Refrigerator · open or close",toggle.bind("fridge"))
	district.action(self,Vector3(-4.4,0,-3.64),"Stove · heat or serve soup",toggle.bind("cook"))
	district.action(self,Vector3(-2.7,0,-3.64),"Tap · run or drain",toggle.bind("running"))
	district.action(self,Vector3(0.43,0,-3.85),"Air conditioner",toggle.bind("cooling"))
	status = Label3D.new()
	status.position = Vector3(-2.76,1.55,-4.55)
	status.pixel_size = 0.0036
	status.font_size = 25
	status.outline_size = 8
	add_child(status)

func toggle(id: String) -> void:
	set(id,not get(id))
	if id=="fridge" and fridge:
		if chill<9 and not state.get("drink",false):
			world.supplies.sip += 1
			state.drink = true
			world.hud.show_morality_notification("One cold drink packed.")
	if id=="cook" and not cook and heat>78 and not state.get("served",false):
		state.served = true
		world.supplies.bite += 1
		world.hud.show_morality_notification("Soup ready. Press 5 to eat.")
	if id=="running" and not running and volume>0.3:
		HealthSystem.thirst = maxf(0,HealthSystem.thirst-0.35)
	AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-22)

func _process(delta: float) -> void:
	if kind=="barn" or not flame: return
	room = lerpf(room,26.0+(4.0 if cook else 0.0)-(7.0 if cooling else 0.0),1-exp(-delta/13))
	chill = lerpf(chill,room if fridge else 4.0,1-exp(-delta/9))
	heat = lerpf(heat,99.0 if cook else room,1-exp(-delta/(6.0 if cook else 16.0)))
	# Normalized tank height. Outflow slows as the pressure head falls.
	if running:
		volume = minf(1,volume+delta*0.28)
	else:
		volume = pow(maxf(0,sqrt(volume)-0.32*delta),2)
	steam.emitting = heat>70
	steam.speed_scale = 0.35+smoothstep(70,96,heat)
	basin.visible = volume>0.01
	basin.position.y = 0.84+0.085*volume
	drops.emitting = running
	burner.emitting = cook
	flame.light_energy = (1.1 if AccessibilityManager.reduced_motion else 1.1+0.09*sin(Time.get_ticks_msec()*0.018)) if cook else 0
	lamp.light_energy = 1.45 if fridge else 0
	fan.rotation.x = 0.38*sin(Time.get_ticks_msec()*0.0017) if cooling else 0
	status.text = "Fridge %d°C    Soup %d°C    Sink %d%%    Room %d°C   %s" % [roundi(chill),roundi(heat),roundi(volume*100),roundi(room),"AC" if cooling else ""]

func restaurant() -> void:
	item("Decoration_Sign",Vector3(2.8,2.24,-4.86),0.72)
	item("Decoration_Painting",Vector3(4.4,1.6,4.84),0.78,PI)
	for i in 3:
		var x := -1.8+i*2.02
		furnish("Environment_Counter_Straight",Vector3(x,0,-1.25),0.5,Vector3(1.98,0.96,0.8))
		item("Decoration_Light",Vector3(x,2.48,-1.25),0.48)
		furnish("Environment_Stool",Vector3(x,0,-0.26),0.58,Vector3(0.52,0.51,0.52))
		item("Environment_Plate",Vector3(x,0.966,-1.25),0.35)
		item(["Food_SalmonNigiri","Food_Roll","Food_Ramen"][i],Vector3(x,1.02,-1.25),0.28)
	item("Environment_CuttingTable",Vector3(-1,0.98,-1.3),0.3)
	for x in [-4.5,4.5]:
		furnish("Environment_Table",Vector3(x,0,2.1),0.5,Vector3(1.1,0.78,1.1))
		for side in [-1,1]:
			furnish("Environment_Chair1",Vector3(x,0,2.1+side),0.56,Vector3(0.48,1,0.46),PI if side>0 else 0.0)
	var chef := item("Worker",Vector3(0.2,0,-2.53),1)
	var animation: AnimationPlayer = chef.find_children("*","AnimationPlayer",true,false)[0]
	animation.get_animation("Interact").loop_mode = Animation.LOOP_LINEAR
	animation.play("Interact")
	district.action(self,Vector3(0.2,0,0.35),"Ask for the house special",order)

func order() -> void:
	if state.get("special",false):
		world.hud.show_ambient_exchange("Chef: Same seat tomorrow?","Only if you save me the end piece.")
		return
	state.special = true
	world.supplies.bite += 1
	world.hud.show_ambient_exchange("Chef: Your father used to trade me engine work for a bowl of noodles.","He told me you never let him pay. Now I know why.")

func business() -> void:
	furnish("Desk",Vector3(0,0,-0.8),1,Vector3(1.8,0.9,0.85))
	furnish("Bookcase_Books",Vector3(6,0,-4.42),0.8,Vector3(1.44,2.65,0.56))
	for x in [-4.6,4.6]:
		furnish("Table2",Vector3(x,0,1),0.93,Vector3(1.3,0.77,2.6))
		if kind=="market":
			for i in 4: item("Apple",Vector3(x,0.85,i*0.4+0.3),0.18)
		elif kind=="workshop":
			var spare = preload("res://assets/props/spare_parts_crate.glb").instantiate()
			spare.position = Vector3(x,0.79,1)
			add_child(spare)
		else:
			furnish("Chair_2",Vector3(x-1.1,0,1),0.62,Vector3(0.47,1.04,0.48),PI/2)
			item("Plate",Vector3(x,0.78,1),0.24)
	if kind=="clinic": district.action(self,Vector3(0,0,0.1),"Rest at the clinic",rest)
