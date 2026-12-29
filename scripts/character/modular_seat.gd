extends SkeletonModifier3D
## Preserve the upper-body conversation clips while folding the modular rig at the hips and knees.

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
		var bend := Quaternion(direction, Vector3.BACK)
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
