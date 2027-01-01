extends SkeletonModifier3D
## The modular rig faces local +Z. Apply gestures and balance after locomotion.
## The lower leg has no ankle child, so use the shin length for its end point.
var climb_targets: Dictionary = {}
var climb_weight := 0.0
var climb_phase := 0.0
var climb_rope := false
var swim_weight := 0.0
var swim_effort := 0.0
var stroke_phase := 0.0
var dive_blend := 0.0
var combat_pose: Dictionary = {}
var equipped_spec: Dictionary = {}
var aim_direction := Vector3(0,0,1)
var reload_blend := 0.0
var recovery := -1.0
var hurdle_reach := 0.0
var stride_phase := -1.0
var aiming := false
var recoil := 0.0
var cycling := false
var pillion := false
var motorist := false
var pedal := 0.0
var swimming := false
var throwing := false
var toss := 0.0
var armed := false
var community_carry := false
var crouch := 0.0
var pickup := 0.0
var brace := 0.0
var grip_target := Vector3.ZERO
var support_target := Vector3.ZERO
var lift := 0.0
var jump := 0.0
var clip_assist := 1.0
var fall := 0.0
var landing := 0.0
var gesture := ""
var door_handle: Node3D
var door_hand := ".R"
var amount := 0.0
var stoop := 0.0
var nod := 0.0
var hand_scale := 1.0
var collapse := 0.0
var impact_collapse := 0.0
var impact_lean := 0.0
var impact_direction := Vector3.ZERO
var faint := false
var swing := 0.0
var cover: MeshInstance3D
var contact_point := Vector3.ZERO
var contact_weight := 0.0
var contact_side := ".R"
var squeeze := 0.0
var alertness := 0.0
var sleeping := false:
	set(value):
		sleeping = value
		if sleeping and not cover:
			cover = _bedspread()
			get_skeleton().add_child(cover)
		if cover:
			cover.visible = value
var contacts := {}
var contact_frame := -1
var breath_time := 0.0


func _process(delta: float) -> void:
	breath_time += delta
	if swim_weight > 0:
		stroke_phase = fmod(stroke_phase+delta*lerpf(2.4,4.1,clampf(swim_effort,0,1)),TAU)
	else:
		dive_blend = 0


func reset() -> void:
	nod = 0.0
	contact_weight = 0
	contact_side = ".R"
	squeeze = 0
	alertness = 0
	contacts.clear()
	climb_weight = 0.0
	climb_targets.clear()
	swim_weight = 0.0
	swimming = false
	dive_blend = 0.0
	swim_effort = 0.0
	combat_pose = {}
	recovery = -1.0
	stride_phase = -1
	hurdle_reach = 0
	aiming = false
	recoil = 0
	gesture = ""
	amount = 0.0
	sleeping = false
	swing = 0.0
	collapse = 0.0
	impact_collapse=0.0
	impact_lean=0.0
	impact_direction=Vector3.ZERO
	faint = false
	landing = 0.0
	jump = 0.0
	crouch = 0.0
	fall = 0.0
	pickup = 0.0
	brace = 0.0
	lift = 0.0


