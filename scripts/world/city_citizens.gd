extends Node
## Post-chapter civic routines. Existing NPC controllers retain injury, dialogue and combat authority.
const MAX_DISTANCE := 72.0
const TICK := 0.5
const IDS := ["npc_neighbor_01","npc_neighbor_02","npc_fisherman","npc_palmas_clerk"]
var chapter
var world
var citizens: Dictionary = {}
var social_time := 0.0
var social_cooldown := 0.0
var social_pair: Array = []
var social_subtitle := false
var social_answer := ""
var social_count := 0
var sim_time := 0.0
var save_delay := -1.0
var last_incident := ""
var active := false

func install(owner_scene:Node)->void:
	chapter=owner_scene
	world=chapter._mission_scene
	name="LivingCityCitizens"
	chapter.add_child(self)
	# Reuse the authored actors; add only one local worker using the existing cast.
	if not world.has_node("npc_palmas_clerk"):
		world._spawn_ambient_npc("npc_palmas_clerk","Clerk","civilian_greetings","Greet","res://assets/kits/cast/solis_customer.glb",Vector3(53,0.16,20.45),0.0)
	for i in IDS.size():
		var npc=world.get_node_or_null(IDS[i])
		if not is_instance_valid(npc) or not is_instance_valid(npc.rig):
			continue
		npc.civic_brain=self
		chapter.player.register_interactable(npc)
		var gestures=npc.rig.get_node_or_null("Gestures")
		var owns_gestures:bool=not is_instance_valid(gestures)
		if owns_gestures:
			gestures=preload("res://scripts/character/daily_gestures.gd").new()
			gestures.name="Gestures"
			npc.rig.add_child(gestures)
		var h:Vector3=npc.home
		# Only local pedestrian paths, never cross the Palmas carriageway or the highway.
		var points:Dictionary
		match i:
			0: points={"rest":Vector3(13,0.16,19.9),"work":Vector3(17.6,0.16,20.35),"meal":Vector3(15.5,0.16,20.15),"social":Vector3(20.1,0.16,20.4),"errands":Vector3(18.9,0.16,20.5),"shelter":Vector3(19.4,0.16,19.05)}
			1: points={"rest":Vector3(26.0,0.16,20.2),"work":Vector3(24.6,0.16,20.2),"meal":Vector3(24,0.16,20.6),"social":Vector3(21.65,0.16,20.4),"errands":Vector3(23.4,0.16,20.4),"shelter":Vector3(22.0,0.16,19.05)}
			2: points={"rest":h,"work":h+Vector3(0,0,-2.5),"meal":h+Vector3(0,0,1.2),"social":h,"errands":h+Vector3(0,0,-1.5),"shelter":h}
			_: points={"rest":h,"work":h+Vector3(3,0,0),"meal":h+Vector3(0,0,0.2),"social":h+Vector3(1,0,0),"errands":h+Vector3(5,0,0),"shelter":h}
		citizens[npc.npc_id]={"npc":npc,"points":points,"role":["resident","resident","fisher","clerk"][i],"task":"","arrived":false,"meal_key":"","next_plan":0.0,"last_greeting":-100.0,"blocked":0.0,"owns_gestures":owns_gestures}
	GameState.state_restored.connect(reset_runtime)

func eligible()->bool:
	return chapter.stage=="complete" and not CinematicDirector.is_playing and not CinematicDirector.is_previewing() and not get_tree().paused and GameState.player_mode in [GameState.PlayerMode.ON_FOOT,GameState.PlayerMode.IN_VEHICLE]

static func routine(hour:float,weather:int,role:String)->String:
	if weather==TimeWeatherManager.Weather.STORM or weather==TimeWeatherManager.Weather.RAIN:
		return "shelter"
	if hour<6.0 or hour>=21.0: return "rest"
	if (hour>=6.5 and hour<7.5) or (hour>=12 and hour<13) or (hour>=18 and hour<19): return "meal"
	if hour>=16.0 and hour<18.0: return "social"
	if hour>=8.0 and hour<16.0 and role in ["fisher","clerk"]: return "work"
	if hour>=8.0 and hour<16.0: return "errands"
	return "rest"

func reset_runtime()->void:
	end_social()
	for c in citizens.values():
		c.task=""
		c.meal_key=""
		c.next_plan=0.0
		c.last_greeting=-100.0
		c.arrived=false
		c.blocked=0.0
	save_delay=-1.0
	last_incident=""
	social_cooldown=0

