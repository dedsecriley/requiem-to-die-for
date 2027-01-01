extends Node
## Continuous 1976 Puerto Solís game clock and weather controller.
## Syncs lighting, road wetness, wipers, and ambience while yielding to cinematic presets.

enum Weather { CLEAR, CLOUDY, RAIN, FOG, STORM, WINDY }

signal time_changed(hour_float: float, formatted: String)
signal weather_changed(new_weather: int, weather_name: String)
signal weather_cycled_manually(new_weather: int, weather_name: String)

var time_of_day_hours: float = 14.5 # 2:30 PM
var time_scale_hours_per_sec: float = 0.008 # ~1 game hour every 2 minutes
var current_weather: int = Weather.CLEAR
var clock_paused: bool = false
var fast_clock_active: bool = false
var pause_fast_clock: bool = false


static func weather_targets(w: int) -> Vector4:
	match w:
		Weather.CLOUDY: return Vector4(0.7, 0.0, 0.3, 0.0)
		Weather.RAIN: return Vector4(0.7, 0.35, 0.4, 0.15)
		Weather.STORM: return Vector4(1.0, 1.0, 1.0, 0.45)
		Weather.WINDY: return Vector4(0.3, 0.0, 0.9, 0.0)
		Weather.FOG: return Vector4(0.6, 0.0, 0.05, 1.0)
		_: return Vector4(0.0, 0.0, 0.1, 0.0)


func cycle_weather() -> void:
	var next_w := (current_weather + 1) % 6
	forecast = 2.0
	set_weather(next_w)
	# Immediately nudge climate/wetness so live weather changes are visible right away.
	climate = climate.lerp(weather_targets(next_w), 0.55)
	match next_w:
		Weather.RAIN: wetness = maxf(wetness, 0.35)
		Weather.STORM: wetness = maxf(wetness, 0.75)
		_: wetness *= 0.3
	weather_cycled_manually.emit(next_w, get_weather_name())


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event
	if not ke.pressed or ke.echo:
		return
	if ke.keycode != KEY_Y and ke.physical_keycode != KEY_Y:
		return
	if get_tree().paused or CinematicDirector.is_playing:
		return
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT and GameState.player_mode != GameState.PlayerMode.IN_VEHICLE:
		return
	var scene := get_tree().current_scene
	if scene:
		var hud: Variant = scene.get("hud")
		if hud:
			if hud.get("_pause_active"):
				return
			var nav: Variant = hud.get("navigation")
			if nav and nav.get("expanded"):
				return
	cycle_weather()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if clock_paused or get_tree().paused or GameState.player_mode == GameState.PlayerMode.CINEMATIC or GameState.player_mode == GameState.PlayerMode.MENU:
		fast_clock_active = false
		return
	var in_play := GameState.player_mode == GameState.PlayerMode.ON_FOOT or GameState.player_mode == GameState.PlayerMode.IN_VEHICLE
	fast_clock_active = in_play and (pause_fast_clock or Input.is_physical_key_pressed(KEY_N))
	# Drive climate/wetness on real-time delta so weather transitions happen smoothly within ~1s.
	var targets := weather_targets(current_weather)
	climate = climate.lerp(targets, 1.0 - exp(-maxf(delta, 0.0) * 2.2))
	wetness = clampf(wetness + delta * (climate.y * 0.45 - 0.08), 0.0, 1.0)
	# Never alter Engine.time_scale so physics and character animations stay at 1x speed.
	advance_time(delta * time_scale_hours_per_sec * (24.0 if fast_clock_active else 1.0))


func advance_time(delta_hours: float) -> void:
	time_of_day_hours = fposmod(time_of_day_hours + delta_hours, 24.0)
	var in_play := GameState.player_mode == GameState.PlayerMode.ON_FOOT or GameState.player_mode == GameState.PlayerMode.IN_VEHICLE
	if MissionManager.active_mission_id == "island_exploration" or (in_play and not CinematicDirector.is_playing):
		forecast -= delta_hours
		if forecast <= 0:
			set_weather((current_weather + randi_range(1, 5)) % 6)
			forecast = randf_range(1.5, 4.0)
	if delta_hours >= 0.05:
		var targets := weather_targets(current_weather)
		climate = climate.lerp(targets, 1.0 - exp(-maxf(delta_hours, 0.0) * 24.0))
		wetness = clampf(wetness + delta_hours * (climate.y * 3.0 - 0.35), 0.0, 1.0)
	time_changed.emit(time_of_day_hours, get_formatted_clock())


func set_weather(w: int) -> void:
	if current_weather == w:
		return
	current_weather = w
	weather_changed.emit(w, get_weather_name())


func is_wet_weather() -> bool:
	return current_weather == Weather.RAIN or current_weather == Weather.STORM


func get_weather_name() -> String:
	match current_weather:
		Weather.CLOUDY: return "Overcast"
		Weather.RAIN: return "Light Rain"
		Weather.FOG: return "Coastal Fog"
		Weather.STORM: return "Heavy Rain"
		Weather.WINDY: return "Windy"
		_: return "Clear"


func get_formatted_clock() -> String:
	var h := int(floor(time_of_day_hours)) % 24
	var m := int(floor((time_of_day_hours - floor(time_of_day_hours)) * 60.0))
	var suffix := "AM" if h < 12 else "PM"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%02d:%02d %s" % [h12, m, suffix]


func get_sun_pitch_deg() -> float:
	# 6 AM -> 0 deg, 12 PM -> -70 deg, 6 PM -> 0 deg, night -> +25 deg
	var day_frac := (time_of_day_hours - 6.0) / 12.0
	if day_frac < 0.0 or day_frac > 1.0:
		return 20.0
	return -sin(day_frac * PI) * 70.0

# Cloud, rainfall, wind and mist. Only the free-roam island drives the forecast.
var climate := Vector4.ZERO
var forecast := 2.0
var wetness := 0.0

func daylight() -> float:
	return smoothstep(-0.18,0.26,sin((time_of_day_hours-6)*PI/12))

func phase_name() -> String:
	var h := time_of_day_hours
	if h < 5 or h >= 19: return "Night"
	if h < 7: return "Dawn"
	if h < 12: return "Morning"
	return "Afternoon" if h < 17 else "Dusk"


# Serializable weather snapshot for chapter checkpoints and reversible previews.
func snapshot()->Dictionary:
	return {"hour":time_of_day_hours,"weather":current_weather,"climate":[climate.x,climate.y,climate.z,climate.w],"wetness":wetness,"forecast":forecast}

func restore_snapshot(data:Dictionary)->void:
	time_of_day_hours=fposmod(float(data.get("hour",time_of_day_hours)),24.0)
	set_weather(clampi(int(data.get("weather",current_weather)),0,5))
	var v:Variant=data.get("climate",[])
	if v is Array and v.size()==4:
		climate=Vector4(float(v[0]),float(v[1]),float(v[2]),float(v[3])).clamp(Vector4.ZERO,Vector4.ONE)
	wetness=clampf(float(data.get("wetness",wetness)),0,1)
	forecast=maxf(0.0,float(data.get("forecast",forecast)))
	time_changed.emit(time_of_day_hours,get_formatted_clock())
