extends Node3D
## A bounded post-campaign district simulation. One incident and one assigned crew.
const Rig := preload("res://scripts/character/character_rig.gd")
const PALMAS := Vector3(58,0.16,20.2)
const COAST := Vector3(7.2,0.06,94)
const SOUTH := 48.0
const NORTH := 186.0
const RAD := 2.5
const STRAIGHT := NORTH-SOUTH
const HALF := STRAIGHT+PI*RAD
const LOOP := HALF*2
enum State { IDLE, REPORT, APPROACH, ASSESS, ESCORT, DEPART, HANDOFF }
var state := State.IDLE
var chapter
var world
var street
var district := 0
var kind := ""
var timer := 0.0
var cooldown := 35.0
var serial := 0
var current: Node3D
var unit: Node3D
var witness: Node3D
var subject: Node3D
var casualty: Node3D
var officer: Node3D
var helper: Node3D
var beacon: OmniLight3D
var siren: AudioStreamPlayer3D
var siren_audio: AudioStreamWAV
var unit_distance := 0.0
var unit_start := Vector3.ZERO
var unit_stop := Vector3.ZERO
var destination := Vector3.ZERO
var departure_route: Array[Vector3] = []
const HOSPITAL_APPROACH := Vector3(7.0,0.055,156.0)
var site := Vector3.ZERO
var reported := false
var witnessed := false
var patient_loaded := false
var offender := false
var player_contact := false
var coast: Array[Dictionary] = []
var active := false
var checkpoint_pending := false
var case_id := ""
var outcome := ""
var last_vehicle_damage := 0.0
var record_written := false
var responded := false
var ambient_enabled := true
var report_sign: Label3D
var call_box: Node3D

class ContactBody extends StaticBody3D:
	var host
	func vehicle_impact(speed: float) -> void:
		if is_instance_valid(host):
			host.observe_contact(speed)

class ReportPoint extends Node3D:
	var host
	func can_interact() -> bool:
		return host.active and host.state==State.REPORT and not host.reported and GameState.player_mode==GameState.PlayerMode.ON_FOOT
	func get_interaction_prompt() -> String:
		return "[E] Report incident"
	func interact(_p: Node3D) -> void:
		if can_interact() and global_position.distance_to(host.chapter.player.global_position)<3.2:
			host.report()

func install(owner_scene: Node, palms: Node3D) -> void:
	chapter=owner_scene
	street=palms
	world=chapter._mission_scene
	name="LivingCityIncidents"
	siren_audio=make_siren()
	last_vehicle_damage=world.mateo_car.damage_pct
	world.mateo_car.damage_changed.connect(_damage)
	chapter.add_child(self)
	for i in 3:
		var car: Node3D=world.street_car(self,"res://assets/kits/vehicles/"+["NormalCar1","NormalCar2","Cop"][i]+".glb",Vector3.ZERO,0)
		var driver := person(car,["neighbor","hector","security"][i],"coast_driver_"+str(i))
		driver.position=Vector3(0.38,0.22,0.19)
		driver.rotation.y=PI
		driver.set_seated(true,0.39)
		var lamp:=SpotLight3D.new()
		car.add_child(lamp)
		lamp.position=Vector3(0,0.75,2.3)
		lamp.rotation=Vector3(-0.1,PI,0)
		lamp.spot_range=20
		lamp.light_color=Color("ffe4bc")
		lamp.light_energy=2.3
		var c:Dictionary={"node":car,"s":LOOP*i/3.0,"speed":0.0,"rolled":0.0,"lamp":lamp}
		coast.append(c)
		pose_car(c)
	# The reporting point is fixed, never added to the player's list per incident.
	call_box=ReportPoint.new()
	call_box.name="IncidentReport"
	call_box.host=self
	add_child(call_box)
	chapter.player.register_interactable(call_box)
	report_sign=Label3D.new()
	call_box.add_child(report_sign)
	report_sign.position.y=2.0
	report_sign.font_size=36
	report_sign.pixel_size=0.006
	report_sign.text="AYUDA"
	report_sign.modulate=Color("e8d8ae")
	report_sign.hide()
	box(call_box,Vector3(0,0.8,0),Vector3(0.13,1.6,0.13),"31504b")
	box(call_box,Vector3(0,1.48,0),Vector3(0.38,0.43,0.30),"5b6d59")
	box(call_box,Vector3(0,1.53,0.17),Vector3(0.24,0.24,0.06),"202a25")
	call_box.hide()

