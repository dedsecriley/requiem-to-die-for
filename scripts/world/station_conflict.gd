extends Node
## A local encounter owns its participants only until dispersal.
var world
var hero
var rival
var other
var enabled := false
var stage := ""
var remaining := 0.0
var stamina_cost := {"light":10,"heavy":24,"shove":14,"dodge":16}
var action := ""
var windup := 0.0
var duration := 0.0
var hit := false
var guard := false
var stagger := 0.0
var hitstop := 0.0
var balance := 100
var fatigue := 0.0
var panel := Label.new()
var message := ""
var turns := 0

func _ready() -> void:
	world = get_parent()
	hero = world.player
	rival = world.get_node("raul")
	other = world.get_node("luz")
	vendor = world.get_node("rosa_vendor")
	loot = preload("res://scripts/world/station_outdoors.gd").part(rival.rig,Vector3(0.34,0.8,-0.18),Vector3(0.18,0.18,0.18),Color("#eea340"),true)
	loot.hide()
	world.hud.add_child(panel)
	panel.position = Vector2(24,226)
	panel.add_theme_constant_override("outline_size",4)
	GameState.mode_changed.connect(_mode)

func _mode(mode: int) -> void:
	if enabled and mode!=GameState.PlayerMode.ON_FOOT: enable(false)

func enable(on: bool) -> void:
	if on and (world.serving.timer>0 or world.get_node("Practice").active or hero._active_anchor or not world.get_node("Practice").available()): return
	if enabled: finish()
	enabled = on
	GameState.combat_authorized = on
	panel.visible = on
	if on: message = "Street encounters on  ·  I to leave"

func set_stage(next: String, seconds: float, text: String) -> void:
	stage = next
	remaining = seconds
	message = text

func take(npc) -> void:
	npc.busy = true
	npc.alarm = 0
	npc.rig.get_node("Gestures").cancel()
	npc._act("Idle")
	npc.umbrella.hide()
	npc.bag.hide()

func argument() -> void:
	if not enabled or stage!="": return
	take(rival)
	take(other)
	turns = 0
	set_stage("argument",2.5,"Luz · That was my place in line!")

func face(actor, target) -> void:
	var v: Vector3 = actor.position-target.position
	actor.rig.rotation.y = atan2(v.x,v.z)

func approach(npc, point: Vector3, delta: float, speed := 2.2) -> void:
	var v: Vector3 = point-npc.position
	v.y = 0
	if v.length()<0.05: return
	var step := v.limit_length(delta*speed)
	var start: Vector3 = npc.position+Vector3.UP*0.8
	if not npc._clear_path(start,start+step+v.normalized()*0.3): return
	npc.position = world._ground(world._xz(npc.position+step))
	npc._act("Jog" if speed>3 else "Walk")
	npc.rig.rotation.y = atan2(-v.x,-v.z)

func warn() -> void:
	for node in world.get_children():
		if node.has_method("hear_danger") and node!=rival and node!=other and node!=world.get_node("rosa_vendor"):
			node.hear_danger(rival.position,16)
	world.hud.show_morality_notification("Mar · Enough! Someone get help!")

func fight() -> void:
	if not enabled: return
	take(rival)
	other.rig.field_pose.collapse = 0
	other.rig.field_pose.amount = 0
	other.busy = false
	other.rig.field_pose.gesture = ""
	other.hear_danger(rival.position,15)
	warn()
	balance = 100
	set_stage("fight",1.25,"Raúl  ·  LMB light   RMB heavy   G shove   Z guard   X dodge")

func finish() -> void:
	stolen = 0
	vendor.busy = false
	vendor._returning = true
	vendor._act("Idle")
	loot.hide()
	next_roll = randf_range(32,70)
	for actor in [rival,other,hero]:
		if actor!=hero and not actor.busy: continue
		var pose = actor.rig.field_pose
		pose.collapse = 0
		pose.gesture = ""
		pose.swing = 0
		pose.amount = 0
		if actor!=hero:
			actor.busy = false
			actor._returning = true
			actor._act("Idle")
	hero.street_step = Vector3.ZERO
	hero.street_lock = 0
	hero.exerting = false
	action = ""
	windup = 0
	guard = false
	stagger = 0
	hitstop = 0
	set_stage("",0,"Street encounters on  ·  I to leave")

func attack(move: String) -> void:
	if not enabled or stage!="fight" or windup>0 or hero.street_lock>0 or hitstop>0 or HealthSystem.stamina<stamina_cost[move]: return
	HealthSystem.consume_stamina(stamina_cost[move])
	action = move
	duration = {"light":0.36,"heavy":0.76,"shove":0.49,"dodge":0.38}[move]
	windup = duration
	hit = false
	face(hero,rival)
	if move=="dodge": hero.street_step = hero.rig.global_basis.z*5

