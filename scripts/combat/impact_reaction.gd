extends RefCounted
## Bounded game-physical response, independent of animation FPS. No ragdoll or damage ownership.
enum Phase { CLEAR, RECOIL, STUMBLE, DOWN, RECOVER }
var phase := Phase.CLEAR
var elapsed := 0.0
var duration := 0.0
var strength := 0.0
var direction := Vector3.ZERO
var drift := Vector3.ZERO
var was_down := false
var recovery_from := 0.0

func clear()->void:
	phase=Phase.CLEAR
	elapsed=0
	duration=0
	strength=0
	direction=Vector3.ZERO
	drift=Vector3.ZERO
	was_down=false
	recovery_from=0

func trigger(amount:float,away:Vector3,force_down:=false,allow_down:=true)->bool:
	if not is_finite(amount) or amount<=0: return false
	var next:=Phase.DOWN if allow_down and (force_down or amount>=38.0) else (Phase.STUMBLE if amount>=15.0 else Phase.RECOIL)
	# Repeated contacts cannot hold the actor down indefinitely or restart a stronger reaction.
	if phase==Phase.DOWN or phase==Phase.RECOVER and was_down: return false
	if phase!=Phase.CLEAR and phase!=Phase.RECOVER and next<phase: return false
	var flat:=away.slide(Vector3.UP) if away.is_finite() else Vector3.ZERO
	direction=flat.normalized() if flat.length_squared()>0.001 else Vector3.ZERO
	strength=clampf(amount/40.0,0.12,1.0)
	phase=next
	elapsed=0
	was_down=next==Phase.DOWN
	duration=0.26 if next==Phase.RECOIL else (0.52 if next==Phase.STUMBLE else 2.05)
	drift=direction*minf(2.15,0.34+amount*0.043)
	return true

func step(delta:float)->void:
	if phase==Phase.CLEAR or delta<=0: return
	drift=drift.move_toward(Vector3.ZERO,delta*5.5)
	var remain:=delta
	while phase!=Phase.CLEAR and remain>0:
		var tick:=minf(remain,maxf(0.0,duration-elapsed))
		elapsed+=tick
		remain-=tick
		if elapsed+0.000001<duration: break
		if phase==Phase.RECOVER:
			clear()
		else:
			recovery_from=1.0 if phase==Phase.DOWN else (0.3 if phase==Phase.STUMBLE else 0.12)
			phase=Phase.RECOVER
			elapsed=0
			duration=1.05 if was_down else 0.28

func active()->bool: return phase!=Phase.CLEAR
func blocks_action()->bool: return active()
func movement_scale()->float:
	if phase==Phase.CLEAR: return 1.0
	if phase==Phase.RECOIL: return 0.52
	if phase==Phase.STUMBLE: return 0.14
	if phase==Phase.DOWN: return 0.0
	return 0.0 if was_down and elapsed<duration*0.74 else lerpf(0.2,1.0,smoothstep(0.0,duration,elapsed))

func lean_weight()->float:
	if phase==Phase.RECOIL or phase==Phase.STUMBLE:
		return strength*sin(PI*clampf(elapsed/duration,0,1))
	if phase==Phase.RECOVER and not was_down:
		return recovery_from*strength*(1.0-smoothstep(0.0,duration,elapsed))
	return 0.0

func collapse_weight()->float:
	if phase==Phase.DOWN: return smoothstep(0.0,0.68,elapsed)
	if phase==Phase.RECOVER and was_down: return 1.0-smoothstep(0.0,duration,elapsed)
	return 0.0

func status()->String:
	match phase:
		Phase.RECOIL,Phase.STUMBLE: return "Regaining balance"
		Phase.DOWN: return "Down"
		Phase.RECOVER: return "Recovering"
		_: return ""

## Side is measured relative to the avatar's facing basis, not a world coordinate.
static func side_label(local_away:Vector3)->String:
	if local_away.length_squared()<0.001: return "undirected"
	if absf(local_away.x)>absf(local_away.z):
		return "left" if local_away.x>0 else "right"
	return "front" if local_away.z>0 else "rear"
