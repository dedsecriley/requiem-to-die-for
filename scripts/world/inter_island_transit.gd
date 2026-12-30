extends Node3D
## Active 1976 Inter-Island Bus & Coastal Train Transit between Puerto Solís and Isla Libre.
## Strictly hidden and non-interactable until Mission 1 is completed (GameState.is_isla_libre_unlocked()).

var mission_world: Node3D
var player: CharacterBody3D
var hud: CanvasLayer
var bus_node: Node3D
var train_node: Node3D
var rail_root: Node3D
var stops: Array[Node3D] = []
var _phase := 8.0
var _unlocked := false

const SOLIS_BUS_POS := Vector3(-4.5, 0.0, 12.0)
const ISLA_BUS_POS := Vector3(4.5, 0.0, 788.0)
const SOLIS_TRAIN_POS := Vector3(-12.5, 0.0, 18.0)
const ISLA_TRAIN_POS := Vector3(-12.5, 0.0, 788.0)


class TransitBoardAction extends Node3D:
	var host: Node3D
	var mode_kind: String # "bus" or "train"
	var target_island: String # "isla_libre" or "puerto_solis"
	var dest_pos: Vector3
	var label_text: String
	func can_interact() -> bool:
		if not GameState.is_isla_libre_unlocked():
			return false
		if not is_instance_valid(host) or not is_instance_valid(host.player):
			return false
		if GameState.player_mode != GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing:
			return false
		return global_position.distance_squared_to(host.player.global_position) <= 9.0
	func get_interaction_prompt() -> String:
		return "[E] " + label_text
	func interact(_p) -> void:
		if can_interact():
			host.board_transit(mode_kind, target_island, dest_pos)


func setup(world_node: Node3D, hud_node: CanvasLayer) -> void:
	name = "InterIslandTransit"
	mission_world = world_node
	player = world_node.player if is_instance_valid(world_node) else null
	hud = hud_node


func _ready() -> void:
	_build_rail_and_platforms()
	_build_bus_shuttle()
	_build_diesel_train()
	_build_stops()
	GameState.flag_changed.connect(_on_flag_changed)
	_sync_unlock_state()


func _on_flag_changed(flag_name: String, _val: Variant) -> void:
	if flag_name in ["isla_libre_unlocked", "mission_01_completed"]:
		_sync_unlock_state()


func _sync_unlock_state() -> void:
	_unlocked = GameState.is_isla_libre_unlocked()
	visible = _unlocked
	set_process(_unlocked)


