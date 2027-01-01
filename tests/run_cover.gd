extends SceneTree
## Exercise the actual fire path with both cameras and deterministic training targets.
class Target extends StaticBody3D:
	var is_sparring_target := true
	var hits := 0
	func receive_combat_hit(_damage, _force, _direction, _heavy):
		hits += 1

var failures := 0

func _init():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func box(body: StaticBody3D, z: float, layer: int):
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4, 4, 0.08)
	col.shape = shape
	body.add_child(col)
	body.position = Vector3(0, 1.25, z)
	body.collision_layer = layer
	root.add_child(body)

func run():
	var player = load("res://scripts/character/player_controller.gd").new()
	root.add_child(player)
	player.set_physics_process(false)
	var rig = load("res://scripts/character/character_rig.gd").new()
	rig.model_path = "res://assets/kits/cast/wilhelm.glb"
	player.attach_rig(rig)
	var game := root.get_node("GameState")
	game.set_mode(game.PlayerMode.ON_FOOT)
	game.combat_authorized = false
	var gun = player.weapons
	for i in gun.weapons.size():
		if gun.weapons[i].kind == "firearm":
			gun.index = i
			break
	var inv: Dictionary = gun.inventories[gun.equipped().id]
	var target := Target.new()
	box(target, -6, 2)
	var cover := StaticBody3D.new()
	box(cover, -2, 8)
	for first in [true, false]:
		player.is_first_person = first
		for layer in [1, 4, 8, 16, 0]:
			cover.collision_layer = layer
			cover.position.z = -2
			await physics_frame
			var camera: Camera3D = player.fp_camera if first else player.player_camera
			camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.25, 0 if first else 3))
			gun.cooldown = 0
			inv.ammo = 2
			var before := target.hits
			check(gun.fire(), "trigger")
			check(inv.ammo == 1 and gun.recoil > 0, "shot feedback")
			check(target.hits == before + (1 if layer == 0 else 0), "hit recipient layer " + str(layer))
			if layer:
				cover.position.z = -0.18
				await physics_frame
				gun.cooldown = 0
				check(not gun.fire() and inv.ammo == 1, "muzzle obstruction " + str(layer))
		check(gun.reload(), "start reload")
		gun.cancel_actions()
		check(gun.reload_remaining == 0 and inv.ammo == 1 and gun.recoil == 0, "cancel reload")
	check(not game.combat_authorized, "authorization unchanged")
	root.get_node("AudioManager").stop_tree_audio()
	player.queue_free()
	cover.queue_free()
	target.queue_free()
	for i in 12:
		OS.delay_msec(10)
		await process_frame
	print("Cover failures ", failures)
	quit(1 if failures else 0)
