extends Node3D
## Contextual ambient NPC controller (shopkeepers, neighbors, security) with weighted dialogue
## cooldowns, witness/memory-driven morality reactions, and strict enforcement of the combat
## authorization rule. Essential mission NPCs remain accessible so the campaign never softlocks.

@export var npc_id: String = "npc_civilian"
@export var display_name: String = "Neighbor"
@export var ambient_pool_id: String = "civilian_greetings"
@export var interaction_verb: String = "Greet"
@export var is_essential_mission_npc: bool = false

var rig: Node3D = null
var community_delivery: Node
var last_stance: String = "neutral"
var last_service_refused: bool = false
var civic_brain: Node


var _wait_time := 0.0
var body: ResidentBody
var _distance_hidden := false

class ResidentBody extends StaticBody3D:
	var is_sparring_target := false
	var health: float:
		get: return 100.0 - get_parent().injury

	func receive_combat_hit(amount: float, _force: float, direction: Vector3, _subdue: bool) -> bool:
		var before := health
		get_parent().take_impact(global_position - direction, amount)
		return health < before

	func vehicle_impact(speed: float) -> void:
		var resident = get_parent()
		var world = resident.get_parent()
		if speed < 15.0 or resident.is_essential_mission_npc or not resident.is_visible_in_tree():
			return
		if not world.has_method("dispatch_aid") or CinematicDirector.is_playing or CinematicDirector.is_previewing():
			return
		resident.injury = 100.0
		GameState.set_flag("lost_" + resident.npc_id, true)
		world.dispatch_aid(global_position)
		resident.hide()
		set_deferred("collision_layer", 0)



func _ready() -> void:
	# Keep greetings reachable while people occupy their own space.
	body = ResidentBody.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.26
	capsule.height = 1.65
	collider.shape = capsule
	collider.position.y = 0.84
	body.add_child(collider)
	add_child(body)


func observe_wait(delta: float) -> void:
	if not npc_id.begins_with("npc_neighbor_") or not DialogueManager.quirks.get("long_wait", false):
		return
	if _wait_time < 20.0 and _wait_time + delta >= 20.0:
		var key := "long_wait_" + npc_id
		GameState.set_flag(key, mini(2, int(GameState.get_flag(key, 0)) + 1))
	_wait_time = minf(20.0, _wait_time + delta)


func can_interact() -> bool:
	if is_instance_valid(civic_brain) and not civic_brain.greeting_available(self):
		return false
	if (npc_id == "npc_dona_rosa" or ambient_pool_id.begins_with("city_")) and AudioManager.is_voice_playing():
		return false
	return is_visible_in_tree() and not busy and alarm <= 0 and GameState.player_mode == GameState.PlayerMode.ON_FOOT


func get_interaction_prompt() -> String:
	var stance := MoralityManager.get_npc_stance(npc_id)
	if stance == "avoidant" and not is_essential_mission_npc:
		return "[E] Speak to %s (Guarded)" % display_name
	if offers_practice():
		return "[E] Greet   [B] Practice timing"
	return "[E] %s %s" % [interaction_verb, display_name]


func offers_practice() -> bool:
	return npc_id == "npc_neighbor_01" and MoralityManager.get_npc_stance(npc_id) in ["neutral", "warm"]


