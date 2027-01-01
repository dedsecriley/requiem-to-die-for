extends Node
## Realistic fictional game health, gradual staged regeneration, stamina, and fatigue system.
## Preserves Wilhelm's canonical rules: zero alcohol, tobacco, drugs, or stimulants;
## nightmares/psychological distress never inflict physical damage.

enum InjuryState { NONE, MINOR, MODERATE, SEVERE }

signal health_changed(current: float, max_val: float, injury_state: int)
signal stamina_changed(current: float, max_val: float)
signal damage_taken(amount: float, cause: String, direction: Vector3)
signal recovered_full(method: String)

@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var regen_delay_sec: float = 15.0
@export var passive_regen_rate: float = 0.4
@export var major_injury_passive_cap: float = 60.0
@export var impact_cooldown_sec: float = 0.65

var health: float = 100.0
var stamina: float = 100.0
var fatigue: float = 0.0
var injury_state: int = InjuryState.NONE
var time_since_damage: float = 999.0
var _has_major_injury: bool = false
var _last_impact_time: float = -10.0
var recent_impacts: Array[Dictionary] = []
var impact_side := "undirected"
var last_impact: Dictionary = {}


func _physics_process(delta: float) -> void:
	if GameState.player_mode in [GameState.PlayerMode.ON_FOOT,GameState.PlayerMode.IN_VEHICLE] and not CinematicDirector.is_playing and not CinematicDirector.is_previewing():
		step_simulation(delta)


func step_simulation(delta: float) -> void:
	time_since_damage += delta

	# Staged gradual passive health regeneration (never instant)
	if health < max_health and time_since_damage >= regen_delay_sec:
		var cap := major_injury_passive_cap if _has_major_injury else max_health
		if health < cap:
			health = minf(health + passive_regen_rate * delta, cap)
			_update_injury_state()
			health_changed.emit(health, max_health, injury_state)


func apply_damage(amount: float, cause: String = "impact", direction: Vector3 = Vector3.ZERO, now_sec: float = -1.0) -> bool:
	if not is_finite(amount) or amount <= 0.0:
		return false
	# Canonical rule: psychological trauma or nightmares are never physical damage
	if cause == "nightmare" or cause == "psychological":
		return false
	# Gameplay cooldown uses elapsed simulation time, never CPU/frame wall time.
	# Explicit times remain supported for deterministic legacy test callers.
	if now_sec >= 0:
		if now_sec - _last_impact_time < impact_cooldown_sec: return false
		_last_impact_time=now_sec
	elif time_since_damage<impact_cooldown_sec:
		return false
	var t := now_sec if now_sec>=0 else Time.get_ticks_msec()/1000.0
	time_since_damage = 0.0
	health = clampf(health - amount, 1.0, max_health) # Never soft-lock Mission 01/02
	if health < major_injury_passive_cap:
		_has_major_injury = true

	var safe_dir:=direction.normalized() if direction.is_finite() else Vector3.ZERO
	last_impact={"amount":amount,"cause":cause,"direction":[safe_dir.x,safe_dir.y,safe_dir.z]}
	impact_side="undirected"
	recent_impacts.append({"time": t, "amount": amount, "cause": cause,"direction":last_impact.direction.duplicate()})
	if recent_impacts.size() > 8:
		recent_impacts.pop_front()

	_update_injury_state()
	damage_taken.emit(amount, cause, safe_dir)
	health_changed.emit(health, max_health, injury_state)
	return true


func rest_and_recover(method: String = "home_rest") -> void:
	# Canonical recovery only: home rest, sleeping, clinic, first-aid (no alcohol/stimulants)
	health = max_health
	stamina = max_stamina
	fatigue = 0.0
	_has_major_injury = false
	_last_impact_time = -10.0
	last_impact.clear()
	impact_side="undirected"
	recent_impacts.clear()
	time_since_damage = 999.0
	_update_injury_state()
	health_changed.emit(health, max_health, injury_state)
	stamina_changed.emit(stamina, max_stamina)
	recovered_full.emit(method)


func apply_nourishment(health_gain: float, stamina_gain: float, source_id: String = "fruit") -> Dictionary:
	# Grounded civilian nourishment (fruit, homemade meals, hibiscus tea, juice).
	# Enforces Wilhelm's canonical lifestyle rule: zero alcohol, coffee, tobacco, drugs, or stimulants.
	var lower := source_id.to_lower()
	for banned in ["alcohol", "beer", "cerveza", "rum", "wine", "whiskey", "coffee", "espresso", "cigarette", "tobacco", "cigar", "drug", "stimulant"]:
		if lower.contains(banned):
			return {"applied": false, "reason": "prohibited_substance", "health_gained": 0.0, "stamina_gained": 0.0}
	var prev_h := health
	var prev_s := stamina
	if health_gain > 0.0:
		health = clampf(health + health_gain, 1.0, max_health)
		if health >= major_injury_passive_cap:
			_has_major_injury = false
	if stamina_gain > 0.0:
		stamina = clampf(stamina + stamina_gain, 0.0, max_stamina)
		fatigue = maxf(0.0, fatigue - stamina_gain * 0.25)
	_update_injury_state()
	health_changed.emit(health, max_health, injury_state)
	stamina_changed.emit(stamina, max_stamina)
	return {
		"applied": true,
		"health_gained": health - prev_h,
		"stamina_gained": stamina - prev_s,
	}


