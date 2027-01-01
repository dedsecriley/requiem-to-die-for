extends SceneTree

var errors := 0
var caption_seconds := 0.0
var director: Node
var game: Node

func _init() -> void:
	call_deferred("_run")

func expect(valid: bool, label: String) -> void:
	if not valid:
		errors += 1
		printerr("FAIL ",label)

func seek(id: String) -> void:
	for i in 32:
		if game.performance == id:
			return
		director._process(100)
	expect(false,id)

func _run() -> void:
	director = root.get_node("CinematicDirector")
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	await process_frame
	game = current_scene
	director.skip_sequence()
	await process_frame
	var will: Node3D = game.actors[game.W]
	for person in [will,game.actors[game.M]]:
		person.field_pose.modification_processed.connect(measure.bind(person))
	var settings := root.get_node("AccessibilityManager")
	var dialogue := root.get_node("DialogueManager")
	var voice := root.get_node("AudioManager")
	dialogue.subtitle_shown.connect(func(_person,_text,duration): caption_seconds=duration)
	var line: Dictionary = dialogue.get_line("m1_wake_01")
	var original: String = line.audio_resource
	line.audio_resource = "res://missing_test_guide.ogg"
	var fallback: float = dialogue.play_line("m1_wake_01")
	expect(fallback>=1.8 and caption_seconds==fallback and not voice.is_voice_playing(),"missing guide")
	line.audio_resource = "res://assets/audio/ambience/valley_rain.wav"
	var extended: float = dialogue.play_line("m1_wake_01")
	expect(extended>5.1 and is_equal_approx(extended,caption_seconds),"extended fixture")
	dialogue.clear_subtitle()
	line.audio_resource = original
	var count: int = game.sets.get_child_count() + int(game.sets.bag.get_parent() != game.sets) # First arrival at home reparents the duffel.
	for i in 10:
		settings.reduced_motion = i%2==0
		settings.screen_distortion_enabled = i%2==0
		game._enter("nightmare")
		seek("m1_wake_01")
		game._sample_performance(2.7)
		expect(is_zero_approx(will.field_pose.contact_point.y-game.SWITCH.y),"accessible reach")
		director.skip_sequence()
		expect(not game.corridor.visible and game.sets.get_child_count()==count,"repeat cleanup")
	settings.reduced_motion = false
	settings.screen_distortion_enabled = true
	game._enter("nightmare")
	for t in [0.6,1.15,2.4,3.6]:
		game._sample_performance(t)
		expect(game.lamp.visible == (t<1.12),"bedside light")
	seek("m1_wake_01")
	for t in [0.0,0.8,2.7,3.15,3.2,3.24,5.0]:
		director._beat_elapsed = t
		await process_frame
		expect(will.global_transform.is_finite(),"wake")
		expect(game.lamp.visible == (t>=3.2),"switch")
	director.skip_sequence()
	expect(not game.lamp.visible and not will.field_pose.sleeping and will.field_pose.contact_weight==0,"return")
	game._enter("memory")
	await process_frame
	seek("m1_pain_01")
	game._sample_performance(2.0)
	expect(game.creeper.position.z>145,"cart clearance")
	settings.sudden_noise_intensity = 0
	game._tick_drops(1.0)
	expect(not game.impact.playing,"muted transient")
	settings.sudden_noise_intensity = 1
	expect(game.drops[0].sounded,"impact")
	director.skip_sequence()
	seek("m1_demand_11")
	expect(game.drops.size()==10,"bottle and pills")
	director.skip_sequence()
	seek("wrench")
	game._tick_drops(1.5)
	var tool: Transform3D = game.sets.wrench.global_transform
	game._follow_hand()
	expect(game.sets.wrench.global_transform.is_equal_approx(tool),"release")
	director.skip_sequence()
	expect(game.sets.wrench.global_transform.is_equal_approx(tool),"discovery")
	seek("outside")
	director.skip_sequence()
	seek("hours")
	game._sample_performance(3.5)
	expect(is_equal_approx(game.sets.clock_hands[0].rotation.x,PI/6),"clock")
	seek("pulse")
	game._sample_performance(1.8)
	expect(will.field_pose.sleeping and will._facial_ctrl.closed_lids==0,"supported wake")
	seek("m1_morning_09")
	game.actors[game.M].set_seated(true)
	director._beat_elapsed = 0.62
	await process_frame
	await process_frame
	director.skip_sequence()
	expect(not will.field_pose.sleeping and not game.leads[0].visible,"lead cleanup")
	expect(is_equal_approx(game.sets.clock_hands[0].rotation.x,-PI/2),"discharge clock")
	director.skip_sequence()
	game._enter("incident")
	seek("shock")
	director.skip_sequence()
	expect(game.stage=="returning" and not game.actors[game.C].visible,"collapse skip")
	director.skip_sequence()
	seek("hours")
	director.skip_sequence()
	expect(game.stage=="ending" and not game.leads[0].visible,"time lapse skip")
	director.skip_sequence()
	print("Performance failures ",errors)
	quit(int(errors>0))

func measure(person: Node3D) -> void:
	var pose = person.field_pose
	if pose.contact_weight < 0.999:
		return
	var skeleton: Skeleton3D = person._skeleton
	var wrist := skeleton.get_bone_global_pose(skeleton.find_bone("Wrist"+pose.contact_side))
	var point := skeleton.to_global(wrist.origin)
	expect(point.distance_to(pose.contact_point)<0.02,"wrist contact")
	print("Contact ",game.performance," ",pose.contact_side," ",point," error ",point.distance_to(pose.contact_point))