func _process_modification() -> void:
	var rig := get_skeleton()
	# Apply once per evaluated pose, before IK. The wrist stays anchored and
	# all finger chains inherit the same proportion in dialogue and action.
	if hand_scale != 1.0:
		for suffix in [".L",".R"]:
			var wrist_id := rig.find_bone("Wrist"+suffix)
			rig.set_bone_pose_scale(wrist_id,Vector3.ONE*hand_scale)
	if collapse > 0:
		_collapse_pose(rig)
		return
	if impact_collapse>0 and not sleeping and not CinematicDirector.is_playing and climb_weight<=0 and swim_weight<=0:
		_collapse_pose(rig,impact_collapse,impact_direction)
		return
	if climb_weight > 0.0 and not sleeping and not CinematicDirector.is_playing:
		_apply_climb(rig)
		return
	if swim_weight > 0.0 and not sleeping and not CinematicDirector.is_playing:
		_apply_swim(rig)
		return
	var ground := contact_frame == Engine.get_physics_frames() and not sleeping and jump == 0 and landing == 0 and not CinematicDirector.is_playing
	var body := rig.find_bone("Body")
	var pose := rig.get_bone_global_pose(body)
	if ground:
		var low := 0.0
		for hit in contacts.values():
			low = minf(low,hit.height)
		pose.origin.y += maxf(-0.18,low)
	pose.origin.y -= crouch * 0.34 + landing * 0.075
	if sleeping:
		pose.origin.y = 0.83
		pose.basis = Basis(Vector3.UP,0.09)
		pose.origin.z = 0.02 + sin(breath_time * 2.2) * 0.006
	var door_reach := smoothstep(0.0, 0.8, amount) if gesture == "door" and is_instance_valid(door_handle) else 0.0
	pose.origin.y -= 0.26 * door_reach
	pose.basis = Basis(Vector3.RIGHT, 0.51 * door_reach) * pose.basis
	pose.origin.y -= pickup * 0.48
	pose.basis = Basis(Vector3.RIGHT, stoop + pickup * 1.21 - fall * 0.45 + landing * 0.14 + jump * 0.35) * pose.basis
	if impact_lean>0 and not sleeping and not CinematicDirector.is_playing:
		pose.origin.y-=0.10*impact_lean
		pose.basis=Basis(Vector3.RIGHT,impact_direction.z*impact_lean*.32)*Basis(Vector3.BACK,-impact_direction.x*impact_lean*.28)*pose.basis
	rig.set_bone_global_pose(body,pose)
	if sleeping:
		var head_id := rig.find_bone("Head")
		var resting := rig.get_bone_global_pose(head_id)
		resting.basis = Basis(Vector3.UP,lerpf(-0.42,0.42,alertness)) * Basis(Vector3.RIGHT,0.12*(1-alertness)) * resting.basis
		rig.set_bone_global_pose(head_id,resting)
	if nod != 0:
		var head := rig.find_bone("Head")
		var neck := rig.get_bone_global_pose(head)
		neck.basis = Basis(Vector3.RIGHT,nod) * neck.basis
		rig.set_bone_global_pose(head,neck)
	var chest := rig.get_bone_global_pose(rig.find_bone("Chest")).origin
	for side in [".L",".R"]:
		var sign_x := 1.0 if side == ".L" else -1.0
		if sleeping:
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,chest + (Vector3(0.29,-0.44,0.01) if sign_x > 0 else Vector3(-0.29,-0.41,0.01)),Vector3(sign_x,-0.3,-1))
			_close_hand(rig,side,0.28)
		elif cycling and motorist:
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,chest+Vector3(sign_x*0.27,-0.39,0.47),Vector3(sign_x,-1,0))
			_close_hand(rig,side,0.82)
		elif cycling and pillion:
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,chest+Vector3(sign_x*0.22,-0.28,0.49),Vector3(sign_x,-1,0))
		elif cycling:
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,chest+Vector3(sign_x*0.26,-0.33,0.47),Vector3(sign_x,-1,0))
		elif community_carry:
			# Support a small wooden crate with both wrists; locomotion still animates the legs.
			var hand := chest + Vector3(sign_x * 0.28,-0.22,0.42)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,hand,Vector3(sign_x,-1,-0.4))
		elif gesture != "" and amount > 0.0:
			var wrist := rig.get_bone_global_pose(rig.find_bone("Wrist"+side)).origin
			var hand := chest + Vector3(sign_x*0.18,-0.15,0.36)
			match gesture:
				"embrace": hand = chest + Vector3(sign_x*0.26,0.03,0.46)
				"bite","sip","medicine","cough": hand = chest + Vector3(-0.2,-0.18,0.35).lerp(Vector3(-0.045,0.225 if gesture=="sip" else 0.19,0.185),swing) if side==".R" else wrist
				"wave": hand = chest + Vector3(-0.32+0.09*sin(breath_time*12.0),0.42,0.23) if side==".R" else wrist
				"brush": hand = chest + Vector3(-0.04+0.025*sin(breath_time*26.0),0.20,0.19) if side==".R" else wrist
				"collar": hand = chest + Vector3(sign_x*0.11,0.09,0.15)
				"watch": hand = chest + Vector3(sign_x*0.05,-0.04,0.36)
				"wipe","yawn": hand = chest + Vector3(-0.02,0.32 if gesture=="wipe" else 0.2,0.19) if side==".R" else wrist
				"meal": hand = chest + Vector3(sign_x*0.15,-0.20,0.32)
				"shock": hand = chest + Vector3(sign_x*0.22,-0.25,0.35)
				"reach": hand = chest + Vector3(sign_x*0.25,0.23,0.34)
				"push": hand = chest + Vector3(sign_x*0.18,0.04,0.2+swing*0.38)
				"guard": hand = chest + Vector3(sign_x*0.14,0.225,0.235)
				"strike": hand = chest + Vector3(-0.32,0.34,0.15).lerp(Vector3(-0.08,0.025,0.55),swing) if side == ".R" else wrist
				"door":
					hand = rig.to_local(door_handle.global_position) if side == door_hand and is_instance_valid(door_handle) else wrist
				"work": hand = chest + Vector3(sign_x*0.14,-0.24,0.41)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,wrist.lerp(hand,door_reach if gesture == "door" else amount),Vector3(sign_x,-1,-0.4))
			if door_reach > 0 and side == door_hand:
				_close_hand(rig,side,door_reach * .92)
				align_grip(rig,side,door_handle.global_position,door_reach)
			if gesture == "strike" and side == ".R":
				_close_hand(rig,side,amount)
		elif brace > 0.0 and side == ".L":
			var wrist := rig.get_bone_global_pose(rig.find_bone("Wrist.L")).origin
			_bend(rig,"UpperArm.L","LowerArm.L","Wrist.L",wrist.lerp(Vector3(0.37,0.09,-0.47),brace),Vector3(1,0,-1))
		elif pickup > 0.0:
			var wrist := rig.get_bone_global_pose(rig.find_bone("Wrist"+side)).origin
			var hand := grip_target if side == ".R" else support_target
			var carry := chest + (Vector3(-0.075,-0.12,0.47) if side == ".L" else Vector3(-0.14,-0.11,0.19))
			var target := wrist.lerp(hand.lerp(carry,lift),clampf(pickup+lift,0,1))
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,target,Vector3(sign_x,-0.65,-0.45))
			var wrist_id := rig.find_bone("Wrist"+side)
			var palm := rig.get_bone_global_pose(wrist_id)
			var fingers := Vector3(-sign_x * 0.12,-1,0.10).normalized()
			var grip_rotation := Quaternion(palm.basis.y.normalized(), fingers)
			palm.basis = Basis(Quaternion.IDENTITY.slerp(grip_rotation, pickup)) * palm.basis
			rig.set_bone_global_pose(wrist_id,palm)
			_close_hand(rig,side,smoothstep(0.85,1.0,pickup+lift))
		elif throwing:
			var hand := chest + Vector3(sign_x*0.22,-0.14,0.26)
			if side==".R":
				hand += Vector3(-0.05,0.54*sin(PI*toss),-0.38*sin(TAU*toss))
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,hand,Vector3(sign_x,-0.65,-0.4))
			if side==".R": _close_hand(rig,side,1-smoothstep(0.45,0.65,toss))
		elif armed:
			var hand := chest + (Vector3(-0.075,-0.12,0.47) if side == ".L" else Vector3(-0.14,-0.11,0.19))
			if aiming:
				hand = chest + Vector3(-0.12,0.035, (0.48 if side == ".L" else 0.19)-recoil*0.055)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,hand,Vector3(sign_x,-1,-0.45))
		elif jump > 0.0 or landing > 0.0:
			# Counter-swing opposite the raised knee, fading with the tuck.
			_pitch(rig, "UpperArm"+side, (sign_x * jump * 0.48 - landing * 0.22) * clip_assist)
			_pitch(rig, "LowerArm"+side, (-jump * 0.62 - landing * 0.25) * clip_assist)
		elif fall > 0.0:
			var hand := chest + Vector3(sign_x * 0.35,0.28,0.34)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,hand,Vector3(sign_x,-0.5,-1))
		if armed and pickup <= 0.0:
			_close_hand(rig,side,1.0)
		if cycling:
			var shoe := Vector3(sign_x*0.15,0.38+sign_x*cos(pedal)*0.14,0.12+sign_x*sin(pedal)*0.14)
			if motorist:
				shoe = Vector3(sign_x*0.21,0.275,0.05)
			elif pillion:
				shoe = Vector3(sign_x*0.21,0.34,0.1)
			_bend(rig,"UpperLeg"+side,"LowerLeg"+side,"",shoe,Vector3(0,0,1))
			var foot_id := rig.find_bone("Foot"+side)
			if foot_id >= 0:
				var control := rig.get_bone_global_pose(foot_id)
				control.origin = shoe
				rig.set_bone_global_pose(foot_id,control)
		elif recovery >= 0:
			_recovery_leg(rig,side,sign_x)
		elif stride_phase >= 0:
			_run_leg(rig,side)
		elif jump > 0.0 or landing > 0.0:
			var lead: bool = side == ".L"
			_pitch(rig, "UpperLeg"+side, (-(0.92 if lead else 0.32) * jump - landing * 0.56) * clip_assist)
			_pitch(rig, "LowerLeg"+side, ((1.15 if lead else 1.02) * jump + landing * 0.84) * clip_assist)
			# Foot bones are root children. Follow the shin without twisting the shoe.
			var shin := rig.find_bone("LowerLeg"+side)
			var foot_id := rig.find_bone("Foot"+side)
			var ankle := rig.get_bone_global_rest(foot_id)
			var offset := rig.get_bone_global_rest(shin).affine_inverse() * ankle.origin
			ankle.origin = rig.get_bone_global_pose(shin) * offset
			ankle.basis = Basis(Vector3.RIGHT, jump * (0.18 if lead else 0.48)) * ankle.basis
			rig.set_bone_global_pose(foot_id, ankle)
		elif crouch > 0.0 or pickup > 0.0 or sleeping or door_reach > 0.0:
			var hip := rig.get_bone_global_pose(rig.find_bone("UpperLeg"+side)).origin
			var foot := Vector3(hip.x,0.07,0.09)
			if sleeping:
				foot = Vector3(hip.x+sign_x*0.072,0.083 if sign_x > 0 else 0.035,0.03)
			if pickup > 0.0:
				foot = Vector3(sign_x * 0.2, 0.07, 0.06 if side == ".L" else -0.24)
			_bend(rig,"UpperLeg"+side,"LowerLeg"+side,"",foot,Vector3(sign_x*1.3 if sleeping else 0.0,0,1))
			if sleeping:
				var shin := rig.find_bone("LowerLeg"+side)
				var ankle_id := rig.find_bone("Foot"+side)
				var ankle := rig.get_bone_global_rest(ankle_id)
				ankle.origin = rig.get_bone_global_pose(shin)*(rig.get_bone_global_rest(shin).affine_inverse()*ankle.origin)
				ankle.basis = Basis(Vector3.UP,sign_x*0.38)*Basis(Vector3.RIGHT,0.25)*ankle.basis
				rig.set_bone_global_pose(ankle_id,ankle)

		if ground and contacts.has(side):
			_plant_foot(rig,side,contacts[side])

	if contact_weight > 0:
		var hand_id := rig.find_bone("Wrist"+contact_side)
		var current := rig.get_bone_global_pose(hand_id).origin
		var goal := current.lerp(rig.to_local(contact_point),contact_weight)
		_bend(rig,"UpperArm"+contact_side,"LowerArm"+contact_side,"Wrist"+contact_side,goal,Vector3(1 if contact_side==".L" else -1,-1,-0.4))
		_close_hand(rig,contact_side,squeeze)

	# Applied after locomotion/ground correction; sleeping and cinematic poses own the rig.
	if armed and not sleeping and not CinematicDirector.is_playing and not equipped_spec.is_empty():
		_apply_weapon_pose(rig)
	if not combat_pose.is_empty() and not sleeping and not CinematicDirector.is_playing and recovery < 0 and jump <= 0:
		_apply_combat(rig)


