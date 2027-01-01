extends Node
## The War Within — Humanity and Regression systemic morality controller (1976 Puerto Solís).
## Uses GameState as the single source of persistent morality state, reuses existing relationship,
## familiarity, business, ethics, and story-flag systems, and enforces all canonical rules.

const CONFIG_PATH := "res://data/morality/war_within_config.json"

signal morality_changed(humanity: int, regression: int, event_id: String, action_type: String)
signal humanity_threshold_crossed(old_tier: int, new_tier: int, tier_label: String)
signal regression_threshold_crossed(old_tier: int, new_tier: int, tier_label: String)
signal reward_available(reward_id: String, source_npc_id: String, delivery_mode: String)
signal reward_claimed(reward_id: String, delivery_mode: String)
signal reward_consumed(reward_id: String, health_gained: float, stamina_gained: float)
signal notification_requested(message: String)

var config: Dictionary = {}


func _ready() -> void:
	_load_config()


func _load_config() -> void:
	if not FileAccess.file_exists(CONFIG_PATH):
		push_error("MoralityManager: config not found at %s" % CONFIG_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		config = parsed


func reset_state_for_tests(start_humanity: int = 25, start_regression: int = 0) -> void:
	GameState.humanity = clampi(start_humanity, 0, 100)
	GameState.regression = clampi(start_regression, 0, 100)
	GameState.processed_morality_events.clear()
	GameState.npc_moral_memories.clear()
	GameState.pending_rewards.clear()
	GameState.claimed_rewards.clear()
	GameState.reward_ledger.clear()
	GameState.narrative_consequences.clear()


func get_humanity() -> int:
	return GameState.humanity


func get_regression() -> int:
	return GameState.regression


func get_processed_event_count() -> int:
	return GameState.processed_morality_events.size()


func has_processed_event(event_id: String) -> bool:
	return GameState.processed_morality_events.has(event_id)


func get_humanity_tier(value: int = -1) -> int:
	var v := GameState.humanity if value < 0 else clampi(value, 0, 100)
	var tiers: Array = config.get("humanity_thresholds", [])
	for t in tiers:
		if v >= int(t.get("min", 0)) and v <= int(t.get("max", 100)):
			return int(t.get("tier", 0))
	return clampi(v / 20, 0, 4)


func get_humanity_tier_info(value: int = -1) -> Dictionary:
	var tier := get_humanity_tier(value)
	for t in config.get("humanity_thresholds", []):
		if int(t.get("tier", -1)) == tier:
			return t
	return {"tier": tier, "label": "Quiet Neighbor", "benefits": []}


func get_regression_tier(value: int = -1) -> int:
	var v := GameState.regression if value < 0 else clampi(value, 0, 100)
	var tiers: Array = config.get("regression_thresholds", [])
	for t in tiers:
		if v >= int(t.get("min", 0)) and v <= int(t.get("max", 100)):
			return int(t.get("tier", 0))
	return clampi(v / 20, 0, 4)


func get_regression_tier_info(value: int = -1) -> Dictionary:
	var tier := get_regression_tier(value)
	for t in config.get("regression_thresholds", []):
		if int(t.get("tier", -1)) == tier:
			return t
	return {
		"tier": tier,
		"label": "Civilian Restraint",
		"weapon_handling_speed_bonus": 0.0,
		"reload_speed_bonus": 0.0,
		"projectile_damage_multiplier": 1.0,
		"permitted_abilities": [],
	}


## Validates and records a systemic morality event (Humanity or Regression).
## Accepts stable event_id, action_type, npc_id, mission_context, witness_info, is_authorized, is_self_defense.
func record_event(
	event_id: String,
	action_type: String,
	npc_id: String = "",
	mission_context: Dictionary = {},
	witness_info: Dictionary = {},
	is_authorized: bool = false,
	is_self_defense: bool = false
) -> Dictionary:
	if event_id.strip_edges().is_empty():
		return {"accepted": false, "reason": "empty_event_id"}

	# Cinematic previews and replays must NEVER mutate persistent morality state.
	if CinematicDirector.is_previewing() or bool(mission_context.get("cinematic_preview", false)):
		return {"accepted": false, "reason": "cinematic_preview_isolated"}

	# Prevent duplicate farming or accidental duplicate impact events.
	if GameState.processed_morality_events.has(event_id):
		return {"accepted": false, "reason": "duplicate_event_id"}

	var excluded: Array = config.get("excluded_action_types", [])
	if excluded.has(action_type):
		return {"accepted": false, "reason": "excluded_action_type"}

	var humanity_actions: Dictionary = config.get("humanity_actions", {})
	var regression_actions: Dictionary = config.get("regression_actions", {})

	if humanity_actions.has(action_type):
		return _apply_humanity_action(event_id, action_type, humanity_actions[action_type], npc_id, mission_context, witness_info)
	elif regression_actions.has(action_type):
		# Regression is NEVER awarded for self-defence, authorized wartime/scripted action, or psychological distress.
		if is_self_defense:
			return {"accepted": false, "reason": "legitimate_self_defense"}
		if is_authorized or bool(mission_context.get("wartime_authorized", false)):
			return {"accepted": false, "reason": "authorized_action_excluded"}
		if bool(mission_context.get("scripted_unavoidable", false)):
			return {"accepted": false, "reason": "scripted_unavoidable_excluded"}
		return _apply_regression_action(event_id, action_type, regression_actions[action_type], npc_id, mission_context, witness_info)

	return {"accepted": false, "reason": "unknown_action_type"}


func _apply_humanity_action(
	event_id: String,
	action_type: String,
	spec: Dictionary,
	npc_id: String,
	mission_context: Dictionary,
	witness_info: Dictionary
) -> Dictionary:
	var old_tier := get_humanity_tier()
	var pts := int(spec.get("points", 0))
	GameState.humanity = clampi(GameState.humanity + pts, 0, 100)
	var new_tier := get_humanity_tier()

	# Reuse existing GameState relationship, business, and ethics fields
	var ethics_delta := int(spec.get("ethics_delta", 0))
	if ethics_delta != 0:
		GameState.business_state["ethics_score"] = clampi(int(GameState.business_state.get("ethics_score", 50)) + ethics_delta, 0, 100)
	var rep_delta := int(spec.get("business_reputation_delta", 0))
	if rep_delta != 0:
		GameState.business_state["reputation"] = clampi(int(GameState.business_state.get("reputation", 0)) + rep_delta, 0, 100)

	var rel_key := str(spec.get("npc_relationship_key", "community"))
	var rel_delta := int(spec.get("npc_relationship_delta", 0))
	if not rel_key.is_empty() and rel_delta != 0:
		GameState.adjust_relationship(rel_key, rel_delta)

	if rel_key != "community" and int(spec.get("community_delta",0)) != 0:
		GameState.adjust_relationship("community",int(spec.get("community_delta",0)))
	if not npc_id.is_empty():
		GameState.increment_familiarity(npc_id)

	var record := {
		"event_id": event_id,
		"action_type": action_type,
		"polarity": "humanity",
		"points": pts,
		"npc_id": npc_id,
		"mission_id": str(mission_context.get("mission_id", MissionManager.active_mission_id)),
		"journal_entry": str(spec.get("journal_entry", action_type)),
	}
	GameState.processed_morality_events[event_id] = record

	_propagate_memories(event_id, action_type, "humanity", 1, npc_id, witness_info, str(spec.get("rumour_scope", "")))

	morality_changed.emit(GameState.humanity, GameState.regression, event_id, action_type)
	if new_tier != old_tier:
		var t_info := get_humanity_tier_info()
		humanity_threshold_crossed.emit(old_tier, new_tier, str(t_info.get("label", "")))

	var reward_id := str(mission_context.get("reward_override", spec.get("default_reward", "")))
	var delivery := str(mission_context.get("delivery_mode", spec.get("delivery_mode", "handover")))
	if not reward_id.is_empty() and not bool(mission_context.get("suppress_default_reward", false)):
		grant_reward(reward_id, npc_id, delivery)

	var note := str(spec.get("notification", "Community trust has increased."))
	if not note.is_empty():
		notification_requested.emit(note)

	return {
		"accepted": true,
		"polarity": "humanity",
		"points_awarded": pts,
		"humanity": GameState.humanity,
		"regression": GameState.regression,
		"reward_id": reward_id,
	}


func _apply_regression_action(
	event_id: String,
	action_type: String,
	spec: Dictionary,
	npc_id: String,
	mission_context: Dictionary,
	witness_info: Dictionary
) -> Dictionary:
	var old_tier := get_regression_tier()
	var pts := int(spec.get("points", 0))
	GameState.regression = clampi(GameState.regression + pts, 0, 100)
	var new_tier := get_regression_tier()

	var ethics_delta := int(spec.get("ethics_delta", 0))
	if ethics_delta != 0:
		GameState.business_state["ethics_score"] = clampi(int(GameState.business_state.get("ethics_score", 50)) + ethics_delta, 0, 100)

	# Only adjust community/Mateo trust if witnessed, experienced directly, or rumoured
	var witnesses: Array = witness_info.get("witnesses", [])
	var allow_rumour := bool(witness_info.get("allow_rumour", false))
	var has_social_exposure := (not npc_id.is_empty()) or (not witnesses.is_empty()) or allow_rumour
	if has_social_exposure:
		var comm_delta := int(spec.get("community_delta", 0))
		if comm_delta != 0:
			GameState.adjust_relationship("community", comm_delta)
		var mateo_delta := int(spec.get("mateo_delta", 0))
		if mateo_delta != 0 and (npc_id == "char_mateo" or witnesses.has("char_mateo") or allow_rumour):
			GameState.adjust_relationship("mateo", mateo_delta)

	var consequence := str(spec.get("irreversible_consequence", ""))
	if not consequence.is_empty() and not GameState.narrative_consequences.has(consequence):
		GameState.narrative_consequences.append(consequence)
		GameState.set_flag(consequence, true)

	var record := {
		"event_id": event_id,
		"action_type": action_type,
		"polarity": "regression",
		"points": pts,
		"npc_id": npc_id,
		"mission_id": str(mission_context.get("mission_id", MissionManager.active_mission_id)),
		"journal_entry": str(spec.get("journal_entry", action_type)),
	}
	GameState.processed_morality_events[event_id] = record

	var severity := int(spec.get("severity", 1))
	_propagate_memories(event_id, action_type, "regression", severity, npc_id, witness_info, str(spec.get("rumour_scope", "")))

	morality_changed.emit(GameState.humanity, GameState.regression, event_id, action_type)
	if new_tier != old_tier:
		var t_info := get_regression_tier_info()
		regression_threshold_crossed.emit(old_tier, new_tier, str(t_info.get("label", "")))

	var note := str(spec.get("notification", "Wilhelm's reliance on force has deepened."))
	if not note.is_empty():
		notification_requested.emit(note)

	return {
		"accepted": true,
		"polarity": "regression",
		"points_awarded": pts,
		"humanity": GameState.humanity,
		"regression": GameState.regression,
		"consequence": consequence,
	}


func _propagate_memories(
	event_id: String,
	action_type: String,
	polarity: String,
	severity: int,
	target_npc_id: String,
	witness_info: Dictionary,
	default_rumour_scope: String
) -> void:
	# 1. Direct target NPC memory
	if not target_npc_id.is_empty():
		_add_npc_memory(target_npc_id, event_id, action_type, polarity, "direct", severity)

	# 2. Explicit witnesses
	var witnesses: Array = witness_info.get("witnesses", [])
	for w in witnesses:
		var wid := str(w)
		if not wid.is_empty() and wid != target_npc_id:
			_add_npc_memory(wid, event_id, action_type, polarity, "witnessed", severity)

	# 3. Explicit rumour propagation (ONLY when enabled and at least one witness/target exists — never omniscient!)
	var allow_rumour := bool(witness_info.get("allow_rumour", false))
	var scope := str(witness_info.get("rumour_scope", default_rumour_scope))
	if allow_rumour and not scope.is_empty() and (not target_npc_id.is_empty() or not witnesses.is_empty()):
		var rumour_net: Dictionary = config.get("rumour_network", {})
		var listeners: Array = rumour_net.get(scope, [])
		for l in listeners:
			var lid := str(l)
			if lid != target_npc_id and not witnesses.has(lid):
				_add_npc_memory(lid, event_id, action_type, polarity, "rumour", maxi(1, severity - 1))


func _add_npc_memory(npc_id: String, event_id: String, action_type: String, polarity: String, source: String, severity: int) -> void:
	if not GameState.npc_moral_memories.has(npc_id):
		GameState.npc_moral_memories[npc_id] = []
	var list: Array = GameState.npc_moral_memories[npc_id]
	for existing in list:
		if existing is Dictionary and str(existing.get("event_id", "")) == event_id:
			return
	list.append({
		"event_id": event_id,
		"action_type": action_type,
		"polarity": polarity,
		"source": source,
		"severity": severity,
	})


func get_npc_memories(npc_id: String) -> Array:
	var list: Variant = GameState.npc_moral_memories.get(npc_id, [])
	return list if list is Array else []


## Returns NPC attitude strictly from what that NPC directly experienced, witnessed, or heard via rumour.
func get_npc_stance(npc_id: String) -> String:
	var memories := get_npc_memories(npc_id)
	var pos_score := 0
	var neg_score := 0
	for m in memories:
		if not m is Dictionary:
			continue
		var sev := int(m.get("severity", 1))
		if str(m.get("polarity", "")) == "humanity":
			pos_score += sev * 2
		elif str(m.get("polarity", "")) == "regression":
			neg_score += sev * 2

	if neg_score >= 6:
		return "avoidant"
	if neg_score >= 2 and neg_score > pos_score:
		return "guarded"
	if pos_score >= 2 or (neg_score == 0 and GameState.humanity >= 40 and GameState.get_familiarity(npc_id) > 0):
		return "warm"
	return "neutral"


## Essential mission NPCs remain accessible so the campaign can never softlock.
func can_npc_refuse_optional_service(npc_id: String, is_essential_mission_npc: bool = false) -> bool:
	if is_essential_mission_npc:
		return false
	var stance := get_npc_stance(npc_id)
	return stance == "avoidant" or (stance == "guarded" and GameState.regression >= 40)


## Base-value, non-stacking combat proficiency modifier lookup.
## Never artificially increases projectile damage and never overrides GameState.combat_authorized.
func get_combat_modifiers() -> Dictionary:
	var tier_info := get_regression_tier_info()
	var handling_bonus := float(tier_info.get("weapon_handling_speed_bonus", 0.0))
	var reload_bonus := float(tier_info.get("reload_speed_bonus", 0.0))
	var abilities: Array = tier_info.get("permitted_abilities", []).duplicate()
	return {
		"tier": int(tier_info.get("tier", 0)),
		"tier_label": str(tier_info.get("label", "Civilian Restraint")),
		"weapon_handling_speed_bonus": handling_bonus,
		"weapon_handling_multiplier": 1.0 + handling_bonus,
		"reload_speed_bonus": reload_bonus,
		"reload_speed_multiplier": 1.0 + reload_bonus,
		"projectile_damage_multiplier": 1.0, # Hard rule: never artificially increase projectile damage
		"permitted_abilities": abilities,
		"combat_authorized": GameState.combat_authorized,
	}


## Computes effective combat stats strictly from base_stats (prevents repeated stacking).
func apply_combat_modifiers(base_stats: Dictionary) -> Dictionary:
	var mods := get_combat_modifiers()
	var base_aim_time := float(base_stats.get("aim_time", 0.35))
	var base_reload_time := float(base_stats.get("reload_time", 2.4))
	var base_draw_time := float(base_stats.get("draw_time", 0.45))
	var base_damage := float(base_stats.get("projectile_damage", 25.0))

	return {
		"aim_time": base_aim_time / float(mods["weapon_handling_multiplier"]),
		"draw_time": base_draw_time / float(mods["weapon_handling_multiplier"]),
		"reload_time": base_reload_time / float(mods["reload_speed_multiplier"]),
		"projectile_damage": base_damage, # Strictly unchanged from base
		"permitted_abilities": mods["permitted_abilities"],
		"combat_authorized": GameState.combat_authorized,
		"tier": mods["tier"],
	}


## Minimal compatible physical reward ledger (no bloated RPG inventory framework).
func get_reward_spec(reward_id: String) -> Dictionary:
	return config.get("rewards", {}).get(reward_id, {})


func grant_reward(reward_id: String, source_npc_id: String = "", delivery_mode: String = "") -> bool:
	var spec := get_reward_spec(reward_id)
	if spec.is_empty():
		return false
	if bool(spec.get("prohibited_substance", false)):
		return false
	if GameState.pending_rewards.has(reward_id) or GameState.claimed_rewards.has(reward_id):
		return false
	var mode := delivery_mode if not delivery_mode.is_empty() else str(spec.get("delivery_mode", "handover"))
	GameState.pending_rewards.append(reward_id)
	reward_available.emit(reward_id, source_npc_id, mode)
	if mode == "doorstep":
		notification_requested.emit("A gift has been left at your doorstep.")
	return true


func claim_reward(reward_id: String) -> bool:
	if not GameState.pending_rewards.has(reward_id):
		return false
	if GameState.claimed_rewards.has(reward_id):
		return false
	var spec := get_reward_spec(reward_id)
	if spec.is_empty():
		return false

	GameState.pending_rewards.erase(reward_id)
	GameState.claimed_rewards.append(reward_id)

	var entry: Dictionary = GameState.reward_ledger.get(reward_id, {
		"label": str(spec.get("label", reward_id)),
		"description": str(spec.get("description", "")),
		"type": str(spec.get("type", "consumable")),
		"count": 0,
		"consumed_count": 0,
		"health_restore": float(spec.get("health_restore", 0.0)),
		"stamina_restore": float(spec.get("stamina_restore", 0.0)),
		"delivery_mode": str(spec.get("delivery_mode", "handover")),
	})
	entry["count"] = int(entry.get("count", 0)) + 1
	GameState.reward_ledger[reward_id] = entry

	if int(spec.get("business_reputation_bonus", 0)) > 0:
		GameState.business_state["reputation"] = clampi(
			int(GameState.business_state.get("reputation", 0)) + int(spec["business_reputation_bonus"]),
			0, 100
		)

	reward_claimed.emit(reward_id, str(entry["delivery_mode"]))
	return true


func consume_reward(reward_id: String) -> Dictionary:
	if not GameState.reward_ledger.has(reward_id):
		return {"consumed": false, "reason": "not_in_ledger"}
	var entry: Dictionary = GameState.reward_ledger[reward_id]
	if int(entry.get("count", 0)) <= 0:
		return {"consumed": false, "reason": "none_remaining"}
	if str(entry.get("type", "")) != "consumable":
		return {"consumed": false, "reason": "not_consumable"}

	var res := HealthSystem.apply_nourishment(
		float(entry.get("health_restore", 0.0)),
		float(entry.get("stamina_restore", 0.0)),
		reward_id
	)
	if not bool(res.get("applied", false)):
		return {"consumed": false, "reason": str(res.get("reason", "rejected"))}

	entry["count"] = int(entry["count"]) - 1
	entry["consumed_count"] = int(entry.get("consumed_count", 0)) + 1
	GameState.reward_ledger[reward_id] = entry
	reward_consumed.emit(reward_id, float(res["health_gained"]), float(res["stamina_gained"]))
	return {
		"consumed": true,
		"health_gained": float(res["health_gained"]),
		"stamina_gained": float(res["stamina_gained"]),
		"remaining": int(entry["count"]),
	}


func get_journal_summary() -> Dictionary:
	var entries: Array[String] = []
	for eid in GameState.processed_morality_events.keys():
		var rec: Variant = GameState.processed_morality_events[eid]
		if rec is Dictionary:
			entries.append(str(rec.get("journal_entry", eid)))
	return {
		"humanity": GameState.humanity,
		"humanity_tier": get_humanity_tier_info(),
		"regression": GameState.regression,
		"regression_tier": get_regression_tier_info(),
		"combat_modifiers": get_combat_modifiers(),
		"choices": entries,
		"community_favor": get_active_community_favor(),
		"consequences": GameState.narrative_consequences.duplicate(),
		"pending_rewards": GameState.pending_rewards.duplicate(),
		"reward_ledger": GameState.reward_ledger.duplicate(true),
	}

## A report may only originate from someone who actually experienced or witnessed the event.
func report_event_to_npc(event_id: String, reporter: String, listener: String) -> bool:
	if CinematicDirector.is_previewing() or reporter.is_empty() or listener.is_empty() or reporter == listener:
		return false
	for memory in get_npc_memories(reporter):
		if memory is Dictionary and str(memory.get("event_id","")) == event_id and str(memory.get("source","")) in ["direct","witnessed"]:
			_add_npc_memory(listener,event_id,str(memory.get("action_type","")),str(memory.get("polarity","")),"reported",int(memory.get("severity",1)))
			return true
	return false

func get_active_community_favor() -> String:
	match str(GameState.get_flag("community_cafe_delivery","")):
		"requested": return "Café Solís: Ask the resident about Tomás's supplies near the market lane."
		"ready_kind","ready_coerced": return "Café Solís: Collect the crate from the lane."
		"carrying_kind","carrying_coerced": return "Café Solís: Deliver the crate to Tomás. [G] Return crate to pickup."
		"completed_kind": return "Café Solís: Collect your refreshments by the café counter." if GameState.pending_rewards.has("reward_hibiscus_tea_juice") else "Café Solís: Delivery completed peacefully."
		"completed_coerced": return "Café Solís: Delivery completed, but the resident was pressured."
	return ""

## Runtime-facing adapter for the future combat layer. Projected stats above remain useful
## for the journal; an unauthorized player never receives active combat proficiency.
func get_authorized_combat_stats(base_stats: Dictionary) -> Dictionary:
	if GameState.combat_authorized:
		return apply_combat_modifiers(base_stats)
	return {
		"aim_time":float(base_stats.get("aim_time",0.35)),
		"draw_time":float(base_stats.get("draw_time",0.45)),
		"reload_time":float(base_stats.get("reload_time",2.4)),
		"projectile_damage":float(base_stats.get("projectile_damage",25.0)),
		"permitted_abilities":[],
		"combat_authorized":false,
		"tier":get_regression_tier(),
	}
