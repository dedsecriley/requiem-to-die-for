extends SceneTree
const Water := preload("res://scripts/world/water_volume.gd")
var stroke_samples := 0
var max_forward := -INF
var min_forward := INF
var valid_pose := true
var checks := 0
var failures := 0

func _init() -> void: call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func ticks(n: int) -> void:
	for i in n: await physics_frame

func _run() -> void:
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	await ticks(12)
	var island: Node = current_scene
	var player: CharacterBody3D = island.player
	var sample: Node3D = Water.at(self, Vector3(1200,-1,0))
	check(sample != null and is_equal_approx(sample.surface_at(Vector3(1200,-1,0)),0.0),"island shared sea level")
	check(Water.at(self,Vector3(5000,0,0)) == null,"water volume bounds")
	var p := Vector2(0,970)
	island.terrain.stream_at(p,Vector2(9,89))
	player.global_position = Vector3(p.x,-0.95,p.y)
	player.velocity = Vector3.ZERO
	await ticks(120)
	check(player.swimming,"enter swim on island")
	check(absf(player.global_position.z-p.y)<1.0,"no automatic return to last safe position")
	check(absf(player.global_position.y+1.12)<0.22,"stable surface equilibrium")
	check(player.get_locomotion_state_name()=="SWIM","swim state published")
	check(player._water_prompt.contains("Dive"),"contextual prompt")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_C
	key.pressed = true
	check(key.is_action_pressed("swim_descend"),"physical C dives")
	key.physical_keycode = KEY_SPACE
	check(key.is_action_pressed("swim_ascend"),"physical Space surfaces")
	Input.action_press("crouch")
	await ticks(12)
	Input.action_release("crouch")
	check(not player.is_crouching and player.rig.field_pose.dive_blend==0,"land crouch is isolated")
	Input.action_press("swim_ascend")
	Input.action_press("swim_descend")
	await ticks(12)
	Input.action_release("swim_ascend")
	Input.action_release("swim_descend")
	check(player.rig.field_pose.dive_blend==0,"simultaneous controls favour surface")
	var pose = player.rig.field_pose
	var callback := sample_pose.bind(pose.get_skeleton())
	pose.modification_processed.connect(callback)
	var original_z: float = player.global_position.z
	Input.action_press("move_forward")
	await ticks(60)
	Input.action_release("move_forward")
	pose.modification_processed.disconnect(callback)
	print("Swimming pose samples ",stroke_samples," wrist range ",max_forward-min_forward)
	check(valid_pose and stroke_samples>10,"finite active swim skeleton")
	check(max_forward-min_forward>0.25,"wrist advances through stroke")
	check(absf(player.global_position.z-original_z)>0.1 or absf(player.global_position.x-p.x)>0.1,"continuous swimming movement")
	Input.action_press("swim_descend")
	await ticks(100)
	Input.action_release("swim_descend")
	check(player.global_position.y < -1.65,"dive depth")
	check(player.breath_remaining < 12.0,"submersion depletes breath")
	Input.action_press("swim_ascend")
	await ticks(150)
	Input.action_release("swim_ascend")
	check(player.global_position.y > -1.30,"surface control rises")
	check(player.breath_remaining > 11.0,"breath restored")
	check(player.swimming,"surface input does not jump out of ocean")
	# Pause/atlas intact and swimming state restored on close.
	island.hud._open_map()
	await process_frame
	check(not island.hud._prompt_label.visible,"swim prompt hidden on atlas")
	Input.action_press("swim_descend")
	island.hud._close_map()
	await ticks(8)
	check(player.rig.field_pose.dive_blend==0,"map cancel cannot trigger dive")
	Input.action_release("swim_descend")
	await ticks(2)
	check(island.hud._prompt_label.visible,"swim prompt restored after atlas")
	# Enter land at a fixture to check cancellation and reset on exit.
	var land := Vector2(9,89)
	island.terrain.stream_at(land,land)
	player.global_position = island._ground(land,0.1)
	player.velocity = Vector3.ZERO
	await ticks(20)
	check(not player.swimming and player.is_on_floor(),"dry land returns to grounded movement")
	check(player.breath_remaining == 12.0,"breath reset on land")
	check(player.rig.field_pose.swim_weight == 0.0,"swimming IK does not leak into walking")
	# Cross the island's actual sloping seabed instead of resetting to dry land.
	var shore := Vector2(0, 918)
	island.terrain.stream_at(shore, land)
	player.global_position = island._ground(shore,0.15)
	player.velocity = Vector3.ZERO
	player.face_destination(Vector3(0,0,800))
	await ticks(30)
	check(player.swimming, "shoreline approach starts in water")
	var started: Vector3 = player.global_position
	Input.action_press("move_forward")
	await ticks(1250)
	Input.action_release("move_forward")
	await ticks(30)
	check(player.global_position.z < started.z - 20.0 and player.global_position.z > started.z - 70.0, "continuous approach across flooded slope")
	check(not player.swimming and player.is_on_floor(), "walk out naturally on shallowing terrain")
	print("Water traversal ", checks-failures,"/",checks," passed; ",failures," failures")
	quit(1 if failures else 0)

func sample_pose(rig: Skeleton3D) -> void:
	stroke_samples += 1
	for bone in ["Head","Wrist.L","Wrist.R","Foot.L","Foot.R"]:
		var pose := rig.get_bone_global_pose(rig.find_bone(bone))
		valid_pose = valid_pose and pose.is_finite()
		if bone=="Wrist.R":
			min_forward = minf(min_forward,pose.origin.z)
			max_forward = maxf(max_forward,pose.origin.z)