func _apply_climb(rig: Skeleton3D) -> void:
	var chest := rig.get_bone_global_pose(rig.find_bone("Chest")).origin
	for side in [".L", ".R"]:
		var sign_x := 1.0 if side == ".L" else -1.0
		var wrist_id := rig.find_bone("Wrist"+side)
		var wrist := rig.get_bone_global_pose(wrist_id).origin
		var grip := chest + Vector3(sign_x*(0.075 if climb_rope else 0.24),0.16,0.42)
		if climb_targets.has("Wrist"+side):
			grip = rig.to_local(climb_targets["Wrist"+side])
		_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,wrist.lerp(grip,climb_weight),Vector3(sign_x,-1,-0.5))
		_close_hand(rig,side,climb_weight)
		var shin := rig.find_bone("LowerLeg"+side)
		var foot_id := rig.find_bone("Foot"+side)
		var ankle := rig.get_bone_global_rest(foot_id)
		var offset := rig.get_bone_global_rest(shin).affine_inverse()*ankle.origin
		var foot := rig.get_bone_global_pose(shin)*offset
		if climb_targets.has("Foot"+side):
			var target := rig.to_local(climb_targets["Foot"+side])
			_bend(rig,"UpperLeg"+side,"LowerLeg"+side,"",foot.lerp(target,climb_weight),Vector3(sign_x*0.2,0,1))
		else:
			# Natural suspended leg posture when hanging on a zipline without foothold targets.
			_pitch(rig,"UpperLeg"+side,(-0.20 if side == ".L" else -0.10)*climb_weight)
			_pitch(rig,"LowerLeg"+side,(0.58 if side == ".L" else 0.44)*climb_weight)
		ankle.origin = rig.get_bone_global_pose(shin)*offset
		rig.set_bone_global_pose(foot_id,ankle)


