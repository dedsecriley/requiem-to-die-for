extends CharacterBody3D
## Companion walking AI for Mateo Navarro during Mission 01 neighborhood exploration.

@export var follow_target_path: NodePath
@export var side_offset: Vector3 = Vector3(1.5, 0.0, 0.8)
@export var walk_speed: float = 3.5
@export var sprint_speed: float = 6.0

var follow_target: Node3D = null
var active_following: bool = false:
	set(value):
		active_following = value
		collision_layer = 2 if value else 0
var rig: Node3D = null
var _comment_timer: float = 12.0
var trail: Array[Vector3] = []


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2 | 4 | 8 | 16
	floor_snap_length = 0.22
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.68
	capsule.radius = 0.29
	collider.shape = capsule
	collider.position.y = 0.85
	add_child(collider)


func _physics_process(delta: float) -> void:
	if not active_following or not is_instance_valid(follow_target):
		trail.clear()
		velocity = Vector3.ZERO
		return
	if CinematicDirector.is_playing or GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return
	var leader := follow_target.global_position
	if trail.is_empty() or trail.back().distance_to(leader) > 0.5:
		trail.append(leader)
		if trail.size() > 96:
			trail.pop_front()
	var motion := (leader + side_offset - global_position).slide(Vector3.UP)
	var distance := motion.length()
	# Follow the most recent reachable footstep when a corner cuts off the offset.
	if test_move(global_transform,motion):
		for i in range(trail.size()-1,-1,-1):
			var leg := (trail[i]-global_position).slide(Vector3.UP)
			if not test_move(global_transform,leg):
				motion = leg
				break
	var speed := sprint_speed if distance > 5.0 else walk_speed
	var pace := minf(speed,maxf(0.0,(motion.length()-0.18)*4.0)) if distance > 0.85 else 0.0
	velocity = motion.normalized()*pace + Vector3.UP*maxf(-12,velocity.y-18*delta)
	preload("res://scripts/character/ground_motion.gd").step(self,delta)
	move_and_slide()
	var actual := get_real_velocity().slide(Vector3.UP)
	if rig and actual.length() > 0.15:
		rig.rotation.y = lerp_angle(rig.rotation.y,atan2(actual.x,actual.z)+PI,minf(1,8*delta))
		var speed_now := actual.length()
		var gait := "Sprint" if speed_now > 4.4 else ("Jog" if speed_now > 2.1 else "Walk")
		var stride := 5.8 if gait == "Sprint" else (3.0 if gait == "Jog" else 1.5)
		rig.call("play_animation",gait,0.18,clampf(speed_now/stride,0.55,1.4))
	elif rig:
		rig.call("play_animation","Idle")

	if rig and rig.get("field_pose") and is_on_floor():
		rig.field_pose.sample_ground(self,delta)

	_comment_timer -= delta
	if _comment_timer <= 0.0:
		_comment_timer = 22.0
		var ex := DialogueManager.pick_ambient_exchange("mateo_companion", "char_mateo")
		if not ex.is_empty():
			var hud := get_tree().root.find_child("HUD", true, false)
			if hud and hud.has_method("show_ambient_exchange"):
				hud.call("show_ambient_exchange", "Mateo: " + str(ex["npc_line"]), str(ex["wilhelm_reply"]))
