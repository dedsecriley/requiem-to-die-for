extends Node3D
const Decor = preload("res://scripts/world/station_outdoors.gd")
var rig
var kind := ""
var puff_time := 0.0
var timer := 0.0
var cup: MeshInstance3D
var steam: CPUParticles3D
var breath: CPUParticles3D

func mist(pos: Vector3) -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.emitting = false
	puff.position = pos
	puff.amount = 9
	puff.lifetime = 0.76
	puff.gravity = Vector3.UP*0.65
	puff.mesh = SphereMesh.new()
	puff.mesh.radius = 0.04
	puff.mesh.height = 0.08
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1,1,1,0.12)
	puff.mesh.material = mat
	add_child(puff)
	return puff

func _ready() -> void:
	rig = get_parent()
	cup = Decor.part(self,Vector3.ZERO,Vector3(0.11,0.12,0.11),Color("#e6ad66"),true)
	cup.hide()
	steam = mist(Vector3.ZERO)
	breath = mist(Vector3(0,1.55,-0.22))

func start(action: String) -> void:
	if timer>0: return
	kind = action
	timer = 1.2 if action=="cough" else 3.0
	if kind=="cough": AudioManager.play_sfx("res://assets/audio/sfx/startled_gasp.wav",false,-14)

func cancel() -> void:
	if kind != "" and rig.field_pose.gesture==kind:
		rig.field_pose.gesture = ""
		rig.field_pose.amount = 0
		rig.field_pose.swing = 0
		rig.field_pose.nod = 0
	kind = ""
	timer = 0
	cup.hide()
	steam.emitting = false

func _process(delta: float) -> void:
	var clock = TimeWeatherManager
	puff_time += delta
	breath.emitting = (clock.climate.w>0.7 or clock.daylight()<0.18) and fmod(puff_time+rig.get_instance_id()%4,3.4)<0.6
	if timer<=0: return
	timer = maxf(0,timer-delta)
	var hero: bool = rig.get_parent() is CharacterBody3D
	if (hero and (GameState.player_mode!=GameState.PlayerMode.ON_FOOT or rig.get_parent().velocity.length()>1.5 or get_tree().current_scene.get_node("Practice").active)) or (not hero and rig.get_parent().alarm>0):
		cancel()
		return
	if timer<=0:
		if hero and kind!="cough": HealthSystem.finish_serving(kind)
		cancel()
		return
	var pose = rig.field_pose
	var t := (1.2 if kind=="cough" else 3.0)-timer
	pose.gesture = kind
	pose.amount = smoothstep(0,0.24,minf(t,timer))
	pose.swing = smoothstep(0.1,0.62,minf(t,timer))
	pose.nod = pose.swing*(0.23*absf(sin(t*10)) if kind=="cough" else (-0.12 if kind=="sip" else 0.045*sin(t*13)))
	cup.visible = kind in ["bite","sip"]
	if cup.visible:
		var sk: Skeleton3D = rig._skeleton
		cup.global_position = sk.to_global(sk.get_bone_global_pose(sk.find_bone("Wrist.R")).origin)+Vector3.UP*0.045
		cup.scale = Vector3(0.1,0.065,0.1) if kind=="sip" else Vector3(0.16,0.045,0.16)
		steam.position = cup.position
		steam.emitting = true
