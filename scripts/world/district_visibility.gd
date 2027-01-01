extends RefCounted
## Only static dressing. Keep characters, triggers and collision live.

static func apply(world: Node3D) -> void:
	if OS.get_cmdline_user_args().has("--full-district-detail"):
		return
	var light_profile := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	for section in ["CoastalTerminal","Neighborhood","CoastalHighway","ScenicViewpoint","WilhelmHouse","TherapistClinic"]:
		var branch := world.get_node_or_null(section)
		if not branch: continue
		for mesh: MeshInstance3D in branch.find_children("*","MeshInstance3D",true,false):
			if mesh.skin or not mesh.mesh or not mesh.visible: continue
			var size := (mesh.global_basis.get_scale() * mesh.get_aabb().size).length()
			if size > 12: continue
			var limit := 38.0 if size < 1.5 else (84.0 if size < 5 else 164.0)
			if light_profile: limit *= 0.8
			if mesh.visibility_range_end == 0 or mesh.visibility_range_end > limit:
				mesh.visibility_range_end = limit
				mesh.visibility_range_end_margin = 4.0
			if size < (1.2 if light_profile else 0.5):
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.lod_bias = 0.55 if light_profile else 0.8
