extends SceneTree
var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, message: String) -> void:
	if value: passed += 1
	else:
		failed += 1
		printerr("[FAIL] "+message)

func _run() -> void:
	var Melee: GDScript = load("res://scripts/combat/melee_combat_controller.gd")
	var Fleet: GDScript = load("res://scripts/world/training_fleet.gd")
	var Rig: GDScript = load("res://scripts/character/character_rig.gd")
	var Player: GDScript = load("res://scripts/character/player_controller.gd")
	var world := Node3D.new()
	root.add_child(world)
	var floor := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(140,1,140)
	floor_shape.shape = floor_box
	floor_shape.position.y = -.5
	floor.add_child(floor_shape)
	world.add_child(floor)
	var player := CharacterBody3D.new()
	player.set_script(Player)
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.75
	capsule.radius = .35
	var col := CollisionShape3D.new()
	col.shape = capsule
	col.position.y = .875
	player.add_child(col)
	world.add_child(player)
	var rig := Node3D.new()
	rig.set_script(Rig)
	rig.model_path = "res://assets/kits/cast/wilhelm.glb"
	player.attach_rig(rig)
	var game := root.get_node("GameState")
	var health := root.get_node("HealthSystem")
	var morality := root.get_node("MoralityManager")
	game.set_mode(game.PlayerMode.ON_FOOT)
	game.combat_authorized = false
	for i in 12: await physics_frame
	var melee: RefCounted = player.melee
	var weapons: RefCounted = player.weapons
	check(melee.moves.size()==35,"35 distinct moves")
	check(weapons.weapons.size()==16,"15 weapons and unarmed")
	for move: Dictionary in melee.moves.values():
		check(move.samples.size()==9,"nine trajectory samples "+str(move.id))
		var previous: Dictionary = Melee.sample(move,0)
		for i in range(1,65):
			var current: Dictionary = Melee.sample(move,float(i)/64)
			for key: String in current.joints:
				var v: Vector3 = current.joints[key]
				check(v.is_finite() and v.distance_to(previous.joints[key]) < .20,"bounded trajectory "+str(move.id)+" "+key)
			previous = current
		check(float(move.duration)>0,"positive move duration "+str(move.id))
	check(player.is_on_floor(),"player grounded")
	health.stamina = 100
	check(melee.start("jab"),"attack starts")
	check(health.stamina < 100,"stamina spent once")
	check(not melee.start("cross"),"cannot interrupt active attack")
	melee.cancel()
	for i in range(1,weapons.weapons.size()):
		weapons.select(i)
		check(is_instance_valid(rig.weapon_mesh),"weapon attachment "+str(weapons.equipped().id))
		check(rig.weapon_socket.bone_name=="Wrist.R","right wrist socket")
		if weapons.is_ranged():
			var spec: Dictionary = weapons.equipped()
			var inv: Dictionary = weapons.inventories[spec.id]
			inv.ammo = 0
			check(weapons.reload(),"reload starts "+str(spec.id))
			var expected := float(morality.apply_combat_modifiers(spec).reload_time)
			check(is_equal_approx(weapons.reload_remaining,expected),"reload uses base")
			var reserve: int = inv.reserve
			weapons.update(expected+.02,false)
			check(int(inv.ammo)==int(spec.capacity) and int(inv.reserve)==reserve-int(spec.capacity),"ammo conservation")
			check(is_equal_approx(weapons.stats_damage(spec),float(spec.projectile_damage)),"damage base")
	weapons.select(0)
	check(not is_instance_valid(rig.weapon_mesh),"holster removes mesh")
	# Exercise the actual simulation tick, contact, dedup and obstruction.
	var point: Vector3 = rig.combat_contact_point("Wrist.L",Melee.sample(melee.moves.jab,.5),weapons.equipped())
	var contact_target: Node3D = Fleet.target(world,player,"bag","Contact bag",Vector3(point.x,0,point.z))
	var original_health: float = contact_target.health
	await physics_frame
	check(melee.start("jab"),"live jab starts")
	for i in 36: await physics_frame
	check(contact_target.health < original_health,"swept contact hits aligned target")
	check(is_equal_approx(contact_target.health,original_health-float(melee.moves.jab.damage)),"one hit per swing")
	contact_target.queue_free()
	await process_frame
	var barrier := StaticBody3D.new()
	var wall_shape := CollisionShape3D.new()
	var wall := BoxShape3D.new()
	wall.size = Vector3(.8,1.6,.04)
	wall_shape.shape = wall
	barrier.add_child(wall_shape)
	barrier.position = Vector3(point.x,.92,point.z*.65)
	world.add_child(barrier)
	var blocked: Node3D = Fleet.target(world,player,"bag","Blocked bag",Vector3(point.x,0,point.z))
	await physics_frame
	check(melee.start("jab"),"obstructed swing starts")
	for i in 36: await physics_frame
	check(blocked.health==100.0,"solid wall blocks offensive contact")
	barrier.queue_free()
	blocked.queue_free()
	await process_frame
	var target: Node3D = Fleet.target(world,player,"bag","Test Bag",Vector3(0,0,-1.05))
	var regression: int = game.regression
	target.receive_combat_hit(15,5,Vector3.FORWARD,false)
	check(target.health==85 and game.regression==regression,"training hit no regression")
	target.is_sparring_target = false
	target.receive_combat_hit(15,5,Vector3.FORWARD,false)
	check(target.health==85,"unauthorized offense blocked")
	target.is_sparring_target = true
	target.receive_combat_hit(8,5,Vector3.FORWARD,true)
	check(target.subdued,"subdue distinct")
	melee.cancel()
	melee.update(.1,true,weapons.equipped())
	check(melee.receive_attack(6,Vector3(0,0,1)),"180 ms facing parry")
	melee.cancel()
	melee.update(.2,true,weapons.equipped())
	check(not melee.receive_attack(6,Vector3(0,0,1)),"late guard is not parry")
	melee.cancel()
	player.global_position = Vector3(-5,.05,0)
	player.velocity = Vector3.ZERO
	for i in 12: await physics_frame
	var walk_start := player.global_position
	Input.action_press("move_forward")
	for i in 60: await physics_frame
	Input.action_release("move_forward")
	var travel := player.global_position.distance_to(walk_start)
	check(travel>1.0 and travel<4.0,"bounded locomotion over 60 ticks")
	var direction := player.velocity.normalized()
	Input.action_press("move_backward")
	await physics_frame
	await physics_frame
	check(player.velocity.dot(direction)>0.0,"no instantaneous full-speed reversal")
	Input.action_release("move_backward")
	for i in 30: await physics_frame
	check(player.velocity.slide(Vector3.UP).length()<.3,"bounded deceleration to rest")
	print("Locomotion distance in 60 physics ticks: %.3f m" % travel)
	var cars: Array[VehicleBody3D] = []
	var specs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vehicles/vehicle_presets.json"))
	var ids := ["Cop","NormalCar1","NormalCar2","SUV","SportsCar","SportsCar2","Taxi"]
	for i in ids.size():
		var car: VehicleBody3D = Fleet.car(world,player,ids[i],Vector3(10+i*7,.55,0))
		cars.append(car)
		check(is_instance_valid(car._steering_wheel) and is_instance_valid(car._speedo_needle) and is_instance_valid(car._fuel_needle),"instruments "+ids[i])
		for side in [-1,1]:
			var panel = car._door(side)
			check(panel != null and panel.find_child("Grip*",true,false) != null,"hinge and exterior grip "+ids[i])
		check(car.mass>900 and car.max_engine_force>0,"preset "+ids[i])
		check(car._wheels.size()==4,"four wheels "+ids[i])
		var original: Node3D = car.model_root
		var hub: Node = car._wheels[0].get_child(0)
		car.attach_model("res://assets/kits/vehicles/"+ids[i]+".glb")
		car.apply_vehicle_preset(specs[ids[i]])
		check(car.model_root == original,"same body retained "+ids[i])
		check(car._wheels[0].get_child(0) == hub,"same hub retained "+ids[i])
		for wheel: VehicleWheel3D in car._wheels:
			check(wheel.get_child_count()==1,"one visual per wheel "+ids[i])
	for i in 120: await physics_frame
	for car in cars:
		check(car.get_grounded_wheel_count()>=2,"grounded "+str(car.vehicle_name))
		check(car.global_position.y>-.3 and car.global_position.y<1.0,"chassis height "+str(car.vehicle_name))
		check(car.linear_velocity.length()<1.0,"stable parked "+str(car.vehicle_name))
		var min_y := INF
		for mesh: MeshInstance3D in car.model_root.find_children("*","MeshInstance3D",true,false):
			var bounds: AABB = mesh.global_transform*mesh.get_aabb()
			min_y = minf(min_y,bounds.position.y)
		check(min_y>=-.015,"body visual clear of floor "+str(car.vehicle_name))
		for wheel: VehicleWheel3D in car._wheels:
			if wheel.is_in_contact():
				var visual_hub: Node3D = wheel.get_child(0)
				check(absf(visual_hub.global_position.y-wheel.wheel_radius)<.07,"wheel visual ground alignment "+str(car.vehicle_name))
	var car: VehicleBody3D = cars[0]
	var parked := car.linear_velocity
	car.linear_velocity = Vector3.RIGHT * 1.5
	check(not car.can_interact(), "moving car has no boarding prompt")
	car.linear_velocity = parked
	var spin := car.angular_velocity
	car.angular_velocity = Vector3.UP
	check(not car.can_interact(), "rotating car has no boarding prompt")
	car.angular_velocity = spin
	player.global_position = car.global_position+Vector3.RIGHT*2.4
	car.interact(player)
	check(car.is_occupied and player.active_vehicle==car,"fleet entry")
	check(rig.get_parent()==car and rig.is_visible_in_tree() and rig._seat.active,"visible seated driver")
	car._activate_camera_mode(car.CameraMode.COCKPIT)
	check(not rig.visible,"unobstructed cockpit")
	car._activate_camera_mode(car.CameraMode.CHASE)
	check(rig.visible,"driver restored in chase view")
	check(player.collision_layer==0,"driver collider disabled")
	var start_pos := car.global_position
	Input.action_press("move_forward")
	for i in 60: await physics_frame
	Input.action_release("move_forward")
	var driven := (car.global_position-start_pos).dot(-car.global_basis.z)
	check(driven>.15,"positive throttle moves forward")
	print("Vehicle forward travel in 60 physics ticks: %.3f m" % driven)
	Input.action_press("handbrake")
	for i in 120: await physics_frame
	Input.action_release("handbrake")
	car.exit_vehicle()
	check(not car.is_occupied and player.active_vehicle==null,"checked fleet exit")
	check(rig.get_parent()==player and not rig._seat.active,"driver restored on foot")
	check(player.collision_layer==2 and player.global_position.y>=0,"exit collision restored")
	# A wall through the left swing arc must block entry and force a right exit.
	var sedan = cars[1]
	var wall_body := StaticBody3D.new()
	var obstacle := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(.15,1.8,1.8)
	obstacle.shape = slab
	wall_body.add_child(obstacle)
	world.add_child(wall_body)
	wall_body.global_position = sedan.to_global(Vector3(-1.54,.85,0))
	player.global_position = sedan.to_global(Vector3(-2.3,.1,0))
	await physics_frame
	await physics_frame
	sedan.board(player)
	check(not sedan.transitioning and not player.boarding,"blocked swing prevents entry")
	player.global_position = sedan.to_global(Vector3(2.1,.1,0))
	for phase in ["entry","exit"]:
		if phase == "entry": sedan.board(player)
		else: sedan.disembark()
		var peak := 0.0
		for tick in 300:
			await process_frame
			peak = maxf(peak,sedan._door(1).rotation.y)
			if not sedan.transitioning: break
		check(peak > 1 and is_zero_approx(sedan._door(1).rotation.y),"right door swing and close "+phase)
		check(not sedan.transitioning and sedan.is_occupied == (phase == "entry"),"boarding completes "+phase)
	check(sedan.to_local(player.global_position).x>1 and not player.boarding,"safe side exit")
	world.queue_free()
	melee = null
	weapons = null
	root.get_node("AudioManager").stop_all()
	for i in 20:
		OS.delay_msec(5)
		await process_frame
	print("Combat and Vehicles: %d passed, %d failed." % [passed,failed])
	quit(0 if failed==0 else 1)