func clear_pose(npc)->void:
	var g=npc.rig.get_node_or_null("Gestures")
	if g and g.timer>0: g.cancel()
	if npc.rig.field_pose and npc.rig.field_pose.gesture in ["watch","work","collar","yawn","bite","sip"]:
		npc.rig.field_pose.gesture=""
		npc.rig.field_pose.amount=0.0

func reserved(npc)->bool:
	# Never pull the resident away from the existing café supply encounter.
	return npc.npc_id=="npc_neighbor_02" and str(GameState.get_flag("community_cafe_delivery","")) in ["requested","ready_kind","ready_coerced","carrying_kind","carrying_coerced"]

func clear_segment(npc,from:Vector3,to:Vector3)->bool:
	var dir:=to-from
	dir.y=0
	if dir.length()<0.001: return true
	var right:=Vector3(-dir.z,0,dir.x).normalized()*0.23
	for offset in [Vector3.ZERO,right,-right]:
		if not npc._clear_path(from+Vector3.UP*0.75+offset,to+Vector3.UP*0.75+offset): return false
	return true

func separation(npc,next:Vector3)->bool:
	if chapter.player.visible and next.distance_to(chapter.player.global_position)<0.72: return false
	for other in citizens.values():
		if other.npc!=npc and is_instance_valid(other.npc) and next.distance_to(other.npc.global_position)<0.78: return false
	return true

func move_local(npc,c:Dictionary,goal:Vector3,dt:float)->bool:
	var p:Vector3=npc.global_position
	goal.y=p.y
	if p.distance_to(goal)<0.18:
		npc._act("Idle")
		c.blocked=0.0
		return true
	var direction:=p.direction_to(goal)
	var speed:=1.12
	if c.task=="shelter": speed=1.45
	if npc.alarm>0: speed=2.4
	if c.role=="fisher": speed*=0.86
	for angle in [0.0,0.60,-0.60]:
		var v:=direction.rotated(Vector3.UP,angle)
		var ahead:=p+v*0.52
		# Local detours must stay in the same pedestrian corridor.
		if c.role!="fisher" and (ahead.z<18.75 or ahead.z>21.2): continue
		if c.role=="fisher" and absf(ahead.x-npc.home.x)>0.90: continue
		var next:=p+v*minf(speed*dt,p.distance_to(goal))
		if not clear_segment(npc,p,ahead) or not separation(npc,ahead): continue
		npc.rig.rotation.y=lerp_angle(npc.rig.rotation.y,atan2(-v.x,-v.z),minf(dt*8,1))
		npc._act("Jog" if npc.alarm>0 else "Walk")
		npc.global_position=next
		c.blocked=0.0
		return false
	c.blocked+=dt
	npc._act("Idle")
	return false

# Called from AmbientNPC after its own injury/alarm handling, only for scheduled actors.
func tick_actor(npc,dt:float)->bool:
	if not eligible() or not citizens.has(npc.npc_id) or reserved(npc):
		return false
	var c:Dictionary=citizens[npc.npc_id]
	if npc.down>0:
		clear_pose(npc)
		c.arrived=false
		return false
	if npc.alarm>0:
		clear_pose(npc)
		c.arrived=false
		# Panic has priority over the routine, but civilians stay in their safe
		# corridor rather than sprinting directly into the carriageway.
		var p:Vector3=npc.global_position
		var goal:Vector3=p
		if c.role=="fisher":
			goal.z=clampf(p.z+4.0*(-1.0 if npc.danger.z>=p.z else 1.0),npc.home.z-4,npc.home.z+4)
		else:
			var lo:=48.0 if c.role=="clerk" else 12.5
			var hi:=66.0 if c.role=="clerk" else 28.0
			goal.x=clampf(p.x+5.0*(-1.0 if npc.danger.x>=p.x else 1.0),lo,hi)
			goal.z=clampf(p.z,19.0,20.6)
		move_local(npc,c,goal,dt)
		return true
	if npc.global_position.distance_to(chapter.player.global_position)>MAX_DISTANCE:
		return true # no far-distance character motion or hidden teleport
	if social_pair.has(npc):
		return true
	if npc._greeting>0:
		clear_pose(npc)
		var to_player:Vector3=chapter.player.global_position-npc.global_position
		if to_player.length()<4 and to_player.length()>0.2:
			npc.rig.rotation.y=lerp_angle(npc.rig.rotation.y,atan2(-to_player.x,-to_player.z),minf(dt*8,1))
		npc._act("Converse")
		return true
	var hour:float=TimeWeatherManager.time_of_day_hours
	if sim_time>=float(c.next_plan):
		c.next_plan=sim_time+TICK
		var task:=routine(hour,TimeWeatherManager.current_weather,c.role)
		if task!=c.task:
			clear_pose(npc)
			c.task=task
			c.arrived=false
			c.blocked=0.0
	if c.task=="": return true
	var gesture=npc.rig.get_node_or_null("Gestures")
	if gesture and gesture.timer>0: return true
	c.arrived=move_local(npc,c,c.points[c.task],dt)
	if not c.arrived:
		clear_pose(npc)
		return true
	var pose=npc.rig.field_pose
	if c.task=="meal":
		var meal:="breakfast" if hour<10 else ("lunch" if hour<16 else "dinner")
		if c.meal_key!=meal and gesture:
			c.meal_key=meal
			gesture.start("sip" if meal=="breakfast" else "bite")
	elif pose:
		match c.task:
			"work":
				pose.gesture="work" if c.role=="fisher" else "watch"
				pose.amount=0.55+0.3*sin(sim_time*1.8)
			"shelter":
				pose.gesture="collar"
				pose.amount=0.8
			"rest":
				pose.gesture="yawn"
				pose.amount=pow(maxf(0,sin(sim_time*0.4)),8)
			_:
				pose.gesture=""
				pose.amount=0
	return true

