extends SceneTree
var failures := 0
var checks := 0
func _init() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)
func ticks(n: int) -> void:
	for i in n: await physics_frame

func _run() -> void:
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	await ticks(20)
	var p: CharacterBody3D = current_scene.player
	var line: Node3D = current_scene.get_node("ClimbTrainingTower/Zipline")
	check(not p.begin_climb(line),"remote start rejected")
	for attempt in 3:
		p.global_position = line.global_position+Vector3(0,-.2,.36)
		p.velocity = Vector3.ZERO
		await ticks(25)
		p.refresh_interaction_prompt()
		check(p._nearest_interactable == line,"prompt selects cable")
		line.interact(p)
		await ticks(85)
		check(p.climbing_route == line and line.speed > 0,"ride starts")
		if attempt == 0:
			var peak := 0.0
			var step := 0.0
			for i in 600:
				var before := p.global_position
				peak = maxf(peak,line.speed)
				await physics_frame
				step = maxf(step,p.global_position.distance_to(before))
				if not p.climbing_route: break
			check(step < .16 and peak > 2.0,"bounded acceleration")
			check(p.global_position.distance_to(line.point_at(line.length())) < .1,"reaches end")
			check(p.velocity.length() < 1.1,"braking")
			await ticks(55)
			check(p.is_on_floor(),"stable landing")
		elif attempt == 1:
			await ticks(60)
			var v := p.velocity
			p.finish_climb(true)
			check(v.length() > 1 and p.velocity.is_equal_approx(v),"manual release retains momentum")
		else:
			var block := StaticBody3D.new()
			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(2,3,.2)
			col.shape = shape
			block.add_child(col)
			current_scene.add_child(block)
			block.global_position = line.point_at(5.0)+Vector3.UP
			await ticks(200)
			check(p.climbing_route == null and p.climb_progress < 5.0,"swept collision stops rider")
		await ticks(410)
		check(line.can_interact(),"trolley returns")
	print("Zipline ",checks-failures,"/",checks)
	quit(1 if failures else 0)
