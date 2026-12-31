extends SceneTree
var failed:=0
var checks:=0
var game
var brain
var gs
var clock
var morality
func _initialize()->void: call_deferred("run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",label)
func step(seconds:float)->void:
	for i in int(seconds*60):
		brain._physics_process(1.0/60)
		for c in brain.citizens.values(): c.npc._physics_process(1.0/60)
func run()->void:
	gs=root.get_node("GameState")
	clock=root.get_node("TimeWeatherManager")
	morality=root.get_node("MoralityManager")
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	game=current_scene
	await process_frame
	check(game.city_citizens==null,"no schedule director before complete")
	root.get_node("CinematicDirector").skip_sequence()
	await process_frame
	game._enter("complete")
	brain=game.city_citizens
	game.city_incidents.ambient_enabled=false
	check(brain.citizens.size()==4,"four stable actor identities")
	var a=brain.citizens["npc_neighbor_01"].npc
	var b=brain.citizens["npc_neighbor_02"].npc
	var f=brain.citizens["npc_fisherman"].npc
	var clerk=brain.citizens["npc_palmas_clerk"].npc
	check(game.player._interactables.has(a) and game.player._interactables.has(b),"neighbors registered after chapter")
	check(not brain.citizens.has("npc_dona_rosa") and not brain.citizens.has("npc_tomas"),"essential contacts untouched")
	clock.time_of_day_hours=10
	clock.set_weather(clock.Weather.CLEAR)
	game.player.global_position=Vector3(11,0.15,22.0)
	await physics_frame
	var initial:Vector3=a.global_position
	for i in 60: await physics_frame
	check(a.global_position.distance_to(initial)>0.25,"resident moves in actual engine physics frames")
	var p:Vector3=a.global_position
	var start:=Time.get_ticks_usec()
	step(10)
	print("Citizen schedule synthetic step 10s CPU ms: ",(Time.get_ticks_usec()-start)/1000.0)
	check(a.global_position.distance_to(p)>1,"resident walks toward errand")
	check(brain.citizens[a.npc_id].task=="errands","daytime errand")
	check(a.global_position.z>=18.75 and a.global_position.z<=21.2,"stays on pedestrian corridor")
	check(brain.routine(10,clock.Weather.CLEAR,"fisher")=="work","fisher day job")
	check(brain.routine(23,clock.Weather.CLEAR,"resident")=="rest","night return")
	check(brain.routine(12.2,clock.Weather.CLEAR,"resident")=="meal","lunch schedule")
	check(brain.routine(10,clock.Weather.STORM,"fisher")=="shelter","storm overrides job")
	clock.time_of_day_hours=16.5
	step(20)
	check(brain.citizens[a.npc_id].task=="social" and brain.citizens[b.npc_id].task=="social","afternoon social plan")
	check(a.global_position.distance_to(brain.citizens[a.npc_id].points.social)<0.5,"resident arrives social site "+str(a.global_position))
	check(b.global_position.distance_to(brain.citizens[b.npc_id].points.social)<0.5,"second resident arrives social site "+str(b.global_position))
	brain.end_social()
	gs.npc_moral_memories[a.npc_id]=[{"event_id":"p4_known","source":"witnessed","action_type":"test","polarity":"humanity","severity":1},{"event_id":"p4_rumour_only","source":"reported","action_type":"test","polarity":"regression","severity":1}]
	gs.npc_moral_memories[b.npc_id]=[]
	check(brain.share_memory(a,b),"face-to-face witnessed report")
	check(not brain.share_memory(a,b),"no repeated/second-hand report")
	check(morality.get_npc_memories(b.npc_id).size()==1 and morality.get_npc_memories(b.npc_id)[0].source=="reported","only witnessed record shared")
	check(morality.get_npc_memories(f.npc_id).is_empty(),"unrelated distant citizen not omniscient")
	check(not brain.share_memory(a,f),"distant report rejected")
	brain.begin_social(a,b)
	check(brain.social_pair.size()==2,"conversation starts within range")
	check(brain.social_answer!="","second conversation turn queued")
	step(3.2)
	check(brain.social_pair.size()==2 and brain.social_answer=="","second conversation turn delivered")
	a.hear_danger(a.global_position+Vector3.RIGHT,10)
	brain._physics_process(0.1)
	check(brain.social_pair.is_empty(),"danger interrupts social")
	check(not gs.combat_authorized,"no forced combat")
	a.alarm=0
	clock.set_weather(clock.Weather.RAIN)
	step(12)
	check(brain.citizens[a.npc_id].task=="shelter","rain reprioritizes routine")
	var count:int=gs.get_familiarity(a.npc_id)
	game.player.global_position=a.global_position+Vector3(0.8,0,0.3)
	a.interact(game.player)
	check(gs.get_familiarity(a.npc_id)==count+1,"actual greeting records memory")
	check(not brain.remember_greeting(a),"greeting cannot farm familiarity")
	check(gs.get_familiarity(a.npc_id)==count+1,"one familiarity increment")
	check(not brain.greeting_available(a),"cooldown blocks repeat prompt")
	gs.set_mode(gs.PlayerMode.IN_VEHICLE)
	step(5)
	check(brain.save_delay==0,"memory checkpoint deferred while in vehicle")
	gs.set_mode(gs.PlayerMode.ON_FOOT)
	brain._physics_process(0.1)
	check(brain.save_delay==-1,"on-foot memory checkpoint flushed")
	var payload:Dictionary=root.get_node("SaveManager").read_payload(game.save_slot)
	check(payload.game_state.npc_familiarity.get(a.npc_id,0)==count+1,"familiarity persisted")
	check(payload.game_state.npc_moral_memories[b.npc_id].size()==1,"witness memory persisted")
	gs.set_flag("community_cafe_delivery","requested")
	check(brain.reserved(b),"favor reservation protects story")
	check(not brain.tick_actor(b,0.1),"favor owner keeps original behavior")
	var delivery=game._mission_scene.community_delivery
	check(game.player._interactables.has(delivery.pickup) and game.player._interactables.has(delivery.drop),"existing favor endpoints registered")
	check(delivery.playable() and delivery.pickup.can_interact(),"pending favor usable in free roam")
	game.player.global_position=delivery.pickup.global_position
	delivery.resolve_choice("peaceful")
	check(delivery.carrying(),"post-chapter resident permits peaceful collection")
	game.player.global_position=delivery.drop.global_position
	delivery.deliver()
	check(delivery.state()=="completed_kind" and not brain.reserved(b),"favor completion releases resident to routine")
	var favor_payload:Dictionary=root.get_node("SaveManager").read_payload(game.save_slot)
	check(favor_payload.world_state.stage=="complete" and favor_payload.world_state.exploring,"community save retains correct chapter schema")
	var before:Vector3=a.global_position
	gs.set_mode(gs.PlayerMode.MENU)
	step(2)
	check(a.global_position==before,"menu freezes actor")
	gs.set_mode(gs.PlayerMode.ON_FOOT)
	game.player.global_position=Vector3(54,0.15,19.5)
	await physics_frame
	clock.set_weather(clock.Weather.CLEAR)
	check(game.city_incidents.start_event("assault",0),"Phase 3 incident available")
	brain.react_to_incident()
	check(clerk.alarm>0,"nearby clerk reacts to audible or visible disturbance")
	var csv:Vector3=clerk.global_position
	step(2)
	check(clerk.global_position.z>=18.75 and clerk.global_position.z<=21.2,"alarmed clerk stays within sidewalk")
	check(clerk.global_position.distance_to(game.city_incidents.site)>=csv.distance_to(game.city_incidents.site)-0.05,"alarmed clerk does not move toward danger")
	check(f.alarm==0,"far fisherman not alerted")
	game.city_incidents.resolve("interrupted",false)
	game.stage="ride"
	brain._physics_process(0.1)
	check(not clerk.visible,"extra citizen hidden outside free roam")
	check(not brain.eligible(),"mission AI director disabled")
	root.get_node("AudioManager").stop_all()
	await create_timer(0.35,true,false,true).timeout
	print("City citizens checks ",checks," failures ",failed)
	quit(1 if failed else 0)