func pose_hit(actor, gesture: String, progress: float) -> void:
	var pose = actor.rig.field_pose
	pose.gesture = gesture
	pose.amount = sin(PI*clampf(progress,0,1))
	pose.swing = smoothstep(0.15,0.5,progress)

func contact() -> bool:
	var a: Vector3 = hero.position+Vector3.UP
	var b: Vector3 = rival.position+Vector3.UP
	return a.distance_to(b)<1.85 and rival._clear_path(a,b)

func resolve() -> void:
	if not contact() or -hero.rig.global_basis.z.dot(hero.position.direction_to(rival.position))<0.45: return
	balance -= int({"light":19,"heavy":42,"shove":12}[action])
	stagger = 0.68 if action!="light" else 0.27
	hitstop = 0.065
	hero.street_lock = hitstop
	AudioManager.play_sfx("res://assets/audio/sfx/wood_door_close.wav",true,-12)
	preload("res://scripts/world/impact_effects.gd").burst(world,rival.position+Vector3.UP*1.28,action=="heavy")
	if action=="shove": approach(rival,rival.position+hero.position.direction_to(rival.position),0.35)
	if balance<=0:
		return_goods()
		hero.exerting = false
		set_stage("down",3.4,"Raúl is down. Step back.")
		fatigue = 20

func step_fight(delta: float) -> void:
	if hero.position.distance_to(rival.position)>14:
		finish()
		return
	if hitstop>0:
		hitstop -= delta
		return
	var pose = hero.rig.field_pose
	guard = Input.is_physical_key_pressed(KEY_Z) and windup<=0 and HealthSystem.stamina>=6 and hero.street_lock<=0
	hero.exerting = guard or windup>0
	if guard:
		HealthSystem.consume_stamina(3*delta)
		face(hero,rival)
	if windup>0:
		windup = maxf(0,windup-delta)
		var u := 1-windup/duration
		pose_hit(hero,{"shove":"push","dodge":"guard"}.get(action,"strike"),u)
		if u>=0.5 and not hit and action!="dodge":
			hit = true
			resolve()
		if windup<=0: hero.street_step = Vector3.ZERO
	else:
		pose.gesture = "guard" if guard else ""
		pose.amount = 1 if guard else 0
	if stage!="fight": return
	if stagger>0:
		stagger -= delta
		rival.rig.field_pose.collapse = 0.135*clampf(stagger*5,0,1)
		return
	rival.rig.field_pose.collapse = 0
	face(rival,hero)
	if not contact():
		approach(rival,hero.position,delta)
		remaining = maxf(remaining,0.55)
		return
	rival._act("Idle")
	pose_hit(rival,"strike",0.5-remaining/1.1)
	if remaining<=0:
		remaining = 1.65
		rival.rig.field_pose.amount = 0
		if action=="dodge" and windup>0: return
		if guard: HealthSystem.consume_stamina(12)
		else:
			HealthSystem.apply_damage(7,"brawl",rival.position.direction_to(hero.position))
			hero.street_lock = 0.23
			fatigue = 20
			AudioManager.play_sfx("res://assets/audio/sfx/startled_gasp.wav",false,-10)
			if HealthSystem.health<=15: finish()

func _unhandled_input(e: InputEvent) -> void:
	if not world.get_node("Practice").available(): return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_I: enable(not enabled)
			KEY_1: if OS.is_debug_build(): argument()
			KEY_2: if OS.is_debug_build(): incident("demand")
			KEY_3: if OS.is_debug_build(): incident("pocket")
			KEY_4: if OS.is_debug_build(): incident("stall")
			KEY_P: comply()
			KEY_G: attack("shove")
			KEY_X: attack("dodge")
	if enabled and e is InputEventMouseButton and e.pressed and e.button_index in [1,2]:
		if stage in ["argument","push","brawl","demand","chase"] and hero.position.distance_to(rival.position)<3: fight()
		attack("light" if e.button_index==1 else "heavy")

