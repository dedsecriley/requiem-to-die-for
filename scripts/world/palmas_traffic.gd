extends Node3D
## Free-roam street circuit on Calle de las Palmas. Metres, seconds and cents.
const Car := preload("res://scripts/vehicle/period_car.gd")
const Rig := preload("res://scripts/character/character_rig.gd")
const Bike := preload("res://scripts/world/station_bicycle.gd")
const WEST := 15.0
const EAST := 78.0
const R := 2.65
const STRAIGHT := EAST-WEST
const HALF := STRAIGHT+PI*R
const LOOP := 2*HALF
const CROSS := 45.0
const FARE := 25
# The low-roof traffic body shells need a deeper seated pose than the
# standard bench. Keep motorcycle saddle and peg calibration independent.
const DRIVER_SEATS := [Vector3(0.34,0.22,0.16), Vector3(0.34,0.22,0.16), Vector3(0.33,0.22,-0.04)]
const DRIVER_DROP := [0.58,0.58,0.58]
const REAR_SEAT := Vector3(-0.33,0.22,-0.46)
const REAR_DROP := 0.58
var fleet_rids: Array[RID] = []
const STANDS := [Vector3(20,0.16,31.9),Vector3(72,0.16,20)]
enum Phase { GREEN, AMBER, CLEAR, WALK, HOLD }
var phase := Phase.GREEN
var phase_time := 0.0
var chapter
var world
var cars: Array[Dictionary] = []
var walkers: Array[Node3D] = []
var lamps: Array[Dictionary] = []
var from_north := true
var last_damage := 0.0
var horn_count := 0
var horn_audio: AudioStreamWAV
var requested := -1
var aboard := false
var fare_cam: Camera3D
var look := 0.0
var ride_banner: Label
var collision := Vector2i.ZERO
var wait_time := 0.0
var curb_stop := -1.0
var ride_paused := false
var active := true

const BIKE_STANDS := [Vector3(27,0.16,31.9),Vector3(65,0.16,20)]
var service := 0
var passenger: Node3D
var commuter: Node3D
var commute_stop := 0
var commute_time := 0.0
var seated := false
var exchanges := 0

class TaxiRank extends Node3D:
	var host
	var index := 0
	var bike := false
	func can_interact() -> bool:
		return host.active and host._can_request()
	func get_interaction_prompt() -> String:
		if host.requested==index and bike==(host.service==3):
			return "[E] Cancel moto" if bike else "[E] Cancel taxi"
		return ("[E] Moto to %s · $0.15" if bike else "[E] Taxi to %s · $0.25") % ("clinic" if index==0 else "market")
	func interact(_who: Node3D) -> void:
		if can_interact():
			host.request_cab(index,bike)

func install(owner_scene: Node) -> void:
	chapter = owner_scene
	world = chapter._mission_scene
	name = "CalleDeLasPalmas"
	owner_scene.add_child(self)
	horn_audio = _horn()
	_street()
	for i in 2:
		var person := _person(self,["resident","traveler"][i],"crossing_"+str(i))
		walkers.append(person)
	_walkers()
	for i in 4:
		_spawn(i)
	commuter = _person(self,"customer","palmas_commuter")
	commuter.position = Vector3(33.4,0.16,31.7)
	passenger = Rig.new()
	passenger.character_id = chapter.player.rig.character_id
	passenger.model_path = chapter.player.rig.model_path
	add_child(passenger)
	passenger.hide()
	passenger.process_mode = Node.PROCESS_MODE_DISABLED
	ride_banner = Label.new()
	chapter.hud.add_child(ride_banner)
	ride_banner.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	ride_banner.offset_left = -300
	ride_banner.offset_right = 300
	ride_banner.offset_top = -100
	ride_banner.offset_bottom = -48
	ride_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ride_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("102829ee")
	ride_banner.add_theme_stylebox_override("normal",bg)
	ride_banner.hide()
	last_damage = world.mateo_car.damage_pct
	world.mateo_car.damage_changed.connect(_damage)

