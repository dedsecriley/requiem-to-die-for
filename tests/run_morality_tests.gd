extends SceneTree
## Automated QA Suite for "The War Within — Humanity and Regression"
## Verifies bounds, duplicate rejection, self-defence/trauma exclusions, witness-based NPC reactions,
## Doña Rosa physical vertical slice, reward claiming & consumption, combat thresholds, non-stacking
## base-value modifiers, save/load round trips, legacy save compatibility, cinematic preview isolation,
## and essential NPC softlock prevention.

var _passed: int = 0
var _failed: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed.append(msg)
		printerr("[MORALITY FAIL] %s" % msg)


func _run() -> void:
	var gs := root.get_node("GameState")
	var mm := root.get_node("MoralityManager")
	var sm := root.get_node("SaveManager")
	var hs := root.get_node("HealthSystem")
	var cd := root.get_node("CinematicDirector")
	var am := root.get_node("AudioManager")

	_assert(mm != null, "MoralityManager autoload must be registered")
	mm.call("reset_state_for_tests", 25, 0)
	gs.set("combat_authorized", false)

	# 1. Humanity & Regression initial bounds and clamping (0-100)
	_assert(int(mm.call("get_humanity")) == 25, "Starting humanity should be 25")
	_assert(int(mm.call("get_regression")) == 0, "Starting regression should be 0")

	for i in range(10):
		mm.call("record_event", "bound_hum_%d" % i, "spare_surrendered_opponent", "npc_neighbor_01")
	_assert(int(mm.call("get_humanity")) == 100, "Humanity must clamp at 100")

	mm.call("reset_state_for_tests", 25, 0)
	for i in range(5):
		mm.call("record_event", "bound_reg_%d" % i, "kill_innocent_npc", "npc_neighbor_01")
	_assert(int(mm.call("get_regression")) == 100, "Regression must clamp at 100")
	_assert(not bool(gs.get("combat_authorized")), "High regression must NEVER override combat_authorized")

	# 2. Duplicate event rejection
	mm.call("reset_state_for_tests", 25, 0)
	var first: Dictionary = mm.call("record_event", "dup_test_01", "help_tomas_delivery", "npc_tomas")
	var second: Dictionary = mm.call("record_event", "dup_test_01", "help_tomas_delivery", "npc_tomas")
	_assert(bool(first.get("accepted", false)), "First valid event must be accepted")
	_assert(not bool(second.get("accepted", true)) and str(second.get("reason", "")) == "duplicate_event_id", "Duplicate event ID must be rejected")
	_assert(int(mm.call("get_humanity")) == 35, "Humanity must only award once (+10 -> 35)")

	# 3. Self-defence, wartime authorized, scripted unavoidable & trauma/nightmare exclusions
	mm.call("reset_state_for_tests", 25, 0)
	var sd: Dictionary = mm.call("record_event", "ex_sd_01", "unprovoked_assault", "npc_neighbor_01", {}, {}, false, true)
	var wt: Dictionary = mm.call("record_event", "ex_wt_01", "kill_innocent_npc", "", {"wartime_authorized": true}, {}, true, false)
	var sc: Dictionary = mm.call("record_event", "ex_sc_01", "intimidation", "npc_neighbor_01", {"scripted_unavoidable": true}, {}, false, false)
	var tr: Dictionary = mm.call("record_event", "ex_tr_01", "nightmare", "", {}, {}, false, false)
	_assert(not bool(sd.get("accepted", true)) and str(sd.get("reason", "")) == "legitimate_self_defense", "Self-defence must not award regression")
	_assert(not bool(wt.get("accepted", true)), "Authorized wartime gameplay must not award regression")
	_assert(not bool(sc.get("accepted", true)), "Unavoidable scripted events must not award regression")
	_assert(not bool(tr.get("accepted", true)), "Nightmares/trauma must never award regression")
	_assert(int(mm.call("get_regression")) == 0, "Regression must remain 0 after all excluded events")

	# 4. Witness-based NPC memory & rumour propagation (non-omniscient!)
	mm.call("reset_state_for_tests", 25, 0)
	mm.call("record_event", "witness_reg_01", "unprovoked_assault", "npc_neighbor_01", {}, {"witnesses": ["npc_tomas"], "allow_rumour": false}, false, false)
	_assert(str(mm.call("get_npc_stance", "npc_neighbor_01")) == "avoidant", "Direct victim must become avoidant after assault")
	_assert(str(mm.call("get_npc_stance", "npc_tomas")) == "avoidant", "Direct witness must react to witnessed assault")
	_assert(str(mm.call("get_npc_stance", "npc_fisherman")) == "neutral", "Unwitnessed NPC without rumour must remain neutral (no omniscience)")

	# 5. Combat threshold transitions (0-19, 20-39, 40-59, 60-79, 80-100) & non-stacking base-value modifiers
	mm.call("reset_state_for_tests", 25, 0)
	var base_stats := {"aim_time": 0.40, "draw_time": 0.50, "reload_time": 2.00, "projectile_damage": 30.0}
	var expected_handling := [0.0, 0.05, 0.10, 0.15, 0.20]
	var expected_reload := [0.0, 0.0, 0.10, 0.10, 0.15]
	var sample_reg_vals := [0, 25, 45, 65, 85]
	for idx in range(5):
		gs.set("regression", sample_reg_vals[idx])
		_assert(int(mm.call("get_regression_tier")) == idx, "Regression %d must map to tier %d" % [sample_reg_vals[idx], idx])
		var mods: Dictionary = mm.call("get_combat_modifiers")
		_assert(is_equal_approx(float(mods["weapon_handling_speed_bonus"]), expected_handling[idx]), "Tier %d handling bonus mismatch" % idx)
		_assert(is_equal_approx(float(mods["reload_speed_bonus"]), expected_reload[idx]), "Tier %d reload bonus mismatch" % idx)
		_assert(is_equal_approx(float(mods["projectile_damage_multiplier"]), 1.0), "Projectile damage multiplier must stay 1.0")
		var eff_a: Dictionary = mm.call("apply_combat_modifiers", base_stats)
		var eff_b: Dictionary = mm.call("apply_combat_modifiers", base_stats)
		_assert(is_equal_approx(float(eff_a["aim_time"]), float(eff_b["aim_time"])), "Modifiers must compute from base values and never stack")
		_assert(is_equal_approx(float(eff_a["projectile_damage"]), 30.0), "Effective projectile damage must equal base damage")

	# 6. Essential mission NPC softlock prevention
	mm.call("reset_state_for_tests", 25, 0)
	mm.call("record_event", "softlock_reg_01", "unprovoked_assault", "npc_neighbor_01", {}, {"witnesses": [], "allow_rumour": false}, false, false)
	gs.set("regression", 90)
	_assert(bool(mm.call("can_npc_refuse_optional_service", "npc_neighbor_01", false)), "Optional NPC with avoidant stance may refuse optional service")
	_assert(not bool(mm.call("can_npc_refuse_optional_service", "npc_neighbor_01", true)), "Essential mission NPC must NEVER refuse service / softlock campaign")

	# 7. Canonical prohibited-substance check in HealthSystem.apply_nourishment
	var bad_drink: Dictionary = hs.call("apply_nourishment", 10.0, 10.0, "cold_cerveza_alcohol")
	var bad_coffee: Dictionary = hs.call("apply_nourishment", 10.0, 10.0, "double_espresso_coffee")
	_assert(not bool(bad_drink.get("applied", true)), "Alcohol nourishment must be rejected")
	_assert(not bool(bad_coffee.get("applied", true)), "Coffee nourishment must be rejected")

	# 8. Cinematic replay / preview isolation
	mm.call("reset_state_for_tests", 30, 10)
	cd.call("begin_preview")
	var prev_res: Dictionary = mm.call("record_event", "preview_iso_01", "kill_innocent_npc", "npc_dona_rosa")
	_assert(not bool(prev_res.get("accepted", true)) and str(prev_res.get("reason", "")) == "cinematic_preview_isolated", "Cinematic preview must reject morality mutation")
	cd.call("restore_preview")
	_assert(int(mm.call("get_humanity")) == 30 and int(mm.call("get_regression")) == 10, "State must remain untouched after preview restore")

	# 9. End-to-End Playable Vertical Slice: Doña Rosa produce favor -> Fruit Basket -> Save/Load -> Consume
	mm.call("reset_state_for_tests", 25, 0)
	var m_mgr := root.get_node("MissionManager")
	m_mgr.call("start_mission", "mission_01")
	var world_scene: PackedScene = load("res://scenes/missions/mission_01/mission_01_world.tscn")
	var world := world_scene.instantiate()
	root.add_child(world)
	await process_frame

	gs.call("set_mode", 2) # ON_FOOT
	var player: Node3D = world.get("player")
	var rosa: Node3D = world.get_node("npc_dona_rosa")
	var crate: Node3D = world.get("dona_rosa_crate")
	var basket: Node3D = world.get("dona_rosa_basket")
	_assert(rosa != null and crate != null and basket != null, "Vertical slice actors and props must exist in Puerto Solís")
	_assert(bool(crate.call("can_interact")), "Doña Rosa produce crate must be interactable before completion")
	_assert(not bool(basket.call("can_interact")), "Wicker fruit basket must not be claimable before helping Doña Rosa")

	rosa.call("interact", player)
	_assert(bool(gs.call("get_flag", "dona_rosa_produce_requested", false)), "Talking to Doña Rosa must set produce request flag")

	crate.call("interact", player)
	_assert(int(mm.call("get_humanity")) == 37, "Helping Doña Rosa must increase Humanity from 25 to 37 (+12)")
	_assert(not bool(crate.call("can_interact")), "Produce crate must not be re-exploitable after completion")
	_assert(bool(basket.call("can_interact")) and basket.visible, "Physical wicker fruit basket must appear after helping Doña Rosa")

	basket.call("interact", player)
	_assert(not bool(basket.call("can_interact")) and not basket.visible, "Fruit basket must hide and lock after claiming")
	_assert(not bool(mm.call("claim_reward", "reward_wicker_fruit_basket")), "Claiming same reward twice must fail")

	# Save / Load round trip
	var slot := "morality_qa_slot"
	_assert(bool(sm.call("save_game", slot, world.call("checkpoint_state"))), "SaveManager must persist morality state")
	mm.call("reset_state_for_tests", 0, 0)
	var loaded_world: Dictionary = sm.call("load_game", slot)
	_assert(not loaded_world.is_empty(), "SaveManager must reload morality test slot")
	_assert(int(mm.call("get_humanity")) == 37, "Humanity (37) must persist across save/load")
	_assert(bool(mm.call("has_processed_event", "favor_dona_rosa_produce_01")), "Processed favor event must persist across save/load")
	world.call("restore_world_state", loaded_world)
	_assert(not bool(crate.call("can_interact")), "Reloading save must not allow re-farming Doña Rosa's produce crate")

	# Consume physical fruit basket via HealthSystem
	hs.set("health", 70.0)
	hs.set("stamina", 50.0)
	var cons: Dictionary = mm.call("consume_reward", "reward_wicker_fruit_basket")
	_assert(bool(cons.get("consumed", false)), "Fruit basket must be consumable from reward ledger")
	_assert(float(hs.get("health")) > 85.0 and float(hs.get("stamina")) > 80.0, "Consuming fruit basket must restore Health & Stamina")
	var cons_again: Dictionary = mm.call("consume_reward", "reward_wicker_fruit_basket")
	_assert(not bool(cons_again.get("consumed", true)), "Depleted fruit basket cannot be consumed twice")

	# 10. Older save (v1.1.0 without morality fields) backward compatibility
	var legacy_slot := "morality_legacy_v11"
	var legacy_path: String = sm.call("get_slot_path", legacy_slot)
	DirAccess.make_dir_recursive_absolute("user://saves")
	var lf := FileAccess.open(legacy_path, FileAccess.WRITE)
	lf.store_string(JSON.stringify({
		"schema_version": "1.1.0",
		"timestamp": "2026-01-01T00:00:00",
		"game_state": {
			"current_year": 1976,
			"current_location": "loc_neighborhood",
			"combat_authorized": false,
			"relationships": {"mateo": 72, "elena": 55, "community": 50, "syndicate_heat": 0},
			"business_state": {"name": "Warsaw Motor Works", "founded": false, "reputation": 0, "vehicles_owned": 0, "contracts_completed": 0, "ethics_score": 50},
			"story_flags": {"talked_to_dona_rosa": false},
			"npc_familiarity": {}
		},
		"mission_state": {"active_mission_id": "mission_01", "current_phase": 2, "current_objective": "Explore", "current_checkpoint": "gameplay_neighborhood", "completed_missions": []},
		"world_state": {"checkpoint": "gameplay_neighborhood"}
	}))
	lf.close()
	var leg_res: Dictionary = sm.call("load_game", legacy_slot)
	_assert(not leg_res.is_empty(), "Legacy 1.1.0 save without morality fields must load cleanly")
	_assert(int(mm.call("get_humanity")) == 25 and int(mm.call("get_regression")) == 0, "Legacy save must default to Humanity=25, Regression=0")

	# Clean up test save slots and scene tree cleanly
	DirAccess.remove_absolute(sm.call("get_slot_path", slot))
	DirAccess.remove_absolute(legacy_path)
	if am and am.has_method("stop_all"):
		am.call("stop_all")
	world.free()
	await process_frame

	print("Requiem to Die For Morality Tests: %d passed, %d failed." % [_passed, _failed.size()])
	# Release the scene before giving the real-time audio mixer a chance to drain.
	root.get_node("AudioManager").stop_all()
	if current_scene:
		current_scene.queue_free()
	for _step in 25:
		OS.delay_msec(10)
		await process_frame
	quit(0 if _failed.is_empty() else 1)
