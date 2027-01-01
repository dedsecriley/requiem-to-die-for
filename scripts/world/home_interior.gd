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
	fittings()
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
	shower = jet(Vector3(5.62,1.98,3.65),Vector3.DOWN*9.81,Color("#80c2ed"),0.6)
	shower.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	shower.emission_sphere_radius = 0.16
	wash_tap = jet(Vector3(3.6,1.03,0.67),Vector3.DOWN*9.81,Color("#80c2ed"),0.16)
	district.action(self,Vector3(5.33,0,3.6),"Shower · toggle",toggle.bind("shower_on"))
	district.action(self,Vector3(3.6,0,1.17),"Bathroom tap",toggle.bind("bathroom_on"))
	district.action(self,Vector3(6,0,1.6),"Flush",flush_toilet)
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
	item("Apple",Vector3(-1.94,0.90,-4.29),0.16)
	item("Orange",Vector3(-1.71,0.90,-4.38),0.18)
	item("Banana",Vector3(-1.3,0.90,-4.3),0.17)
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
	district.action(self,Vector3(-4.4,0,-3.64),"Stove · heat or serve soup   O  Oven door",toggle.bind("cook"))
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
	if id=="cook" and not cook and burning==0 and heat>78 and not state.get("served",false):
		state.served = true
		world.supplies.bite += 1
		world.hud.show_morality_notification("Soup ready. Press 5 to eat.")
	if id=="running" and not running and volume>0.3:
		HealthSystem.thirst = maxf(0,HealthSystem.thirst-0.35)
	AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-22)

func _process(delta: float) -> void:
	if kind=="barn" or not flame: return
	fridge_hinge.rotation.y = move_toward(fridge_hinge.rotation.y,-1.53 if fridge else 0.0,delta*2.75)
	oven_hinge.rotation.x = move_toward(oven_hinge.rotation.x,1.48 if oven_open else 0.0,delta*2.9)
	room = lerpf(room,26.0+(2.0 if oven_open and cook else 0.0)+(4.0 if cook else 0.0)-(7.0 if cooling else 0.0),1-exp(-delta/13))
	chill = lerpf(chill,room if fridge else 4.0,1-exp(-delta/9))
	heat = lerpf(heat,99.0 if cook else room,1-exp(-delta/(6.0 if cook else 16.0)))
	var flow_steps := maxi(1,ceili(delta*10))
	for step in flow_steps: pipes(delta/flow_steps)
	steam.emitting = heat>70
	steam.speed_scale = 0.35+smoothstep(70,96,heat)
	basin.visible = volume>0.01
	basin.position.y = 0.84+0.085*volume
	burner.emitting = cook
	flame.light_energy = (1.1 if AccessibilityManager.reduced_motion else 1.1+0.09*sin(Time.get_ticks_msec()*0.018)) if cook else 0
	lamp.light_energy = 1.45 if fridge else 0
	fan.rotation.x = 0.38*sin(Time.get_ticks_msec()*0.0017) if cooling else 0
	fire_step(delta)
	status.text = "Fridge %d°C    Soup %d°C    Sink %d%%    Room %d°C   %s" % [roundi(chill),roundi(heat),roundi(volume*100),roundi(room),"AC" if cooling else ""]
	status.text += "\nTank %d L    Flow %d%%    Main %s" % [roundi(tank),roundi(pressure*100),"open" if main_open else "closed"]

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
			for i in 4: item("Apple",Vector3(x,0.77,i*0.4+0.3),0.18)
		elif kind=="workshop":
			var spare = preload("res://assets/props/spare_parts_crate.glb").instantiate()
			spare.position = Vector3(x,0.79,1)
			add_child(spare)
		else:
			furnish("Chair_2",Vector3(x-1.1,0,1),0.62,Vector3(0.47,1.04,0.48),PI/2)
			item("Plate",Vector3(x,0.78,1),0.24)
	if kind=="clinic": district.action(self,Vector3(0,0,0.1),"Rest at the clinic",rest)

# Shared household supply. All volumes in game litres, temperatures in game °C.
var tank := 60.0
var main_open := true
var shower_on := false
var bathroom_on := false
var flush_left := 0.0
var drain := 0.0
var pressure := 1.0
var shower: CPUParticles3D
var wash_tap: CPUParticles3D
var fridge_hinge: Node3D
var oven_hinge: Node3D
var oven_open := false
var burn_time := 0.0
var fire_nodes: Array[CPUParticles3D] = []
var burning := 0
var fire_tick := 0.0
var alert: Label

