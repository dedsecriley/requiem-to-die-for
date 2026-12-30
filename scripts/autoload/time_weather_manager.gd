extends Node
## Continuous 1976 Puerto Solís game clock and weather controller.
## Syncs lighting, road wetness, wipers, and ambience while yielding to cinematic presets.

enum Weather { CLEAR, CLOUDY, RAIN, FOG, STORM, WINDY }

signal time_changed(hour_float: float, formatted: String)
signal weather_changed(new_weather: int, weather_name: String)

var time_of_day_hours: float = 14.5 # 2:30 PM
var time_scale_hours_per_sec: float = 0.008 # ~1 game hour every 2 minutes
var current_weather: int = Weather.CLEAR
var clock_paused: bool = false
var fast_clock_active: bool = false


func _process(delta: float) -> void:
	if clock_paused or get_tree().paused or GameState.player_mode == GameState.PlayerMode.CINEMATIC or GameState.player_mode == GameState.PlayerMode.MENU:
		fast_clock_active = false
		return
	var in_play := GameState.player_mode == GameState.PlayerMode.ON_FOOT or GameState.player_mode == GameState.PlayerMode.IN_VEHICLE
	fast_clock_active = in_play and Input.is_physical_key_pressed(KEY_N)
	# Never alter Engine.time_scale so physics and character animations stay at 1x speed.
	advance_time(delta * time_scale_hours_per_sec * (24.0 if fast_clock_active else 1.0))


func advance_time(delta_hours: float) -> void:
	time_of_day_hours = fposmod(time_of_day_hours + delta_hours, 24.0)
	if MissionManager.active_mission_id == "island_exploration":
		forecast -= delta_hours
		if forecast <= 0:
			set_weather((current_weather+randi_range(1,5))%6)
			forecast = randf_range(1.5,4.0)
		var targets := Vector4(0,0,0.1,0)
		match current_weather:
			Weather.CLOUDY: targets = Vector4(0.7,0,0.3,0)
			Weather.RAIN: targets = Vector4(0.7,0.35,0.4,0.15)
			Weather.STORM: targets = Vector4(1,1,1,0.45)
			Weather.WINDY: targets = Vector4(0.3,0,0.9,0)
			Weather.FOG: targets = Vector4(0.6,0,0.05,1)
		climate = climate.lerp(targets,1.0-exp(-maxf(delta_hours,0)*24))
		wetness = clampf(wetness+delta_hours*(climate.y*3.0-0.35),0,1)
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