func greeting_available(npc)->bool:
	if not eligible() or not citizens.has(npc.npc_id) or reserved(npc): return true
	return sim_time-float(citizens[npc.npc_id].last_greeting)>=30.0

func remember_greeting(npc)->bool:
	if not eligible() or not citizens.has(npc.npc_id) or reserved(npc): return false
	var c:Dictionary=citizens[npc.npc_id]
	# Real-time simulation cooldown, persisted count through existing familiarity store.
	if sim_time-float(c.last_greeting)<30.0: return false
	c.last_greeting=sim_time
	GameState.increment_familiarity(npc.npc_id)
	save_delay=4.0
	return true

func contextual_greeting(npc,player)->bool:
	if not eligible() or not citizens.has(npc.npc_id) or reserved(npc): return false
	if not remember_greeting(npc): return true
	var c:Dictionary=citizens[npc.npc_id]
	var line: String
	if npc.last_stance=="warm":
		line="Always glad to see you, Wilhelm."
	else:
		line={"work":("The catch needs sorting." if c.role=="fisher" else "I still have a few things to check before closing." if c.role=="clerk" else "A busy day, but we manage."),"meal":"I was just taking a little break.","shelter":"Best to wait until this weather passes.","rest":"It's quiet at this hour.","errands":"I have a few errands before I head back.","social":"Good to see the street busy again."}.get(c.task,"Good to see you.")
	var reply:="Take care. I'll see you around."
	chapter.hud.show_ambient_exchange(npc.display_name+": "+line,reply,npc,player)
	npc._greeting=8.0
	return true

func social_ready(a,b)->bool:
	if not is_instance_valid(a) or not is_instance_valid(b) or reserved(a) or reserved(b): return false
	if a.alarm>0 or b.alarm>0 or a.down>0 or b.down>0 or a.busy or b.busy or a._greeting>0 or b._greeting>0: return false
	if a.global_position.distance_to(b.global_position)>2.3 or a.global_position.distance_to(b.global_position)<0.8: return false
	if a.global_position.distance_to(chapter.player.global_position)>MAX_DISTANCE: return false
	return clear_segment(a,a.global_position,b.global_position)

# Only direct/witnessed memories can be passed on, using canonical morality adapter.
func share_memory(speaker,listener)->bool:
	if not eligible() or not social_ready(speaker,listener): return false
	var known:Array=MoralityManager.get_npc_memories(listener.npc_id)
	for m in MoralityManager.get_npc_memories(speaker.npc_id):
		if not m is Dictionary or str(m.get("source","")) not in ["direct","witnessed"]: continue
		var id:=str(m.get("event_id",""))
		if id=="" or known.any(func(k):return k is Dictionary and k.get("event_id","")==id): continue
		if MoralityManager.report_event_to_npc(id,speaker.npc_id,listener.npc_id):
			save_delay=4.0
			return true
	return false

func begin_social(a,b)->void:
	if not eligible() or not social_ready(a,b): return
	var told:=share_memory(a,b)
	var speaker=a
	var listener=b
	if not told and share_memory(b,a):
		told=true
		speaker=b
		listener=a
	social_pair=[speaker,listener]
	social_time=6.0
	social_count+=1
	for npc in social_pair:
		clear_pose(npc)
		var other=b if npc==a else a
		var d:Vector3=other.global_position-npc.global_position
		npc.rig.rotation.y=atan2(-d.x,-d.z)
		npc.rig.set_gaze_target(other)
		npc._act("Converse")
	var first:="Something happened earlier. I thought you should know." if told else ("The evening breeze is a welcome change." if social_count%2==1 else "The street is quieter than it was this morning.")
	social_answer="Thank you for telling me." if told else ("It certainly is. I hope it lasts." if social_count%2==1 else "A little quiet suits me just fine.")
	speak_social(speaker,first)

