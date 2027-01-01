extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var state := root.get_node("GameState")
	var cash: Dictionary = state.business_state.duplicate(true)
	if state.wallet_cents() != 1800 or not state.pay_once("visit",400) or not state.pay_once("visit",400):
		quit(1)
		return
	state.story_flags = JSON.parse_string(JSON.stringify(state.story_flags))
	if state.pay_once("visit",300) or state.pay_once("bad",-1) or state.pay_once("big",1401) or state.wallet_cents() != 1400 or state.business_state != cash:
		quit(1)
		return
	print("Personal cash checks passed")
	quit()
