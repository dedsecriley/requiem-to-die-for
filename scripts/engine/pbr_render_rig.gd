extends RefCounted
## PhysicallyBasedRenderRig — Bloodshot-inspired AgX filmic tonemapping, dynamic wet-surface SSR,
## and scalable SSAO/SSIL/glow quality tiers for Godot 4.8 Vulkan Forward+.

enum QualityTier { LOW = 0, MEDIUM = 1, HIGH = 2 }


static func _resolve_tier(tier_arg: Variant) -> int:
	if tier_arg is int:
		return clampi(tier_arg, QualityTier.LOW, QualityTier.HIGH)
	var label := str(tier_arg).strip_edges().to_lower()
	if label == "low":
		return QualityTier.LOW
	if label == "high":
		return QualityTier.HIGH
	return QualityTier.MEDIUM


static func apply_to_environment(env: Environment, tier_arg: Variant = QualityTier.MEDIUM, wetness: float = 0.0) -> void:
	if env == null:
		return
	var tier := _resolve_tier(tier_arg)
	var method := RenderingServer.get_current_rendering_method()
	var is_forward := method == "forward_plus" or method == "dummy"
	# AgX filmic tonemapping (matching Bloodshot's AgX/OCIO look)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.glow_enabled = tier >= QualityTier.MEDIUM
	env.glow_intensity = 0.24
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.15

	if is_forward:
		env.ssao_enabled = tier >= QualityTier.MEDIUM
		env.ssao_radius = 1.15
		env.ssao_intensity = 1.35 if tier == QualityTier.HIGH else 0.95
		env.ssil_enabled = tier == QualityTier.HIGH
		# Dynamic Screen-Space Reflections when surfaces are wet from rain/storm
		env.ssr_enabled = tier >= QualityTier.MEDIUM and wetness > 0.12
		env.ssr_max_steps = 48 if tier == QualityTier.HIGH else 28
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 1.8
	else:
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.ssr_enabled = false


static func apply_wetness_to_materials(mats: Array[StandardMaterial3D], wetness: float) -> void:
	var w := clampf(wetness, 0.0, 1.0)
	for mat in mats:
		if not is_instance_valid(mat):
			continue
		mat.roughness = clampf(0.88 - w * 0.68, 0.14, 0.88)
		mat.metallic_specular = clampf(0.42 + w * 0.38, 0.42, 0.82)