func person(parent:Node3D, role:String, id:String)->Node3D:
	var a:=Rig.new()
	a.character_id=id
	a.model_path="res://assets/kits/cast/solis_"+role+".glb"
	parent.add_child(a)
	return a

func box(parent:Node3D,p:Vector3,size:Vector3,color:String)->MeshInstance3D:
	return world._add_static_box(parent,p,size,world._make_mat(Color(color)),false)

static func lane(s:float)->Vector3:
	s=fposmod(s,LOOP)
	var d:=1.0 if s<HALF else -1.0
	var u:=fposmod(s,HALF)
	if u<STRAIGHT:
		return Vector3(d*RAD,0.055,SOUTH+u if d>0 else NORTH-u)
	var a:float=(u-STRAIGHT)/RAD
	return Vector3(d*RAD*cos(a),0.055,(NORTH if d>0 else SOUTH)+d*RAD*sin(a))

func pose_car(c:Dictionary)->void:
	c.node.position=lane(c.s)
	var f:=lane(c.s+0.025)-lane(c.s-0.025)
	c.node.rotation.y=atan2(f.x,f.z)
	c.node.roll(c.rolled)

func road_gap(p:Vector3, ahead:Vector3, right:Vector3)->float:
	if not is_instance_valid(unit) or state==State.IDLE:
		return INF
	var diff:=unit.global_position-p
	var along:=diff.dot(ahead)
	return maxf(0.0,along-6.5) if along>0 and along<22 and absf(diff.dot(right))<2.3 else INF

func coast_tick(dt:float)->void:
	var night:=TimeWeatherManager.time_of_day_hours<6 or TimeWeatherManager.time_of_day_hours>=18 or TimeWeatherManager.current_weather in [TimeWeatherManager.Weather.FOG,TimeWeatherManager.Weather.STORM]
	var obstacle:Vector3=street._player_pos()
	for c in coast:
		var p:Vector3=c.node.position
		var f:Vector3=c.node.basis.z
		var right:Vector3=c.node.basis.x
		var gap:=road_gap(p,f,right)
		for other in coast:
			if other.node!=c.node:
				gap=minf(gap,fposmod(other.s-c.s,LOOP)-7.0)
		if obstacle.is_finite():
			var diff:=obstacle-p
			var along:=diff.dot(f)
			if along>=0 and along<20 and absf(diff.dot(right))<2.5 and absf(diff.y)<2:
				gap=minf(gap,along-5.0)
		var cruise:=3.0 if fposmod(c.s,HALF)>STRAIGHT-8 else (6.0 if night else 9.0)
		var target:=minf(cruise,sqrt(6*maxf(0,gap)))
		c.speed=move_toward(c.speed,target,dt*(4.0 if target<c.speed else 2.0))
		var distance:=minf(c.speed*dt,maxf(0,gap))
		c.s=fposmod(c.s+distance,LOOP)
		c.rolled+=distance
		pose_car(c)
		c.lamp.visible=night

func eligible()->bool:
	return chapter.is_free_roam_active() and not CinematicDirector.is_previewing() and not GameState.combat_authorized and not chapter.player.swimming and not chapter.player._active_anchor