func _box(parent: Node3D,p: Vector3,size: Vector3,color: String) -> MeshInstance3D:
	return world._add_static_box(parent,p,size,world._make_mat(Color(color)),false)

func _person(parent: Node3D,model: String,id: String) -> Node3D:
	var actor := Rig.new()
	actor.character_id = id
	actor.model_path = "res://assets/kits/cast/solis_"+model+".glb"
	parent.add_child(actor)
	actor.play_animation("Idle")
	return actor

func _street() -> void:
	for i in 14:
		_box(self,Vector3(CROSS,0.064,21.42+i*0.70),Vector3(3.25,0.014,0.36),"e6dec4")
	for side in [-1,1]:
		_box(self,Vector3(CROSS-3.4*side,0.062,26+side*R),Vector3(0.28,0.018,4.15),"eee3c4")
		var pole := Node3D.new()
		add_child(pole)
		pole.position = Vector3(CROSS-side*2.45,0.16,26+side*5.55)
		pole.rotation.y = -side*PI/2
		_box(pole,Vector3(0,1.67,0),Vector3(0.105,3.34,0.105),"394d47")
		_box(pole,Vector3(0,3.1,0),Vector3(0.48,1.28,0.35),"202823")
		for i in 3:
			_lens(pole,Vector3(0,3.49-i*0.39,0.18),["ef432c","ffb832","43d785"][i],i)
			_box(pole,Vector3(0,3.65-i*0.39,0.25),Vector3(0.37,0.045,0.30),"25302b")
		var crossing := Node3D.new()
		pole.add_child(crossing)
		crossing.rotation.y = PI/2
		_box(crossing,Vector3(0,2,0),Vector3(0.42,0.48,0.3),"25302b")
		_lens(crossing,Vector3(0,2,0.17),"43d785",3)
	# Leave gaps at the crossing, taxi ranks and both turning circles.
	for x in [27,35,55,63]:
		_box(self,Vector3(x,0.145,26),Vector3(6.8,0.19,0.87),"bcae90")
		_box(self,Vector3(x,0.252,26),Vector3(6.45,0.03,0.68),"665442")
		for dx in [-2,0,2]:
			world._plant(self,"Bush_Common",Vector3(x+dx,0.26,26),0.34,x*7+dx)
	for k in 4:
		var i := k%2
		var rank := TaxiRank.new()
		rank.host = self
		rank.index = i
		rank.bike = k>=2
		rank.position = BIKE_STANDS[i] if rank.bike else STANDS[i]
		rank.name = "MarketTaxi" if i==0 else "ClinicTaxi"
		if rank.bike:
			rank.name += "Moto"
		add_child(rank)
		chapter.player.register_interactable(rank)
		_box(rank,Vector3(0,1.1,0),Vector3(0.08,2.2,0.08),"464940")
		_box(rank,Vector3(0,2.2,0),Vector3(1,0.36,0.08),"ecc15a")
		for d in [-1,1]:
			var label := Label3D.new()
			label.text = "MOTO" if rank.bike else "TAXI"
			label.font_size = 38
			label.pixel_size = 0.006
			label.position = Vector3(0,2.2,0.05*d)
			label.rotation.y = PI if d<0 else 0
			label.modulate = Color("172420")
			rank.add_child(label)
	_show_signals()

func _lens(parent: Node3D,pos: Vector3,shade: String,code: int) -> void:
	var bulb := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.135
	mesh.height = 0.27
	mesh.radial_segments = 12
	mesh.rings = 6
	bulb.mesh = mesh
	bulb.scale.z = 0.48
	bulb.position = pos
	var mat := StandardMaterial3D.new()
	bulb.material_override = mat
	parent.add_child(bulb)
	lamps.append({"mat":mat,"code":code,"shade":Color(shade)})

