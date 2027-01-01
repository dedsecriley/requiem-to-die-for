extends Node3D
## Optional post-discharge follow-through. Existing places, no mandatory combat,
## no newly spawned characters. Persistent facts belong to GameState receipts.
const ROUTES := {
	"dream": [Vector3(32.65,0.1,2.55),"Return to your notebook","The door is still there when I close my eyes. On paper, it is only a door."],
	"company": [Vector3(31,0.16,29.85),"Remember the conversation at Café Solís","I used to think I had to arrive with something worth saying. Showing up was enough."],
	"phone": [Vector3(34.8,0.1,-2.15),"Check the number by the telephone","The number is still beside the telephone. Asking for help is a choice I can make again."],
	"quiet": [Vector3(24.5,0.16,31.45),"Take a moment by the café bench","For a little while I let the town go on without asking anything of myself."]
}
const ACCOUNTS := {
	"clinic":["clinic_balance_due_cents","m1_therapy","Carmen · Settle consultation account"],
	"shop":["navarro_due_cents","m1_groceries","Colmado Navarro · Settle grocery account"]
}
var chapter:Node
var active:Node3D
var remaining:=0.0
var reflection:Node3D

class Endpoint extends Node3D:
	var host:Node
	var role:=""
	func can_interact()->bool: return host.available(self)
	func get_interaction_prompt()->String: return host.prompt(self)
	func interact(actor:Node3D)->void: host.use(self,actor)
	func interaction_distance(actor:Node3D)->float:
		if actor.global_position.distance_to(global_position)>1.25: return 99.0
		return actor.global_position.distance_to(global_position)

func install(owner:Node)->void:
	chapter=owner
	chapter.add_child(self)
	make_endpoint("clinic",chapter.CHECK_IN,true)
	make_endpoint("shop",chapter.COUNTER,true)
	reflection=make_endpoint("reflection",Vector3.ZERO,false)
	GameState.state_restored.connect(sync)
	sync()

func make_endpoint(role:String,point:Vector3,indoor:bool)->Node3D:
	var e:=Endpoint.new()
	e.host=self
	e.role=role
	e.position=point
	e.name="ChapterAccount_"+role
	e.set_meta("objective_station",true)
	if indoor: e.set_meta("indoor",true)
	add_child(e)
	chapter.player.register_interactable(e)
	return e

func sync()->void:
	remaining=0
	active=null
	var route:String=GameState.get_flag("ruiz_followup","")
	if ROUTES.has(route):
		reflection.position=ROUTES[route][0]
		if route in ["dream","phone"]: reflection.set_meta("indoor",true)
		elif reflection.has_meta("indoor"): reflection.remove_meta("indoor")
	else: reflection.position=Vector3.ZERO

func eligible()->bool:
	return chapter.is_free_roam_active() and not CinematicDirector.is_previewing() and not get_tree().paused and chapter.player.can_use_combat() and not GameState.combat_authorized

func available(e:Node3D)->bool:
	if not eligible(): return false
	if e.role=="reflection":
		return ROUTES.has(GameState.get_flag("ruiz_followup","")) and str(GameState.get_flag("ruiz_post_discharge","")).is_empty()
	return int(GameState.get_flag(ACCOUNTS[e.role][0],0))>0

func prompt(e:Node3D)->String:
	if e.role=="reflection":
		return "[E] "+ROUTES[GameState.get_flag("ruiz_followup","")][1] if remaining<=0 else "Taking a moment…"
	var account:Array=ACCOUNTS[e.role]
	return "[E] %s ($%.2f)"%[account[2],float(GameState.get_flag(account[0],0))/100.0]

func accessible(e:Node3D)->bool:
	if chapter.player.global_position.distance_to(e.global_position)>1.25: return false
	var from:Vector3=chapter.player.global_position+Vector3.UP*1.1
	var to:Vector3=e.global_position+Vector3.UP*1.1
	if from.distance_to(to)<.01: return true
	var q:=PhysicsRayQueryParameters3D.create(from,to,1|4|16,[chapter.player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func use(e:Node3D,actor:Node3D)->void:
	if actor!=chapter.player or not available(e) or not accessible(e) or remaining>0: return
	if e.role!="reflection":
		var account:Array=ACCOUNTS[e.role]
		var cost:=int(GameState.get_flag(account[0],0))
		if GameState.pay_once(account[1],cost):
			GameState.set_flag(account[0],0)
			notice("Account settled · $%.2f"%[cost/100.0])
			chapter._save_stage()
		else: notice("Not enough cash. The account remains open.")
	else:
		active=e
		remaining=2.0
		notice("Take a moment. Stay here to finish.")
	chapter.player.refresh_interaction_prompt()

func notice(line:String)->void:
	chapter.interiors.message.text=line
	chapter.interiors.message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	chapter.interiors.message_time=5.0

func _physics_process(delta:float)->void:
	if remaining<=0: return
	if not is_instance_valid(active) or not available(active) or not accessible(active):
		remaining=0
		active=null
		return
	remaining=maxf(0,remaining-delta)
	if remaining==0:
		var route:String=GameState.get_flag("ruiz_followup","")
		GameState.set_flag("ruiz_post_discharge",route)
		GameState.set_flag("ruiz_post_discharge_note",ROUTES[route][2])
		notice(ROUTES[route][2])
		active=null
		chapter._save_stage()
		chapter.player.refresh_interaction_prompt()
