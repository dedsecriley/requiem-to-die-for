extends SceneTree
## Exercise the real island controller across a chunk boundary on the trail.
const Ridge := preload("res://scripts/world/highlands.gd")

func _init() -> void: call_deferred("_walk")

func _walk() -> void:
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	for i in 12: await physics_frame
	var island: Node = current_scene
	var actor: CharacterBody3D = island.player
	var start := Vector2(244,Ridge.trail_z(244))
	island.terrain.stream_at(start,Vector2(9,89))
	actor.global_position = island._ground(start,.15)
	actor.velocity = Vector3.ZERO
	for i in 30: await physics_frame
	var initial := actor.global_position
	var grounded := 0
	var furthest := 0.0
	Input.action_press("move_forward")
	for i in 720:
		var p := actor.global_position
		if i % 10 == 0:
			actor.face_destination(Vector3(p.x+3,p.y,Ridge.trail_z(p.x+3)))
		await physics_frame
		if actor.is_on_floor(): grounded += 1
		furthest = maxf(furthest,absf(p.z-Ridge.trail_z(p.x)))
	Input.action_release("move_forward")
	var travel := actor.global_position-initial
	print("Ridge travel ",travel," grounded ticks ",grounded,"/720 max lateral error ",furthest)
	var ok := travel.x > 13 and travel.y > 6 and grounded >= 710 and furthest < 1.0
	quit(0 if ok else 1)