func _show_signals() -> void:
	var code := 2 if phase==Phase.GREEN else (1 if phase==Phase.AMBER else 0)
	for lamp in lamps:
		var col: Color = lamp.shade
		var lit: bool = lamp.code==code
		if lamp.code==3:
			lit = true
			col = Color("42de85") if phase==Phase.WALK and phase_time<7.5 else Color("ee432e")
		lamp.mat.albedo_color = col if lit else col.darkened(0.83)
		lamp.mat.emission = col
		lamp.mat.emission_enabled = lit
		lamp.mat.emission_energy_multiplier = 2.1

func _spawn(i: int) -> void:
	var node: Node3D
	if i==3:
		node = Node3D.new()
		add_child(node)
		var bike := Bike.new()
		bike.name = "Chassis"
		node.add_child(bike)
		for z in [-0.12,0.41]:
			bike.bar(Vector3(-0.26,0.31,z),Vector3(0.26,0.31,z),0.024,Color("333632"))
		bike.rotation.y = PI
		_box(node,Vector3(0,0.49,0),Vector3(0.31,0.29,0.42),"565754")
		_box(node,Vector3(0,0.79,0.24),Vector3(0.28,0.23,0.37),"833c2d")
		_box(node,Vector3(0,0.85,-0.29),Vector3(0.31,0.095,0.91),"2c2723")
		bike.bar(Vector3(0,0.96,-0.47),Vector3(0,0.96,-0.59),0.11,Color("45403c"))
		bike.bar(Vector3(0,0.96,-0.59),Vector3(0,0.96,-0.61),0.091,Color("ffe4aa"))
		for side in [-1,1]:
			bike.bar(Vector3(side*0.17,1.1,-0.47),Vector3(side*0.31,1.1,-0.47),0.025,Color("352d26"))
		_box(node,Vector3(0,0.8,-0.75),Vector3(0.15,0.07,0.04),"bb382c")
	else:
		node = world.street_car(self,[Car.TAXI,Car.SEDAN,"res://assets/kits/vehicles/Cop.glb"][i],Vector3.ZERO,0)
	node.name = ["Taxi","Sedan","Patrol","Motorbike"][i]
	var driver := _person(node,["hector","neighbor","security","fisherman"][i],"palmas_driver_"+str(i))
	driver.rotation.y = PI
	if i==3:
		driver.position = Vector3(0,0.085,0.075)
		driver.field_pose.motorist = true
		driver.field_pose.cycling = true
		driver.field_pose.pedal = PI/2
	else:
		if i==2:
			# Match the shorter patrol shell to the shared wheelbase.
			node.get_child(0).scale = Vector3(1.10,1.47,1.24)
		else:
			node.get_child(0).scale.y = 1.10
		driver.position = DRIVER_SEATS[i]
		driver.set_seated(true,DRIVER_DROP[i])
	var beam := SpotLight3D.new()
	node.add_child(beam)
	beam.position = Vector3(0,0.83,0.72 if i==3 else 2.38)
	beam.rotation = Vector3(-0.11,PI,0)
	beam.light_color = Color("ffe1ae")
	beam.spot_range = 18
	beam.light_energy = 2.5
	beam.visible = false
	var horn := AudioStreamPlayer3D.new()
	horn.stream = horn_audio
	horn.max_distance = 34
	horn.volume_db = -10
	node.add_child(horn)
	var car := {"node":node,"speed":0.0,"s":float(i)*LOOP/4,"distance":0.0,"beam":beam,"horn":horn,"blocked":0.0,"cooldown":0.0,"bike":i==3}
	var hull := AnimatableBody3D.new()
	hull.name = "TrafficHull"
	hull.sync_to_physics = false
	hull.collision_layer = 4
	hull.collision_mask = 0
	node.add_child(hull)
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(0.67,1.48,1.94) if i==3 else Vector3(1.95,1.32,4.65)
	shape.shape = volume
	shape.position.y = 0.82
	hull.add_child(shape)
	fleet_rids.append(hull.get_rid())
	car.hull = hull
	car.shape = shape
	cars.append(car)
	_pose(car)