func _physics_process(delta: float) -> void:
	if fatigue>0:
		if fmod(fatigue,5)<delta and not hero._active_anchor:
			AudioManager.play_sfx("res://assets/audio/sfx/field_breathing.wav",false,-22)
		fatigue = maxf(0,fatigue-delta*(5 if hero._active_anchor else 1))
		hero.wear = fatigue/20
	if not enabled: return
	if hero._active_anchor:
		enable(false)
		return
	panel.visible = world.get_node("Practice").available()
	panel.text = "₡%d   ·   %s" % [wallet,message]
	remaining -= delta
	if stage=="":
		roll(delta)
	elif stage in ["demand","pocket","stall","chase"]:
		step_crime(delta)
	elif stage=="fight":
		step_fight(delta)
	elif stage=="down":
		hero.rig.field_pose.amount = 0
		rival.rig.field_pose.collapse = smoothstep(0,0.8,minf(3.4-remaining,remaining))
		if remaining<=0: finish()
	elif stage in ["argument","push","brawl"]:
		face(other,rival)
		face(rival,other)
		if rival.position.distance_to(other.position)>1.4:
			approach(rival,other.position,delta)
			if remaining < -6: finish()
			return
		rival._act("Idle")
		if stage=="argument":
			if remaining<=0:
				warn()
				set_stage("push",1.1,"Raúl · Back off!")
		else:
			var attacker = rival if turns%2==0 else other
			pose_hit(attacker,"push" if stage=="push" else "strike",1-remaining/1.1)
			var target = other if attacker==rival else rival
			target.rig.field_pose.collapse = 0.14*maxf(0,1-absf(remaining-0.43)*5)
			if remaining<=0.55 and remaining+delta>0.55:
				AudioManager.play_sfx("res://assets/audio/sfx/wood_door_close.wav",true,-15)
				if stage=="push": approach(target,target.position+attacker.position.direction_to(target.position)*0.33,0.13)
			if remaining<=0:
				turns += 1
				if turns>=5: finish()
				else: set_stage("brawl",1.1,"Mar · Stop fighting!  ·  Approach and click to intervene")

var vendor
var wallet := 40
var stolen := 0
var loot: MeshInstance3D
var next_roll := 12.0
var escape := Vector3.ZERO

func risk() -> float:
	var busy := 0
	for resident in [other,vendor,world.get_node("ines"),world.get_node("mario")]:
		if resident.position.distance_to(hero.position)<6: busy += 1
	var illumination := TimeWeatherManager.daylight()
	for lamp in world.lamps:
		var flat: float = world._xz(lamp.position).distance_to(world._xz(hero.position))
		illumination = maxf(illumination,(1-smoothstep(2,8,flat))*lamp.light_energy/3.4)
	return (1-illumination)*pow(0.56,busy)

func roll(delta: float) -> void:
	next_roll -= delta
	if next_roll>0 or rival.position.distance_to(hero.position)>18: return
	next_roll = randf_range(22,46)
	if rival.alarm>0 or other.alarm>0: return
	var chance := randf()
	if TimeWeatherManager.daylight()<0.3:
		if chance<risk()*0.72: incident("demand")
	elif chance<0.09: incident("stall")
	elif chance<0.32 and other.position.distance_to(hero.position)<7 and vendor.position.distance_to(hero.position)<8:
		incident("pocket")
	elif chance<0.5: argument()

func incident(type: String) -> void:
	if not enabled or stage!="" or hero.position.distance_to(rival.position)>25: return
	if type!="stall" and wallet<=0: return
	take(rival)
	if type=="stall": take(vendor)
	set_stage(type,14,"Raúl · Wait a second." if type=="demand" else "Street encounters on")

func comply() -> void:
	if stage!="demand" or not contact(): return
	var amount := mini(8,wallet)
	wallet -= amount
	finish()
	message = "Handed over ₡%d. Raúl leaves." % amount
	rival.hear_danger(hero.position,5)

func return_goods() -> void:
	if stolen>0:
		wallet += stolen
		stolen = 0
		world.hud.show_morality_notification("You recovered your wallet.")
	if loot.visible:
		loot.hide()
		world.hud.show_morality_notification("Mar · Thank you for bringing it back!")

func step_crime(delta: float) -> void:
	var distance: float = rival.position.distance_to(hero.position)
	if remaining<=0 or distance>26:
		finish()
		message = "The street quiets down."
		return
	if stage=="chase":
		approach(rival,escape,delta,3.35)
		if vendor.busy:
			approach(vendor,rival.position,delta,2.75)
			if vendor.position.distance_to(rival.position)<0.75:
				return_goods()
				finish()
				return
		if remaining<11.3 and contact():
			return_goods()
			finish()
			message = "Caught up. Goods returned."
		return
	var mark = vendor if stage=="stall" else hero
	var gap: float = rival.position.distance_to(mark.position)
	if gap>(1.55 if stage=="demand" else 0.9):
		approach(rival,mark.position,delta,2.65)
		return
	rival._act("Idle")
	face(rival,mark)
	if stage=="demand":
		message = "Raúl · Hand it over.   P pay ₡8   ·   Run   ·   Click to fight"
		return
	if stage=="pocket":
		stolen = mini(6,wallet)
		wallet -= stolen
	else:
		loot.show()
		world.hud.show_morality_notification("Mar · Hey! Those are for the morning bus!")
	escape = world._ground(Vector2(15,68))
	set_stage("chase",12,"Catch Raúl!  ·  Get close to recover the goods")
