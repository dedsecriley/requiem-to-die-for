extends SceneTree
var failures := 0
var checks := 0

func _init(): call_deferred("run")
func check(value: bool,label: String):
	checks += 1
	if not value:
		printerr("FAIL ",label)
		failures += 1

func run():
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	for i in 30: await physics_frame
	var w = current_scene
	var v = w.village
	print("doors ",v.doors.size()," residents ",w.residents.size()," dogs ",v.pets.size())
	check(v.doors.size()>60 and w.residents.size()>50 and v.pets.size()==4,"population")
	var baseline = w.player._interactables.size()
	for type in ["home","lodge","barn","supper club","café","workshop","market","clinic"]:
		var door = v.doors.filter(func(a):return a.title=="Enter "+type)[0]
		w.player.position = door.global_position+Vector3.UP*0.2
		var entry: Vector3 = w.player.position
		door.interact(w.player)
		for i in 15: await physics_frame
		var room = v.interior
		check(v.inside and w.player.is_on_floor(),"grounded "+type)
		check(not w.get_node("Practice").available(),"no practice "+type)
		if type=="home":
			room.toggle("cook")
			room.toggle("running")
			room.toggle("fridge")
			room._process(12)
			check(room.heat>78 and room.chill>9 and room.volume==1,"thermal model")
			check(room.fridge_hinge.rotation.y < -1.4,"hinge")
			room.toggle("oven_open")
			room._process(0.6)
			check(room.oven_hinge.rotation.x>1.4,"oven opens")
			check(room.steam.emitting and room.drops.emitting,"hot steam and water")
			room.toggle("cook")
			room.toggle("running")
			room._process(0.5)
			check(room.volume>0 and room.volume<1 and not room.drops.emitting,"partial drain")
			room.toggle("fridge")
			room.toggle("cooling")
			room._process(35)
			check(room.chill<7 and room.room<22 and room.volume==0 and room.state.served,"cooling")
			room.main_open = false
			room.shower_on = true
			room.bathroom_on = true
			room.running = true
			room.flush_toilet()
			var total = room.tank+room.volume*2+room.drain
			room._process(1)
			check(room.pressure<1 and room.shower.emitting,"shared pressure")
			room._process(95)
			check(room.tank<0.01 and absf(total-room.tank-room.volume*2-room.drain)<0.01,"water conservation")
			room._process(1)
			check(not room.drops.emitting and not room.shower.emitting,"empty tank")
			room.cook = true
			room._process(46)
			check(room.burning==1,"ignition")
			room._process(20)
			check(room.burning==3,"spread")
			room.extinguish()
			check(not room.cook and room.burning==0,"suppressed")
			for point in [Vector3(-4.4,0.05,-3.45),Vector3(4.7,0.05,-2),Vector3(5.2,0.05,3.5)]:
				w.player.position = room.position+point
				await physics_frame
				w.player.refresh_interaction_prompt()
				check(w.player._nearest_interactable!=null,"room interaction")
		if type=="supper club":
			var food = w.supplies.bite
			room.order()
			room.order()
			check(w.supplies.bite==food+1,"sushi special")
		w.player.position = room.position+Vector3(0,0.05,4)
		await physics_frame
		w.player.refresh_interaction_prompt()
		var exit = w.player._nearest_interactable
		if exit: exit.interact(w.player)
		check(not v.inside and w.player.position.distance_to(entry)<0.1,"return "+type)
		check(w.player._interactables.size()==baseline,"cleanup "+type)
		if v.inside: v.leave()
		await process_frame
	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	w.queue_free()
	for i in 30:
		OS.delay_msec(10)
		await process_frame
	print("Village ",checks," failures ",failures)
	quit(1 if failures else 0)
