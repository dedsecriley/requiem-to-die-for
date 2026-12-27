extends Node3D
## Companion walking AI for Mateo Navarro during Mission 01 neighborhood exploration.

@export var follow_target_path: NodePath
@export var side_offset: Vector3 = Vector3(1.5, 0.0, 0.8)
@export var walk_speed: float = 3.5
@export var sprint_speed: float = 6.0

var follow_target: Node3D = null
var active_following: bool = false
var rig: Node3D = null
var _comment_timer: float = 12.0


func _process(delta: float) -> void:
	if not active_following or GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return
	if not follow_target or not is_instance_valid(follow_target):
		return

	var desired := follow_target.global_position + side_offset
	var to_target := desired - global_position
	to_target.y = 0.0
	var dist := to_target.length()

	if dist > 1.1:
		var dir := to_target.normalized()
		var speed := sprint_speed if dist > 5.0 else walk_speed
		global_position += dir * minf(speed * delta, dist)
		if rig:
			var target_rot := atan2(dir.x, dir.z) + PI
			rig.rotation.y = lerp_angle(rig.rotation.y, target_rot, 7.0 * delta)
			rig.call("play_animation", "Sprint" if dist > 5.0 else "Walk")
	else:
		if rig:
			rig.call("play_animation", "Idle")

	_comment_timer -= delta
	if _comment_timer <= 0.0:
		_comment_timer = 22.0
		var ex := DialogueManager.pick_ambient_exchange("mateo_companion", "char_mateo")
		if not ex.is_empty():
			var hud := get_tree().root.find_child("HUD", true, false)
			if hud and hud.has_method("show_ambient_exchange"):
				hud.call("show_ambient_exchange", "Mateo: " + str(ex["npc_line"]), str(ex["wilhelm_reply"]))