static func lane(s: float) -> Vector3:
	s = fposmod(s,LOOP)
	var sign_x := 1.0 if s<HALF else -1.0
	var local := fposmod(s,HALF)
	if local<STRAIGHT:
		return Vector3(WEST+local if sign_x>0 else EAST-local,0.055,26+sign_x*R)
	var angle := (local-STRAIGHT)/R
	return Vector3((EAST if sign_x>0 else WEST)+sign_x*R*sin(angle),0.055,26+sign_x*R*cos(angle))

func _pose(car: Dictionary) -> void:
	var p := lane(car.s)
	var dir := lane(car.s+0.025)-lane(car.s-0.025)
	car.node.position = p
	car.node.rotation.y = atan2(dir.x,dir.z)
	if car.bike:
		car.node.get_node("Chassis").roll(car.distance)
	else:
		car.node.roll(car.distance)

func _blocked(car: Dictionary, next_s: float) -> bool:
	# Fleet spacing is already handled in lane coordinates. Test the body
	# at its new heading as well as sweeping from the current position.
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = car.shape.shape
	q.collision_mask = 2 | 4
	q.exclude = fleet_rids
	q.margin = 0.035
	var dir := lane(next_s+0.025)-lane(next_s-0.025)
	var pose := Transform3D(Basis(Vector3.UP,atan2(dir.x,dir.z)),lane(next_s))
	q.transform = global_transform * pose * car.shape.transform
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(q,1).is_empty():
		return true
	var end := q.transform.origin
	q.transform = car.shape.global_transform
	q.motion = end - q.transform.origin
	return space.cast_motion(q)[0] < 1.0

func _occupied() -> bool:
	for car in cars:
		if absf(car.node.position.x-CROSS)<4.8:
			return true
	var p := _player_pos()
	return absf(p.x-CROSS)<3.5 and absf(p.z-26)<4.7

func _signal(dt: float) -> void:
	phase_time += dt
	if phase_time < [13.0,3.0,1.5,10.0,1.5][phase]:
		return
	if phase==Phase.CLEAR and _occupied():
		return
	phase = (phase+1)%5
	phase_time = 0
	if phase==Phase.HOLD:
		from_north = not from_north
	_show_signals()

func _walkers() -> void:
	for i in walkers.size():
		var t := clampf((phase_time-i*0.6)/8.6,0,1) if phase==Phase.WALK else 0.0
		var forward := from_north if i==0 else not from_north
		var z := lerpf(19.95,32.05,t if forward else 1.0-t)
		var person := walkers[i]
		person.position = Vector3(CROSS-0.55+i*1.10,0.06+0.1*smoothstep(4.2,4.6,absf(z-26)),z)
		person.rotation.y = PI if forward else 0.0
		person.play_animation("Walk" if t>0 and t<1 else "Idle")
	if phase==Phase.WALK:
		_show_signals()

func _player_pos() -> Vector3:
	if aboard or not chapter.player.visible:
		return Vector3.INF
	var player = chapter.player
	return player.active_vehicle.global_position if is_instance_valid(player.active_vehicle) else player.global_position