func _apply_swim(rig: Skeleton3D) -> void:
	# The capsule stays vertical. Raise the pelvis as the body rolls prone
	# so the mouth remains near the surface until a deliberate dive.
	var effort := smoothstep(0.04,0.95,swim_effort)
	var reach := maxf(effort,dive_blend)
	var pitch := lerpf(0.36,1.19,reach)+0.41*dive_blend
	var body := rig.find_bone("Body")
	var pelvis := rig.get_bone_global_pose(body)
	pelvis.origin.y = lerpf(0.69,0.98,reach)+0.022*sin(stroke_phase*2.0)
	pelvis.basis = Basis(Vector3.FORWARD,0.11*effort*sin(stroke_phase))*Basis(Vector3.RIGHT,pitch)*pelvis.basis
	rig.set_bone_global_pose(body,pelvis)
	_pitch(rig,"Head",-0.53*pitch*(1.0-dive_blend))
	var chest := rig.get_bone_global_pose(rig.find_bone("Chest")).origin
	for side in [".L", ".R"]:
		var sign_x := 1.0 if side == ".L" else -1.0
		var t := stroke_phase + (0.0 if side == ".L" else PI)
		var scull := Vector3(sign_x*(0.38+0.10*cos(t)),-0.16+0.05*sin(t),0.24)
		var pull := Vector3(sign_x*(0.29+0.10*sin(t)),-0.10-0.23*sin(t),0.08+0.44*cos(t))
		var wrist := chest+scull.lerp(pull,reach).rotated(Vector3.RIGHT,0.55*dive_blend)
		_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,wrist,Vector3(sign_x,-0.7,-0.2))
		_pitch(rig,"UpperLeg"+side,0.19*sin(t)-0.11)
		_pitch(rig,"LowerLeg"+side,0.26+0.19*cos(t))
		var shin := rig.find_bone("LowerLeg"+side)
		var foot := rig.find_bone("Foot"+side)
		var offset := rig.get_bone_global_rest(shin).affine_inverse()*rig.get_bone_global_rest(foot)
		rig.set_bone_global_pose(foot,rig.get_bone_global_pose(shin)*offset)


func _apply_combat(rig: Skeleton3D) -> void:
	var weight := clampf(float(combat_pose.get("weight",0)),0,1)
	var joints: Dictionary = combat_pose.get("joints",{})
	var body := rig.find_bone("Body")
	var pelvis := rig.get_bone_global_pose(body)
	pelvis.origin.y -= float(combat_pose.get("drop",0))*weight
	pelvis.origin.x += float(combat_pose.get("lean",0))*weight
	rig.set_bone_global_pose(body,pelvis)
	var chest_id := rig.find_bone("Chest")
	var chest := rig.get_bone_global_pose(chest_id)
	chest.basis = Basis(Vector3.UP,float(combat_pose.get("yaw",0))*weight)*chest.basis
	rig.set_bone_global_pose(chest_id,chest)
	for side: String in [".L",".R"]:
		var sign_x := 1.0 if side == ".L" else -1.0
		var wrist := rig.find_bone("Wrist"+side)
		var foot := rig.find_bone("Foot"+side)
		if joints.has("Wrist"+side):
			var target: Vector3 = joints["Wrist"+side]
			target = chest.origin + target
			target = rig.get_bone_global_pose(wrist).origin.lerp(target,weight)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,target,Vector3(sign_x,-1,-.35))
			_close_hand(rig,side,weight)
		if joints.has("Foot"+side) and bool(combat_pose.get("plant_feet",true)):
			var shoe := rig.get_bone_global_pose(foot)
			var goal: Vector3 = joints["Foot"+side]
			if goal.y < .09 and contacts.has(side):
				goal.y += float(contacts[side].height)
			goal = shoe.origin.lerp(goal,weight)
			_bend(rig,"UpperLeg"+side,"LowerLeg"+side,"",goal,Vector3(sign_x*.12,0,1))
			var shin := rig.find_bone("LowerLeg"+side)
			var offset := rig.get_bone_global_rest(shin).affine_inverse()*rig.get_bone_global_rest(foot).origin
			shoe.origin = rig.get_bone_global_pose(shin)*offset
			rig.set_bone_global_pose(foot,shoe)

	if bool(equipped_spec.get("two_handed",false)) and equipped_spec.get("kind")=="melee":
		var right := rig.get_bone_global_pose(rig.find_bone("Wrist.R"))
		var left := rig.get_bone_global_pose(rig.find_bone("Wrist.L"))
		var support := right.origin + right.basis.y*.20
		_bend(rig,"UpperArm.L","LowerArm.L","Wrist.L",left.origin.lerp(support,weight),Vector3(1,-1,-.35))
		_close_hand(rig,".L",weight)