func speak_social(npc,line:String)->void:
	npc.rig.begin_speech(line,2.8)
	if chapter.player.global_position.distance_to(npc.global_position)<8 and chapter.hud._speaker_npc==null and (chapter.hud._toast_timer<=0 or chapter.hud.overheard):
		# Do not replace a player-initiated exchange or a mission subtitle.
		chapter.hud.show_overheard(npc.display_name+": "+line)
		social_subtitle=true

func end_social()->void:
	for npc in social_pair:
		if is_instance_valid(npc) and is_instance_valid(npc.rig):
			npc.rig.set_gaze_target(null)
			npc.rig.set_speaking(false)
			if npc.alarm<=0 and npc._greeting<=0: npc._act("Idle")
	social_pair.clear()
	social_time=0
	social_answer=""
	if social_subtitle and is_instance_valid(chapter): chapter.hud.end_overheard()
	social_subtitle=false

func react_to_incident()->void:
	if not eligible(): return
	var incident=chapter.city_incidents
	if not is_instance_valid(incident) or incident.state==incident.State.IDLE or incident.case_id==last_incident: return
	last_incident=incident.case_id
	for c in citizens.values():
		var npc=c.npc
		if not is_instance_valid(npc) or npc.global_position.distance_to(incident.site)>12: continue
		var distance:float=npc.global_position.distance_to(incident.site)
		# An immediate disturbance can be heard around a near corner; this is an
		# alarm reaction, not a witnessed legal fact or morality report.
		if incident.kind=="assault" and (distance<8.0 or clear_segment(npc,npc.global_position,incident.site)):
			npc.hear_danger(incident.site,12.0)
		elif clear_segment(npc,npc.global_position,incident.site):
			npc.rig.set_expression("concern")

func safe_checkpoint()->bool:
	return eligible() and GameState.player_mode==GameState.PlayerMode.ON_FOOT and chapter.player.visible and not chapter.player.impact_reaction.active() and not chapter.player.swimming and not chapter.player._active_anchor and not is_instance_valid(chapter.player.climbing_route) and not GameState.combat_authorized and not (is_instance_valid(chapter.solis_neighborhood_doors) and chapter.solis_neighborhood_doors.inside)

func _physics_process(dt:float)->void:
	var was_active:=active
	active=eligible()
	if was_active!=active:
		for c in citizens.values():
			if not is_instance_valid(c.npc): continue
			if not active:
				clear_pose(c.npc)
				c.arrived=false
				c.next_plan=0.0
			if c.owns_gestures:
				var g=c.npc.rig.get_node_or_null("Gestures")
				if is_instance_valid(g):
					g.set_process(active)
					if not active: g.breath.emitting=false
	# The extra actor is never a mission participant; hide and disable interactions on replay.
	var extra=world.get_node_or_null("npc_palmas_clerk")
	if is_instance_valid(extra):
		extra.visible=chapter.stage=="complete" and not CinematicDirector.is_previewing() and not CinematicDirector.is_playing
		for child in extra.get_children():
			if child is StaticBody3D: child.collision_layer=2 if extra.visible else 0
	if not active:
		end_social()
		return
	sim_time+=dt
	react_to_incident()
	if save_delay>=0:
		save_delay=maxf(0,save_delay-dt)
		if save_delay==0 and safe_checkpoint():
			chapter._save_stage()
			save_delay=-1
	if not social_pair.is_empty():
		social_time-=dt
		if social_time<=0 or not social_ready(social_pair[0],social_pair[1]):
			end_social()
			social_cooldown=40
		elif social_time<=3.0 and social_answer!="":
			social_pair[0].rig.set_speaking(false)
			speak_social(social_pair[1],social_answer)
			social_answer=""
		return
	social_cooldown=maxf(0,social_cooldown-dt)
	if social_cooldown>0 or not citizens.has(IDS[0]) or not citizens.has(IDS[1]): return
	var a:Dictionary=citizens[IDS[0]]
	var b:Dictionary=citizens[IDS[1]]
	if a.task=="social" and b.task=="social" and a.arrived and b.arrived:
		begin_social(a.npc,b.npc)
