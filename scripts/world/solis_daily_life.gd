extends Node
## Post-Chapter-I Free Roam daily survival needs & provisions for Puerto Solís.
## Never clutters the live HUD — managed cleanly via the Pause Menu's Field Kit tab
## (and optional 5/6/7 shortcuts). Inactive during Chapter I story missions & cinematics.

var root_ctrl: Node
var mission_world: Node3D
var hud: CanvasLayer
var supplies := {"bite": 3, "sip": 3, "medicine": 1}
var serving: Node = null
var _haze: ColorRect = null
var _last_hour := 0.0
var _cough_in := 12.0


func setup(controller: Node, world: Node3D, hud_node: CanvasLayer) -> void:
	name = "SolisDailyLife"
	root_ctrl = controller
	mission_world = world
	hud = hud_node


func _ready() -> void:
	_last_hour = TimeWeatherManager.time_of_day_hours
	if is_instance_valid(mission_world) and mission_world.get("wilhelm_rig"):
		var rig: Node = mission_world.get("wilhelm_rig")
		if not rig.has_node("Gestures"):
			var g := preload("res://scripts/character/daily_gestures.gd").new()
			g.name = "Gestures"
			rig.add_child(g)
			serving = g
		else:
			serving = rig.get_node("Gestures")
	if is_instance_valid(hud):
		_haze = ColorRect.new()
		_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sh := Shader.new()
		sh.code = "shader_type canvas_item; uniform float heat; void fragment(){ COLOR=vec4(0.9,0.34,0.15,heat*smoothstep(0.28,0.72,length(UV-0.5))); }"
		_haze.material = ShaderMaterial.new()
		_haze.material.shader = sh
		_haze.visible = false
		hud.add_child(_haze)


func is_free_roam() -> bool:
	if not is_instance_valid(root_ctrl):
		return false
	if root_ctrl.has_method("is_free_roam_active"):
		return bool(root_ctrl.call("is_free_roam_active"))
	return str(root_ctrl.get("stage")) == "complete" and not CinematicDirector.is_playing and GameState.player_mode in [GameState.PlayerMode.ON_FOOT, GameState.PlayerMode.IN_VEHICLE]


func consume_from_menu(kind: String) -> String:
	if not is_free_roam():
		return "Provisions are available during post-Chapter-I Free Roam."
	if int(supplies.get(kind, 0)) <= 0:
		return "Out of stock — visit Café Solís counter to resupply."
	supplies[kind] -= 1
	match kind:
		"bite":
			HealthSystem.hunger = maxf(0.0, HealthSystem.hunger - 0.45)
			HealthSystem.recover_stamina(25.0, 1.0)
			return "Ate a warm meal. Hunger eased."
		"sip":
			HealthSystem.thirst = maxf(0.0, HealthSystem.thirst - 0.50)
			HealthSystem.warmth = minf(1.0, HealthSystem.warmth + 0.35)
			return "Drank hibiscus tea. Hydrated and warmed."
		"medicine":
			HealthSystem.fever = maxf(0.0, HealthSystem.fever - 0.65)
			HealthSystem.health = minf(HealthSystem.max_health, HealthSystem.health + 18.0)
			return "Took cold remedy. Fever subsiding."
	return ""


func serve(kind: String) -> void:
	if not is_free_roam() or not is_instance_valid(mission_world):
		return
	var player: CharacterBody3D = mission_world.get("player")
	if not is_instance_valid(player) or player.velocity.length() > 1.5:
		return
	if int(supplies.get(kind, 0)) <= 0:
		if is_instance_valid(hud) and hud.has_method("show_morality_notification"):
			hud.show_morality_notification("Visit Café Solís counter to resupply.")
		return
	supplies[kind] -= 1
	if is_instance_valid(serving) and serving.has_method("start"):
		serving.call("start", kind)
	else:
		consume_from_menu(kind)


func _under_cover(pos: Vector3) -> bool:
	if pos.y > 100.0:
		return true
	if pos.x > 16.0 and pos.x < 34.0 and pos.z > 20.0 and pos.z < 36.0:
		return true
	if pos.x > 20.0 and pos.x < 36.0 and pos.z > 48.0 and pos.z < 64.0:
		return true
	if pos.x > 10.0 and pos.x < 28.0 and pos.z > 134.0 and pos.z < 156.0:
		return true
	return false


func _process(delta: float) -> void:
	var clock := TimeWeatherManager
	var hours := fposmod(clock.time_of_day_hours - _last_hour, 24.0)
	_last_hour = clock.time_of_day_hours
	if not is_free_roam() or not is_instance_valid(mission_world):
		if _haze:
			_haze.visible = false
		return
	var player: CharacterBody3D = mission_world.get("player")
	if not is_instance_valid(player):
		return
	var seated: bool = player.get("_active_anchor") != null
	var driving: bool = is_instance_valid(player.get("active_vehicle"))
	var cover := _under_cover(player.global_position) or driving
	HealthSystem.live_hours(hours, cover, seated)
	# Auto-resupply near Café Solís counter
	if not driving and player.global_position.distance_to(Vector3(24.0, 0.0, 56.0)) < 5.5 and supplies.values().min() == 0:
		supplies = {"bite": 3, "sip": 3, "medicine": 1}
		if is_instance_valid(hud):
			hud.show_morality_notification("Restocked provisions at Café Solís.")
	if _haze:
		_haze.visible = AccessibilityManager.screen_distortion_enabled and not AccessibilityManager.reduced_motion and HealthSystem.fever > 0.55
		_haze.material.set_shader_parameter("heat", smoothstep(0.6, 1.0, HealthSystem.fever) * 0.24)
	if HealthSystem.fever > 0.52 and is_instance_valid(serving) and float(serving.get("timer")) <= 0.0:
		_cough_in -= delta
		if _cough_in <= 0.0:
			_cough_in = 16.0
			serving.call("start", "cough")