func _apply_weapon_pose(rig: Skeleton3D) -> void:
	var chest := rig.get_bone_global_pose(rig.find_bone("Chest")).origin
	var aiming_dir := aim_direction.normalized() if aiming else Vector3(0,-.28,1).normalized()
	var right := chest + Vector3(-.16,-.20,.24)
	if aiming: right = chest + Vector3(-.12,.025,.33)
	right -= aiming_dir * recoil * 0.045
	right.y -= reload_blend * 0.15
	_bend(rig,"UpperArm.R","LowerArm.R","Wrist.R",right,Vector3(-1,-1,-.4))
	var wrist_id := rig.find_bone("Wrist.R")
	var wrist := rig.get_bone_global_pose(wrist_id)
	var up := Vector3.UP if absf(aiming_dir.y) < 0.999 else Vector3.FORWARD
	var model_basis := Basis.looking_at(aiming_dir,up)
	var grip_rot: Array = equipped_spec.get("grip_rot_deg",[90,0,0])
	var grip := Basis.from_euler(Vector3(deg_to_rad(float(grip_rot[0])),deg_to_rad(float(grip_rot[1])),deg_to_rad(float(grip_rot[2]))))
	var desired := (model_basis*grip.inverse()).orthonormalized()
	var original := wrist.basis.orthonormalized().get_rotation_quaternion()
	var target := desired.get_rotation_quaternion()
	var angle := original.angle_to(target)
	wrist.basis = Basis(original.slerp(target,minf(1.0,1.25/maxf(angle,.001))))
	rig.set_bone_global_pose(wrist_id,wrist)
	_close_hand(rig,".R",1)
	if bool(equipped_spec.get("two_handed",false)):
		var support := wrist.origin + aiming_dir*minf(.29,float(equipped_spec.get("length",.2))*.43)+model_basis * Vector3(-.045,.025,0)
		support = support.lerp(chest+Vector3(.10,-.26,.25),reload_blend)
		_bend(rig,"UpperArm.L","LowerArm.L","Wrist.L",support,Vector3(1,-1,-.35))
		_close_hand(rig,".L",.92)

func sample_ground(actor: CharacterBody3D, delta: float) -> void:
	var rig := get_skeleton()
	var space := actor.get_world_3d().direct_space_state
	if contact_frame != Engine.get_physics_frames()-1:
		contacts.clear()
	contact_frame = Engine.get_physics_frames()
	for side in [".L",".R"]:
		var shoe := rig.get_bone_global_pose(rig.find_bone("Foot"+side))
		var at := rig.to_global(shoe.origin)
		at.y = actor.global_position.y
		var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.26,at-Vector3.UP*0.32,1|4|8)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y < cos(actor.floor_max_angle):
			contacts.erase(side)
			continue
		var height := rig.to_local(hit.position).y
		var normal: Vector3 = (rig.global_basis.inverse()*hit.normal).normalized()
		if contacts.has(side):
			var previous: Dictionary = contacts[side]
			height = move_toward(previous.height,height,delta*3.2)
			normal = previous.normal.lerp(normal,1.0-exp(-22.0*delta)).normalized()
		var contact := {"height":height,"normal":normal,"delta":delta}
		# Carry the planted sole only across consecutive samples on the same static floor.
		if hit.collider is StaticBody3D:
			contact.floor_id = hit.collider_id
			var last: Dictionary = contacts.get(side, {})
			if last.get("floor_id") == hit.collider_id:
				for key in ["plant", "raw"]:
					if last.has(key):
						contact[key] = last[key]
		contacts[side] = contact


