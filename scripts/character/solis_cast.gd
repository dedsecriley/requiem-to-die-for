extends RefCounted

# Front-facing atlas landmarks in pixels. Eye midpoint, pupil spacing, lip seam.
const FEATURES := [
	[165,124,59,186], [483,134,63,194], [785,120,62,182], [1108,125,61,185],
	[166,439,60,498], [478,423,63,482], [787,426,60,488], [1114,431,59,489],
	[165,744,62,809], [473,734,61,795], [797,745,62,804], [1106,735,61,797],
	[165,1051,60,1117], [477,1033,61,1091], [789,1068,61,1124], [1557,614,92,711],
	[224,176,92,269], [668,176,90,272], [1111,175,96,269], [1554,177,90,274],
	[225,615,91,712], [667,615,89,716], [1112,612,97,709],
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
	result.set_shader_parameter("spectacles", id == 1)
	result.set_shader_parameter("whisker_scale", {5: 0.48, 13: 0.95}.get(id, 0.0))
	return result


# Only immutable clothing is pooled. Faces retain actor-specific gaze and speech.
static var fabrics := {}

static func dress(skeleton: Skeleton3D) -> void:
	for body: MeshInstance3D in skeleton.find_children("*Body*", "MeshInstance3D", true, false):
		for surface in body.mesh.get_surface_count():
			var fabric := body.mesh.surface_get_material(surface) as StandardMaterial3D
			if not fabric:
				continue
			var label := fabric.resource_name
			if not label.begins_with("Shirt") and not label.begins_with("Sleeve"):
				continue
			var key := [label, fabric.albedo_color]
			if fabrics.has(key):
				body.set_surface_override_material(surface, fabrics[key])
				continue
			var cloth := ShaderMaterial.new()
			cloth.shader = preload("res://scripts/character/solis_cloth.gdshader")
			cloth.set_shader_parameter("style", label.get_slice("_", 0).to_int())
			cloth.set_shader_parameter("sleeve", label.begins_with("Sleeve"))
			cloth.set_shader_parameter("dye", fabric.albedo_color)
			fabrics[key] = cloth
			body.set_surface_override_material(surface, cloth)
