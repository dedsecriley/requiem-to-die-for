extends CanvasLayer
## Toggleable (F3) developer diagnostics overlay displaying FPS, frame time, mission state, and memory.

var _panel: PanelContainer
var _label: Label
var enabled: bool = false


func _ready() -> void:
	layer = 100
	_panel = PanelContainer.new()
	_panel.position = Vector2(12, 12)
	_panel.visible = false
	add_child(_panel)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 13)
	_panel.add_child(_label)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("toggle_diagnostics"):
		enabled = not enabled
		_panel.visible = enabled
	if not enabled:
		return

	var fps := Engine.get_frames_per_second()
	var frame_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

	_label.text = (
		"Requiem to Die For Diagnostics (F3)\n"
		+ "FPS: %d | Frame: %.2f ms | Draws: %d | Static Mem: %.1f MB\n" % [fps, frame_ms, draw_calls, mem_mb]
		+ "Mission: %s | Phase: %d | Checkpoint: %s\n" % [
			MissionManager.active_mission_id,
			MissionManager.current_phase,
			MissionManager.current_checkpoint,
		]
		+ "Mode: %d | Combat Authorized: %s | Location: %s" % [
			GameState.player_mode,
			str(GameState.combat_authorized),
			GameState.current_location,
		]
	)
