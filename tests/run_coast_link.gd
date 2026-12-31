extends SceneTree
## Run with isolated XDG_DATA_HOME. Drive from a Chapter I checkpoint through the junction.
func _init():
	call_deferred("run")

func fail(reason):
	printerr("FAILED ",reason)
	quit(1)

func run():
	var saves = root.get_node("SaveManager")
	var slot = saves.CHAPTER_AUTOSAVE
	if saves.has_save(slot):
		return fail("use a fresh save directory")
	var checkpoint = {"stage":"complete","exploring":true,"position":[2,0.1,206],"car":[0,0.5,206],"hour":12,"yaw":PI}
	var returning := "--northbound" in OS.get_cmdline_user_args()
	if returning:
		checkpoint.position = [2,9.5,780]
		checkpoint.car = [0,9.0,780]
		checkpoint.yaw = 0
	if not saves.save_game(slot,checkpoint) or not saves.request_resume(slot):
		return fail("checkpoint")
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	for i in 120: await physics_frame
	var chapter = current_scene
	var car = chapter.sedan
	var player = chapter.player
	print("START ", car.position)
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	chapter._input(e)
	for i in 45: await physics_frame
	print("BOARD ",player.position," car ",car.position," speed ",car.get_speed_kmh())
	player._unhandled_input(e)
	for i in 360:
		if car.is_occupied: break
		await physics_frame
	var nav = chapter.hud.navigation
	nav.clear_waypoints()
	var north = nav.catalog.find_poi("island_north_stop",true)
	if north.is_empty() or not nav.add_waypoint("island_north_stop"):
		return fail("chapter waypoint")
	var destination = nav.catalog.point(north,true)
	var route = nav.road_network.route(Vector2(0,206),destination)
	if route.points.is_empty() or not route.points.has(Vector2(0,235)) or destination != Vector2(9,797):
		return fail("road graph")
	print("ROUTE ",route.points)
	if not car.is_occupied: return fail("entry")
	if returning:
		nav.clear_waypoints()
		if not nav.add_waypoint("home"): return fail("return waypoint")
	var started := Time.get_ticks_usec()
	var last := started
	var intervals := []
	for i in 4200:
		Input.action_press("move_forward",0.95 if car.get_speed_kmh()<72 else 0.0)
		await physics_frame
		var now := Time.get_ticks_usec()
		intervals.append(now-last)
		last = now
		if i%120==0: print("DRIVE ",car.position," ",car.get_speed_kmh())
		if OS.has_environment("COAST_CAPTURE") and i in [280,850,1700]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("COAST_CAPTURE") + "/coast-%d.png" % i)
		if (car.position.z < 212 if returning else car.position.z > 815): break
		if car.position.y < -1 or absf(car.position.x)>6: return fail(car.position)
	if (car.position.z > 212 if returning else car.position.z < 815) or not car.is_occupied or current_scene != chapter or player != chapter.player or chapter.stage != "complete":
		return fail("continuous drive")
	Input.action_release("move_forward")
	var gs := root.get_node("GameState")
	if gs.active_region != ("puerto_solis" if returning else "isla_libre"):
		return fail("active region while driving")
	intervals.sort()
	print("CROSSING_US steps=",intervals.size()," p95=",intervals[ceili(intervals.size()*0.95)-1]," max=",intervals.back())
	print("CROSSING_OK ",car.position," chunks ",chapter.coast.terrain.chunks.size())
	if not chapter.coast.village or chapter.coast.village.doors.size() < 60:
		return fail("settlements missing")
	Input.action_press("handbrake")
	for i in 140: await physics_frame
	Input.action_release("handbrake")
	car.exit_vehicle()
	for i in 15: await physics_frame
	if not chapter.save_coast_checkpoint() or not saves.request_resume(slot):
		return fail("save coast")
	var saved_pos = player.position
	print("SAVED ",saved_pos)
	reload_current_scene()
	await scene_changed
	for i in 20: await physics_frame
	current_scene._input(e)
	for i in 30: await physics_frame
	if current_scene.player.position.distance_to(saved_pos)>1 or current_scene.stage!="complete" or gs.active_region != ("puerto_solis" if returning else "isla_libre"):
		return fail("coast restore")
	print("RESTORE_OK ",current_scene.player.position)
	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	unload_current_scene()
	for i in 30:
		OS.delay_msec(10)
		await process_frame
	quit()