func _drive(car: Dictionary,dt: float,night: bool) -> void:
	var s: float = car.s
	var gap := INF
	for other in cars:
		if other.node!=car.node:
			gap = minf(gap,fposmod(other.s-s,LOOP)-6.4)
	var local := fposmod(s,HALF)
	var line := (CROSS-WEST if s<HALF else EAST-CROSS)-5.95
	if phase!=Phase.GREEN and local<=line:
		gap = minf(gap,line-local)
	var p: Vector3 = car.node.position
	var forward: Vector3 = car.node.basis.z
	var obstacle := _player_pos()
	var in_way := false
	if obstacle.is_finite():
		var diff := obstacle-p
		var along := forward.dot(diff)
		var driving := is_instance_valid(chapter.player.active_vehicle)
		if along>=0 and along<14 and absf(diff.dot(car.node.basis.x))<(2.6 if driving else 1.55) and absf(diff.y)<2:
			var safe := along-(5.4 if driving else 3.6)
			in_way = safe<3 and safe<gap
			gap = minf(gap,safe)
	if car.node==cars[1].node:
		var distance := fposmod((19.0 if commute_stop==0 else HALF+22.0)-s,LOOP)
		if distance<0.035 and gap>=0:
			car.speed = 0
			_exchange(dt)
			return
		gap = minf(gap,distance)
	if car.node==cars[service].node and requested>=0:
		var pickup := requested if not aboard else 1-requested
		var rank: Vector3 = BIKE_STANDS[pickup] if service==3 else STANDS[pickup]
		var stop: float = rank.x-WEST if pickup==0 else HALF+EAST-rank.x
		if aboard and curb_stop>=0:
			stop = curb_stop
		var remaining := fposmod(stop-s,LOOP)
		if remaining<0.04 and gap>=0:
			_cab_stop()
			return
		gap = minf(gap,remaining)
	car.beam.visible = night
	car.cooldown = maxf(0,car.cooldown-dt)
	car.blocked = car.blocked+dt if in_way and car.speed<0.35 and absf(p.x-CROSS)>5.0 else 0.0
	if car.blocked>2.5 and car.cooldown==0:
		car.horn.play()
		horn_count += 1
		car.cooldown = 12
	var cruise := 2.6 if local>STRAIGHT-8 else (6.0 if night else 8.0)
	var desired := minf(cruise,sqrt(6.0*maxf(0,gap)))
	car.speed = move_toward(car.speed,desired,dt*(3.6 if desired<car.speed else 2.2))
	var step := minf(car.speed*dt,maxf(gap,0))
	if step>0 and _blocked(car,s+step):
		step = 0
	if step==0:
		car.speed = 0
	car.s = fposmod(s+step,LOOP)
	car.distance += step
	_pose(car)

func _exchange(dt: float) -> void:
	# The sedan waits while the commuter covers the distance to the curbside door.
	var sedan: Node3D = cars[1].node
	var door := sedan.to_global(Vector3(-1.35,0.04,-0.6))
	var curb := Vector3(door.x,0.16,31.7 if commute_stop==0 else 20.3)
	commute_time += dt
	if seated and commuter.get_parent()==sedan:
		commuter.reparent(self,false)
		commuter.set_seated(false)
		commuter.position = door
	var t := clampf(commute_time/1.55,0,1)
	commuter.position = door.lerp(curb,t if seated else 1-t)
	commuter.rotation.y = PI if (commute_stop==0)==seated else 0.0
	commuter.play_animation("Walk" if t<1 else "Idle")
	if commute_time<2.0:
		return
	if not seated:
		commuter.reparent(sedan,false)
		commuter.position = REAR_SEAT
		commuter.rotation.y = PI
		commuter.set_seated(true,REAR_DROP)
		commute_stop = 1-commute_stop
	seated = not seated
	commute_time = 0
	exchanges += 1
	# After drop-off, wait on the pavement for the next circuit.
	if not seated:
		cars[1].s += 0.05

func _can_request() -> bool:
	var p = chapter.player
	return chapter.is_free_roam_active() and GameState.player_mode == GameState.PlayerMode.ON_FOOT and not GameState.combat_authorized and not CinematicDirector.is_previewing() and not p.swimming and not p._active_anchor and not p.boarding and not is_instance_valid(p.climbing_route)

func request_cab(i: int,bike := false) -> void:
	var ranks := BIKE_STANDS if bike else STANDS
	if aboard or i not in [0,1] or not _can_request() or chapter.player.global_position.distance_to(ranks[i])>3.2:
		return
	if requested==i and bike==(service==3):
		requested = -1
		chapter.hud.show_morality_notification("Taxi cancelled")
		return
	if GameState.wallet_cents()<(15 if bike else FARE):
		chapter.hud.show_morality_notification("Moto · $0.15 needed" if bike else "Taxi fare · $0.25 needed")
		return
	service = 3 if bike else 0
	requested = i
	wait_time = 0.0
	chapter.hud.show_morality_notification(("Moto" if bike else "Taxi")+" called · Stay by the sign or press E to cancel")