func interact(player: Node3D) -> void:
	if not can_interact(): return
	if is_instance_valid(civic_brain) and civic_brain.social_pair.has(self):
		civic_brain.end_social()
	_greeting = 6.0
	# Face Wilhelm courteously (or turn cautiously if avoidant)
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	if to_p.length() > 0.1 and rig:
		rig.rotation.y = atan2(to_p.x, to_p.z) + PI
		rig.call("play_animation", "Converse")

	last_stance = MoralityManager.get_npc_stance(npc_id)
	last_service_refused = MoralityManager.can_npc_refuse_optional_service(npc_id, is_essential_mission_npc)
	var hud := get_tree().root.find_child("HUD", true, false)

	if npc_id == "npc_tomas" and is_instance_valid(community_delivery) and community_delivery.request(player):
		return

	# High regression witnessed/heard by this NPC -> guarded or refusal of optional service
	if last_service_refused:
		if hud and hud.has_method("show_ambient_exchange"):
			hud.call(
				"show_ambient_exchange",
				"%s: I've heard what happened, Wilhelm. I'm not looking for trouble—please move along." % display_name,
				"I understand. I'll leave you in peace."
			)
		return

	if last_stance == "guarded":
		if hud and hud.has_method("show_ambient_exchange"):
			hud.call(
				"show_ambient_exchange",
				"%s: Folks on Calle de las Palmas are uneasy lately, Wilhelm. Keep things quiet, alright?" % display_name,
				"Fair enough. I don't want to make anyone uneasy."
			)
		return

	# Vertical Slice: Doña Rosa's produce assistance & wicker fruit basket handover
	if npc_id == "npc_dona_rosa":
		GameState.set_flag("talked_to_dona_rosa", true)
		if not MoralityManager.has_processed_event("favor_dona_rosa_produce_01"):
			GameState.set_flag("dona_rosa_produce_requested", true)
			if hud and hud.has_method("show_ambient_exchange"):
				hud.call(
					"show_ambient_exchange",
					"Doña Rosa: Wilhelm! If you have a moment, that heavy mango crate beside my stand is too much for my back this morning.",
					"Of course, Doña Rosa—let me lift it onto the counter for you."
				)
			return
		elif GameState.pending_rewards.has("reward_wicker_fruit_basket"):
			if hud and hud.has_method("show_ambient_exchange"):
				hud.call(
					"show_ambient_exchange",
					"Doña Rosa: Don't forget the wicker fruit basket I set on the counter for you—fresh mangoes, guavas, and bananas.",
					"Thank you kindly, Doña Rosa. I'll pick it up right now."
				)
			return
		elif last_stance == "warm":
			if hud and hud.has_method("show_ambient_exchange"):
				hud.call(
					"show_ambient_exchange",
					"Doña Rosa: Thank you again for helping with the crates, Wilhelm. I've been telling my brother's delivery drivers about your workshop with Mateo.",
					"That means a great deal to both of us, Doña Rosa."
				)
			return

	if is_instance_valid(civic_brain) and civic_brain.contextual_greeting(self,player):
		return
	var ex := DialogueManager.neighbor_aside(npc_id, Time.get_ticks_msec() / 1000.0)
	if ex.is_empty():
		ex = DialogueManager.pick_ambient_exchange(ambient_pool_id, npc_id)
	if not ex.is_empty() and hud and hud.has_method("show_ambient_exchange"):
		hud.call("show_ambient_exchange", "%s: %s" % [display_name, str(ex["npc_line"])], str(ex["wilhelm_reply"]), self, player, ex)
		_greeting = 9
		if npc_id == "npc_tomas" and not GameState.get_flag("talked_to_tomas",false):
			GameState.set_flag("talked_to_tomas", true)
			GameState.adjust_relationship("community", 2)
	elif hud and hud.has_method("show_ambient_exchange"):
		if last_stance == "warm":
			hud.call("show_ambient_exchange", "%s: Good to see you, Wilhelm. The neighborhood feels steadier with you back." % display_name, "Thank you—I appreciate that.")
		else:
			hud.call("show_ambient_exchange", "%s: Enjoy the breeze today, Wilhelm." % display_name, "Thank you—you too.")


func attempt_offensive_combat() -> bool:
	# Hard canonical rule: NPCs cannot initiate offensive combat before player authorization.
	return GameState.can_npc_initiate_combat()


# Local work routes stay close to mission contacts. Stop simulation in cutscenes.
var chat_with: Node3D
var pastime := ""
var phase := 0.0
var walker: Node3D
var home: Vector3
var route := Vector3.ZERO
var activity := "Idle"
var injury := 0.0
var down := 0.0
var impulse := Vector3.ZERO

