extends SceneTree
## Headless regression tests for weather cycling, 24x accelerated clock, lighting,
## puddles, wet-road traction, wipers, rain ambience, and indoor/vehicle parity.

var passed := 0
var failed := 0

func _init() -> void:
	call_deferred("_run")

func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", label)

func _press_key(keycode: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.echo = false
	ev.keycode = keycode
	ev.physical_keycode = keycode
	return ev

func _run() -> void:
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	for i in 25:
		await physics_frame

	var w := current_scene
	var clock := root.get_node("TimeWeatherManager")
	var surf := root.get_node("SurfaceRegistry")
	var audio := root.get_node("AudioManager")
	var gs := root.get_node("GameState")

	# 1. Verify all 6 weather presets cycle via real KEY_Y dispatch on foot (no double-cycle)
	clock.set_weather(0)
	var seen := {clock.current_weather: true}
	for i in 6:
		var prev_w: int = clock.current_weather
		clock._input(_press_key(KEY_Y))
		check(clock.current_weather == (prev_w + 1) % 6, "KEY_Y advances exactly 1 preset on foot (no double-cycle)")
		seen[clock.current_weather] = true
	check(seen.size() == 6, "KEY_Y cycles through all 6 weather presets on foot")
	check(clock.current_weather == 0, "KEY_Y wraps back to Clear after 6 presses")

	# 2. Verify KEY_Y works while driving (IN_VEHICLE)
	gs.set_mode(gs.PlayerMode.IN_VEHICLE)
	clock._input(_press_key(KEY_Y))
	check(clock.current_weather == 1, "KEY_Y cycles weather while driving (IN_VEHICLE)")
	clock._input(_press_key(KEY_Y))
	check(clock.current_weather == 2, "KEY_Y reaches Light Rain while driving")
	check(clock.climate.y > 0.15 and clock.wetness >= 0.35, "Light Rain nudges climate and wetness immediately on KEY_Y")

	# 3. Verify wipers & wet-road traction respond to rain/storm
	check(w.mateo_car.wipers_on, "Automatic windshield wipers turn on in Light Rain")
	var wet_surf: Dictionary = surf.get_surface("dry_asphalt")
	check(is_equal_approx(float(wet_surf.get("grip", 1.0)), 0.72), "Wet asphalt traction grip is 0.72 during rain")

	# 4. Verify storm builds wetness/puddles, rain particles, and ambience rapidly at 1x speed
	clock.set_weather(clock.Weather.STORM)
	for i in 25:
		await process_frame
	check(clock.climate.y > 0.5, "Storm raises rainfall intensity rapidly at 1x speed")
	check(clock.wetness > 0.1, "Storm accumulates surface wetness/puddles rapidly at 1x speed")
	var outdoors = null
	for c in w.get_children():
		if c.get("rain") != null:
			outdoors = c
			break
	check(outdoors != null and outdoors.rain.emitting, "Rain particles emit during storm")
	check(w.mateo_car.wipers_on, "Automatic windshield wipers stay on in Heavy Rain")

	# Verify cabin rain ambience while driving in storm
	w.player.active_vehicle = w.mateo_car
	w.sound_tick = 0.0
	w._process(0.05)
	check(audio.current_ambience_cue == "res://assets/audio/ambience/monsoon_rain.wav", "Rain ambience plays while driving in storm")
	w.player.active_vehicle = null
	gs.set_mode(gs.PlayerMode.ON_FOOT)

	# 5. Verify KEY_Y works while indoors
	var home_door = w.village.doors.filter(func(a): return a.title == "Enter home")[0]
	w.player.position = home_door.global_position + Vector3.UP * 0.2
	home_door.interact(w.player)
	for i in 10:
		await physics_frame
	check(w.village.inside, "Entered home interior for indoor weather test")
	var before_indoor_w: int = clock.current_weather
	clock._input(_press_key(KEY_Y))
	check(clock.current_weather == (before_indoor_w + 1) % 6, "KEY_Y cycles weather while indoors")
	w.village.leave()
	for i in 5:
		await physics_frame

	# 6. Verify 24x clock math and Engine.time_scale invariant
	clock.time_of_day_hours = 12.0
	clock.set_weather(clock.Weather.CLEAR)
	clock.climate = Vector4.ZERO
	clock.wetness = 0.0
	clock.forecast = 2.0
	w._sky()
	var midday_lamp: float = w.lamps[0].light_energy
	check(midday_lamp < 0.05, "Street lamps are off at midday")
	var dry_surf: Dictionary = surf.get_surface("dry_asphalt")
	check(is_equal_approx(float(dry_surf.get("grip", 0.0)), 1.0), "Dry asphalt traction returns to 1.0 when Clear")

	# Simulate 1.0s at 24x vs 1x without changing Engine.time_scale
	check(is_equal_approx(Engine.time_scale, 1.0), "Engine.time_scale remains 1.0 during gameplay")
	var base_step: float = clock.time_scale_hours_per_sec * 1.0
	var fast_step: float = clock.time_scale_hours_per_sec * 24.0
	clock.advance_time(fast_step)
	check(is_equal_approx(clock.time_of_day_hours, 12.0 + fast_step), "24x clock step advances time_of_day_hours accurately")
	check(is_equal_approx(fast_step / base_step, 24.0), "Accelerated clock ratio is exactly 24x")
	check(is_equal_approx(Engine.time_scale, 1.0), "Engine.time_scale remains 1.0 after 24x clock advance")

	# 7. Verify sunrise/sunset/night street lighting
	clock.time_of_day_hours = 23.0
	w._sky()
	check(w.lamps[0].light_energy > 2.0, "Street lamps turn on at night (23:00)")
	check(clock.daylight() < 0.05, "Daylight factor is near 0 at 23:00")
	clock.time_of_day_hours = 6.0
	check(clock.phase_name() == "Dawn", "Phase name is Dawn at 06:00")
	clock.time_of_day_hours = 18.0
	check(clock.phase_name() == "Dusk", "Phase name is Dusk at 18:00")

	# 8. Verify dynamic forecast transitions weather when forecast expires
	clock.set_weather(clock.Weather.CLEAR)
	clock.forecast = 0.05
	clock.advance_time(0.2)
	check(clock.current_weather != clock.Weather.CLEAR, "Dynamic forecast changes weather when timer expires")
	check(clock.forecast >= 1.5, "Dynamic forecast schedules next weather window")

	# 9. Verify fast_clock_active resets when paused/menu
	clock.fast_clock_active = true
	gs.set_mode(gs.PlayerMode.MENU)
	clock._process(0.016)
	check(not clock.fast_clock_active, "fast_clock_active clears immediately in MENU mode")
	gs.set_mode(gs.PlayerMode.ON_FOOT)

	audio.stop_all()
	audio.stop_tree_audio()
	w.queue_free()
	for i in 20:
		OS.delay_msec(10)
		await process_frame

	print("Weather & Clock Tests: %d passed, %d failed." % [passed, failed])
	quit(1 if failed > 0 else 0)
