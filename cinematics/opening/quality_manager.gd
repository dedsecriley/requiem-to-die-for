extends Node
## Scalable Low / Medium / High Quality Profiles for the Opening Cinematic.
## Budget for the global 30 FPS render cap; keep 60 Hz physics.

enum QualityLevel { LOW, MEDIUM, HIGH }

var current_level: int = QualityLevel.MEDIUM


func detect_default_quality() -> int:
	return AccessibilityManager.opening_quality


func apply_profile(level: int, target_scene: Node) -> Dictionary:
	current_level = clampi(level, QualityLevel.LOW, QualityLevel.HIGH)
	var cfg := get_profile_config(current_level)
	if not target_scene:
		return cfg

	var env_node: WorldEnvironment = target_scene.find_child("OpeningWorldEnv", true, false)
	if env_node and env_node.environment:
		env_node.environment.volumetric_fog_enabled = bool(cfg["volumetric_fog"]) and RenderingServer.get_current_rendering_method() == "forward_plus"
		env_node.environment.fog_enabled = true

	var sun: DirectionalLight3D = target_scene.find_child("ValleySun", true, false)
	if sun:
		sun.shadow_enabled = bool(cfg["shadows"])
		sun.directional_shadow_max_distance = float(cfg["shadow_dist"])
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if current_level < QualityLevel.HIGH else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS

	for child in target_scene.find_children("*", "CPUParticles3D", true, false):
		var cp: CPUParticles3D = child
		var base_amt := int(cp.get_meta("base_amount", cp.amount))
		cp.set_meta("base_amount", base_amt)
		cp.amount = maxi(4, int(round(float(base_amt) * float(cfg["particle_scale"]))))

	return cfg


func get_profile_config(level: int) -> Dictionary:
	match level:
		QualityLevel.LOW:
			return {"name": "LOW", "vegetation_count": 32, "particle_scale": 0.35, "shadows": false, "shadow_dist": 35.0, "volumetric_fog": false}
		QualityLevel.MEDIUM:
			return {"name": "MEDIUM", "vegetation_count": 64, "particle_scale": 0.65, "shadows": true, "shadow_dist": 70.0, "volumetric_fog": false}
		_:
			return {"name": "HIGH", "vegetation_count": 110, "particle_scale": 1.0, "shadows": true, "shadow_dist": 120.0, "volumetric_fog": true}