func start_event(which:String,where:int)->bool:
	if state!=State.IDLE or not eligible() or which not in ["dispute","assault","medical","collision"] or where not in [0,1] or is_instance_valid(world.response):
		return false
	district=where
	site=PALMAS if where==0 else COAST
	kind=which
	serial=int(GameState.get_flag("city_case_serial",0))+1
	GameState.set_flag("city_case_serial",serial)
	case_id="district_"+str(serial)
	current=Node3D.new()
	current.name="Incident_"+str(serial)
	add_child(current)
	witness=person(current,"resident","district_witness_"+str(serial))
	subject=person(current,"customer","district_subject_"+str(serial))
	casualty=person(current,"traveler","district_civilian_"+str(serial))
	var tangent:=Vector3.RIGHT if district==0 else Vector3.BACK
	witness.position=site-tangent*2.5
	subject.position=site+tangent*1.2
	casualty.position=site
	subject.rotation.y=PI/2 if district==0 else 0
	casualty.rotation.y=-PI/2 if district==0 else PI
	# A successful sight line records a specific participant, not a global wanted state.
	var ray:=PhysicsRayQueryParameters3D.create(witness.global_position+Vector3.UP*1.5,subject.global_position+Vector3.UP*1.2,1)
	witnessed=get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	offender=which=="assault" and witnessed
	player_contact=false
	reported=false
	record_written=false
	responded=false
	patient_loaded=false
	outcome=""
	call_box.position=site-tangent*6.0
	call_box.show()
	report_sign.show()
	# the existing crash trigger has a single response owner; never duplicate the story dispatcher.
	if which=="collision":
		world.response=current
	state=State.REPORT
	timer=0
	if which=="medical":
		casualty.field_pose.faint=true
	if which=="assault":
		subject.field_pose.gesture="strike"
		subject.field_pose.amount=0.85
	# Contact is emitted only by the occupied physical sedan's body_entered path.
	var contact:=ContactBody.new()
	contact.host=self
	contact.collision_layer=2
	contact.collision_mask=4
	casualty.add_child(contact)
	var shape:=CapsuleShape3D.new()
	shape.radius=0.32
	shape.height=1.65
	var cs:=CollisionShape3D.new()
	cs.shape=shape
	cs.position.y=0.83
	contact.add_child(cs)
	return true

func _damage(value:float)->void:
	var prior:=last_vehicle_damage
	last_vehicle_damage=value
	var sedan=world.mateo_car
	if prior<55 and value>=55 and sedan.is_occupied and absf(sedan.position.x)<5.5 and sedan.position.z>68 and sedan.position.z<116:
		start_event("collision",1)

func observe_contact(speed:float)->void:
	if state!=State.REPORT or speed<3.5 or not eligible() or player_contact or reported:
		return
	if not is_instance_valid(world.mateo_car) or not world.mateo_car.is_occupied or not is_instance_valid(witness):
		return
	if world.mateo_car.global_position.distance_to(casualty.global_position)>4.5:
		return
	var ray:=PhysicsRayQueryParameters3D.create(witness.global_position+Vector3.UP*1.4,casualty.global_position+Vector3.UP*1.2,1)
	if witness.position.distance_to(casualty.position)>8 or not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		return
	player_contact=true
	kind="medical"
	offender=false
	witnessed=true
	casualty.field_pose.faint=true

func report()->void:
	if state!=State.REPORT or reported:
		return
	reported=true
	report_sign.hide()
	chapter.hud.show_morality_notification("Incident reported · Assistance requested")
	for child in casualty.get_children():
		if child is ContactBody:
			child.set_deferred("collision_layer",0)
	timer=0