func take_impact(origin: Vector3, amount: float) -> void:
	if not is_visible_in_tree() or not GameState.combat_authorized or is_essential_mission_npc or amount<=0 or not rig or busy: return
	hear_danger(origin,32)
	injury = minf(100,injury+amount)
	down = 3.8 if injury>=55 else 0.46
	var away := global_position-origin
	away.y = 0
	impulse = away.normalized()*minf(6,amount/10)
	_act("Idle")
	rig.set_seated(false)
	rig.set_expression("fear")
	preload("res://scripts/world/impact_effects.gd").burst(get_parent(),global_position+Vector3.UP*1.15,true)

var alarm := 0.0
var danger := Vector3.ZERO
var _rest := 0.0
var _returning := false
var _look := 0.0
var _greeting := 0.0

func start_day(actor: Node3D, offset: Vector3) -> void:
	walker = actor
	home = global_position
	route = offset
	_rest = 1.0 + float(npc_id.hash() % 50) / 10.0
	_look = _rest * 0.04
	GameState.state_restored.connect(_reset_day)
	if pastime not in ["","cycle","local"]:
		_dress()

func _reset_day() -> void:
	if not is_inside_tree(): return
	global_position = home
	alarm = 0.0
	_greeting = 0
	_returning = false
	_rest = 2.0
	_act("Idle")

func _act(next: String) -> void:
	if rig and not pastime.is_empty():
		var seated := pastime == "bench" and global_position.distance_to(home) < 0.25 and next in ["Idle","OpenPalmExplain","Converse"] and alarm <= 0
		rig.set_seated(seated)
		if seated: rig.rotation.y = 0
		if rig.field_pose:
			var stretch := pastime == "exercise" and next == "Idle" and alarm <= 0 and not TimeWeatherManager.is_wet_weather()
			rig.field_pose.crouch = (0.5+0.5*sin(phase*3.1)) if stretch else 0.0
			rig.field_pose.gesture = "reach" if stretch else ""
			rig.field_pose.amount = 1.0-rig.field_pose.crouch if stretch else 0.0
			if pastime == "cycle":
				rig.field_pose.cycling = true
				rig.field_pose.pedal = phase
				next = "Idle"
	if activity != next:
		activity = next
		if rig:
			rig.play_animation(next)

func hear_danger(source: Vector3, reach: float) -> void:
	if global_position.distance_to(source) <= reach and is_visible_in_tree():
		if alarm<=0 and rig:
			rig.set_gaze_target(null)
			rig.set_expression("fear")
			rig.set_speaking(false)
		danger = source
		alarm = 4.0 + float(npc_id.hash() % 4)
		_returning = true
		_rest = 0
		_greeting = 0

func _clear_path(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1|4|8|16)).is_empty()

