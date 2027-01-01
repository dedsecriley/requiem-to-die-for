extends SceneTree
var failed := 0
var checks := 0
var traffic
var game
var state

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,note: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ",note)

func step(n: int) -> void:
	for i in n:
		traffic._physics_process(1.0/30.0)

func _run() -> void:
	state = root.get_node("GameState")
	var weather := root.get_node("TimeWeatherManager")
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	game = current_scene
	await process_frame
	check(game.hud.navigation.catalog.find_poi("palmas_market",true).is_empty(),"taxi pin gated")
	check(game.palmas==null,"no interference with prologue")
	root.get_node("CinematicDirector").skip_sequence()
	await process_frame
	game._enter("complete")
	traffic = game.palmas
	if "--export-street" in OS.get_cmdline_user_args():
		step(665)
		var doc := GLTFDocument.new()
		var gltf := GLTFState.new()
		var result := doc.append_from_scene(traffic,gltf)
		if result==OK:
			result = doc.write_to_filesystem(gltf,"/tmp/palmas.glb")
		print("Scene export ",result)
		quit(result)
		return
	for i in 2:
		var catalog = game.hud.navigation.catalog
		var pin: Dictionary = catalog.find_poi(["palmas_market","palmas_clinic"][i],true)
		check(catalog.point(pin,true).is_equal_approx(Vector2(traffic.STANDS[i].x,traffic.STANDS[i].z)),"rank pin")
	check(traffic.cars.size()==4 and traffic.walkers.size()==2,"street populated")
	weather.time_of_day_hours = 0.0
	step(1)
	check(traffic.cars.all(func(c):return c.beam.visible),"midnight headlights")
	weather.time_of_day_hours = 12.0
	weather.set_weather(0)
	step(1)
	check(traffic.cars.all(func(c):return not c.beam.visible),"daytime lamps off")
	weather.set_weather(3)
	step(1)
	check(traffic.cars.all(func(c):return c.beam.visible),"fog lights")
	weather.set_weather(0)
	var walks := 0
	var safe := true
	var separation := true
	var stopped := false
	var previous: int = traffic.phase
	var curbs := [19.95,32.05]
	var continuous := true
	var at_curb := true
	for tick in 3000:
		var before := [traffic.walkers[0].position,traffic.walkers[1].position]
		step(1)
		if traffic.phase==traffic.Phase.WALK:
			if previous!=traffic.phase:
				walks += 1
			for car in traffic.cars:
				if absf(car.node.position.x-45)<4.6:
					safe = false
				if car.speed==0:
					stopped = true
		for i in 2:
			var pos: Vector3 = traffic.walkers[i].position
			# 12.1 m in 8.6 s at 30 Hz, with a small allowance for curb height.
			if pos.distance_to(before[i])>0.06:
				continuous = false
			if traffic.phase!=traffic.Phase.WALK and not is_equal_approx(pos.z,curbs[(i+walks)%2]):
				at_curb = false
		previous = traffic.phase
		for c in traffic.cars:
			for d in traffic.cars:
				if c.node!=d.node and fposmod(c.s-d.s,traffic.LOOP)<6.3:
					separation = false
	check(continuous,"walkers move continuously across signal changes")
	check(at_curb,"walkers wait at the arrival curb until the next crossing")
	check(walks>=3,"repeated walk phases")
	check(safe and stopped,"cars stop outside pedestrian phase")
	check(separation,"queued vehicle spacing")
	check(traffic.horn_count==0,"no horn for ordinary stops")
	var car = traffic.cars[0]
	for i in 4:
		traffic.cars[i].s = i*traffic.LOOP/4.0
		traffic.cars[i].speed = 0.0
		traffic._pose(traffic.cars[i])
	car.s = 10.0
	car.speed = 0
	traffic._pose(car)
	game.player.global_position = Vector3(29,0.1,28.65)
	for i in 150:
		traffic._drive(car,1.0/30,false)
	check(traffic.horn_count==1 and car.node.position.x<26,"brake and horn cooldown")
	for i in 4:
		traffic.cars[i].s = i*traffic.LOOP/4.0
		traffic.cars[i].speed = 0.0
		traffic._pose(traffic.cars[i])
	traffic.set_physics_process(false)
	for c in traffic.cars:
		var body: Node3D = c.node
		if not c.bike:
			for actor in body.get_children():
				if actor.get("_seat"):
					check_roof(body,actor)
		game.player.global_position = body.to_global(Vector3(2,0.1,0))
		await physics_frame
		await physics_frame
		var contact := KinematicCollision3D.new()
		var hit: bool = game.player.test_move(game.player.global_transform,-body.global_basis.x*2,contact)
		check(hit and contact.get_collider()==c.hull,body.name+" blocks lateral player movement")
		game.player.global_position = body.to_global(Vector3(0,0.1,4))
		await physics_frame
		await physics_frame
		check(game.player.global_position.distance_to(body.to_global(Vector3(0,0.1,4)))<0.25,body.name+" lane remains walkable")
		check(traffic._blocked(c,c.s+7.0),body.name+" cannot sweep through player")
	game.player.global_position = traffic.STANDS[0]
	await physics_frame
	await physics_frame
	traffic.set_physics_process(true)
	var cash: int = state.wallet_cents()
	game.player.global_position = traffic.STANDS[0]
	traffic.request_cab(0)
	game.player.global_position = Vector3(10,0.1,33)
	step(1)
	check(traffic.requested==-1 and state.wallet_cents()==cash,"walk away cancels free")
	for i in 2:
		game.player.global_position = traffic.STANDS[i]
		var rank = traffic.get_node("MarketTaxi" if i==0 else "ClinicTaxi")
		rank.interact(game.player)
		check(traffic.requested==i,"rank accepts request")
		for tick in 3300:
			step(1)
			if traffic.aboard: break
		check(traffic.aboard and traffic.fare_cam.current,"passenger camera")
		if not traffic.aboard: break
		check(state.wallet_cents()==cash-25*(i+1),"single fare")
		if i==0:
			# Verify the actual seated modifier, not the standing rest pose.
			for actor in car.node.get_children():
				if actor.get("_seat"):
					actor._seat._process_modification()
					var sk: Skeleton3D = actor._skeleton
					var head: Vector3 = car.node.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone("Head")).origin))
					var foot: Vector3 = car.node.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone("Foot.L")).origin))
					check_roof(car.node,actor)
					check(head.y+0.18<1.43,"head clears taxi roof")
					check(foot.y>0.16 and foot.y<0.40,"seated foot above chassis floor")
		for tick in 3300:
			step(1)
			if not traffic.aboard: break
		check(not traffic.aboard and game.player.global_position.distance_to(traffic.STANDS[1-i])<1,"correct drop-off")
		check(game.player.visible and state.player_mode==state.PlayerMode.ON_FOOT,"controls restored")
	game.player.global_position = traffic.STANDS[0]
	traffic.request_cab(0)
	for tick in 3300:
		step(1)
		if traffic.aboard: break
	if traffic.aboard:
		var pause := InputEventAction.new()
		pause.action = "pause_menu"
		pause.pressed = true
		traffic._input(pause)
		var start: float = car.s
		step(45)
		check(car.s==start and traffic.ride_paused,"ride pause")
		traffic._input(pause)
		var leave := InputEventAction.new()
		leave.action = "interact"
		leave.pressed = true
		traffic._input(leave)
		check(traffic.aboard and traffic.curb_stop>car.s,"early exit schedules braking")
		step(240)
		check(not traffic.aboard and game.player.position.z>31,"exit at pavement")
	else:
		check(false,"early-exit booking")
	game.player.global_position = traffic.STANDS[0]
	check(traffic.exchanges>=2,"commuter boarded and alighted")
	var before: int = state.wallet_cents()
	game.player.global_position = traffic.BIKE_STANDS[0]
	var moto = traffic.get_node("MarketTaxiMoto")
	moto.interact(game.player)
	moto.interact(game.player)
	check(traffic.requested<0 and state.wallet_cents()==before,"free moto cancellation")
	for i in 2:
		game.player.global_position = traffic.BIKE_STANDS[i]
		traffic.get_node("MarketTaxiMoto" if i==0 else "ClinicTaxiMoto").interact(game.player)
		check(traffic.requested==i and traffic.service==3,"moto sign")
		for tick in 3300:
			step(1)
			if traffic.aboard: break
		check(traffic.aboard and traffic.passenger.visible and traffic.passenger.get_parent()==traffic.cars[3].node,"visible passenger on bike")
		check(traffic.passenger.field_pose.pillion and traffic.passenger.get_bone_count()>0,"pillion rig")
		if traffic.aboard:
			step(1)
			check(absf(traffic.fare_cam.position.z)<3.2 and traffic.fare_cam.position.y>2.8,"moto camera clears following traffic")
		check(state.wallet_cents()==before-15*(i+1),"moto fare")
		if i==0:
			for actor in traffic.cars[3].node.get_children():
				if actor.get("field_pose"):
					actor.field_pose._process_modification()
					var rig: Skeleton3D = actor._skeleton
					for bone in ["Foot.L","UpperLeg.L","Wrist.L"]:
						var pos := rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)).origin)
						var local: Vector3 = traffic.cars[3].node.to_local(pos)
						print(bone,local)
						if bone=="Foot.L":
							var peg := -0.41 if actor==traffic.passenger else 0.12
							check(absf(local.z-peg)<0.05 and absf(local.y-0.34)<0.04,"foot on peg")
						elif bone=="UpperLeg.L":
							check(absf(local.y-0.96)<0.06,"hip above saddle")
		if i==0 and "--export-moto" in OS.get_cmdline_user_args():
			traffic.set_physics_process(false)

			var doc := GLTFDocument.new()
			var gltf := GLTFState.new()
			var result := doc.append_from_scene(traffic,gltf)
			if result==OK:
				result = doc.write_to_filesystem(gltf,"/tmp/palmas.glb")
			print("Moto export ",result)
			quit(result)
			return
		for tick in 3300:
			step(1)
			if not traffic.aboard: break
		check(not traffic.aboard and game.player.global_position.distance_to(traffic.BIKE_STANDS[1-i])<1,"moto sidewalk exit")
		check(game.player.visible and not traffic.passenger.visible and game.player.collision_layer!=0,"restore rider")
	game.player.global_position = traffic.STANDS[0]
	var timeout_cash: int = state.wallet_cents()
	traffic.request_cab(0)
	traffic.wait_time = 106.0
	step(1)
	check(traffic.requested<0 and state.wallet_cents()==timeout_cash,"request timeout is free")
	game.player.swimming = true
	traffic.request_cab(0)
	check(traffic.requested<0,"swimming blocks request")
	game.player.swimming = false
	state.combat_authorized = true
	traffic.request_cab(0)
	check(traffic.requested<0,"combat blocks request")
	state.combat_authorized = false
	state.pay_once("empty_cash",state.wallet_cents())
	traffic.request_cab(0)
	check(traffic.requested<0,"reject unfunded fare")
	game.player.global_position = traffic.BIKE_STANDS[0]
	moto.interact(game.player)
	check(traffic.requested<0,"reject unfunded moto")
	var sedan = game.sedan
	sedan.global_position = Vector3(65,0.1,26)
	sedan.is_occupied = true
	traffic.last_damage = 40
	traffic._damage(62)
	check(is_instance_valid(game._mission_scene.response),"severe crash dispatch")
	var response: Node3D = game._mission_scene.response
	traffic._damage(65)
	check(game._mission_scene.response==response,"no repeated dispatch for continuous high damage")
	print("Palmas checks ",checks," failures ",failed," walk phases ",walks)
	quit(1 if failed else 0)