func _plant_foot(rig: Skeleton3D, side: String, hit: Dictionary) -> void:
	var id := rig.find_bone("Foot"+side)
	var shoe := rig.get_bone_global_pose(id)
	var rest := rig.get_bone_global_rest(id)
	# Preserve the swing height and toe roll from the walk/run clip.
	var lift_height := maxf(0.0,shoe.origin.y-rest.origin.y)
	var planted := 1.0-smoothstep(0.025,0.17,lift_height)
	var target := shoe.origin
	if hit.has("floor_id"):
		# A low foot can still be swinging forward. Acquire only at low world speed.
		var world := rig.to_global(target)
		var previous: Vector3 = hit.get("raw", world)
		var speed := (world-previous).slide(Vector3.UP).length() / maxf(hit.delta, 0.001)
		var anchor: Vector3 = hit.get("plant", world)
		var drift := (anchor-world).slide(Vector3.UP)
		if planted < 0.75 or speed > 1.25 or drift.length() > 0.085:
			hit.erase("plant")
		elif hit.has("plant") or (hit.has("raw") and speed < 0.8 and planted > 0.9):
			hit.strike = not hit.has("plant")
			hit.plant = anchor
			target = rig.to_local(world + drift.limit_length(0.045) * planted)
		hit.raw = world
	if planted <= 0.0:
		return
	target.y += float(hit.height)*planted
	_bend(rig,"UpperLeg"+side,"LowerLeg"+side,"",target,Vector3(0,0,1))
	var shin := rig.find_bone("LowerLeg"+side)
	var offset := rig.get_bone_global_rest(shin).affine_inverse()*rest.origin
	shoe.origin = rig.get_bone_global_pose(shin)*offset
	shoe.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,hit.normal),planted))*shoe.basis
	rig.set_bone_global_pose(id,shoe)


# Match the curled fingers to the visible prop after its cinematic handoff.
# Keep the wrist orientation and the authored arm lengths during the correction.
func align_grip(sk: Skeleton3D, side: String, target: Vector3, weight: float) -> void:
	var wrist := sk.find_bone("Wrist"+side)
	var palm := sk.get_bone_global_pose(wrist)
	var center := Vector3.ZERO
	for digit in ["Index4","Middle4","Ring4","Pinky4"]:
		var id := sk.find_bone(digit+side)
		if id < 0: return
		center += sk.get_bone_global_pose(id).origin*0.25
	var correction := (sk.to_local(target)-center).limit_length(0.09)*weight
	var sign_x := -1.0 if side == ".R" else 1.0
	_bend(sk,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,palm.origin+correction,Vector3(sign_x,-0.65,-0.45))
	palm.origin = sk.get_bone_global_pose(wrist).origin
	sk.set_bone_global_pose(wrist,palm)


func _close_hand(rig: Skeleton3D, side: String, weight: float) -> void:
	var wrist := rig.get_bone_global_pose(rig.find_bone("Wrist"+side))
	var center := wrist.origin + wrist.basis.y*0.055
	for finger in ["Index","Middle","Ring","Pinky"]:
		for joint in [1,2,3]:
			var bone := rig.find_bone(finger+str(joint)+side)
			if bone < 0:
				continue
			var pose := rig.get_bone_global_pose(bone)
			var curl := Quaternion(pose.basis.y.normalized(),(center-pose.origin).normalized())
			var amount := weight * (0.62 if joint == 1 else (0.78 if joint == 2 else 0.88))
			pose.basis = Basis(Quaternion.IDENTITY.slerp(curl,clampf(amount,0.0,1.0)))*pose.basis
			rig.set_bone_global_pose(bone,pose)
	for joint in [1,2]:
		var thumb := rig.find_bone("Thumb"+str(joint)+side)
		if thumb < 0:
			continue
		var pose := rig.get_bone_global_pose(thumb)
		var curl := Quaternion(pose.basis.y.normalized(),(center-pose.origin).normalized())
		pose.basis = Basis(Quaternion.IDENTITY.slerp(curl,clampf(weight*0.45,0.0,1.0)))*pose.basis
		rig.set_bone_global_pose(thumb,pose)


func _pitch(rig: Skeleton3D, bone: String, angle: float) -> void:
	var index := rig.find_bone(bone)
	var pose := rig.get_bone_global_pose(index)
	pose.basis = Basis(Vector3.RIGHT, angle) * pose.basis
	rig.set_bone_global_pose(index, pose)


func _bend(rig: Skeleton3D, upper: String, lower: String, end: String, target: Vector3, pole: Vector3) -> void:
	var a := rig.find_bone(upper)
	var b := rig.find_bone(lower)
	var c := rig.find_bone(end) if not end.is_empty() else -1
	var start := rig.get_bone_global_pose(a)
	var joint := rig.get_bone_global_pose(b)
	# The shoe is a root control. The bind offset gives the real shin endpoint.
	var offset := Vector3.ZERO
	if c < 0:
		var foot := rig.find_bone("Foot"+lower.right(2))
		offset = rig.get_bone_global_rest(b).affine_inverse()*rig.get_bone_global_rest(foot).origin
	var tip := rig.get_bone_global_pose(c) if c >= 0 else joint.translated_local(offset)
	var first := start.origin.distance_to(joint.origin)
	var second := joint.origin.distance_to(tip.origin)
	if first < 0.001 or second < 0.001:
		return
	var toward := (target - start.origin).normalized()
	if toward.is_zero_approx():
		toward = (tip.origin-start.origin).normalized()
	var reach := clampf(start.origin.distance_to(target),absf(first-second)+0.001,first+second-0.001)
	var forward := (reach*reach+first*first-second*second)/(2.0*reach)
	var side := (pole - toward * pole.dot(toward)).normalized()
	if side.is_zero_approx():
		side = toward.cross(Vector3.UP).normalized()
		if side.is_zero_approx(): side = Vector3.RIGHT
	var elbow := start.origin + toward*forward + side*sqrt(maxf(0, first*first-forward*forward))
	var stretch := Quaternion((joint.origin-start.origin).normalized(),(elbow-start.origin).normalized())
	start.basis = Basis(stretch) * start.basis
	rig.set_bone_global_pose(a,start)
	joint = rig.get_bone_global_pose(b)
	tip = rig.get_bone_global_pose(c) if c >= 0 else joint.translated_local(offset)
	var curl := Quaternion((tip.origin-joint.origin).normalized(),(start.origin+toward*reach-joint.origin).normalized())
	joint.basis = Basis(curl) * joint.basis
	rig.set_bone_global_pose(b,joint)


