extends RefCounted
## Sample with the director's unscaled beat seconds. No node or timer ownership.
static func wake(seconds: float, reduced := false) -> Dictionary:
	var t := maxf(seconds,0)
	var rise := smoothstep(0.55,2.15,t)
	var reach := smoothstep(2.15,2.8,t) - smoothstep(3.3,3.75,t)
	return {
		"inhale": smoothstep(0,0.48,t)-smoothstep(0.48,1.48,t),
		"eyes": smoothstep(0.16,0.56,t),
		"brace": smoothstep(0.32,0.78,t)-smoothstep(1.52,2.12,t),
		"upright": rise,
		"feet": smoothstep(1.15,2.15,t),
		"reach": reach,
		"miss_m": 0.0 if reduced else 0.064*(smoothstep(2.18,2.7,t)-smoothstep(2.7,3.18,t)),
		"lit": t >= 3.2,
		"temples": smoothstep(3.75,4.35,t)
	}

static func local_contact(rig: Skeleton3D, marker: Node3D) -> Vector3:
	return rig.to_local(marker.global_position)

## World-space release. Floor includes the resting pivot clearance.
static func drop(origin: Vector3, velocity: Vector3, floor_y: float, seconds: float) -> Dictionary:
	const G := 9.81
	var t := maxf(seconds,0)
	var speed := sqrt(velocity.y*velocity.y+2*G*maxf(0,origin.y-floor_y))
	var hit := (velocity.y+speed)/G
	var after := maxf(t-hit,0)
	var rebound := minf(speed*0.14,0.72)
	var bounce := minf(after,2*rebound/G)
	var glide := minf(after,0.22)
	var p := origin+Vector3(velocity.x,0,velocity.z)*(minf(t,hit)+0.42*glide*(1-glide/0.44))
	p.y = maxf(floor_y,origin.y+velocity.y*t-G*t*t/2) if t<hit else floor_y+bounce*(rebound-G*bounce/2)
	return {"position":p,"hit":hit,"settled":after>=0.22}

static func cart(t: float) -> Dictionary:
	return {"roll":smoothstep(0.48,1.88,t),"sit":smoothstep(1.92,2.72,t),"stand":smoothstep(2.95,4.12,t)}

## Clockwise, measured from twelve, for a face viewed from the west.
static func ward_clock(seconds: float, next_day := false) -> Vector2:
	var hours := 9.0 if next_day else 10.0+3.0*clampf(seconds/3.5,0,1)
	return Vector2((hours-12)*TAU/12,(hours-floorf(9 if next_day else 10))*TAU)

static func ward_wake(t: float) -> Dictionary:
	return {"reclined":true,"finger":smoothstep(0,0.24,t)-smoothstep(0.32,0.55,t),
		"eyes":smoothstep(0.36,0.71,t)-0.48*(smoothstep(0.71,0.8,t)-smoothstep(0.8,1.05,t)),
		"gaze":smoothstep(1.05,1.8,t),"squeeze":smoothstep(2,2.48,t)-smoothstep(3.12,3.8,t)}