func _box(parent: Node3D, pos: Vector3, sz: Vector3, col: Color, roughness := 0.75, metallic := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = roughness
	mat.metallic = metallic
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_rail_and_platforms() -> void:
	rail_root = Node3D.new()
	rail_root.name = "CoastalRailLine"
	add_child(rail_root)
	# Steel rails along x = -12.5 from Puerto Solís (z=10) to Isla Libre Station (z=800)
	var rail_len := 790.0
	var rail_mid := 405.0
	for dx in [-0.72, 0.72]:
		_box(rail_root, Vector3(-12.5 + dx, 0.08, rail_mid), Vector3(0.11, 0.14, rail_len), Color("#585d63"), 0.4, 0.7)
	# Platforms at both Puerto Solís & Isla Libre
	for plat_z in [18.0, 788.0]:
		_box(rail_root, Vector3(-15.6, 0.28, plat_z), Vector3(3.4, 0.56, 14.0), Color("#b9ae95"), 0.88)
		_box(rail_root, Vector3(-16.2, 3.1, plat_z), Vector3(2.8, 0.16, 10.0), Color("#265855"), 0.75)
		for dz in [-4.2, 4.2]:
			_box(rail_root, Vector3(-16.2, 1.7, plat_z + dz), Vector3(0.18, 2.8, 0.18), Color("#514539"), 0.85)
		var lbl := Label3D.new()
		lbl.text = "1976 COASTAL RAIL · ISLA LIBRE LINE" if plat_z < 100.0 else "1976 COASTAL RAIL · PUERTO SOLÍS LINE"
		lbl.position = Vector3(-14.7, 2.75, plat_z)
		lbl.rotation_degrees.y = 90.0
		lbl.font_size = 28
		lbl.pixel_size = 0.006
		lbl.modulate = Color("#f6eedb")
		rail_root.add_child(lbl)


func _build_bus_shuttle() -> void:
	bus_node = Node3D.new()
	bus_node.name = "CoastalBusShuttle1976"
	add_child(bus_node)
	# Classic 1976 cream & teal inter-island bus
	_box(bus_node, Vector3(0, 1.35, 0), Vector3(2.45, 1.55, 9.4), Color("#e9dec4"), 0.55)
	_box(bus_node, Vector3(0, 0.85, 0), Vector3(2.48, 0.65, 9.45), Color("#1f6466"), 0.5)
	_box(bus_node, Vector3(0, 2.25, 0), Vector3(2.38, 0.25, 9.1), Color("#d7c9a6"), 0.6)
	# Side windows & windshield
	_box(bus_node, Vector3(0, 1.62, 0), Vector3(2.50, 0.62, 7.6), Color("#233742"), 0.15, 0.25)
	_box(bus_node, Vector3(0, 1.58, 4.71), Vector3(2.15, 0.72, 0.06), Color("#253b47"), 0.12, 0.3)
	for x in [-1.1, 1.1]:
		for z in [-3.1, 3.1]:
			_box(bus_node, Vector3(x, 0.44, z), Vector3(0.32, 0.88, 0.88), Color("#1d1f22"), 0.9)
	bus_node.position = Vector3(-3.2, 0.0, 42.0)


func _build_diesel_train() -> void:
	train_node = Node3D.new()
	train_node.name = "CoastalDieselTrain1976"
	add_child(train_node)
	# 1976 2-car diesel railcar (lead motor + passenger trailer)
	for idx in 2:
		var z_off := -idx * 13.8
		_box(train_node, Vector3(0, 1.75, z_off), Vector3(2.85, 2.35, 12.6), Color("#8c382c") if idx == 0 else Color("#d9cbb0"), 0.5)
		_box(train_node, Vector3(0, 1.15, z_off), Vector3(2.90, 0.35, 12.65), Color("#d4a44c"), 0.45, 0.2)
		_box(train_node, Vector3(0, 2.15, z_off), Vector3(2.90, 0.78, 10.6), Color("#1e2d36"), 0.12, 0.3)
		_box(train_node, Vector3(0, 3.02, z_off), Vector3(2.65, 0.22, 12.2), Color("#464b4e"), 0.7)
		for x in [-0.75, 0.75]:
			for z in [-4.5, 4.5]:
				_box(train_node, Vector3(x, 0.42, z_off + z), Vector3(0.18, 0.78, 0.78), Color("#26282b"), 0.5, 0.6)
	var headlamp := SpotLight3D.new()
	headlamp.position = Vector3(0, 1.7, 6.4)
	headlamp.light_color = Color("#ffdfa8")
	headlamp.light_energy = 2.4
	headlamp.spot_range = 28.0
	train_node.add_child(headlamp)
	train_node.position = Vector3(-12.5, 0.0, 22.0)


func _build_stops() -> void:
	var defs := [
		{"name": "SolisTrainStop", "pos": Vector3(-14.2, 0.3, 18.0), "kind": "train", "target": "isla_libre", "dest": Vector3(-14.2, 0.6, 788.0), "label": "Board 1976 Coastal Train to Isla Libre"},
		{"name": "IslaTrainStop", "pos": Vector3(-14.2, 0.3, 788.0), "kind": "train", "target": "puerto_solis", "dest": Vector3(-14.2, 0.6, 18.0), "label": "Board 1976 Coastal Train to Puerto Solís"},
		{"name": "IslaBusStop", "pos": Vector3(4.5, 0.0, 788.0), "kind": "bus", "target": "puerto_solis", "dest": Vector3(-4.5, 0.08, 6.0), "label": "Board 1976 Bus to Puerto Solís"},
	]
	for d in defs:
		var st := TransitBoardAction.new()
		st.name = d["name"]
		st.host = self
		st.mode_kind = d["kind"]
		st.target_island = d["target"]
		st.dest_pos = d["dest"]
		st.label_text = d["label"]
		st.position = d["pos"]
		add_child(st)
		stops.append(st)
		if is_instance_valid(player):
			player.register_interactable(st)


func _process(delta: float) -> void:
	if not _unlocked:
		return
	_phase += delta
	# Smooth shuttle loop with station dwells at both ends (Puerto Solís <-> Isla Libre)
	var bus_t := 0.5 - 0.5 * cos(_phase * 0.085)
	var bus_z := lerpf(16.0, 784.0, smoothstep(0.08, 0.92, bus_t))
	var bus_dir := 1.0 if sin(_phase * 0.085) >= 0.0 else -1.0
	if is_instance_valid(bus_node):
		bus_node.position = Vector3(-3.2 if bus_dir > 0.0 else 3.2, 0.0, bus_z)
		bus_node.rotation.y = 0.0 if bus_dir > 0.0 else PI

	var train_t := 0.5 - 0.5 * cos(_phase * 0.11 + 1.4)
	var train_z := lerpf(24.0, 782.0, smoothstep(0.10, 0.90, train_t))
	var train_dir := 1.0 if sin(_phase * 0.11 + 1.4) >= 0.0 else -1.0
	if is_instance_valid(train_node):
		train_node.position = Vector3(-12.5, 0.0, train_z)
		train_node.rotation.y = 0.0 if train_dir > 0.0 else PI


func board_transit(mode_kind: String, target_island: String, dest_pos: Vector3) -> void:
	if not _unlocked or not is_instance_valid(player):
		return
	AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav", false, -6.0)
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.has_method("travel_to_region") and not scene.scene_file_path.ends_with("chapter_play.tscn"):
		scene.call("travel_to_region", target_island, "island_station")
		return
	# Seamless in-world inter-island arrival along the connected Puerto Solís <-> Isla Libre coast
	player.global_position = dest_pos
	player.velocity = Vector3.ZERO
	GameState.active_region = target_island
	var mode_name := "1976 Coastal Train" if mode_kind == "train" else "1976 Regional Bus"
	var dest_name := "Isla Libre" if target_island == "isla_libre" else "Puerto Solís"
	if is_instance_valid(hud) and hud.has_method("show_morality_notification"):
		hud.show_morality_notification("Arrived in %s via %s." % [dest_name, mode_name])
