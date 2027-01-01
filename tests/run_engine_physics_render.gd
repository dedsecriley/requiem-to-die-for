extends SceneTree
## Automated verification of the Bloodshot-inspired PBR Render Rig, EnginePhysicsCore,
## PhysicsCharacterBridge Newtonian pushing, CCD anti-tunneling, and promoted 1976 GLB props.

const PBRRig := preload("res://scripts/engine/pbr_render_rig.gd")
const CharacterBridge := preload("res://scripts/engine/physics_character_bridge.gd")

var _failures: Array[String] = []


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _initialize() -> void:
	call_deferred("_run_suite")


func _run_suite() -> void:
	print("=== Engine Physics & PBR Render Rig Verification ===")

	# 1. Verify EnginePhysicsCore autoload & 9.81 m/s^2 / 60 Hz constants
	var core := root.get_node_or_null("EnginePhysicsCore")
	_assert_true(core != null, "EnginePhysicsCore autoload is registered")
	var grav := float(ProjectSettings.get_setting("physics/3d/default_gravity", 0.0))
	var ticks := int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 0))
	_assert_true(absf(grav - 9.81) < 0.01, "Gravity is 9.81 m/s^2 (got %.2f)" % grav)
	_assert_true(ticks == 60, "Fixed physics tick rate is 60 Hz (got %d)" % ticks)

	# 2. Verify PhysicallyBasedRenderRig AgX tonemapper & Low/Medium/High tiers + wetness
	var env := Environment.new()
	PBRRig.apply_to_environment(env, "High", 0.85)
	_assert_true(env.tonemap_mode == Environment.TONE_MAPPER_AGX, "PBRRig enforces AgX filmic tonemapping")
	_assert_true(env.ssr_enabled and env.ssao_enabled, "High tier enables SSR (when wet) and SSAO")
	PBRRig.apply_to_environment(env, "Low", 0.85)
	_assert_true(not env.ssr_enabled and not env.ssao_enabled, "Low tier disables SSR and SSAO cleanly")

	var asphalt := StandardMaterial3D.new()
	asphalt.roughness = 0.88
	var mats: Array[StandardMaterial3D] = [asphalt]
	PBRRig.apply_wetness_to_materials(mats, 1.0)
	_assert_true(asphalt.roughness < 0.25, "Wetness=1.0 lowers asphalt PBR roughness for specular reflections (got %.2f)" % asphalt.roughness)
	PBRRig.apply_wetness_to_materials(mats, 0.0)
	_assert_true(asphalt.roughness > 0.80, "Wetness=0.0 restores dry asphalt PBR roughness (got %.2f)" % asphalt.roughness)

	# 3. Verify CCD anti-tunneling & Newtonian CharacterBody3D -> RigidBody3D push
	var arena := Node3D.new()
	root.add_child(arena)

	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 1 | 2 | 4 | 8
	var floor_cs := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(20.0, 0.4, 20.0)
	floor_cs.shape = floor_box
	floor_cs.position = Vector3(0.0, -0.2, 0.0)
	floor_body.add_child(floor_cs)
	arena.add_child(floor_body)

	var MovablePropScript := load("res://scripts/world/movable_prop.gd")
	var crate: RigidBody3D = MovablePropScript.new()
	crate.prop_mass_kg = 14.0
	crate.crate_visual = true
	crate.position = Vector3(0.0, 2.2, 0.0)
	arena.add_child(crate)

	await physics_frame
	await physics_frame
	_assert_true(crate.continuous_cd, "MovableProp registered with CCD enabled via EnginePhysicsCore")

	# Drop crate with fast downward velocity to verify zero floor tunneling
	crate.linear_velocity = Vector3(0.0, -14.0, 0.0)
	for _i in 45:
		await physics_frame
	_assert_true(crate.global_position.y >= 0.05 and crate.global_position.y < 1.2, "CCD prevents thin-floor tunneling (rest y=%.2f)" % crate.global_position.y)

	# Verify EnginePhysicsCore momentum-conserving impact solver + anti-double-hit cooldown
	var imp1: float = core.try_resolve_impact(floor_body, crate, Vector3(0, -6.0, 0), 0.0, 14.0, crate.global_position, 0.2)
	var imp2: float = core.try_resolve_impact(floor_body, crate, Vector3(0, -6.0, 0), 0.0, 14.0, crate.global_position, 0.2)
	_assert_true(imp1 > 10.0, "EnginePhysicsCore computes positive SI impulse (%.1f N·s)" % imp1)
	_assert_true(imp2 == 0.0, "EnginePhysicsCore enforces anti-double-hit cooldown")

	# Verify PhysicsCharacterBridge pushes RigidBody3D crate smoothly without exploding
	var char_body := CharacterBody3D.new()
	char_body.collision_layer = 2
	char_body.collision_mask = 1 | 4 | 8
	var char_cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	char_cs.shape = cap
	char_cs.position = Vector3(0.0, 0.88, 0.0)
	char_body.add_child(char_cs)
	char_body.position = Vector3(crate.global_position.x - 0.85, 0.05, crate.global_position.z)
	arena.add_child(char_body)
	await physics_frame

	var mesh := crate.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var bounds := (crate.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
	_assert_true(bounds.size.is_equal_approx(crate.prop_size) and bounds.get_center().length() < 0.001, "Crate art fits collider")
	var start_x := crate.global_position.x
	var pushes := 0
	var checked_glance := false
	for _i in 22:
		char_body.velocity = Vector3(3.6, 0.0, 0.0)
		var pre_v := char_body.velocity
		char_body.move_and_slide()
		if not checked_glance and char_body.get_slide_collision_count() > 0:
			for i in char_body.get_slide_collision_count():
				var contact := char_body.get_slide_collision(i)
				if contact.get_collider() == crate:
					var match_velocity := contact.get_collider_velocity()
					_assert_true(CharacterBridge.apply_rigid_body_pushes(char_body, match_velocity) == 0, "No push at matching speed")
					_assert_true(CharacterBridge.apply_rigid_body_pushes(char_body, match_velocity + contact.get_normal()) == 0, "No push while separating")
					checked_glance = true
					break
		pushes += CharacterBridge.apply_rigid_body_pushes(char_body, pre_v)
		await physics_frame
	_assert_true(checked_glance, "Contact checks ran")
	var dx := crate.global_position.x - start_x
	_assert_true(pushes > 0, "PhysicsCharacterBridge detects and pushes RigidBody3D (%d push contacts)" % pushes)
	_assert_true(dx > 0.08 and dx < 3.5, "Crate moves smoothly under character momentum without exploding (dx=%.3f m)" % dx)

	# 4. Verify promoted Bloodshot/Studio 1976 GLB assets exist and instantiate cleanly
	for asset_path in [
		"res://assets/bloodshot_generated/solis_ceramic_vessel.glb",
		"res://assets/bloodshot_generated/solis_harbor_bollard.glb",
	]:
		_assert_true(ResourceLoader.exists(asset_path), "Promoted Bloodshot GLB exists: " + asset_path)
		var scene := load(asset_path) as PackedScene
		_assert_true(scene != null, "Promoted Bloodshot GLB loads as PackedScene: " + asset_path)
		if scene:
			var inst := scene.instantiate()
			arena.add_child(inst)
			var meshes := inst.find_children("*", "MeshInstance3D", true, false)
			_assert_true(meshes.size() > 0, "Promoted Bloodshot GLB contains valid MeshInstance3D geometry: " + asset_path)

	arena.free()
	env = null
	asphalt = null
	mats.clear()
	# AudioServer releases playback references asynchronously on the mixer.
	# Stop actual playback and pump frames for wall-clock time, not simulated
	# fixed-fps time. Otherwise immediate quit can race WAV playback teardown.
	root.get_node("AudioManager").stop_all()
	var drain_until := Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < drain_until:
		await process_frame
		OS.delay_msec(5)

	if _failures.is_empty():
		print("ALL ENGINE PHYSICS & PBR RENDER TESTS PASSED.")
		quit(0)
	else:
		printerr("FAILED (%d): %s" % [_failures.size(), str(_failures)])
		quit(1)