func fittings() -> void:
	fridge_hinge = Node3D.new()
	oven_hinge = Node3D.new()
	add_child(fridge_hinge)
	fridge_hinge.position = Vector3(-6.286,0,-3.79)
	Decor.part(self,Vector3(-5.9,0.99,-3.86),Vector3(0.75,1.87,0.04),Color("#52706b"))
	for i in 4:
		var level := 0.25+0.41*i
		Decor.part(self,Vector3(-5.9,level,-3.817),Vector3(0.71,0.025,0.09),Color("#d0e8e7"))
		item("Orange" if i%2 else "Apple",Vector3(-5.9,level+0.013,-3.817),0.096)
	Decor.part(fridge_hinge,Vector3(0.386,0.98,0.03),Vector3(0.77,1.92,0.07),Color("#e3e4ce"))
	Decor.part(fridge_hinge,Vector3(0.66,1.13,0.11),Vector3(0.045,0.47,0.045),Color("#413931"))
	add_child(oven_hinge)
	oven_hinge.position = Vector3(-4.4,0.12,-3.97)
	Decor.part(self,Vector3(-4.4,0.43,-4),Vector3(0.55,0.61,0.04),Color("#271f1a"))
	Decor.part(self,Vector3(-4.4,0.4,-3.975),Vector3(0.48,0.025,0.04),Color("#a48b70"))
	Decor.part(oven_hinge,Vector3(0,0.3,0.03),Vector3(0.55,0.6,0.06),Color("#55534d"))
	Decor.part(oven_hinge,Vector3(0,0.29,0.065),Vector3(0.43,0.34,0.015),Color("#252526"))
	Decor.part(oven_hinge,Vector3(0,0.54,0.115),Vector3(0.47,0.035,0.04),Color("#c9bb99"))
	Decor.part(self,Vector3(-0.4,0.72,-4.74),Vector3(0.16,0.21,0.16),Color("#a24332"))
	district.action(self,Vector3(-0.54,0,-4.1),"Water supply · toggle main",toggle.bind("main_open"))
	for pos in [Vector3(-4.4,1,-4.29),Vector3(-3.55,0.91,-4.23),Vector3(-3.55,1.88,-4.32),Vector3(-5.16,1.88,-4.32)]:
		var effect := jet(pos,Vector3.UP*5.6,Color("#f97225"),0.54)
		effect.mesh.radius = 0.075
		effect.mesh.height = 0.24
		effect.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		effect.emission_sphere_radius = 0.16
		fire_nodes.append(effect)
	alert = Label.new()
	world.hud.context_label(alert)
	alert.add_theme_constant_override("outline_size",5)
	alert.hide()

func _exit_tree() -> void:
	if is_instance_valid(alert): alert.queue_free()

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo or not world.hud._is_map_available() or world.hud.navigation.expanded: return
	var p: Vector3 = to_local(world.player.global_position)
	if e.keycode==KEY_O and p.distance_to(Vector3(-4.4,0,-3.75))<2.1:
		toggle("oven_open")
	elif e.keycode==KEY_F and burning>0 and p.distance_to(Vector3(-4.4,0,-3.75))<3.8:
		extinguish()

func extinguish() -> void:
	burning = 0
	burn_time = 0
	cook = false
	fire_tick = 0
	for plume in fire_nodes: plume.emitting = false
	world.hud.show_morality_notification("Flames out. The cabinets are scorched.")

func pipes(dt: float) -> void:
	var demand := (0.56 if running else 0.0)+(0.64 if shower_on else 0.0)+(0.36 if bathroom_on else 0.0)+(0.9 if flush_left>0 else 0.0)
	var available := tank+(dt*0.64 if main_open else 0.0)
	pressure = minf(minf(1,1.05/maxf(0.01,demand)),available/maxf(0.001,demand*dt)) if demand>0 else 1.0
	var supplied := dt*pressure
	var flush := minf(flush_left,0.9*supplied)
	flush_left -= flush
	var kitchen_in := supplied*0.56 if running else 0.0
	var bathroom_in := supplied*((0.64 if shower_on else 0.0)+(0.36 if bathroom_on else 0.0))+flush
	tank = clampf(available-kitchen_in-bathroom_in,0,60)
	var before := volume
	if running: volume = minf(1,volume+kitchen_in/2)
	else: volume = pow(maxf(0,sqrt(volume)-0.32*dt),2)
	drain += bathroom_in+kitchen_in+2*(before-volume)
	drops.emitting = running and pressure>0.001
	if shower:
		shower.emitting = shower_on and pressure>0.001
		wash_tap.emitting = bathroom_on and pressure>0.001
		if shower.emitting and to_local(world.player.position).distance_to(Vector3(5.2,0,3.5))<1.5:
			HealthSystem.fatigue = maxf(0,HealthSystem.fatigue-2*supplied)

func flush_toilet() -> void:
	if flush_left<=0: flush_left = 5.0

func fire_step(dt: float) -> void:
	if cook:
		burn_time += dt
	elif burning==0:
		burn_time = maxf(0,burn_time-dt*2)
	var count := clampi(1+floori((burn_time-45)/8),0,fire_nodes.size())
	if burning==0 and count>0: state.scorched = true
	if burning>0 and not cook: burn_time += dt
	burning = maxi(burning,count)
	for i in fire_nodes.size(): fire_nodes[i].emitting = i<burning
	if burning>0:
		flame.light_energy = 1.8+burning*0.5
		fire_tick -= dt
		if fire_tick<=0:
			fire_tick = 1
			for i in burning:
				if world.player.global_position.distance_to(fire_nodes[i].global_position)<1.64:
					HealthSystem.apply_damage(3,"kitchen_heat")
					break
	alert.visible = world.hud._is_map_available() and not world.hud.navigation.expanded and burn_time>30
	alert.text = "Stove unattended · E to switch off" if burning==0 else "Kitchen fire  ·  Move within reach and press F to extinguish"