func dispatch()->bool:
	if district==0:
		unit_start=Vector3(77,0.055,23.35)
	else:
		unit_start=Vector3(2.5,0.055,48)
	# Do not place a response vehicle over an existing road user.
	var obstacle:Vector3=street._player_pos()
	if obstacle.is_finite() and obstacle.distance_to(unit_start)<8:
		return false
	var cam:=get_viewport().get_camera_3d()
	if is_instance_valid(cam) and cam.global_position.distance_to(unit_start)<15 and cam.is_position_in_frustum(unit_start+Vector3.UP):
		return false
	var vehicles:Array=coast if district==1 else street.cars
	for c in vehicles:
		if c.node.position.distance_to(unit_start)<6.4:
			return false
	responded=true
	state=State.APPROACH
	timer=0
	unit_distance=0
	var police:=kind in ["dispute","assault"]
	var model:="Cop" if police else "SUV"
	if district==0:
		unit_start=Vector3(77,0.055,23.35)
		unit_stop=Vector3(58,0.055,23.35)
		destination=Vector3(16,0.055,23.35)
	else:
		unit_start=Vector3(2.5,0.055,48)
		unit_stop=Vector3(2.5,0.055,94)
		destination=Vector3(2.5,0.055,156 if not police else 186)
	unit=world.street_car(current,"res://assets/kits/vehicles/"+model+".glb",unit_start,-90 if district==0 else 0)
	unit.name="PatrolResponse" if police else "MedicalResponse"
	officer=person(unit,"security" if police else "assistant","district_responder")
	officer.position=Vector3(0.38,0.22,0.19)
	officer.rotation.y=PI
	officer.set_seated(true,0.39)
	if not police:
		helper=person(unit,"assistant","district_assistant")
		helper.position=Vector3(-0.38,0.22,0.19)
		helper.rotation.y=PI
		helper.set_seated(true,0.39)
		box(unit,Vector3(0,1.84,0),Vector3(0.68,0.12,0.18),"ac372b")
		for side in [-1,1]:
			var label:=Label3D.new()
			label.text="AMBULANCIA"
			label.font_size=36
			label.pixel_size=0.004
			label.position=Vector3(side*1.04,0.92,0)
			label.rotation.y=side*PI/2
			unit.add_child(label)
	beacon=OmniLight3D.new()
	unit.add_child(beacon)
	beacon.position.y=2
	beacon.light_color=Color("bb2520") if not police else Color("e8442d")
	beacon.omni_range=6
	siren=AudioStreamPlayer3D.new()
	unit.add_child(siren)
	siren.stream=siren_audio
	siren.bus=&"Vehicles"
	siren.volume_db=-17
	siren.max_distance=55
	var volume:=AccessibilityManager.get_effective_sudden_noise()
	if volume>0.01:
		siren.volume_db+=linear_to_db(volume)
		siren.play()
	return true

static func make_siren()->AudioStreamWAV:
	var a:=AudioStreamWAV.new()
	a.mix_rate=22050
	a.format=AudioStreamWAV.FORMAT_16_BITS
	var data:=PackedByteArray()
	data.resize(44100*2)
	var angle:=0.0
	for i in 44100:
		var t:=float(i)/22050.0
		angle+=TAU*(530+180*sin(TAU*t/2.0))/22050
		var env:=smoothstep(0.0,0.08,t)*(1.0-smoothstep(1.88,2.0,t))
		data.encode_s16(i*2,roundi(8000*env*(sin(angle)+0.25*sin(angle*2))))
	a.data=data
	a.loop_mode=AudioStreamWAV.LOOP_FORWARD
	a.loop_end=44100
	return a

func move_actor(a:Node3D,target:Vector3,dt:float,speed:=1.65)->bool:
	var delta:=target-a.position
	if delta.length()<0.08:
		a.play_animation("Idle")
		return true
	a.rotation.y=atan2(-delta.x,-delta.z)
	a.position=a.position.move_toward(target,speed*dt)
	a.play_animation("Walk")
	return false

func drive_unit(target:Vector3,dt:float)->bool:
	var from:=unit.position
	var direction:=from.direction_to(target)
	if from.distance_to(target)<0.09:
		return true
	var heading:=atan2(direction.x,direction.z)
	unit.rotation.y=rotate_toward(unit.rotation.y,heading,dt*2.5)
	if absf(angle_difference(unit.rotation.y,heading))>0.15:
		return false
	var distance:=from.distance_to(target)
	var obstacle:Vector3=street._player_pos()
	if obstacle.is_finite():
		var diff:=obstacle-from
		if diff.dot(direction)>0 and diff.dot(direction)<6 and absf(diff.dot(unit.basis.x))<2.0:
			return false
	# Merge only after a car already ahead has cleared. Other drivers yield behind.
	var vehicles:Array=coast+street.cars
	for c in vehicles:
		var gap:Vector3=c.node.position-from
		if gap.dot(direction)>0 and gap.dot(direction)<6.5 and absf(gap.dot(unit.basis.x))<2.0:
			return false
	var speed:=minf(7.5,maxf(1.0,sqrt(5*distance)))
	unit.position=from.move_toward(target,speed*dt)
	unit_distance+=from.distance_to(unit.position)
	unit.roll(unit_distance)
	return false

