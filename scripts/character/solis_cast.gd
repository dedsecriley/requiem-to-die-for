extends RefCounted

# Each row records the eye center, width between pupils, mouth Y and eye slope.
const FEATURES := [
	[170,104,58,159,0.15], [486,118,59,178,0.04], [780,105,58,159,-0.14], [1115,103,58,158,0.15],
	[161,422,57,478,-0.19], [483,404,57,453,-0.20], [799,412,58,476,0.05], [1130,414,58,461,-0.09],
	[153,727,58,786,-0.15], [468,710,58,761,-0.19], [804,725,59,779,-0.09], [1099,717,58,772,-0.18],
	[168,1046,57,1115,0.08], [478,1010,56,1059,-0.13], [789,1048,58,1103,-0.2], [1557,609,95,710,0.0],
	[223,170,95,266,0.0], [666,171,91,270,0.0], [1110,170,97,267,0.0], [1554,171,93,271,0.0],
	[226,613,90,711,0.0], [666,609,88,715,0.0], [1111,608,96,709,0.0],
]

const HEIGHTS := {
	"mateo":1.78, "elena":1.66, "hector":1.72, "rosa":1.60,
	"carmen":1.65, "tomas":1.74, "security":1.82, "traveler":1.68,
	"fisherman":1.71, "neighbor":1.76, "resident":1.70, "greeter":1.79,
	"visitor":1.84, "customer":1.71, "assistant":1.64, "memory_field":1.79,
	"squad_0_field":1.82, "squad_1_field":1.76, "squad_2_field":1.85, "squad_3_field":1.74,
	"squad_4_field":1.80, "squad_5_field":1.78, "squad_6_field":1.83,
}

static func skin(material: StandardMaterial3D) -> ShaderMaterial:
	var id := int(material.resource_name.trim_prefix("Solis"))
	var data: Array = FEATURES[id]
	var result := ShaderMaterial.new()
	result.shader = preload("res://scripts/character/solis_skin.gdshader")
	result.set_shader_parameter("atlas", preload("res://assets/kits/cast/solis_field.png") if id >= 15 else preload("res://assets/kits/cast/solis.png"))
	result.set_shader_parameter("complexion", material.albedo_color)
	result.set_shader_parameter("landmarks", Vector4(data[0], data[1], data[2], data[3]))
	result.set_shader_parameter("tilt", data[4])
	return result


static func dress(skeleton: Skeleton3D) -> void:
	for body: MeshInstance3D in skeleton.find_children("*Body*", "MeshInstance3D", true, false):
		for surface in body.mesh.get_surface_count():
			var fabric := body.mesh.surface_get_material(surface) as StandardMaterial3D
			if not fabric:
				continue
			var label := fabric.resource_name
			if not label.begins_with("Shirt") and not label.begins_with("Sleeve"):
				continue
			var cloth := ShaderMaterial.new()
			cloth.shader = preload("res://scripts/character/solis_cloth.gdshader")
			cloth.set_shader_parameter("style", label.get_slice("_", 0).to_int())
			cloth.set_shader_parameter("sleeve", label.begins_with("Sleeve"))
			cloth.set_shader_parameter("dye", fabric.albedo_color)
			body.set_surface_override_material(surface, cloth)
