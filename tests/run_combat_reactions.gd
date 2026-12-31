extends SceneTree
const Reaction=preload("res://scripts/combat/impact_reaction.gd")
var passed:=0
var failed:=0
func _initialize()->void: call_deferred("_run")
func check(ok:bool,label:String)->void:
	if ok: passed+=1
	else:
		failed+=1
		printerr("[FAIL] "+label)
func _run()->void:
	for hz in [30,60,120]:
		var r=Reaction.new()
		check(r.trigger(45,Vector3.RIGHT),"trigger")
		for i in range(hz): r.step(1.0/hz)
		check(r.phase==Reaction.Phase.DOWN and absf(r.elapsed-1)<.001,"simulation time "+str(hz))
		check(not r.trigger(50,Vector3.LEFT),"no down reset")
		for i in range(hz*3): r.step(1.0/hz)
		check(not r.active(),"bounded recovery "+str(hz))
	check(Reaction.side_label(Vector3.BACK)=="front" and Reaction.side_label(Vector3.RIGHT)=="left","local hit classification")
	var world:=Node3D.new()
	root.add_child(world)
	var floor:=StaticBody3D.new()
	var floor_col:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(40,1,40)
	floor_col.shape=box
	floor_col.position.y=-.5
	floor.add_child(floor_col)
	world.add_child(floor)
	var p:=CharacterBody3D.new()
	p.set_script(load("res://scripts/character/player_controller.gd"))
	var collider:=CollisionShape3D.new()
	var cap:=CapsuleShape3D.new()
	cap.height=1.75
	cap.radius=.35
	collider.shape=cap
	collider.position.y=.875
	p.add_child(collider)
	world.add_child(p)
	var rig:=Node3D.new()
	rig.set_script(load("res://scripts/character/character_rig.gd"))
	rig.model_path="res://assets/kits/cast/wilhelm.glb"
	p.attach_rig(rig)
	var game:=root.get_node("GameState")
	var hp:=root.get_node("HealthSystem")
	game.set_mode(game.PlayerMode.ON_FOOT)
	game.combat_authorized=false
	hp.rest_and_recover()
	for i in 12: await physics_frame
	check(p.is_on_floor(),"grounded")
	var m:RefCounted=p.melee
	var w:RefCounted=p.weapons
	var target:=CharacterBody3D.new()
	target.set_script(load("res://scripts/combat/combat_opponent.gd"))
	target.position=Vector3(0,0,-3)
	world.add_child(target)
	await physics_frame
	check(m.can_lock(target),"visible in-range training target")
	var wall:=StaticBody3D.new()
	var wall_col:=CollisionShape3D.new()
	var wall_shape:=BoxShape3D.new()
	wall_shape.size=Vector3(2,2,.2)
	wall_col.shape=wall_shape
	wall.add_child(wall_col)
	wall.position=Vector3(0,1,-1.5)
	world.add_child(wall)
	await physics_frame
	check(not m.can_lock(target),"lock rejects obstruction")
	m.lock_target=target
	m.validate_lock(.1)
	check(is_instance_valid(m.lock_target),"brief occlusion grace")
	m.validate_lock(.3)
	check(not is_instance_valid(m.lock_target),"persistent occlusion unlocks")
	target.is_sparring_target=false
	var before_health:float=target.health
	target.receive_combat_move(m.moves.judo_hip_throw,Vector3.BACK)
	check(target.health==before_health and target.knockdown==0,"denied move has no side effects")
	wall.queue_free()
	target.queue_free()
	await process_frame
	await physics_frame
	check(not m.receive_attack(10,Vector3.BACK,false) and hp.health==100 and not p.impact_reaction.active(),"unauthorized strike ignored")
	p.community_carrying=true
	check(not m.start("jab"),"carrying blocks attack")
	p.community_carrying=false
	m.update(.1,true,w.equipped())
	check(m.receive_attack(6,Vector3.BACK,true),"front parry")
	check(m.counter_ready,"counter ready")
	for i in 60: m.update(1.0/60,false,w.equipped())
	check(not m.counter_ready,"counter expires")
	m.cancel()
	check(m.start("jab"),"attack begins")
	m.update(.05,true,w.equipped())
	check(not m.receive_attack(7,Vector3.BACK,true),"attack cannot parry")
	check(hp.health==100 and p.impact_reaction.active(),"sparring reaction harmless")
	for i in 45: await physics_frame
	check(not p.impact_reaction.active(),"sparring recovers")
	m.cancel()
	check(m.start("slip_left"),"lateral slip begins")
	m.update(.12,false,w.equipped())
	check(m.dodge_velocity().dot(rig.global_basis.x)<-.2,"lateral dodge direction")
	m.cancel()
	for i in range(w.weapons.size()):
		w.select(i)
		if w.is_ranged(): break
	var inventory:Dictionary=w.inventories[w.equipped().id]
	inventory.ammo=0
	var reserve:int=inventory.reserve
	check(w.reload(),"reload starts")
	game.combat_authorized=true
	hp.rest_and_recover()
	p._queue_combat("fire")
	check(hp.apply_damage(45,"combat",Vector3.RIGHT),"authorized physical hit")
	check(hp.health==55 and p.impact_reaction.phase==Reaction.Phase.DOWN,"down with actual damage")
	check(w.reload_remaining==0 and inventory.reserve==reserve and inventory.ammo==0,"interrupted reload conserves ammo")
	check(not p.can_use_combat() and p._combat_commands.is_empty(),"input invalidated")
	check(not hp.apply_damage(10,"combat"),"simulation cooldown")
	check(hp.last_impact.cause=="combat" and hp.impact_side in ["left","right"],"direction recorded")
	var start:=p.global_position
	for i in 60: await physics_frame
	check(rig.field_pose.impact_collapse>.9 and p.global_position.distance_to(start)<2.0,"bounded down and pose")
	for i in 145: await physics_frame
	check(p.can_use_combat() and not p.impact_reaction.active(),"recovers without script teleport")
	hp.deserialize({"health":80,"stamina":90})
	check(hp.last_impact.is_empty() and hp.impact_side=="undirected","old save compatible")
	check(hp.apply_damage(40,"combat",Vector3.BACK),"second heavy hit")
	game.set_mode(game.PlayerMode.CINEMATIC)
	check(not p.impact_reaction.active(),"cinematic owns pose")
	var bench_start:=Time.get_ticks_usec()
	var probe=Reaction.new()
	for i in 6000:
		if not probe.active(): probe.trigger(20,Vector3.RIGHT)
		probe.step(1.0/60)
		probe.collapse_weight()
		probe.lean_weight()
	print("Synthetic reaction-only 6000 ticks CPU ms: %.3f"%((Time.get_ticks_usec()-bench_start)/1000.0))
	print("Combat reaction checks: %d passed, %d failed"%[passed,failed])
	quit(1 if failed else 0)
