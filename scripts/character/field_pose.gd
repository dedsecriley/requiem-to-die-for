extends SkeletonModifier3D
## The modular rig faces local +Z. Apply gestures and balance after locomotion.
## The lower leg has no ankle child, so use the shin length for its end point.
var recovery := -1.0
var hurdle_reach := 0.0
var stride_phase := -1.0
var aiming := false
var recoil := 0.0
var armed := false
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
var nod := 0.0
var sleeping := false
var breath_time := 0.0


func _process(delta: float) -> void:
	breath_time += delta


func reset() -> void:
	recovery = -1.0
	stride_phase = -1
	hurdle_reach = 0
	aiming = false
	recoil = 0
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
	pose.origin.y -= crouch * 0.34 + landing * 0.075
	if sleeping:
		pose.origin.y = 0.83
		pose.basis = Basis.IDENTITY
		pose.origin.z = 0.02 + sin(breath_time * 2.2) * 0.006
	pose.origin.y -= pickup * 0.435
	pose.basis = Basis(Vector3.RIGHT, pickup * 1.21 - fall * 0.45 + landing * 0.14 + jump * 0.35) * pose.basis
	rig.set_bone_global_pose(body,pose)
	if nod != 0:
		var head := rig.find_bone("Head")
		var neck := rig.get_bone_global_pose(head)
		neck.basis = Basis(Vector3.RIGHT,nod) * neck.basis
		rig.set_bone_global_pose(head,neck)
	var chest := rig.get_bone_global_pose(rig.find_bone("Chest")).origin
	for side in [".L",".R"]:
		var sign_x := 1.0 if side == ".L" else -1.0
		if sleeping:
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,chest+Vector3(0.23*sign_x,-0.42,0.07),Vector3(sign_x,-0.1,-1))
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
			var target := wrist.lerp(hand.lerp(carry,lift),clampf(pickup+lift,0,1))
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,target,Vector3(sign_x,-0.65,-0.45))
			var wrist_id := rig.find_bone("Wrist"+side)
			var palm := rig.get_bone_global_pose(wrist_id)
			var fingers := Vector3(-sign_x * 0.12,-1,0.10).normalized()
			var grip_rotation := Quaternion(palm.basis.y.normalized(), fingers)
			palm.basis = Basis(Quaternion.IDENTITY.slerp(grip_rotation, pickup)) * palm.basis
			rig.set_bone_global_pose(wrist_id,palm)
			_close_hand(rig,side,smoothstep(0.85,1.0,pickup+lift))
		elif armed:
			var hand := chest + (Vector3(-0.075,-0.12,0.47) if side == ".L" else Vector3(-0.14,-0.11,0.19))
			if aiming:
				hand = chest + Vector3(-0.12,0.035, (0.48 if side == ".L" else 0.19)-recoil*0.055)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,hand,Vector3(sign_x,-1,-0.45))
		elif jump > 0.0 or landing > 0.0:
			# Counter-swing opposite the raised knee, fading with the tuck.
			_pitch(rig, "UpperArm"+side, sign_x * jump * 0.48 - landing * 0.22)
			_pitch(rig, "LowerArm"+side, -jump * 0.62 - landing * 0.25)
		elif fall > 0.0:
			var hand := chest + Vector3(sign_x * 0.35,0.28,0.34)
			_bend(rig,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,hand,Vector3(sign_x,-0.5,-1))
		if armed and pickup <= 0.0:
			_close_hand(rig,side,1.0)
		if recovery >= 0:
			_recovery_leg(rig,side,sign_x)
		elif stride_phase >= 0:
			_run_leg(rig,side)
		elif jump > 0.0 or landing > 0.0:
			var lead: bool = side == ".L"
			_pitch(rig, "UpperLeg"+side, -(0.92 if lead else 0.32) * jump - landing * 0.56)
			_pitch(rig, "LowerLeg"+side, (1.15 if lead else 1.02) * jump + landing * 0.84)
			# Foot bones are root children. Follow the shin without twisting the shoe.
			var shin := rig.find_bone("LowerLeg"+side)
			var foot_id := rig.find_bone("Foot"+side)
			var ankle := rig.get_bone_global_rest(foot_id)
			var offset := rig.get_bone_global_rest(shin).affine_inverse() * ankle.origin
			ankle.origin = rig.get_bone_global_pose(shin) * offset
			ankle.basis = Basis(Vector3.RIGHT, jump * (0.18 if lead else 0.48)) * ankle.basis
			rig.set_bone_global_pose(foot_id, ankle)
		elif crouch > 0.0 or pickup > 0.0 or sleeping:
			var hip := rig.get_bone_global_pose(rig.find_bone("UpperLeg"+side)).origin
			var foot := Vector3(hip.x,0.07,0.09)
			if sleeping:
				foot = Vector3(hip.x,0.04,0.07)
			if pickup > 0.0:
				foot = Vector3(sign_x * 0.2, 0.07, 0.06 if side == ".L" else -0.24)
			_bend(rig,"UpperLeg"+side,"LowerLeg"+side,"",foot,Vector3(0,0,1))


func _close_hand(rig: Skeleton3D, side: String, weight: float) -> void:
	var wrist := rig.get_bone_global_pose(rig.find_bone("Wrist"+side))
	var center := wrist.origin + wrist.basis.y*0.062
	for finger in ["Index","Middle","Ring","Pinky"]:
		for joint in [2,3]:
			var bone := rig.find_bone(finger+str(joint)+side)
			if bone < 0:
				continue
			var pose := rig.get_bone_global_pose(bone)
			var curl := Quaternion(pose.basis.y.normalized(),(center-pose.origin).normalized())
			pose.basis = Basis(Quaternion.IDENTITY.slerp(curl,weight*0.31))*pose.basis
			rig.set_bone_global_pose(bone,pose)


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
	var toward := (target - start.origin).normalized()
	var reach := clampf(start.origin.distance_to(target),absf(first-second)+0.001,first+second-0.001)
	var forward := (reach*reach+first*first-second*second)/(2.0*reach)
	var side := (pole - toward * pole.dot(toward)).normalized()
	var elbow := start.origin + toward*forward + side*sqrt(maxf(0, first*first-forward*forward))
	var stretch := Quaternion((joint.origin-start.origin).normalized(),(elbow-start.origin).normalized())
	start.basis = Basis(stretch) * start.basis
	rig.set_bone_global_pose(a,start)
	joint = rig.get_bone_global_pose(b)
	tip = rig.get_bone_global_pose(c) if c >= 0 else joint.translated_local(offset)
	var curl := Quaternion((tip.origin-joint.origin).normalized(),(target-joint.origin).normalized())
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