func _recovery_leg(rig: Skeleton3D, side: String, sign_x: float) -> void:
	var shin := rig.find_bone("LowerLeg"+side)
	var id := rig.find_bone("Foot"+side)
	var rest := rig.get_bone_global_rest(id)
	var offset := rig.get_bone_global_rest(shin).affine_inverse()*rest.origin
	var ankle := rig.get_bone_global_pose(shin)*offset
	var plant := smoothstep(0.66,0.92,recovery)
	var stance := Vector3(sign_x*0.19,0.055,0.09 if side == ".L" else -0.22)
	var target := ankle.lerp(stance,plant)
	target.y = maxf(target.y,0.05)
	if plant > 0 or ankle.y < 0.05:
		_bend(rig,"UpperLeg"+side,"LowerLeg"+side,"",target,Vector3(sign_x*0.38,0,1))
		ankle = rig.get_bone_global_pose(shin)*offset
	rest.origin = ankle
	rest.basis = Basis(Vector3.RIGHT,-1.32*(1-smoothstep(0.05,0.38,recovery)))*rest.basis
	rig.set_bone_global_pose(id,rest)


func _run_leg(rig: Skeleton3D, side: String) -> void:
	var left := side == ".L"
	var phase := fposmod(stride_phase + (0.5 if left else 0.0),1.0)
	var id := rig.find_bone("Foot"+side)
	var shoe := rig.get_bone_global_pose(id)
	# Contact moves backwards in rig space at exactly the actor's forward speed.
	var contact := 1.0-smoothstep(0.16,0.27,phase)
	if phase > 0.75:
		contact = smoothstep(0.91,1.0,phase)
	var cycle := phase-1.0 if phase > 0.75 else phase
	var planted := Vector3(shoe.origin.x,0.052,0.215-cycle*2.56/0.954)
	var target := shoe.origin.lerp(planted,contact)
	var tucked := Vector3(shoe.origin.x,0.38 if left else 0.47,0.39 if left else -0.39)
	target = target.lerp(tucked,smoothstep(0,0.82,jump))
	if not left:
		# Bring the trailing knee through before lowering the boot past the far edge.
		target.z += 0.44*hurdle_reach
		target.y += 0.1*hurdle_reach
	_bend(rig,"UpperLeg"+side,"LowerLeg"+side,"",target,Vector3(0,0,1))
	var shin := rig.find_bone("LowerLeg"+side)
	var offset := rig.get_bone_global_rest(shin).affine_inverse()*rig.get_bone_global_rest(id).origin
	shoe.origin = rig.get_bone_global_pose(shin)*offset
	shoe.basis = shoe.basis.slerp(rig.get_bone_global_rest(id).basis,contact*(1-jump))
	var tuck_basis := Basis(Vector3.RIGHT,0.14 if left else 0.75)*rig.get_bone_global_rest(id).basis
	shoe.basis = shoe.basis.slerp(tuck_basis,smoothstep(0.0,0.7,jump))
	rig.set_bone_global_pose(id,shoe)


# Local +Y runs from the footboard toward the pillow. The hem wraps the mattress.
func _bedspread() -> MeshInstance3D:
	var fabric := SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 49:
		var y := -0.19 + row*0.025
		for col in 41:
			var x := (col-20)*0.029
			var side := smoothstep(0.26,0.54,absf(x))
			var edge := smoothstep(0.55,0.58,absf(x))
			var height := 0.209 + 0.055*exp(-pow((y-0.42)/0.24,2.0))
			height += 0.057*exp(-pow((y-0.07)/0.10,2.0))
			height -= 0.022*cos(15*x+0.6)*(1.0-smoothstep(0.65,0.94,y))
			height = lerpf(height,-0.093,side) - edge*0.17
			height += 0.008*sin(42*x+5*y)+0.005*sin(24*y-8*x)
			height += smoothstep(0.92,1.01,y)*0.018
			height -= (1.0-smoothstep(-0.19,-0.055,y))*0.28*(1.0-side)
			fabric.set_color(Color("e3bb88") if row in [43,46] else Color("69332b"))
			fabric.add_vertex(Vector3(x,y+0.016*sin(12*x),height))
			if col and row:
				var i := row*41+col
				for index in [i-42,i-1,i,i-42,i,i-41]:
					fabric.add_index(index)
	fabric.generate_normals()
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.roughness = 0.96
	var result := MeshInstance3D.new()
	result.mesh = fabric.commit()
	result.material_override = cloth
	return result


