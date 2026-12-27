extends Node
## Configurable surface simulation definitions for 1976 Puerto Solís.
## Controls vehicle grip, braking, rolling resistance, and character friction/footsteps.

const SURFACES: Dictionary = {
	"dry_asphalt": {
		"grip": 1.00,
		"friction": 1.00,
		"braking_mult": 1.00,
		"rolling_resistance": 0.015,
		"footstep_sfx": "res://assets/audio/sfx/footstep_walk.wav",
		"footstep_db": -10.0,
	},
	"wet_asphalt": {
		"grip": 0.72,
		"friction": 0.76,
		"braking_mult": 0.78,
		"rolling_resistance": 0.022,
		"footstep_sfx": "res://assets/audio/sfx/footstep_walk.wav",
		"footstep_db": -9.0,
	},
	"gravel": {
		"grip": 0.68,
		"friction": 0.72,
		"braking_mult": 0.74,
		"rolling_resistance": 0.045,
		"footstep_sfx": "res://assets/audio/sfx/footstep_walk.wav",
		"footstep_db": -8.0,
	},
	"mud": {
		"grip": 0.48,
		"friction": 0.55,
		"braking_mult": 0.60,
		"rolling_resistance": 0.090,
		"footstep_sfx": "res://assets/audio/sfx/footstep_walk.wav",
		"footstep_db": -11.0,
	},
	"sand": {
		"grip": 0.58,
		"friction": 0.68,
		"braking_mult": 0.70,
		"rolling_resistance": 0.075,
		"footstep_sfx": "res://assets/audio/sfx/footstep_walk.wav",
		"footstep_db": -12.0,
	},
	"grass": {
		"grip": 0.74,
		"friction": 0.80,
		"braking_mult": 0.80,
		"rolling_resistance": 0.035,
		"footstep_sfx": "res://assets/audio/sfx/footstep_walk.wav",
		"footstep_db": -13.0,
	},
	"concrete": {
		"grip": 0.96,
		"friction": 0.98,
		"braking_mult": 0.98,
		"rolling_resistance": 0.016,
		"footstep_sfx": "res://assets/audio/sfx/footstep_walk.wav",
		"footstep_db": -9.5,
	},
	"puddle": {
		"grip": 0.52,
		"friction": 0.62,
		"braking_mult": 0.64,
		"rolling_resistance": 0.085,
		"footstep_sfx": "res://assets/audio/sfx/footstep_walk.wav",
		"footstep_db": -7.5,
	},
}


func get_surface(surface_name: String) -> Dictionary:
	var key := surface_name
	if key == "dry_asphalt" and TimeWeatherManager and TimeWeatherManager.is_wet_weather():
		key = "wet_asphalt"
	return SURFACES.get(key, SURFACES["dry_asphalt"])


func get_surface_names() -> Array:
	return SURFACES.keys()


func detect_surface_from_node(collider: Object) -> String:
	if collider == null:
		return "dry_asphalt"
	if collider is Node and collider.has_meta("surface_type"):
		return str(collider.get_meta("surface_type"))
	if collider is Node and collider.get_parent() and collider.get_parent().has_meta("surface_type"):
		return str(collider.get_parent().get_meta("surface_type"))
	return "dry_asphalt"
