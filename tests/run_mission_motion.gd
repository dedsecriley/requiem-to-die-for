extends SceneTree
const Motion := preload("res://scripts/character/mission_motion.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _init() -> void:
	call_deferred("run")

func run() -> void:
	for hz in [30,60]:
		for i in [-1,0,1]:
			var w := Motion.wake(3.2+float(i)/hz)
			check(w.lit == (i>=0) and w.feet == 1.0 and (i<0 or w.miss_m == 0.0),"switch")
	check(Motion.wake(0).upright == 0.0 and Motion.wake(25).temples == 1.0,"settle")
	check(Motion.wake(2.7,true).miss_m == 0.0,"reduced")
	var rig := Skeleton3D.new()
	var marker := Marker3D.new()
	root.add_child(rig)
	root.add_child(marker)
	rig.position = Vector3(1,2,3)
	rig.rotation.y = 1.8
	rig.scale = Vector3.ONE*0.94
	marker.position = Vector3(38.6,1.2,-2.3)
	check(rig.to_global(Motion.local_contact(rig,marker)).distance_to(marker.position)<0.001,"contact transform")
	rig.free()
	marker.free()
	var start := Vector3(18,1,144)
	var v := Vector3(1,-0.3,0.2)
	var hit: float = Motion.drop(start,v,0.13,0).hit
	for hz in [30,60]:
		for i in [-1,0,1]:
			var p: Vector3 = Motion.drop(start,v,0.13,hit+float(i)/hz).position
			check(p.is_finite() and p.y>=0.12999 and (i!=0 or absf(p.y-0.13)<0.001),"floor")
	check(Motion.drop(start,v,0.13,1).position == Motion.drop(start,v,0.13,25).position,"rest")
	check(Motion.cart(1.88).sit==0 and Motion.cart(1.92).roll==1,"clear sill")
	var travel := Motion.ward_clock(3.5)-Motion.ward_clock(0)
	check(travel.is_equal_approx(Vector2(PI/2,3*TAU)),"three hours")
	check(Motion.ward_clock(0,true).is_equal_approx(Vector2(-PI/2,0)),"next day")
	check(Motion.ward_wake(2.6).squeeze==1 and Motion.ward_wake(30).reclined and Motion.ward_wake(30).gaze==1,"supported wake")
	print("Motion failures ",failures)
	quit(int(failures>0))