func _physics_process(delta: float) -> void:
	if busy or not is_instance_valid(walker) or not is_visible_in_tree() or GameState.player_mode not in [GameState.PlayerMode.ON_FOOT,GameState.PlayerMode.IN_VEHICLE]:
		return
	if pastime != "cycle": phase += delta
	var near := walker.global_position - global_position
	if rig and not is_essential_mission_npc:
		# Hide the complete outfit together. Preserve explicit story visibility.
		var distance_sq := near.length_squared()
		if _distance_hidden and distance_sq <= 57.0 * 57.0:
			_distance_hidden = false
			rig.show()
			rig.process_mode = Node.PROCESS_MODE_INHERIT
		elif rig.visible and distance_sq > 65.0 * 65.0 and rig.process_mode == Node.PROCESS_MODE_INHERIT:
			_distance_hidden = true
			rig.hide()
			rig.process_mode = Node.PROCESS_MODE_DISABLED
	if _distance_hidden:
		return
	if near.length_squared() > 6400 and alarm <= 0:
		return
	_look -= delta
	_greeting = maxf(0,_greeting-delta)
	if _look <= 0:
		_look = 0.28
		if walker.get_meta("armed",false) and near.length() < 12.0 and _clear_path(global_position+Vector3.UP*1.4, walker.global_position+Vector3.UP*1.4):
			hear_danger(walker.global_position,12.0)
	if down>0:
		down = maxf(0,down-delta)
		var severe := injury>=55
		var t := minf(down,(3.8 if severe else 0.46)-down)
		rig.field_pose.collapse = (1.0 if severe else 0.17)*smoothstep(0,0.58 if severe else 0.15,t)
		var start := position+Vector3.UP*0.8
		if _clear_path(start,start+impulse*delta): position += impulse*delta
		impulse *= exp(-5*delta)
		if get_parent().has_method("_ground"): position = get_parent()._ground(Vector2(position.x,position.z))
		return
	injury = maxf(0,injury-delta*2)
	if alarm>0 and alarm<=delta and rig: rig.set_expression("concern")
	alarm = maxf(0,alarm-delta)
	var fleeing := alarm > 0
	if is_instance_valid(civic_brain) and civic_brain.tick_actor(self,delta):
		return
	if pastime not in ["","cycle","local"]:
		_plan_day()
		if not fleeing and schedule!="" and _greeting<=0:
			_follow_day(delta)
			return
	if pastime=="local" and not fleeing and _greeting<=0 and near.length()>3.2:
		var h := TimeWeatherManager.time_of_day_hours
		var meal := "breakfast" if h>=7 and h<8 else ("lunch" if h>=12 and h<13 else ("dinner" if h>=18 and h<19 else ""))
		if meal=="": eaten = ""
		elif meal!=eaten:
			rig.get_node("Gestures").start("sip" if meal=="breakfast" else "bite")
			eaten = meal
		if rig.get_node("Gestures").timer>0:
			if activity!="Idle": _act("Idle")
			return
	if not fleeing and is_instance_valid(chat_with) and _greeting <= 0:
		var offset := chat_with.global_position - global_position
		rig.rotation.y = atan2(-offset.x,-offset.z)
		_act("Converse")
		return
	if not fleeing and (_greeting > 0 or near.length() < 3.2):
		if rig and near.length() > 0.2:
			rig.rotation.y = atan2(-near.x,-near.z)
		_act("Converse")
		return
	_rest = maxf(0,_rest-delta)
	var hour := TimeWeatherManager.time_of_day_hours
	var closed := hour < 6 or hour >= 20 or TimeWeatherManager.is_wet_weather()
	if closed:
		_returning = true
	if not fleeing and _rest > 0:
		_act("OpenPalmExplain" if not closed and route.length() < 2 else "Idle")
		return
	var goal := home if _returning else home+route
	if fleeing:
		var away := global_position - danger
		away.y = 0
		var run := away.normalized() if away.length()>0.01 else Vector3.RIGHT
		for angle in [0,0.8,-0.8,1.5,-1.5]:
			var candidate := run.rotated(Vector3.UP,angle)
			var eye := global_position+Vector3.UP*0.75
			if _clear_path(eye,eye+candidate*0.95):
				goal = global_position+candidate*2
				break
	goal.y = global_position.y
	var direction := global_position.direction_to(goal)
	if global_position.distance_to(goal) < 0.14 or not _clear_path(global_position+Vector3.UP*0.75,global_position+Vector3.UP*0.75+direction*0.55):
		_act("Idle")
		if not fleeing:
			_returning = not _returning
			_rest = 3.0 + float(npc_id.hash()%6)
		return
	if rig:
		rig.rotation.y = atan2(-direction.x,-direction.z)
	var jog := pastime == "cycle" or fleeing or (hour < 9 and route.length() > 2)
	_act("Jog" if jog else "Walk")
	global_position = global_position.move_toward(goal,delta*(4.35 if fleeing else (3.0 if jog else 1.15)))
	if pastime == "cycle": phase += delta*6
	if not pastime.is_empty() and get_parent().has_method("_ground"):
		global_position.y = get_parent()._ground(Vector2(global_position.x,global_position.z)).y

