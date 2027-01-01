extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var weather := root.get_node("TimeWeatherManager")
	var car = load("res://scripts/vehicle/classic_vehicle.gd").new()
	root.add_child(car)
	var failed := 0
	for row in [[12,0,true,0,false,false,false],[0,0,true,0,false,true,true],[9,3,true,60,false,false,true],[9,3,true,80,false,false,false],[2,0,false,0,false,false,false],[12,0,true,0,true,true,true],[12,4,true,0,false,true,true]]:
		weather.time_of_day_hours = row[0]
		weather.current_weather = row[1]
		car.is_occupied = row[2]
		car.damage_pct = float(row[3])
		car.headlights_on = row[4]
		car._update_headlights()
		car._sync_visibility_lights()
		if car._headlight_l.visible != row[5] or car._headlight_r.visible != row[6]:
			failed += 1
	print("Light checks failed: ",failed)
	car.free()
	quit(failed)
