extends SkeletonModifier3D
## The modular rig faces local +Z. Apply gestures and balance after locomotion.
## The lower leg has no ankle child, so use the shin length for its end point.
var cycling := false
var pedal := 0.0
var armed := false
var community_carry := false
var crouch := 0.0
var pickup := 0.0
var brace := 0.0
var grip_target := Vector3.ZERO
var support_target := Vector3.ZERO
var lift := 0.0
var jump := 0.0
var fall := 0.0
var landing := 0.0
var gesture := ""
var amount := 0.0
var sleeping := false
var breath_time := 0.0


func _process(delta: float) -> void:
	breath_time += delta


func reset() -> void:
	gesture = ""
	amount = 0.0
	sleeping = false
	landing = 0.0
	jump = 0.0
	crouch = 0.0
	fall = 0.0
	pickup = 0.0
	brace = 0.0
	lift = 0.0


func _process_modification() -> void:
	var rig := get_skeleton()
	var body := rig.find_bone("Body")
	var pose := rig.get_bone_global_pose(body)
	pose.origin.y -= crouch * 0.34 + landing * 0.16
	if sleeping:
		pose.origin.y = 0.83
		pose.basis = Basis.IDENTITY
		pose.origin.z = 0.02 + sin(breath_time * 2.2) * 0.006
	pose.origin.y -= pickup * 0.53
	pose.basis = Basis(Vector3.RIGHT, pickup * 1.36 - fall * 0.45 + landing * 0.24 + jump * 0.1) * pose.basis
	rig.set_bone_global_pose(body,pose)
	var chest := rig.get_bone_global_pose(rig.find_bone("Chest")).origin
	for side in [".L",".R"]:
		var sign_x := 1.0 if side == ".L" else -1.0
		if sleeping:
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,chest+Vector3(0.23*sign_x,-0.42,0.07),Vector3(sign_x,-0.1,-1))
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
				"meal": hand = chest + Vector3(sign_x*0.15,-0.20,0.32)
				"shock": hand = chest + Vector3(sign_x*0.22,-0.25,0.35)
				"reach": hand = chest + Vector3(sign_x*0.25,0.23,0.34)
				"strike": hand = chest + Vector3(-0.28,0.17,0.34) if side == ".R" else wrist
				"work": hand = chest + Vector3(sign_x*0.14,-0.24,0.41)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,wrist.lerp(hand,amount),Vector3(sign_x,-1,-0.4))
		elif brace > 0.0 and side == ".L":
			var wrist := rig.get_bone_global_pose(rig.find_bone("Wrist.L")).origin
			_bend(rig,"UpperArm.L","LowerArm.L","Wrist.L",wrist.lerp(Vector3(0.37,0.09,-0.47),brace),Vector3(1,0,-1))
		elif pickup > 0.0:
			var wrist := rig.get_bone_global_pose(rig.find_bone("Wrist"+side)).origin
			var hand := grip_target if side == ".R" else support_target
			var carry := chest + (Vector3(-0.075,-0.12,0.47) if side == ".L" else Vector3(-0.14,-0.11,0.19))
			var target := wrist.lerp(hand, pickup).lerp(carry, lift)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,target,Vector3(sign_x,0.55,-0.35))
			var wrist_id := rig.find_bone("Wrist"+side)
			var palm := rig.get_bone_global_pose(wrist_id)
			var fingers := Vector3(-sign_x * 0.14,-1,0.28).normalized()
			var grip_rotation := Quaternion(palm.basis.y.normalized(), fingers)
			palm.basis = Basis(Quaternion.IDENTITY.slerp(grip_rotation, pickup)) * palm.basis
			rig.set_bone_global_pose(wrist_id,palm)
		elif armed:
			var hand := chest + (Vector3(-0.075,-0.12,0.47) if side == ".L" else Vector3(-0.14,-0.11,0.19))
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,hand,Vector3(sign_x,-1,-0.45))
		elif jump > 0.0 or landing > 0.0:
			var hand := chest + Vector3(sign_x*0.34,-0.31+jump*0.27,0.02+sign_x*0.22)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,hand,Vector3(sign_x,-0.6,-1))
		elif fall > 0.0:
			var hand := chest + Vector3(sign_x * 0.35,0.28,0.34)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,hand,Vector3(sign_x,-0.5,-1))
		if cycling:
			var shoe := Vector3(sign_x*0.15,0.38+sign_x*cos(pedal)*0.14,0.12+sign_x*sin(pedal)*0.14)
			_bend(rig,"UpperLeg"+side,"LowerLeg"+side,"",shoe,Vector3(0,0,1))
			var foot_id := rig.find_bone("Foot"+side)
			if foot_id >= 0:
				var control := rig.get_bone_global_pose(foot_id)
				control.origin = shoe
				rig.set_bone_global_pose(foot_id,control)
		elif crouch > 0.0 or pickup > 0.0 or jump > 0.0 or landing > 0.0 or sleeping:
			var hip := rig.get_bone_global_pose(rig.find_bone("UpperLeg"+side)).origin
			var foot := Vector3(hip.x,0.07,0.09)
			if sleeping:
				foot = Vector3(hip.x,0.04,0.07)
			if pickup > 0.0:
				foot = Vector3(sign_x * 0.2, 0.07, 0.06 if side == ".L" else -0.24)
			if jump > 0.0:
				foot.y += (0.34 if side==".L" else 0.21) * jump
				foot.z += sign_x * 0.23 * jump
			_bend(rig,"UpperLeg"+side,"LowerLeg"+side,"",foot,Vector3(0,0,1))


func _bend(rig: Skeleton3D, upper: String, lower: String, end: String, target: Vector3, pole: Vector3) -> void:
	var a := rig.find_bone(upper)
	var b := rig.find_bone(lower)
	var c := rig.find_bone(end) if not end.is_empty() else -1
	var start := rig.get_bone_global_pose(a)
	var joint := rig.get_bone_global_pose(b)
	var tip := rig.get_bone_global_pose(c) if c >= 0 else joint.translated_local(Vector3.UP * 0.42)
	var first := start.origin.distance_to(joint.origin)
	var second := joint.origin.distance_to(tip.origin)
	var toward := (target - start.origin).normalized()
	var reach := clampf(start.origin.distance_to(target),absf(first-second)+0.001,first+second-0.001)
	var forward := (reach*reach+first*first-second*second)/(2.0*reach)
	var side := (pole - toward * pole.dot(toward)).normalized()
	var elbow := start.origin + toward*forward + side*sqrt(maxf(0, first*first-forward*forward))
	var stretch := Quaternion((joint.origin-start.origin).normalized(),(elbow-start.origin).normalized())
	start.basis = Basis(stretch) * start.basis
	rig.set_bone_global_pose(a,start)
	joint = rig.get_bone_global_pose(b)
	tip = rig.get_bone_global_pose(c) if c >= 0 else joint.translated_local(Vector3.UP * 0.42)
	var curl := Quaternion((tip.origin-joint.origin).normalized(),(target-joint.origin).normalized())
	joint.basis = Basis(curl) * joint.basis
	rig.set_bone_global_pose(b,joint)