# Solve in skeleton space (+Z forward). The root stays on the workshop floor.
func _collapse_pose(rig: Skeleton3D,phase:float=-1.0,away:Vector3=Vector3.ZERO) -> void:
	var t := collapse if phase<0 else phase
	var recoil_weight := smoothstep(0,0.16,t)*(1.0-smoothstep(0.16,0.44,t))
	var buckle := smoothstep(0.12,0.62,t)
	var hips := smoothstep(0.34,0.71,t)
	var roll := smoothstep(0.49,0.86,t)
	var settle := smoothstep(0.86,1.0,t)
	var side := -1.0 if faint else 1.0
	if phase>=0 and absf(away.x)>0.15: side=signf(away.x)
	var body := rig.find_bone("Body")
	var pelvis := rig.get_bone_global_pose(body)
	var drop := 0.29*buckle+0.42*hips
	if faint:
		drop -= 0.045*roll
	var pitch := (0.36 if faint else -0.22)*recoil_weight + 0.29*buckle*(1.0-roll) - 1.57*roll
	var twist := side*(0.13*buckle+0.31*roll-0.19*settle)
	# Wilhelm folds into the collapse and lists sideways. The customer recoils.
	var axis := 0.72*hips if faint else 0.0
	if phase>=0 and away.length_squared()>0.01:
		axis=atan2(-away.x,-away.z)*hips
	var turn := Basis(Vector3.UP,axis)
	if faint:
		pitch += 0.34*buckle*(1.0-roll)
		twist -= 0.55*roll
	var lean := turn*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,twist-axis)
	pelvis.basis = pelvis.basis.slerp(lean,smoothstep(0,0.12,t))
	pelvis.origin = pelvis.origin.lerp(Vector3(0.09*side*hips,0.865-drop,-0.08*recoil_weight-0.25*buckle-0.17*hips),smoothstep(0,0.12,t))
	rig.set_bone_global_pose(body,pelvis)
	_pitch(rig,"Head",0.19*recoil_weight+0.24*hips-0.22*settle)
	var chest := rig.get_bone_global_pose(rig.find_bone("Chest")).origin
	for suffix in [".L",".R"]:
		var x := 1.0 if suffix == ".L" else -1.0
		var lead := x == side
		var foot := rig.find_bone("Foot"+suffix)
		var ankle := rig.get_bone_global_pose(foot)
		var step := smoothstep(0.04,0.33,t) if lead else 0.0
		var slide := smoothstep(0.55,0.96,t)
		var goal := Vector3(x*(0.13+0.09*step+0.075*slide),0.045+0.092*sin(PI*step)+0.047*slide,0.055-0.21*step+slide*(0.39 if lead else 0.32))
		if faint:
			goal.x += (0.19 if lead else 0.03)*slide
			goal.z -= (0.16 if lead else 0.12)*slide
		var weight := smoothstep(0,0.16,t)
		var target := ankle.origin.lerp(goal,weight)
		var pole := Vector3(x*(0.16+0.72*slide),slide,1.0-slide)
		if faint:
			pole.x += 1.1*slide
			pole.y *= 0.56
		_bend(rig,"UpperLeg"+suffix,"LowerLeg"+suffix,"",target,pole)
		var shin := rig.find_bone("LowerLeg"+suffix)
		var offset := rig.get_bone_global_rest(shin).affine_inverse()*rig.get_bone_global_rest(foot).origin
		ankle.origin = rig.get_bone_global_pose(shin)*offset
		ankle.basis = Basis(Vector3.UP,x*slide*0.42)*Basis(Vector3.RIGHT,-1.22*slide)*ankle.basis
		rig.set_bone_global_pose(foot,ankle)
		var wrist := rig.get_bone_global_pose(rig.find_bone("Wrist"+suffix)).origin
		var reach := chest+Vector3(x*(0.32+0.12*recoil_weight),-0.21,0.19+0.11*recoil_weight)
		var brace_at := chest+Vector3(x*0.31,-0.45,-0.12)
		brace_at.y = maxf(0.075,brace_at.y)
		var rest := Vector3(x*(0.48 if lead else 0.39),0.095,-0.64 if lead else -0.69)
		if faint:
			rest = chest+Vector3(x*0.24,0,0.30)
			rest.y = 0.10 if lead else 0.30
		reach = reach.lerp(brace_at,smoothstep(0.25,0.59,t)).lerp(rest,smoothstep(0.57,0.94,t))
		var arm_pole := Vector3(x,lerpf(0.15,0.04,roll),lerpf(0.55,-0.45,roll))
		_bend(rig,"UpperArm"+suffix,"LowerArm"+suffix,"Wrist"+suffix,wrist.lerp(reach,weight),arm_pole)
		var wrist_id := rig.find_bone("Wrist"+suffix)
		var palm := rig.get_bone_global_pose(wrist_id)
		# Keep the imported finger pose and wrist roll. Limit extension relative
		# to the solved forearm instead of forcing every hand toward global +Z.
		var elbow := rig.get_bone_global_pose(rig.find_bone("LowerArm"+suffix)).origin
		var forearm := (palm.origin-elbow).normalized()
		var along := forearm.slide(Vector3.UP).normalized()
		if along.length_squared() < 0.5:
			along = Vector3(x,0,0)
		var flat := Quaternion(forearm,along)
		var angle := flat.get_angle()
		var support := smoothstep(0.42,0.68,t)*(1.0-smoothstep(0.08,0.23,palm.origin.y))
		var limit := minf(1.0,0.70/maxf(angle,0.001))
		var direction := Quaternion.IDENTITY.slerp(flat,support*limit)*forearm
		var align := Quaternion(palm.basis.y.normalized(),direction)
		palm.basis = Basis(Quaternion.IDENTITY.slerp(align,weight))*palm.basis
		rig.set_bone_global_pose(wrist_id,palm)
		if faint and squeeze > 0 and suffix == ".R":
			_close_hand(rig,suffix,squeeze)
