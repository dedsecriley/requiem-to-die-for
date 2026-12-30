extends RefCounted
const T := preload("res://scripts/ui/menu_theme.gd")
const Settings := preload("res://scripts/ui/menu_settings.gd")

static func text(parent: VBoxContainer, value: String) -> void:
	parent.add_child(T.label(value,22,T.MUTED))

static func controls(parent: VBoxContainer) -> void:
	text(parent, "Movement: WASD · Alt walk · C crouch / dive · Shift sprint · Space jump / surface\nCamera: Mouse orbit · Q shoulder · V first-person / cockpit · F11 fullscreen\nInteract / Climb / Zipline: E · F exit vehicle\nVehicle: W/S throttle and brake · A/D steering · Space handbrake · R radio · L lights · K wipers\nWeather & Clock: Y cycle weather · Hold N 24x clock\nAtlas: M · Journal: J · Minimal HUD: H\nCommunity delivery: G returns carried crate to pickup\nPause / Back: Esc · Controller Start / B\nCinematic skip: Space · R reload · X holster, then R replay on foot\nMenus: Arrow keys / Enter · D-pad / A")
	text(parent, "The atlas provides its own zoom, filter, route and waypoint controls.")

static func settings(parent: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	parent.add_child(scroll)
	var content := Settings.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)

static func credits(parent: VBoxContainer) -> void:
	text(parent, "REQUIEM TO DIE FOR\nRetrograde Studio\ndedsecriley  ·  yahiko\n1976 · Puerto Solís")
	text(parent, "Developed for the Requiem project. Original title identity and environment artwork. Barlow Condensed by Jeremy Tribby (SIL Open Font License). See LICENSES.md and ASSET_REGISTRY.json for the project’s asset credits and licenses.")

static func saves(parent: VBoxContainer, action: Callable, copying := false) -> void:
	for slot in (SaveManager.MANUAL_SLOTS if copying else SaveManager.checkpoint_slots()):
		var b := T.button(SaveManager.slot_name(slot) + "  ·  " + SaveManager.slot_description(slot), action.bind(slot),20)
		b.disabled = not SaveManager.valid_checkpoint(slot) if not copying else not SaveManager.valid_checkpoint(SaveManager.CHAPTER_AUTOSAVE)
		parent.add_child(b)

static func inventory(parent: VBoxContainer) -> void:
	if GameState.reward_ledger.is_empty():
		text(parent,"No gifts or provisions recorded yet.")
	for id in GameState.reward_ledger:
		var item: Dictionary = GameState.reward_ledger[id]
		text(parent,"%s  ×%d" % [str(item.get("label",id)), int(item.get("count",0))])
	text(parent,"Provisions may be consumed in the gameplay journal. This page records what you have actually received.")

static func journal(parent: VBoxContainer) -> void:
	var summary := MoralityManager.get_journal_summary()
	text(parent, MissionManager.current_objective if not MissionManager.current_objective.is_empty() else "No current objective.")
	text(parent,"Humanity %d / 100 — %s" % [GameState.humanity,str(summary.humanity_tier.get("label",""))])
	text(parent,"Regression %d / 100 — %s" % [GameState.regression,str(summary.regression_tier.get("label",""))])
	text(parent,"Community trust %d / 100" % int(GameState.relationships.get("community",45)))
	if not str(summary.get("community_favor","")).is_empty():
		text(parent,str(summary.community_favor))
	for entry in summary.get("choices",[]).slice(-5):
		text(parent,str(entry))
	for entry in summary.get("consequences",[]).slice(-3):
		text(parent,str(entry))