func _cab_stop() -> void:
	var cab: Dictionary = cars[service]
	cab.speed = 0
	var p = chapter.player
	if not aboard:
		if not _can_request():
			requested = -1
			return
		var old_wallet: Dictionary = GameState.get_flag("personal_wallet", {"balance":1800,"paid":{}}).duplicate(true)
		var old_serial := int(GameState.get_flag("palmas_fare",0))
		var serial := old_serial+1
		if not GameState.pay_once("palmas_taxi_%d"%serial,15 if service==3 else FARE):
			requested = -1
			return
		GameState.set_flag("palmas_fare",serial)
		if not chapter._save_stage(BIKE_STANDS[requested] if service==3 else STANDS[requested]):
			GameState.set_flag("personal_wallet", old_wallet)
			GameState.set_flag("palmas_fare", old_serial)
			requested = -1
			chapter.hud.show_morality_notification("Fare could not be saved · No charge")
			return
		aboard = true
		curb_stop = -1.0
		ride_paused = false
		collision = Vector2i(p.collision_layer,p.collision_mask)
		p.collision_layer = 0
		p.collision_mask = 0
		p.velocity = Vector3.ZERO
		p.hide()
		passenger.process_mode = Node.PROCESS_MODE_INHERIT
		passenger.reparent(cab.node,false)
		passenger.position = Vector3(0,0,-0.51) if service==3 else REAR_SEAT
		passenger.rotation.y = PI
		passenger.play_animation("Idle")
		passenger.field_pose.cycling = service==3
		passenger.field_pose.pillion = service==3
		passenger.set_seated(service!=3,REAR_DROP)
		passenger.show()
		GameState.set_mode(GameState.PlayerMode.CINEMATIC)
		fare_cam = Camera3D.new()
		cab.node.add_child(fare_cam)
		fare_cam.fov = 58
		fare_cam.current = true
		look = 0
		ride_banner.text = ("MOTO · $0.15" if service==3 else "TAXI · $0.25")+"    ·    Mouse to look    ·    E next curb    ·    Esc pause"
		ride_banner.show()
		chapter.hud.show_morality_notification("Moto boarded" if service==3 else "Taxi boarded")
	else:
		_leave_cab()

func _leave_cab() -> void:
	var car = cars[service].node
	var p = chapter.player
	p.global_position = Vector3(car.position.x,0.22,32 if car.position.z>26 else 20)
	p.collision_layer = collision.x
	p.collision_mask = collision.y
	passenger.hide()
	passenger.set_seated(false)
	passenger.field_pose.cycling = false
	passenger.field_pose.pillion = false
	passenger.reparent(self, false)
	passenger.process_mode = Node.PROCESS_MODE_DISABLED
	p.show()
	p.reset_physics_interpolation()
	fare_cam.queue_free()
	fare_cam = null
	ride_banner.hide()
	aboard = false
	requested = -1
	GameState.set_mode(GameState.PlayerMode.ON_FOOT)
	p.activate_camera()
	chapter._save_stage()

func _input(event: InputEvent) -> void:
	if not aboard:
		return
	if event is InputEventMouseMotion:
		look = clampf(look-event.relative.x*0.004,-1.4,1.4)
	elif event.is_action_pressed("pause_menu"):
		ride_paused = not ride_paused
		ride_banner.text = "Esc to resume" if ride_paused else "E next curb   ·   Esc pause"
	elif event.is_action_pressed("interact") and not ride_paused:
		var s: float = cars[service].s
		var local := fposmod(s,HALF)
		var stop := local+maxf(4,cars[service].speed*cars[service].speed/6.0+1.0)
		var line := CROSS-WEST if s<HALF else EAST-CROSS
		if absf(stop-line)<6:
			stop = line+6
		if curb_stop>=0:
			return
		if stop<STRAIGHT-4:
			curb_stop = s-local+stop
			ride_banner.text = "Stopping at the next safe curb"
		else:
			ride_banner.text = "Next stop · Taxi rank"
	get_viewport().set_input_as_handled()

