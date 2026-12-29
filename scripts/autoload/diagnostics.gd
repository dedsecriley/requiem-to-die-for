extends CanvasLayer
## Developer-only toggleable (F3) Physics & Performance Diagnostics panel.
## Hidden in normal gameplay. Displays locomotion, surface, vehicle, health, stamina, and physics telemetry.

var _panel: PanelContainer
var _label: Label
var enabled: bool = false


func _ready() -> void:
	layer = 100
	_panel = PanelContainer.new()
	_panel.position = Vector2(12, 12)
	_panel.visible = false
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_panel.add_child(margin)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 12)
	margin.add_child(_label)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_diagnostics"):
		enabled = not enabled
		_panel.visible = enabled


func _process(_delta: float) -> void:
	if not enabled:
		return

	var fps := Engine.get_frames_per_second()
	var phys_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var active_bodies := int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))

	var player := get_tree().root.find_child("WilhelmPlayer", true, false)
	var car := get_tree().root.find_child("MateoSedan1974", true, false)

	var p_line := "Player: n/a"
	if player:
		var pos: Vector3 = player.global_position
		var vel: Vector3 = player.velocity
		p_line = "Player: (%.1f, %.1f, %.1f) | Vel: %.2f m/s | State: %s | Floor: %s | Surface: %s" % [
			pos.x, pos.y, pos.z, vel.length(),
			player.call("get_locomotion_state_name") if player.has_method("get_locomotion_state_name") else "?",
			str(player.is_on_floor()),
			str(player.get("current_surface")),
		]

	var v_line := "Vehicle: n/a"
	if car:
		v_line = "Sedan: %.1f km/h | Gear: %s | Wheels: %d/4 | Surf: %s | Dmg: %.0f%%" % [
			car.call("get_speed_kmh") if car.has_method("get_speed_kmh") else 0.0,
			str(car.get("current_gear")),
			car.call("get_grounded_wheel_count") if car.has_method("get_grounded_wheel_count") else 0,
			str(car.get("current_surface")),
			float(car.get("damage_pct")),
		]

	_label.text = (
		"Requiem to Die For — Physics & Sandbox Diagnostics (F3)\n"
		+ "FPS: %d | Physics: %.2f ms | Draws: %d | Active 3D Bodies: %d | Mem: %.1f MB\n" % [fps, phys_ms, draw_calls, active_bodies, mem_mb]
		+ p_line + "\n"
		+ v_line + "\n"
		+ "Health: %.1f/100 (Regen in %.1fs) | Stamina: %.1f/100 | Clock: %s (%s)\n" % [
			HealthSystem.health,
			maxf(0.0, HealthSystem.regen_delay_sec - HealthSystem.time_since_damage),
			HealthSystem.stamina,
			TimeWeatherManager.get_formatted_clock(),
			TimeWeatherManager.get_weather_name(),
		]
		+ "Mission: %s | Phase: %d | Combat Authorized: %s\n" % [
			MissionManager.active_mission_id,
			MissionManager.current_phase,
			str(GameState.combat_authorized),
		]
		+ _format_morality_line()
	)


func _format_morality_line() -> String:
	var mods := MoralityManager.get_combat_modifiers()
	return "War Within | Humanity: %d (T%d) | Regression: %d (T%d) | Events: %d | Handling: +%.0f%% | Reload: +%.0f%% | Rewards: %d/%d" % [
		MoralityManager.get_humanity(),
		MoralityManager.get_humanity_tier(),
		MoralityManager.get_regression(),
		MoralityManager.get_regression_tier(),
		MoralityManager.get_processed_event_count(),
		float(mods.get("weapon_handling_speed_bonus", 0.0)) * 100.0,
		float(mods.get("reload_speed_bonus", 0.0)) * 100.0,
		GameState.claimed_rewards.size(),
		GameState.pending_rewards.size() + GameState.claimed_rewards.size(),
	]
