extends SceneTree
## Headless integration test verifying full Isla Libre parity in Puerto Solís,
## the zero-clutter HUD, AAA two-column Pause Hub, CC0 pause music & 1976 car radio,
## post-Chapter-I survival needs, coastal zipline, animated western ocean,
## walkable neighborhood interiors, and pettable neighborhood dogs.

var _errors: Array[String] = []

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)
		push_error("PARITY FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var am: Node = root.get_node("AudioManager")
	var tw: Node = root.get_node("TimeWeatherManager")
	var gs: Node = root.get_node("GameState")
	var hs: Node = root.get_node("HealthSystem")
	var cd: Node = root.get_node("CinematicDirector")

	# 1. Verify CC0 Pause Music & 1976 Radio tracks exist and AudioManager API works
	_check(ResourceLoader.exists("res://assets/audio/music/pause_sanctuary_cc0.mp3"), "pause_sanctuary_cc0.mp3 missing")
	_check(ResourceLoader.exists("res://assets/audio/music/radio_folk_1976_cc0.mp3"), "radio_folk_1976_cc0.mp3 missing")
	_check(ResourceLoader.exists("res://assets/audio/music/radio_bossa_1976_cc0.mp3"), "radio_bossa_1976_cc0.mp3 missing")
	_check(ResourceLoader.exists("res://assets/audio/music/radio_lounge_1976_cc0.mp3"), "radio_lounge_1976_cc0.mp3 missing")
	_check(am.RADIO_STATIONS.size() >= 5, "Expected Off + 4 radio stations")
	var st_name: String = am.cycle_radio_station()
	_check(am.current_radio_station == 1 and not st_name.is_empty(), "Radio station cycle failed")
	am.set_radio_station(0)
	_check(am.current_radio_station == 0, "Radio Off failed")

	# 2. Boot chapter_play.tscn (Puerto Solís)
	var packed: PackedScene = load("res://scenes/main/chapter_play.tscn")
	_check(packed != null, "Could not load chapter_play.tscn")
	var root_scene: Node = packed.instantiate()
	root.add_child(root_scene)
	await process_frame
	await process_frame

	var world: Node3D = root_scene.get("_mission_scene")
	var hud: CanvasLayer = root_scene.get("hud")
	var atmo: Node3D = root_scene.get("solis_atmosphere")
	var daily: Node = root_scene.get("solis_daily_life")
	var doors: Node3D = root_scene.get("solis_neighborhood_doors")
	_check(world != null and hud != null, "Mission world or HUD missing")
	_check(atmo != null, "SolisAtmosphere not attached")
	_check(daily != null, "SolisDailyLife not attached")
	_check(doors != null and doors.doors.size() == 3, "Expected 3 SolisNeighborhoodDoors")

	# 3. Verify animated western ocean, coastal ClimbTrainingTower, and pettable dogs/crows
	_check(world.has_node("PuertoSolisOceanSurface"), "Animated PuertoSolisOceanSurface missing")
	_check(world.has_node("PuertoSolisOceanVolume"), "PuertoSolisOceanVolume missing")
	_check(world.climb_tower != null and world.climb_tower.has_node("Zipline"), "Puerto Solís ClimbTrainingTower/Zipline missing")
	_check(world.solis_animals.size() >= 6, "Expected 2 dogs + 4 crows in Puerto Solís")

	# 4. Verify survival needs are INACTIVE during Chapter I story stage
	cd.is_playing = false
	root_scene.set("stage", "street")
	gs.set_mode(gs.PlayerMode.ON_FOOT)
	_check(not daily.is_free_roam(), "Daily life must be inactive during Chapter I story")

	# 5. Switch to post-Chapter-I Free Roam and verify survival needs + Pause Menu Field Kit
	root_scene.set("stage", "complete")
	_check(daily.is_free_roam(), "Daily life must be active during post-Chapter-I free roam")
	hs.hunger = 0.65
	var res_msg: String = daily.consume_from_menu("bite")
	_check(hs.hunger < 0.30 and res_msg.length() > 0, "Pause Menu Field Kit consume_from_menu failed")

	# 6. Verify continuous atmosphere: Rain/Storm -> puddles & rain emitting; Night -> streetlamps on
	tw.set_weather(tw.Weather.STORM)
	tw.climate = tw.weather_targets(tw.Weather.STORM)
	tw.wetness = 0.85
	tw.time_of_day_hours = 22.5
	tw.advance_time(0.0)
	world.player.global_position = Vector3(0.0, 0.05, 60.0)
	for _i in 4:
		await process_frame
	_check(atmo.rain.emitting, "SolisAtmosphere rain should emit outdoors in STORM")
	_check(atmo.pools.size() > 0 and atmo.pools[0].visible, "SolisAtmosphere puddles should be visible when wet")
	if atmo.lamps.size() > 0:
		_check(atmo.lamps[0].light_energy > 1.0, "Night streetlamps should illuminate at 22:30")

	# 7. Verify Pause Menu fast-clock toggle advances time_of_day_hours at 24x
	var t_before: float = tw.time_of_day_hours
	tw.pause_fast_clock = true
	for _i in 10:
		await process_frame
	tw.pause_fast_clock = false
	var t_after: float = tw.time_of_day_hours
	_check(t_after != t_before, "24x fast clock should advance time_of_day_hours")

	# 8. Verify AAA Two-Column Pause Hub sections (World & Weather, Field Kit, Activities, Radio)
	hud._open_pause()
	await process_frame
	var pm: Control = hud.pause_menu
	_check(pm.visible, "Pause Menu did not open")
	for sec in ["main", "world", "kit", "activities", "radio", "controls", "settings"]:
		pm.show_section(sec)
		await process_frame
		_check(pm.section == sec, "Pause Menu failed to open section: " + sec)
	hud._resume_pause()
	await process_frame
	_check(not pm.visible, "Pause Menu did not close on resume")

	# 9. Verify walkable neighborhood door enter & exit
	var first_door: Node3D = doors.doors[0]
	world.player.global_position = first_door.global_position + Vector3(0.0, 0.05, 0.5)
	first_door.interact(world.player)
	await process_frame
	_check(doors.inside and world.player.global_position.y > 100.0, "Failed to enter neighborhood interior")
	doors.leave()
	await process_frame
	_check(not doors.inside and world.player.global_position.y < 10.0, "Failed to exit neighborhood interior")

	if _errors.is_empty():
		print("PUERTO SOLIS PARITY TEST PASSED (all 9 checks green)")
		quit(0)
	else:
		printerr("PUERTO SOLIS PARITY TEST FAILED: ", _errors)
		quit(1)
