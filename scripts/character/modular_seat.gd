extends SkeletonModifier3D
## Preserve the upper-body conversation clips while folding the modular rig at the hips and knees.

var wheel: Node3D
var seat_drop := 0.44
var field_pose: SkeletonModifier3D

func _process_modification() -> void:
	var skeleton := get_skeleton()
	for side in [".L", ".R"]:
		var thigh := skeleton.find_bone("UpperLeg" + side)
		var shin := skeleton.find_bone("LowerLeg" + side)
		if thigh < 0 or shin < 0:
			continue
		var upper := skeleton.get_bone_global_pose(thigh)
		var lower := skeleton.get_bone_global_pose(shin)
		var direction := (lower.origin - upper.origin).normalized()
		# Keep each ankle at its standing ground height while the pelvis descends.
		var leg_length := upper.origin.distance_to(lower.origin)
		var dy := clampf((lower.origin.y + seat_drop / skeleton.global_basis.y.length() - upper.origin.y) / leg_length,-0.45,0.45)
		var bend := Quaternion(direction,Vector3(0,dy,sqrt(1.0-dy*dy)))
		upper.basis = Basis(bend) * upper.basis
		skeleton.set_bone_global_pose(thigh, upper)
		# The cast uses independent foot controls. Translate each with its knee
		# so the ankle retains the animated offset and shoe orientation.
		var foot := skeleton.find_bone("Foot" + side)
		var knee := skeleton.get_bone_global_pose(shin).origin
		if foot >= 0 and skeleton.get_bone_parent(foot) != shin:
			var shoe := skeleton.get_bone_global_pose(foot)
			shoe.origin += knee - lower.origin
			skeleton.set_bone_global_pose(foot, shoe)
		lower.origin = knee
		skeleton.set_bone_global_pose(shin, lower)
		if field_pose and field_pose.amount < 0.01 and not field_pose.sleeping:
			var lateral := 1.0 if side == ".L" else -1.0
			var lap := knee + Vector3(0.035*lateral,0.13,-0.12)
			if is_instance_valid(wheel):
				lap = skeleton.to_local(wheel.to_global(Vector3(-.155*lateral,.064,0)))
			field_pose._bend(skeleton,"UpperArm"+side,"LowerArm"+side,"Wrist"+side,lap,Vector3(lateral,-1,-0.65))
			if is_instance_valid(wheel):
				field_pose._close_hand(skeleton, side, 0.85)
				field_pose.align_grip(skeleton, side, skeleton.to_global(lap), 0.75)