var busy := false
var schedule := ""
var umbrella: Node3D
var bag: Node3D
var broom: Node3D
var destination: Vector2
var eaten := ""
const Decor = preload("res://scripts/world/station_outdoors.gd")

func _dress() -> void:
	umbrella = Decor.part(rig,Vector3(0,1.99,0),Vector3(1.5,0.28,1.5),Color("#3c657e"),true)
	Decor.part(umbrella,Vector3(0.16,-2,-0.15),Vector3(0.018,5,0.018),Color("#594339"))
	bag = Decor.part(rig,Vector3(0.36,0.73,-0.02),Vector3(0.23,0.31,0.23),Color("#c1955d"))
	broom = Decor.part(rig,Vector3(0.28,0.71,-0.34),Vector3(0.032,1.32,0.032),Color("#945837"))
	Decor.part(broom,Vector3(0,-0.47,0),Vector3(10,0.13,3),Color("#bca46a"))
	for prop in [umbrella,bag,broom]: prop.hide()

func _plan_day() -> void:
	var h := TimeWeatherManager.time_of_day_hours
	var wet := TimeWeatherManager.climate.y
	rig.field_pose.stoop = 0.07*TimeWeatherManager.climate.z if not get_parent().under_cover(position) else 0.0
	umbrella.visible = wet>0.18 and alarm<=0 and not get_parent().under_cover(position)
	bag.visible = pastime=="walk" and h>=9 and h<17 and wet<0.2 and alarm<=0
	broom.visible = pastime=="stall" and h>=6 and h<9 and alarm<=0
	broom.rotation.z = sin(phase*3)*0.34
	schedule = ""
	destination = Vector2(home.x,home.z)
	if alarm>0: return
	var meal := "breakfast" if h>=7 and h<8 else ("lunch" if h>=12 and h<13 else ("dinner" if h>=18 and h<19 else ""))
	if meal=="": eaten = ""
	if wet>0.65 or meal!="" or (pastime=="walk" and h>=21 and h<23):
		schedule = "shelter" if meal=="" else meal
		destination = Vector2({"bench":3.8,"walk":5.0,"exercise":6.6,"stall":7.3}[pastime],93.85)
	elif h<6 or h>=20: schedule = "home"
	elif pastime=="bench" and h>=15 and h<17: schedule = "lounge"
	elif broom.visible: schedule = "sweep"
	elif TimeWeatherManager.climate.z>0.72: schedule = "shelter"
	if schedule=="" and rig.field_pose.gesture in ["collar","watch","wipe","yawn","work"]:
		rig.field_pose.gesture = ""
		rig.field_pose.amount = 0

func _follow_day(delta: float) -> void:
	var goal: Vector3 = get_parent()._ground(destination)
	if position.distance_to(goal)>0.15:
		var v := position.direction_to(goal)
		if _clear_path(position+Vector3.UP*0.75,position+Vector3.UP*0.75+v*0.36):
			rig.rotation.y = atan2(-v.x,-v.z)
			_act("Walk")
			position = position.move_toward(goal,delta*1.35)
			return
		_act("Idle")
		return
	_act("Idle")
	var g = rig.get_node("Gestures")
	if schedule in ["breakfast","lunch","dinner"] and eaten!=schedule:
		g.start("sip" if schedule=="breakfast" else "bite")
		eaten = schedule
	if g.timer>0: return
	var pose = rig.field_pose
	pose.crouch = 0
	pose.gesture = {"home":"yawn","lounge":"wipe","sweep":"work","shelter":"collar"}.get(schedule,"watch")
	pose.amount = 0.9 if schedule in ["sweep","shelter"] else maxf(0,sin(phase*0.65))**4