func consume_stamina(amount: float) -> bool:
	if amount <= 0.0:
		return true
	stamina = maxf(0.0, stamina - amount)
	fatigue = clampf(fatigue + amount * 0.08, 0.0, 100.0)
	stamina_changed.emit(stamina, max_stamina)
	return stamina > 0.5


func recover_stamina(rate: float, delta: float) -> void:
	if stamina >= max_stamina:
		return
	var fatigue_factor := clampf(1.0 - (fatigue / 250.0), 0.55, 1.0)
	if MissionManager.active_mission_id == "island_exploration":
		fatigue_factor *= 1.0 - fever*0.42 - hunger*0.14 - thirst*0.2
	stamina = minf(max_stamina, stamina + rate * fatigue_factor * delta)
	fatigue = maxf(0.0, fatigue - delta * 1.2)
	stamina_changed.emit(stamina, max_stamina)


func can_sprint() -> bool:
	return stamina > 8.0 and injury_state != InjuryState.SEVERE


func get_mobility_multiplier() -> float:
	match injury_state:
		InjuryState.SEVERE: return 0.72
		InjuryState.MODERATE: return 0.85
		InjuryState.MINOR: return 0.94
		_: return 1.0


func _update_injury_state() -> void:
	if health >= 85.0:
		injury_state = InjuryState.NONE
	elif health >= 60.0:
		injury_state = InjuryState.MINOR
	elif health >= 35.0:
		injury_state = InjuryState.MODERATE
	else:
		injury_state = InjuryState.SEVERE


func serialize() -> Dictionary:
	return {
		"health": health,
		"stamina": stamina,
		"fatigue": fatigue,
		"has_major_injury": _has_major_injury,
		"time_since_damage": time_since_damage,
		"last_impact":last_impact.duplicate(true),
		"impact_side":impact_side,
	}


func deserialize(data: Dictionary) -> void:
	health = clampf(float(data.get("health", max_health)), 1.0, max_health)
	stamina = clampf(float(data.get("stamina", max_stamina)), 0.0, max_stamina)
	fatigue = float(data.get("fatigue", 0.0))
	_has_major_injury = bool(data.get("has_major_injury", false))
	time_since_damage = maxf(0.0,float(data.get("time_since_damage", 999.0)))
	_last_impact_time=-10.0
	recent_impacts.clear()
	var saved_impact:Variant=data.get("last_impact",{})
	last_impact=saved_impact.duplicate(true) if saved_impact is Dictionary else {}
	impact_side=str(data.get("impact_side","undirected"))
	if impact_side not in ["front","rear","left","right","undirected"]: impact_side="undirected"
	_update_injury_state()
	health_changed.emit(health, max_health, injury_state)
	stamina_changed.emit(stamina, max_stamina)

# Island-only condition. Hours are simulated time, including travel and midnight.
var hunger := 0.0
var thirst := 0.0
var fever := 0.0
var warmth := 0.0
var treatment := 0.0

func reset_condition() -> void:
	hunger = 0
	thirst = 0
	fever = 0
	warmth = 0
	treatment = 0

func live_hours(hours: float, sheltered: bool, resting: bool) -> void:
	hunger = minf(1,hunger+hours/14)
	thirst = minf(1,thirst+hours/9)
	var cold := TimeWeatherManager.daylight()<0.25 or TimeWeatherManager.climate.y>0.65
	var rate := 0.25 if stamina<8 else -0.07
	if cold and not sheltered and warmth<=0: rate += 0.48
	if sheltered: rate -= 0.23
	if resting: rate -= 0.48
	if treatment>0 or warmth>0: rate -= 0.65
	fever = clampf(fever+hours*rate,0,1)
	warmth = maxf(0,warmth-hours)
	treatment = maxf(0,treatment-hours)

func finish_serving(kind: String) -> void:
	if kind=="medicine":
		treatment = 2
		return
	if kind=="sip": thirst = maxf(0,thirst-0.75)
	else: hunger = maxf(0,hunger-0.72)
	warmth = 1.25
	apply_nourishment(0,18 if kind=="sip" else 30,"hibiscus tea" if kind=="sip" else "soup")
