extends SceneTree
## Integration: real Chapter I, real E/G interactions, both choices and checkpoint reload.
var passed := 0
var failed := 0
var save: Node
var gs: Node
var mm: Node
var mission: Node
var chapter: Node
var world: Node
var delivery: Node
var objective := ""

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, caption: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print(("PASS " if ok else "FAIL ") + caption)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame

func near_interact(node: Node3D) -> void:
	chapter.player.global_position = node.global_position + Vector3(0,0.12,-0.35)
	chapter.player.velocity = Vector3.ZERO
	await frames(3)
	chapter.player.refresh_interaction_prompt()
	await key(KEY_E)

func load_record(slot: String) -> bool:
	if not save.request_resume(slot):
		return false
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	await frames(4)
	chapter = current_scene
	world = chapter._mission_scene
	delivery = world.community_delivery
	return is_instance_valid(delivery)

func choose(caption: String) -> void:
	for button in delivery.choice.find_children("*","Button",true,false):
		if button.text == caption:
			button.pressed.emit()
			return
	check(false,"decision button not found: "+caption)

func _run() -> void:
	var started := Time.get_ticks_msec()
	save = root.get_node("SaveManager")
	gs = root.get_node("GameState")
	mm = root.get_node("MoralityManager")
	mission = root.get_node("MissionManager")
	save.reset_campaign()
	if not save.save_game(save.CHAPTER_AUTOSAVE,{"stage":"shop","position":[31.0,0.1,30.2],"car":[4.5,0.45,31.5],"yaw":0.0,"hour":9.0,"damage":0.0,"fuel":0.78}):
		quit(1)
		return
	if not await load_record(save.CHAPTER_AUTOSAVE):
		quit(1)
		return
	objective = mission.current_objective
	check(delivery.state().is_empty() and not delivery.pickup.can_interact(),"no unsolicited delivery")
	await near_interact(world.get_node("npc_tomas"))
	check(delivery.state()=="requested","talk to Tomás starts optional favor")
	check(mission.current_objective==objective,"main objective untouched")
	check(save.copy_checkpoint(save.MANUAL_SLOTS[0]),"request checkpoint saved")
	await near_interact(delivery.pickup)
	check(paused and delivery.choice.visible,"real E interaction opens paused decision")
	await key(KEY_ESCAPE)
	check(not paused and delivery.state()=="requested" and gs.humanity==25 and gs.regression==0,"walking away changes no morality")
	await near_interact(delivery.pickup)
	choose("Explain why Tomás sent you")
	await frames(2)
	check(delivery.state()=="carrying_kind" and delivery.carried.visible and chapter.player.community_carrying,"peaceful choice attaches crate")
	check(gs.humanity==25,"no reward points until actual delivery")
	check(chapter.player.rig.field_pose.community_carry,"modular rig supports crate with both arms")
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await frames(20)
	Input.action_release("move_forward")
	Input.action_release("sprint")
	check(Vector2(chapter.player.velocity.x,chapter.player.velocity.z).length() <= chapter.player.walk_speed + 0.15,"carrying limits sprint speed")
	check(not delivery.pickup.can_interact(),"can't pick up second crate")
	await key(KEY_G)
	check(delivery.state()=="ready_kind" and not chapter.player.community_carrying,"G returns crate without losing resolution")
	await near_interact(delivery.pickup)
	check(delivery.state()=="carrying_kind","recollect crate without repeated choice")
	if not await load_record(save.CHAPTER_AUTOSAVE):
		quit(1)
		return
	check(delivery.state()=="carrying_kind" and delivery.carried.visible and chapter.player.community_carrying,"reload restores carried crate and movement state")
	await near_interact(delivery.drop)
	check(delivery.state()=="completed_kind" and gs.humanity==35 and gs.regression==0,"delivery awards exactly +10 Humanity")
	check(not chapter.player.community_carrying and not delivery.drop.can_interact() and not chapter.player.rig.field_pose.community_carry,"crate placed, carry pose restored and delivery cannot repeat")
	check(world.cafe_reward.visible and world.cafe_reward.can_interact(),"physical refreshments appear")
	check(mm.get_npc_stance("npc_tomas")=="warm","Tomás remembers kindness")
	check(mission.current_objective==objective,"side favor did not advance mission")
	await near_interact(world.cafe_reward)
	check(gs.claimed_rewards.has("reward_hibiscus_tea_juice") and not world.cafe_reward.visible,"physical refreshment claimed")
	var health := root.get_node("HealthSystem")
	health.health = 60.0
	health.stamina = 40.0
	check(bool(mm.consume_reward("reward_hibiscus_tea_juice").get("consumed",false)),"refreshment usable")
	check(health.health>60.0 and health.stamina>40.0,"refreshment restores health and stamina")
	check(not bool(mm.consume_reward("reward_hibiscus_tea_juice").get("consumed",false)),"reward cannot be consumed twice")
	if not await load_record(save.CHAPTER_AUTOSAVE):
		quit(1)
		return
	check(delivery.state()=="completed_kind" and not world.cafe_reward.visible and int(gs.reward_ledger["reward_hibiscus_tea_juice"].count)==0,"completed task and consumed gift persist")
	# Branch from the actual saved requested state.
	if not await load_record(save.MANUAL_SLOTS[0]):
		quit(1)
		return
	check(delivery.state()=="requested" and gs.regression==0 and gs.humanity==25,"manual checkpoint restores earlier branch")
	await near_interact(delivery.pickup)
	choose("Demand the crate without listening")
	await frames(2)
	check(delivery.state()=="carrying_coerced" and gs.regression==10,"pressure choice records Regression")
	check(mm.get_npc_stance("npc_neighbor_02")=="guarded","direct participant remembers coercion")
	check(mm.get_npc_memories("npc_fisherman").is_empty(),"distant fisherman has no magically acquired memory")
	check(not gs.combat_authorized,"coercion does not unlock combat")
	var witness: Node3D = world.get_node("npc_neighbor_01")
	var old_pos := witness.global_position
	witness.global_position = delivery.pickup.global_position + Vector3(-1.5,0,0)
	await frames(3)
	check(world.community_witnesses(delivery.pickup.global_position,"npc_neighbor_02").witnesses.has("npc_neighbor_01"),"near, visible civilian with clear line is a witness")
	witness.hide()
	check(not world.community_witnesses(delivery.pickup.global_position,"npc_neighbor_02").witnesses.has("npc_neighbor_01"),"hidden ingame civilian is not a witness")
	witness.show()
	var occluder := StaticBody3D.new()
	occluder.collision_layer = 1
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.35,3.0,1.5)
	collider.shape = shape
	occluder.add_child(collider)
	world.add_child(occluder)
	occluder.global_position = delivery.pickup.global_position + Vector3(-0.75,1.4,0)
	await physics_frame
	await physics_frame
	check(not world.community_witnesses(delivery.pickup.global_position,"npc_neighbor_02").witnesses.has("npc_neighbor_01"),"wall blocks otherwise nearby witness")
	occluder.queue_free()
	witness.global_position = old_pos
	await frames(2)
	var base := {"aim_time":0.4,"draw_time":0.5,"reload_time":2.0,"projectile_damage":30.0}
	var prev_reg: int = gs.regression
	gs.regression = 80
	check(mm.get_authorized_combat_stats(base).reload_time==2.0 and mm.get_authorized_combat_stats(base).permitted_abilities.is_empty(),"high Regression alone cannot activate combat modifiers")
	gs.combat_authorized = true
	check(mm.get_authorized_combat_stats(base).reload_time<2.0 and mm.get_authorized_combat_stats(base).projectile_damage==30.0,"authorized conditioning changes speed but not projectile damage")
	gs.combat_authorized = false
	gs.regression = prev_reg
	await near_interact(delivery.drop)
	check(delivery.state()=="completed_coerced" and gs.humanity==25 and gs.regression==10,"coerced delivery grants no kindness points")
	check(not gs.pending_rewards.has("reward_hibiscus_tea_juice") and not world.cafe_reward.visible,"coercion forfeits physical reward")
	check(mm.get_npc_stance("npc_tomas")=="guarded","Tomás learns about coercion from direct participant")
	check(not mm.report_event_to_npc("cafe_delivery_pressure_01","npc_fisherman","npc_dona_rosa"),"unwitnessed reporter cannot spread fabricated memory")
	check(not delivery.endpoint_available("pickup") and not delivery.endpoint_available("drop"),"completed negative branch cannot be farmed")
	if not await load_record(save.CHAPTER_AUTOSAVE):
		quit(1)
		return
	check(delivery.state()=="completed_coerced" and gs.regression==10 and mm.get_npc_stance("npc_tomas")=="guarded","negative consequence persists on reload")
	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	print("Community Bonds: %d/%d checks passed; elapsed %d ms" % [passed,passed+failed,Time.get_ticks_msec()-started])
	# Release the scene before giving the real-time audio mixer a chance to drain.
	root.get_node("AudioManager").stop_all()
	if current_scene:
		current_scene.queue_free()
	for _step in 25:
		OS.delay_msec(10)
		await process_frame
	quit(0 if failed==0 else 1)
