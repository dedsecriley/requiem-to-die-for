extends Node
## Continuous 1976 Puerto Solís game clock and weather controller.
## Syncs lighting, road wetness, wipers, and ambience while yielding to cinematic presets.

enum Weather { CLEAR, CLOUDY, RAIN, FOG, STORM }

signal time_changed(hour_float: float, formatted: String)
signal weather_changed(new_weather: int, weather_name: String)

var time_of_day_hours: float = 14.5 # 2:30 PM
var time_scale_hours_per_sec: float = 0.008 # ~1 game hour every 2 minutes
var current_weather: int = Weather.CLEAR
var clock_paused: bool = false


func _process(delta: float) -> void:
	if clock_paused or GameState.player_mode == GameState.PlayerMode.CINEMATIC or GameState.player_mode == GameState.PlayerMode.MENU:
		return
	advance_time(delta * time_scale_hours_per_sec)


func advance_time(delta_hours: float) -> void:
	time_of_day_hours = fposmod(time_of_day_hours + delta_hours, 24.0)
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
		Weather.CLOUDY: return "Cloudy"
		Weather.RAIN: return "Rain"
		Weather.FOG: return "Coastal Fog"
		Weather.STORM: return "Tropical Storm"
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