# Cast against the actual roof triangles, away from the central TAXI sign.
# Include head/hair mesh bounds, since the Head bone alone misses the crown.
func check_roof(car: Node3D, actor: Node3D) -> void:
	var shell: MeshInstance3D = car.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	var faces := shell.mesh.get_faces()
	var crown := 0.0
	for part in actor.find_children("*","MeshInstance3D",true,false):
		if part.visible:
			var bounds: AABB = (car.global_transform.affine_inverse()*part.global_transform)*part.get_aabb()
			crown = maxf(crown,bounds.end.y)
	var roof := INF
	for dz in [-0.12,0.0,0.12]:
		var point := actor.position + Vector3(signf(actor.position.x)*0.06,2,dz)
		var height := 0.0
		for i in range(0,faces.size(),3):
			var hit = Geometry3D.ray_intersects_triangle(point,Vector3.DOWN,car.to_local(shell.to_global(faces[i])),car.to_local(shell.to_global(faces[i+1])),car.to_local(shell.to_global(faces[i+2])))
			if hit:
				height = maxf(height,hit.y)
		roof = minf(roof,height)
	print(car.name," ",actor.character_id," crown ",crown," roof ",roof)
	check(crown>1 and roof-crown>0.03,"roof clears seated mesh bounds by 3 cm")