func _damage(value: float) -> void:
	var previous := last_damage
	last_damage = value
	var sedan = world.mateo_car
	if previous<55 and value>=55 and sedan.is_occupied and chapter.is_free_roam_active() and absf(sedan.position.z-26)<5 and sedan.position.x>15 and sedan.position.x<80:
		if not is_instance_valid(world.response):
			world.dispatch_aid(sedan.global_position)
			for unit in world.response.get_children():
				var beacon := OmniLight3D.new()
				beacon.light_color = Color("ee4632") if unit.name=="MedicalTransport" else Color("428bff")
				beacon.position = Vector3(0,2.12,0)
				beacon.omni_range = 5.5
				unit.add_child(beacon)
				var blink := beacon.create_tween().set_loops()
				blink.tween_property(beacon,"light_energy",3.5,0.24)
				blink.tween_property(beacon,"light_energy",0.1,0.44)

func _physics_process(dt: float) -> void:
	var transit = chapter.inter_island_transit
	var travelling: bool = is_instance_valid(transit) and transit.selected!=""
	# The physical street is not a UI mode. Simulate only during supported
	# activity, but do not hide scenery during pause, map or replay.
	if visible != (chapter.stage == "complete"):
		visible = chapter.stage == "complete"
		for car in cars:
			car.hull.collision_layer = 4 if visible else 0
	active = visible and (chapter.is_free_roam_active() or aboard or travelling)
	if ride_paused:
		return
	if not active:
		requested = -1
		return
	if requested>=0 and not aboard:
		wait_time += dt
		if chapter.player.global_position.distance_to(BIKE_STANDS[requested] if service==3 else STANDS[requested])>3.5 or not _can_request() or wait_time>105:
			requested = -1
			chapter.hud.show_morality_notification("Taxi cancelled · No fare charged")
	_signal(dt)
	_walkers()
	var hour := TimeWeatherManager.time_of_day_hours
	var night := hour<6 or hour>=18 or TimeWeatherManager.current_weather in [TimeWeatherManager.Weather.FOG,TimeWeatherManager.Weather.STORM]
	for car in cars:
		_drive(car,dt,night)
	if aboard:
		chapter.player.global_position = cars[service].node.global_position
		# The shorter motorcycle boom keeps the camera ahead of the following
		# car's bonnet at minimum traffic spacing. The higher view clears
		# the pillion and preserves the taxi's wider framing.
		var boom := Vector3(0,2.9,-3.0) if service==3 else Vector3(0,2.75,-5.6)
		fare_cam.position = boom.rotated(Vector3.UP,look)
		fare_cam.look_at(cars[service].node.global_position+Vector3.UP,Vector3.UP)
		TimeWeatherManager.advance_time(dt*TimeWeatherManager.time_scale_hours_per_sec)

func _horn() -> AudioStreamWAV:
	# Short dual diaphragm pulse with staggered attacks and a damped tail.
	var audio := AudioStreamWAV.new()
	audio.mix_rate = 44100
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	bytes.resize(30000)
	for i in 15000:
		var t := i/44100.0
		var sample := 0.0
		for f in [386.0,489.0]:
			var u := maxf(0,t-(0.009 if f>400 else 0))
			var a: float = TAU*f*(u-0.0006*(1-exp(-60*u)))
			sample += smoothstep(0,0.014,u)*(sin(a)+0.32*sin(2*a)+0.13*sin(3*a))*exp(-maxf(0,u-0.21)*55)
		bytes.encode_s16(2*i,roundi(10000*sample))
	audio.data = bytes
	return audio
