extends SceneTree
var checks := 0
var failures := 0
func _init() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
func ticks(n: int) -> void:
	for i in n: await physics_frame

func _run() -> void:
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	await ticks(30)
	var island: Node = current_scene
	var player: CharacterBody3D = island.player
	var tower: Node3D = island.get_node("ClimbTrainingTower")
	var ladder: Node3D = tower.get_node("LadderRoute")
	var rope: Node3D = tower.get_node("RopeRoute")
	check(ladder.route_kind == "ladder" and rope.route_kind == "rope","two route kinds")
	check(ladder.point_at(0.0).distance_to(ladder.point_at(ladder.length())) > 3.0,"distinct endpoints")
	var grip_a: Dictionary = ladder.ik_targets(0.02)
	var grip_b: Dictionary = ladder.ik_targets(0.07)
	check(grip_a["Wrist.L"].distance_to(grip_b["Wrist.L"])<0.0001,"support hand stays on fixed rung")
	check(grip_a.size()==4,"world-space hand and foot targets")
	check(not player.begin_climb(ladder),"remote mounting rejected")
	player.global_position = ladder.point_at(0.0)+Vector3(0,0.3,0.35)
	player.velocity = Vector3.ZERO
	await ticks(45)
	check(player.is_on_floor(),"grounded at bottom")
	check(ladder.interaction_distance(player) < INF,"near bottom authorizes mount")
	var initial: Vector3 = player.global_position
	check(player.begin_climb(ladder),"mount accepted")
	check(initial.distance_to(player.global_position) < 0.001,"mount does not teleport")
	await ticks(65)
	check(player.climbing_route == ladder and not player._climb_approach,"bounded mount approach finishes")
	check(ladder.occupant == player,"route occupant reserved")
	check(player.get_locomotion_state_name()=="CLIMB","state arbitration")
	var bottom: Vector3 = player.global_position
	var health: Node = root.get_node("HealthSystem")
	var stamina: float = health.stamina
	Input.action_press("move_forward")
	await ticks(90)
	Input.action_release("move_forward")
	check(player.global_position.y > bottom.y+0.8 and player.global_position.y < bottom.y+1.5,"continuous bounded climb")
	check(health.stamina < stamina,"distance consumes stamina")
	check(player.rig.field_pose.climb_weight > 0.9,"climb pose active")
	var paused_at: Vector3 = player.global_position
	await ticks(40)
	check(paused_at.distance_to(player.global_position)<0.04,"pause holds on ladder")
	# Add a static obstruction in the climbing corridor.
	var barrier := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1,0.15,1.1)
	collider.shape = box
	barrier.add_child(collider)
	island.add_child(barrier)
	barrier.global_position = paused_at+Vector3.UP*2.0
	await ticks(3)
	Input.action_press("move_forward")
	await ticks(75)
	Input.action_release("move_forward")
	check(player.global_position.y < paused_at.y+0.35,"full capsule blocks overhead obstruction")
	check(player._climb_prompt.contains("blocked"),"blocked prompt")
	barrier.queue_free()
	await ticks(3)
	Input.action_press("move_forward")
	for i in 400:
		if player.climbing_route == null: break
		await physics_frame
	Input.action_release("move_forward")
	await ticks(25)
	check(player.climbing_route == null and ladder.occupant == null,"top dismount releases route")
	check(player.is_on_floor(),"lands on real deck")
	check(player.global_position.distance_to(ladder.point_at(ladder.length()))<0.35,"deck dismount position")
	check(player.rig.field_pose.climb_weight == 0.0,"pose clears after dismount")
	# Walk over the physical deck to the rope entry with normal locomotion.
	player.face_destination(rope.point_at(rope.length()))
	Input.action_press("move_forward")
	await ticks(48)
	Input.action_release("move_forward")
	await ticks(20)
	check(rope.interaction_distance(player)<INF,"rope reachable from deck")
	check(player.begin_climb(rope),"top mount onto rope")
	await ticks(75)
	check(not player._climb_approach and player.climbing_route == rope,"rope top approach complete")
	Input.action_press("move_backward")
	await ticks(350)
	Input.action_release("move_backward")
	check(player.global_position.y < tower.global_position.y+2.0 and player.global_position.y > tower.global_position.y+0.2,"rope descent is controlled")
	player.finish_climb(true)
	var released_at: Vector3 = player.global_position
	check(rope.occupant == null and player.climbing_route == null,"manual release frees anchor")
	await ticks(100)
	check(player.global_position.y < released_at.y-0.2 and player.is_on_floor(),"gravity resumes on release")
	check(player.rig.field_pose.climb_weight == 0.0,"pose cleared after release")
	print("Climb traversal ",checks-failures,"/",checks," passed; ",failures," failures")
	quit(1 if failures else 0)