func dismount(a:Node3D,offset:Vector3)->void:
	var p:=unit.to_global(offset)
	a.reparent(current,false)
	a.position=p
	a.set_seated(false)

func board(a:Node3D,seat:Vector3)->void:
	a.reparent(unit,false)
	a.position=seat
	a.rotation.y=PI
	a.play_animation("Idle")
	a.set_seated(true,0.39)

func persist(result:String)->void:
	if record_written:
		return
	record_written=true
	var ledger:Array=GameState.get_flag("city_incidents",[]).duplicate(true)
	var fee:=0
	var paid:=false
	# A fine is a witnessed contact only, never inferred from damage or proximity.
	if player_contact and responded and result=="medical_transport":
		fee=100
		paid=GameState.pay_once(case_id+"_citation",fee)
		chapter.hud.show_morality_notification("Police citation · $1.00 "+("paid" if paid else "outstanding"))
	ledger.append({"id":case_id,"kind":kind,"district":district,"witnessed":witnessed,"result":result,"player_contact":player_contact,"citation_cents":fee,"citation_paid":paid,"hour":TimeWeatherManager.time_of_day_hours})
	while ledger.size()>64:
		ledger.pop_front()
	GameState.set_flag("city_incidents",ledger)
	# A seated player has no safe on-foot resume transform. Defer the autosave.
	checkpoint_pending=true
	flush_checkpoint()

func flush_checkpoint()->void:
	if checkpoint_pending and eligible() and GameState.player_mode==GameState.PlayerMode.ON_FOOT and chapter.player.visible and not chapter.player.impact_reaction.active():
		chapter._save_stage()
		checkpoint_pending=false

func resolve(result:String,save_record:=true)->void:
	if save_record and eligible():
		persist(result)
	if is_instance_valid(siren):
		siren.stop()
		siren.stream=null
	if is_instance_valid(current):
		if world.response==current:
			world.response=null
		current.queue_free()
	current=null
	unit=null
	siren=null
	beacon=null
	state=State.IDLE
	cooldown=70.0
	report_sign.hide()
	call_box.hide()

