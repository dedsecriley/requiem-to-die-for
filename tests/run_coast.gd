extends SceneTree
const Water := preload("res://scripts/world/water_volume.gd")
const Geo := preload("res://scripts/world/island_geography.gd")
var failures := 0
var checks := 0

func _init() -> void: call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func ticks(n: int) -> void:
	for i in n: await physics_frame

func _run() -> void:
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	await ticks(12)
	var island: Node = current_scene
	var actor: CharacterBody3D = island.player
	var car: VehicleBody3D = island.mateo_car
	var ocean: Node3D = island.terrain.get_node("IslandOceanVolume")
	var point := Vector3(0,0,1000)
	var clock := root.get_node("TimeWeatherManager")
	var original: float = clock.time_of_day_hours
	clock.time_of_day_hours = 17.5
	ocean._sync()
	var high: float = ocean.surface_at(point)
	clock.time_of_day_hours = 23.5
	ocean._sync()
	check(absf(high-ocean.surface_at(point)-.24)<.001,"tidal excursion")
	clock.time_of_day_hours = original
	ocean._sync()
	var height: float = ocean.surface_at(point)
	var debris: Vector3 = ocean.flotsam[0].position
	await ticks(45)
	check(absf(height-ocean.surface_at(point)) > .001,"wave travel")
	check(ocean.flotsam[0].position.distance_to(debris) > .01,"driftwood moves")
	check(ocean.flow_at(point).length() > .1,"coastal current")
	check(ocean.surface_at(Vector3(-720,0,-787)) == 0,"quiet estuary")
	check(Geo.base_height(Vector2(1300,260)) < Geo.base_height(Vector2(1160,260))-10,"east cliff")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	camera.position = point-Vector3.UP*2
	await process_frame
	await process_frame
	check(camera.environment != null and camera.environment.fog_enabled,"ocean visibility")
	camera.position.y = 2
	await process_frame
	await process_frame
	check(camera.environment == null,"restore view")
	camera.queue_free()
	car.interact(actor)
	check(actor.active_vehicle == car,"driver entered")
	island.terrain.stream_at(Vector2(0,1000),Vector2(0,1000))
	car.freeze = true
	car.global_position = point+Vector3.UP*2
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	await ticks(2)
	car.freeze = false
	car.sleeping = false
	Input.action_press("move_forward")
	await ticks(145)
	Input.action_release("move_forward")
	print("Car ",car.position," immersion ",car.immersion," flooded ",car.flooded," air ",actor.breath_remaining)
	check(car.position.z > 990 and car.position.y < -1,"sinking in place")
	check(car.flooded > .15 and car.immersion > .55,"flooded cabin")
	check(car.engine_force == 0,"stalled engine")
	check(actor.breath_remaining < 12,"driver air")
	var air: float = actor.breath_remaining
	car.exit_vehicle()
	await ticks(9)
	check(car.is_occupied and actor.visible,"exit in progress")
	await ticks(24)
	check(not car.is_occupied and actor.active_vehicle == null,"driver released")
	check(actor.swimming and actor.breath_remaining <= air,"swimming without free breath")
	check(actor.collision_layer != 0 and actor.collision_mask != 0,"restored collisions")
	check(actor.position.distance_to(car.position)>1.35,"cleared chassis")
	Input.action_press("swim_ascend")
	await ticks(260)
	Input.action_release("swim_ascend")
	check(actor.position.y > -1.4 and actor.swimming,"returned to surface")
	var health := root.get_node("HealthSystem")
	var hp: float = health.health
	actor.position = point+Vector3(12,5,0)
	actor.velocity = Vector3.DOWN*14
	await ticks(32)
	check(actor.swimming and health.health < hp,"fast entry damages")
	check(actor.position.y > -5.5 and actor.velocity.y > -4,"water brakes plunge")
	Input.action_press("swim_descend")
	await ticks(40)
	Input.action_release("swim_descend")
	check(actor.rig.field_pose.dive_blend > .9,"dive animation")
	unload_current_scene()
	# Let the audio mixer finish pending playback callbacks even under fixed FPS.
	OS.delay_msec(100)
	await process_frame
	await process_frame
	print("Coast ",checks-failures,"/",checks)
	quit(1 if failures else 0)
