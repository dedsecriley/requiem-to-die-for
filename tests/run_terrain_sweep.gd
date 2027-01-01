extends SceneTree
## Real capsule traversal on isolated wet and dry asphalt fixtures.
var player
var failures := 0
var checks := 0

func _init(): call_deferred("run")

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func slab(center: Vector3, size: Vector3, tilt := 0.0):
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = center
	body.rotation.x = tilt
	body.set_meta("surface_type", "dry_asphalt")
	root.add_child(body)
	return body

func settle(at: Vector3, forward: Vector3):
	player.position = at
	player.velocity = Vector3.ZERO
	player.face_destination(at + forward)
	player.reset_physics_interpolation()
	for i in 20: await physics_frame
	check(player.is_on_floor(), "start grounded " + str(at))

func travel(ticks: int, strength := 1.0):
	Input.action_press("move_forward", strength)
	for i in ticks: await physics_frame
	Input.action_release("move_forward")

func stick(axis: JoyAxis, value: float):
	var event := InputEventJoypadMotion.new()
	event.device = 2
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	player = load("res://scripts/character/player_controller.gd").new()
	var col := CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	col.shape.radius = .35
	col.shape.height = 1.75
	col.position.y = .875
	player.add_child(col)
	root.add_child(player)
	player.set_process_unhandled_input(false)
	var rig = load("res://scripts/character/character_rig.gd").new()
	rig.model_path = "res://assets/kits/cast/wilhelm.glb"
	player.attach_rig(rig)
	var gs := root.get_node("GameState")
	gs.set_mode(gs.PlayerMode.ON_FOOT)
	var weather := root.get_node("TimeWeatherManager")
	slab(Vector3(0,-.5,0),Vector3(12,1,30))
	var angle := deg_to_rad(14)
	slab(Vector3(12,-.5/cos(angle),0),Vector3(5,1,24),angle)
	var stops := []
	for wet in [false,true]:
		weather.set_weather(weather.Weather.RAIN if wet else weather.Weather.CLEAR)
		for h in [.20,.22,.24]:
			var curb = slab(Vector3(0,h*.5,-3),Vector3(5,h,6))
			await settle(Vector3(0,.02,1.5), Vector3.FORWARD)
			await travel(66)
			print("wet ",wet," curb ",h," reached ", player.position)
			check(player.position.z < -.5 if h <= .22 else player.position.z > 0, "curb threshold " + str(h))
			await settle(Vector3(0,h+.02,-1.5), Vector3.BACK)
			await travel(66)
			check(player.position.z > .5 and player.is_on_floor(), "step down " + str(h))
			curb.queue_free()
			await physics_frame
		for direction in [Vector3.FORWARD,Vector3.BACK]:
			await settle(Vector3(12,.04,0),direction)
			await travel(60)
			check(player.is_on_floor() and player.position.z*direction.z > 1.4, "slope traversal")
			check(absf(player.position.y+player.position.z*tan(angle)) < .05, "slope contact")
		await settle(Vector3(0,.02,4),Vector3.FORWARD)
		await travel(40,.5)
		check(absf(player.velocity.length()-1.5)<.05,"half stick")
		await travel(40)
		var z: float = player.position.z
		for i in 40: await physics_frame
		stops.append(z-player.position.z)
		check(player.velocity.length() < .02,"stopped")
	check(stops[1] > stops[0],"wet braking distance")
	await settle(Vector3(0,.02,4),Vector3.FORWARD)
	stick(JOY_AXIS_RIGHT_X, .12)
	stick(JOY_AXIS_LEFT_Y, -.12)
	for i in 12: await physics_frame
	check(absf(player._yaw) < .001 and player.velocity.length() < .01, "dead zone")
	stick(JOY_AXIS_LEFT_Y, -.6)
	for i in 40: await physics_frame
	check(absf(player.velocity.length()-1.5) < .08, "half travel beyond dead zone")
	stick(JOY_AXIS_LEFT_Y, 0)
	stick(JOY_AXIS_RIGHT_X, .8)
	for i in 15: await physics_frame
	var turn := absf(float(player._yaw))
	stick(JOY_AXIS_TRIGGER_LEFT, .9)
	for i in 15: await physics_frame
	check(turn > .2 and absf(absf(player._yaw)-turn*1.5) < .06, "aim sensitivity")
	stick(JOY_AXIS_RIGHT_X, 0)
	stick(JOY_AXIS_TRIGGER_LEFT, 0)
	# Sample directly between physics ticks to exercise trigger hysteresis.
	for sample in [[.25,false],[.45,true],[.39,false],[.42,false],[.18,false],[.95,false],[.10,false],[.7,true],[0.,false]]:
		stick(JOY_AXIS_TRIGGER_RIGHT, sample[0])
		check(player._trigger_pressed() == sample[1], "trigger pressure " + str(sample[0]))
	for pair in [[JOY_BUTTON_A,"jump"],[JOY_BUTTON_X,"interact"],[JOY_BUTTON_B,"crouch"],[JOY_BUTTON_LEFT_STICK,"sprint"],[JOY_BUTTON_Y,"pad_reload"]]:
		var e := InputEventJoypadButton.new()
		e.device = 2
		e.button_index = pair[0]
		e.pressed = true
		check(e.is_action_pressed(pair[1]), "controller " + pair[1])
	print("Terrain ",checks," checks, failures ",failures," dry/wet stops ",stops)
	root.get_node("AudioManager").stop_tree_audio()
	player.queue_free()
	for i in 12:
		OS.delay_msec(10)
		await process_frame
	quit(1 if failures else 0)