func _physics_process(dt:float)->void:
	var transit=chapter.inter_island_transit
	var travelling:bool=is_instance_valid(transit) and transit.selected!=""
	active=chapter.stage=="complete" and not CinematicDirector.is_playing and not CinematicDirector.is_previewing()
	visible=active
	if not active:
		if is_instance_valid(current):
			resolve("interrupted",false)
		return
	var frozen:bool=get_tree().paused or street.ride_paused or (travelling and transit.paused_trip) or GameState.player_mode==GameState.PlayerMode.MENU
	if is_instance_valid(siren):
		siren.stream_paused=frozen or travelling or not eligible()
	if frozen:
		return
	coast_tick(dt)
	if travelling or not eligible():
		return
	flush_checkpoint()
	if state==State.IDLE:
		cooldown=maxf(0,cooldown-dt)
		if cooldown==0 and ambient_enabled and not street.aboard:
			var p:Vector3=chapter.player.global_position
			for i in 2:
				var d:=p.distance_to(PALMAS if i==0 else COAST)
				if d>20 and d<38 and not get_viewport().get_camera_3d().is_position_in_frustum((PALMAS if i==0 else COAST)+Vector3.UP):
					start_event(["dispute","assault","medical"][int(GameState.get_flag("city_case_serial",0))%3],i)
					break
		return
	timer+=dt
	if is_instance_valid(beacon):
		beacon.light_energy=2.8 if fmod(timer,0.8)<0.28 else 0.15
	if state==State.REPORT:
		if kind in ["assault","medical"]:
			casualty.field_pose.collapse=minf(1,timer/1.6)
		if timer>1.4:
			subject.field_pose.amount=0
		var arrived:=move_actor(witness,call_box.position,dt)
		if arrived and not reported and (witnessed or kind in ["medical","collision"]):
			report()
		if reported:
			if not dispatch() and timer>35:
				resolve("no_unit_clearance")
		elif timer>18:
			resolve("unreported")
	elif state==State.APPROACH:
		if drive_unit(unit_stop,dt):
			dismount(officer,Vector3(1.55,0.04,0.1) if district==1 else Vector3(-1.55,0.12,0.1))
			if is_instance_valid(helper):
				dismount(helper,Vector3(1.55 if district==1 else -1.55,0.04,-0.85))
			siren.stop()
			state=State.ASSESS
			timer=0
		elif timer>65:
			resolve("route_blocked")
	elif state==State.ASSESS:
		var arrived:=move_actor(officer,site+Vector3(0.8,0,0.6),dt)
		if is_instance_valid(helper):
			move_actor(helper,site+Vector3(-0.65,0,0.7),dt)
		if arrived and timer>4:
			officer.play_animation("Idle")
			if kind=="dispute" or (kind=="assault" and not offender):
				outcome="warning"
				chapter.hud.show_morality_notification("Patrol · Move along, please.")
			elif kind=="assault":
				outcome="arrest"
				chapter.hud.show_morality_notification("Patrol · Witness statement taken")
			elif kind=="collision":
				outcome="assistance"
			else:
				outcome="medical_transport"
				chapter.hud.show_morality_notification("Medical crew · We are taking them for examination")
				casualty.field_pose.collapse=0
			state=State.ESCORT
			timer=0
		elif timer>25:
			resolve("assessment_timeout")
	elif state==State.ESCORT:
		var door:=unit.to_global(Vector3(1.55 if district==1 else -1.55,0.04,-0.7))
		var ready:=move_actor(officer,door,dt)
		if outcome=="arrest":
			ready=move_actor(subject,door+Vector3(0,0,0.5),dt) and ready
		if outcome=="medical_transport":
			ready=move_actor(casualty,door+Vector3(0,0,0.5),dt,1.0) and ready
		if is_instance_valid(helper):
			ready=move_actor(helper,door+Vector3(0,0,-1.0),dt) and ready
		if ready:
			board(officer,Vector3(0.38,0.22,0.19))
			if is_instance_valid(helper):
				board(helper,Vector3(-0.38,0.22,0.19))
			if outcome=="arrest":
				board(subject,Vector3(-0.38,0.22,-0.67))
			elif outcome=="medical_transport":
				board(casualty,Vector3(-0.38,0.22,-0.67))
				patient_loaded=true
			state=State.DEPART
			departure_route.clear()
			if outcome=="medical_transport":
				# The authored hospital set has no drive-through entrance. Deliver
				# to the coastal approach, outside the travel lane.
				if district==0:
					departure_route.append(Vector3(2.5,0.055,23.35))
				departure_route.append(Vector3(2.5,0.055,156))
				departure_route.append(Vector3(4.3,0.055,156))
			else:
				departure_route.append(destination)
			timer=0
		elif timer>30:
			resolve("escort_timeout")
	elif state==State.DEPART:
		if not departure_route.is_empty() and drive_unit(departure_route[0],dt):
			departure_route.pop_front()
			if departure_route.is_empty():
				if outcome=="medical_transport":
					dismount(officer,Vector3(0,0.04,-2.1))
					dismount(casualty,Vector3(0.8,0.04,-2.1))
					if is_instance_valid(helper):
						dismount(helper,Vector3(-0.8,0.04,-2.1))
					state=State.HANDOFF
					timer=0
				else:
					resolve(outcome)
		elif timer>100:
			resolve("departure_blocked")
	elif state==State.HANDOFF:
		var ready:=move_actor(officer,HOSPITAL_APPROACH,dt)
		ready=move_actor(casualty,HOSPITAL_APPROACH+Vector3(0.8,0,0.4),dt,1.0) and ready
		if is_instance_valid(helper):
			ready=move_actor(helper,HOSPITAL_APPROACH+Vector3(1.4,0,-0.4),dt) and ready
		if ready:
			resolve(outcome)
		elif timer>18:
			resolve("handoff_timeout")
